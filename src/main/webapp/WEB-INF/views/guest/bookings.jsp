<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.List" %>
<%@ page import="java.time.LocalDate" %>
<%@ page import="dao.ReservationDAO.BookingRow" %>

<%!
    private String escapeHtml(Object value) {
        if (value == null) return "";
        return value.toString()
                .replace("&", "&amp;")
                .replace("<", "&lt;")
                .replace(">", "&gt;")
                .replace("\"", "&quot;")
                .replace("'", "&#39;");
    }
%>

<%
    List<?> bookings = request.getAttribute("bookings") instanceof List<?>
            ? (List<?>) request.getAttribute("bookings") : List.of();

    LocalDate today = (LocalDate) request.getAttribute("today");
    if (today == null) {
        today = LocalDate.now();
    }

    LocalDate paymentCutoff = today.plusDays(7);

    String successMessage =
            (String) request.getAttribute("successMessage");
    String errorMessage =
            (String) request.getAttribute("errorMessage");

    String contextPath = request.getContextPath();
%>

<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>My Bookings | Hotel Reservation</title>

    <link rel="stylesheet"
          href="<%= escapeHtml(contextPath + "/css/style.css") %>">
</head>

<body>
<main class="container">
    <header class="nav-header">
        <h1>My Bookings</h1>

        <nav aria-label="Guest navigation">
            <a class="btn btn-secondary"
               href="<%= escapeHtml(contextPath + "/guest/dashboard") %>">
                Dashboard
            </a>
            <a class="btn"
               href="<%= escapeHtml(contextPath + "/guest/search") %>">
                Search Rooms
            </a>
        </nav>
    </header>

    <% if (successMessage != null) { %>
        <div class="message" role="status">
            <%= escapeHtml(successMessage) %>
        </div>
    <% } %>

    <% if (errorMessage != null) { %>
        <div class="error" role="alert">
            <%= escapeHtml(errorMessage) %>
        </div>
    <% } %>

    <p>
        New requests await Admin approval. Payment is available only for
        approved reservations at least 7 days before check-in.
    </p>

    <% if (bookings.isEmpty()) { %>
        <% if (response.getStatus() < 400) { %>
            <p>You do not have any reservations yet.</p>
        <% } %>
    <% } else { %>

        <div style="overflow-x: auto;">
            <table>
                <caption>Your reservation history and available actions</caption>

                <thead>
                <tr>
                    <th scope="col">Reservation</th>
                    <th scope="col">Room ID</th>
                    <th scope="col">Check-in</th>
                    <th scope="col">Check-out</th>
                    <th scope="col">Status</th>
                    <th scope="col">Total</th>
                    <th scope="col">Actions</th>
                </tr>
                </thead>

                <tbody>
                <% for (Object item : bookings) {
                    BookingRow booking = (BookingRow) item;

                    boolean canPay =
                            "APPROVED".equals(booking.status())
                            && !booking.checkIn().isBefore(paymentCutoff);

                    boolean activeStatus =
                            "PENDING".equals(booking.status())
                            || "APPROVED".equals(booking.status())
                            || "CONFIRMED".equals(booking.status());

                    boolean canCancel =
                            activeStatus
                            && booking.checkIn().isAfter(today);
                %>
                    <tr>
                        <td>#<%= booking.reservationId() %></td>
                        <td><%= booking.roomId() %></td>
                        <td><%= escapeHtml(booking.checkIn()) %></td>
                        <td><%= escapeHtml(booking.checkOut()) %></td>
                        <td><%= escapeHtml(booking.status()) %></td>
                        <td>$<%= escapeHtml(booking.totalPrice()) %></td>

                        <td>
                            <% if (canPay) { %>
                                <form method="post"
                                      action="<%= escapeHtml(
                                              contextPath
                                              + "/guest/reservations") %>">
                                    <input type="hidden"
                                           name="action"
                                           value="pay">
                                    <input type="hidden"
                                           name="reservationId"
                                           value="<%= booking.reservationId() %>">

                                    <button type="submit" class="btn">
                                        Pay (simulated)
                                    </button>
                                </form>
                            <% } %>

                            <% if (canCancel) { %>
                                <form method="post"
                                      action="<%= escapeHtml(
                                              contextPath
                                              + "/guest/reservations") %>">
                                    <input type="hidden"
                                           name="action"
                                           value="cancel">
                                    <input type="hidden"
                                           name="reservationId"
                                           value="<%= booking.reservationId() %>">

                                    <button type="submit"
                                            class="btn btn-danger">
                                        Cancel reservation
                                    </button>
                                </form>
                            <% } %>

                            <% if ("CANCELLED".equals(booking.status())) { %>
                                <span>Cancelled</span>
                            <% } else if (!booking.checkIn().isAfter(today)) { %>
                                <span>No actions available</span>
                            <% } else if ("PENDING".equals(booking.status())) { %>
                                <span>Awaiting Admin approval</span>
                            <% } else if ("APPROVED".equals(booking.status())
                                    && !canPay) { %>
                                <span>Payment cutoff has passed</span>
                            <% } else if ("CONFIRMED".equals(booking.status())) { %>
                                <span>Payment completed</span>
                            <% } %>
                        </td>
                    </tr>
                <% } %>
                </tbody>
            </table>
        </div>

    <% } %>

    <section aria-labelledby="cancellation-heading">
        <h2 id="cancellation-heading">Cancellation Policy</h2>

        <p>Reservations can be cancelled only before check-in.</p>

        <ul>
            <li>Unpaid reservations: no refund is due.</li>
            <li>Paid reservations more than 7 days before check-in: 100% refund.</li>
            <li>Paid reservations 3–7 days before check-in: 50% refund.</li>
            <li>Paid reservations 1–2 days before check-in: no refund.</li>
        </ul>

        <p>
            Cancelling submits the cancellation immediately.
            The server calculates the refund and displays the returned
            amount after cancellation.
        </p>
    </section>
</main>
</body>
</html>