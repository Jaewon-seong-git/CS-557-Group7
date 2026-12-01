package servlet;

import dao.ReservationDAO;
import dao.ReservationDAO.BookingRow;
import dao.ReservationDAO.CancellationResult;
import dao.ReservationDAO.ReservationReceipt;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import java.io.IOException;
import java.sql.SQLException;
import java.time.LocalDate;
import java.util.List;
import util.InputValidator;

@WebServlet(urlPatterns = {"/guest/bookings", "/guest/reservations"})
public class GuestReservationServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;
    private final ReservationDAO reservationDAO = new ReservationDAO();

    @Override
    protected void doGet(HttpServletRequest request,
                         HttpServletResponse response)
            throws ServletException, IOException {
        Long guestId = getGuestId(request, response);
        if (guestId == null) return;

        // Booking lists have one canonical URL.
        if (!"/guest/bookings".equals(request.getServletPath())) {
            redirectToBookings(request, response);
            return;
        }

        HttpSession session = request.getSession(false);
        request.setAttribute("successMessage",
                session.getAttribute("bookingSuccess"));
        request.setAttribute("errorMessage",
                session.getAttribute("bookingError"));
        session.removeAttribute("bookingSuccess");
        session.removeAttribute("bookingError");

        request.setAttribute("today", LocalDate.now());
        request.setAttribute("bookings", List.of());

        try {
            List<BookingRow> bookings =
                    reservationDAO.findBookingsForGuest(guestId);
            request.setAttribute("bookings", bookings);
        } catch (SQLException e) {
            getServletContext().log("Could not load guest bookings.", e);
            response.setStatus(HttpServletResponse.SC_INTERNAL_SERVER_ERROR);
            request.setAttribute("errorMessage",
                    "Your bookings could not be loaded. Please try again later.");
        }

        request.getRequestDispatcher("/WEB-INF/views/guest/bookings.jsp")
                .forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request,
                          HttpServletResponse response)
            throws ServletException, IOException {
        request.setCharacterEncoding("UTF-8");

        Long guestId = getGuestId(request, response);
        if (guestId == null) return;

        if (!"/guest/reservations".equals(request.getServletPath())) {
            response.setHeader("Allow", "GET");
            response.sendError(HttpServletResponse.SC_METHOD_NOT_ALLOWED);
            return;
        }

        String action = request.getParameter("action");

        try {
            if ("create".equals(action)) {
                createBooking(request, guestId);
            } else if ("pay".equals(action)) {
                payBooking(request, guestId);
            } else if ("cancel".equals(action)) {
                cancelBooking(request, guestId);
            } else {
                throw new IllegalArgumentException(
                        "Select a valid reservation action.");
            }
        } catch (IllegalArgumentException e) {
            request.getSession(false).setAttribute(
                    "bookingError", e.getMessage());
        } catch (SecurityException e) {
            getServletContext().log("Guest reservation ownership check failed.", e);
            response.sendError(HttpServletResponse.SC_FORBIDDEN,
                    "You cannot access this reservation.");
            return;
        } catch (SQLException e) {
            getServletContext().log("Guest reservation action failed.", e);

            // Show business-rule messages, but hide infrastructure details.
            String message = "45000".equals(e.getSQLState())
                    ? e.getMessage()
                    : "The reservation action could not be completed. "
                      + "Please refresh your bookings and try again.";

            request.getSession(false).setAttribute("bookingError", message);
        }

        redirectToBookings(request, response);
    }

    private void createBooking(HttpServletRequest request, long guestId)
            throws SQLException {
        Long roomId = InputValidator.parsePositiveId(
                request.getParameter("roomId"));

        LocalDate checkIn = InputValidator.parseDate(
                request.getParameter("checkIn"));
        LocalDate checkOut = InputValidator.parseDate(
                request.getParameter("checkOut"));

        if (roomId == null) {
            throw new IllegalArgumentException("Select a valid room.");
        }

        if (!InputValidator.isValidStay(checkIn, checkOut)) {
            throw new IllegalArgumentException(
                    "Enter valid dates with check-out after check-in.");
        }

        if (checkIn.isBefore(LocalDate.now().plusDays(7))) {
            throw new IllegalArgumentException(
                    "Reservations must be made at least 7 days before check-in.");
        }

        // The procedure verifies availability and calculates the total.
        ReservationReceipt receipt = reservationDAO.createReservation(
                guestId, roomId, checkIn, checkOut);

        request.getSession(false).setAttribute("bookingSuccess",
                "Reservation #" + receipt.reservationId()
                + " requested. Quoted total: $" + receipt.totalPrice()
                + ". Your request is awaiting Admin approval.");
    }

    private void payBooking(HttpServletRequest request, long guestId)
            throws SQLException {
        long reservationId = getReservationId(request);
        BookingRow booking = findOwnedBooking(reservationId, guestId);

        if (!"APPROVED".equals(booking.status())) {
            throw new IllegalArgumentException(
                    "Payment is available only after Admin approval.");
        }

        if (booking.checkIn().isBefore(LocalDate.now().plusDays(7))) {
            throw new IllegalArgumentException(
                    "Payment must be completed at least 7 days before check-in.");
        }

        // The DAO loads the amount from the database, not the form.
        if (!reservationDAO.recordPayment(reservationId, guestId)) {
            throw new IllegalArgumentException(
                    "Payment could not be completed. "
                    + "Refresh your bookings to check the current status.");
        }

        request.getSession(false).setAttribute("bookingSuccess",
                "Payment completed for reservation #" + reservationId + ".");
    }

    private void cancelBooking(HttpServletRequest request, long guestId)
            throws SQLException {
        long reservationId = getReservationId(request);
        BookingRow booking = findOwnedBooking(reservationId, guestId);

        if ("CANCELLED".equals(booking.status())) {
            throw new IllegalArgumentException(
                    "This reservation is already cancelled.");
        }

        if (!booking.checkIn().isAfter(LocalDate.now())) {
            throw new IllegalArgumentException(
                    "Reservations cannot be cancelled on or after check-in.");
        }

        // The DAO verifies ownership again; the procedure calculates the refund.
        CancellationResult result = reservationDAO.cancelReservation(
                reservationId, guestId);

        request.getSession(false).setAttribute("bookingSuccess",
                "Reservation #" + reservationId
                + " cancelled. Refund: $" + result.refundAmount() + ".");
    }

    private BookingRow findOwnedBooking(long reservationId, long guestId)
            throws SQLException {
        for (BookingRow booking :
                reservationDAO.findBookingsForGuest(guestId)) {
            if (booking.reservationId() == reservationId) {
                return booking;
            }
        }

        throw new SecurityException(
                "Reservation not found or does not belong to this guest.");
    }

    private long getReservationId(HttpServletRequest request) {
        Long reservationId = InputValidator.parsePositiveId(
                request.getParameter("reservationId"));

        if (reservationId == null) {
            throw new IllegalArgumentException(
                    "Select a valid reservation.");
        }

        return reservationId;
    }

    private Long getGuestId(HttpServletRequest request,
                            HttpServletResponse response) throws IOException {
        HttpSession session = request.getSession(false);

        if (session == null
                || !(session.getAttribute("user_id") instanceof Long guestId)
                || guestId <= 0
                || !"GUEST".equals(session.getAttribute("role"))) {
            response.sendRedirect(request.getContextPath() + "/login");
            return null;
        }

        return guestId;
    }

    private void redirectToBookings(HttpServletRequest request,
                                    HttpServletResponse response)
            throws IOException {
        response.sendRedirect(response.encodeRedirectURL(
                request.getContextPath() + "/guest/bookings"));
    }
}