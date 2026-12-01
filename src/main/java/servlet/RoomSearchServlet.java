package servlet;

import dao.RoomDAO;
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

@WebServlet("/guest/search")
public class RoomSearchServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;
    private final RoomDAO roomDAO = new RoomDAO();

    @Override
    protected void doGet(HttpServletRequest request,
                         HttpServletResponse response)
            throws ServletException, IOException {

        // Guest identity and role come only from the authenticated session.
        HttpSession session = request.getSession(false);
        if (session == null
                || !(session.getAttribute("user_id") instanceof Long guestId)
                || guestId <= 0
                || !"GUEST".equals(session.getAttribute("role"))) {
            response.sendRedirect(request.getContextPath() + "/login");
            return;
        }

        String checkInText = trim(request.getParameter("checkIn"));
        String checkOutText = trim(request.getParameter("checkOut"));
        String typeIdText = trim(request.getParameter("typeId"));

        LocalDate earliestCheckIn = LocalDate.now().plusDays(7);

        // Preserve form values when showing results or validation errors.
        request.setAttribute("checkIn", checkInText);
        request.setAttribute("checkOut", checkOutText);
        request.setAttribute("typeId", typeIdText);
        request.setAttribute("earliestCheckIn", earliestCheckIn.toString());
        request.setAttribute("rooms", List.of());
        request.setAttribute("searched", false);

        try {
            List<RoomDAO.RoomTypeRow> roomTypes = roomDAO.getAllRoomTypes();
            request.setAttribute("roomTypes", roomTypes);

            boolean searchSubmitted = request.getParameter("checkIn") != null
                    || request.getParameter("checkOut") != null
                    || request.getParameter("typeId") != null;

            // First visit: show the form without reporting missing dates.
            if (!searchSubmitted) {
                showSearch(request, response);
                return;
            }

            LocalDate checkIn = InputValidator.parseDate(checkInText);
            LocalDate checkOut = InputValidator.parseDate(checkOutText);
            Long typeId = typeIdText.isEmpty()
                    ? null
                    : InputValidator.parsePositiveId(typeIdText);

            String errorMessage = null;

            if (checkIn == null || checkOut == null) {
                errorMessage = "Enter valid check-in and check-out dates.";
            } else if (!checkOut.isAfter(checkIn)) {
                errorMessage = "Check-out must be after check-in.";
            } else if (checkIn.isBefore(earliestCheckIn)) {
                errorMessage = "Reservations must be made at least 7 days "
                        + "before check-in.";
            } else if (!typeIdText.isEmpty() && typeId == null) {
                errorMessage = "Select a valid room type.";
            } else if (typeId != null) {
                boolean knownType = false;

                for (RoomDAO.RoomTypeRow type : roomTypes) {
                    if (type.typeId() == typeId.longValue()) {
                        knownType = true;
                        break;
                    }
                }

                if (!knownType) {
                    errorMessage = "Select a valid room type.";
                }
            }

            if (errorMessage != null) {
                request.setAttribute("errorMessage", errorMessage);
                showSearch(request, response);
                return;
            }

            List<RoomDAO.RoomRow> rooms =
                    roomDAO.searchAvailableRooms(checkIn, checkOut, typeId);

            request.setAttribute("rooms", rooms);
            request.setAttribute("searched", true);

        } catch (SQLException e) {
            getServletContext().log("Guest room search failed.", e);
            response.setStatus(HttpServletResponse.SC_INTERNAL_SERVER_ERROR);
            request.setAttribute("errorMessage",
                    "Rooms could not be loaded. Please try again later.");
        }

        showSearch(request, response);
    }

    private void showSearch(HttpServletRequest request,
                            HttpServletResponse response)
            throws ServletException, IOException {
        request.getRequestDispatcher("/WEB-INF/views/guest/search.jsp")
                .forward(request, response);
    }

    private static String trim(String value) {
        return value == null ? "" : value.trim();
    }
}