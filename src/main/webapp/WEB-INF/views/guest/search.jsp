<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.List" %>
<%@ page import="dao.RoomDAO.RoomRow" %>
<%@ page import="dao.RoomDAO.RoomTypeRow" %>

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
    List<?> roomTypes = request.getAttribute("roomTypes") instanceof List<?>
            ? (List<?>) request.getAttribute("roomTypes") : List.of();

    List<?> rooms = request.getAttribute("rooms") instanceof List<?>
            ? (List<?>) request.getAttribute("rooms") : List.of();

    String checkIn = (String) request.getAttribute("checkIn");
    String checkOut = (String) request.getAttribute("checkOut");
    String selectedTypeId = (String) request.getAttribute("typeId");
    String earliestCheckIn =
            (String) request.getAttribute("earliestCheckIn");

    String errorMessage =
            (String) request.getAttribute("errorMessage");

    boolean searched =
            Boolean.TRUE.equals(request.getAttribute("searched"));

    String contextPath = request.getContextPath();
%>

<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Search Rooms | Hotel Reservation</title>

    <link rel="stylesheet"
          href="<%= escapeHtml(contextPath + "/css/style.css") %>">
</head>

<body>
<main class="container">
    <header class="nav-header">
        <h1>Search Rooms</h1>
        <nav aria-label="Guest navigation">
            <a class="btn btn-secondary"
               href="<%= escapeHtml(contextPath + "/guest/dashboard") %>">
                Dashboard
            </a>
            <a class="btn btn-secondary"
               href="<%= escapeHtml(contextPath + "/guest/bookings") %>">
                My Bookings
            </a>
        </nav>
    </header>

    <p>
        Reservations must be made at least 7 days before check-in.
        Check-out must be after check-in.
    </p>

    <% if (errorMessage != null) { %>
        <div class="error" role="alert">
            <%= escapeHtml(errorMessage) %>
        </div>
    <% } %>

    <form method="get"
          action="<%= escapeHtml(contextPath + "/guest/search") %>">

        <p>
            <label for="checkIn">Check-in</label>
            <input type="date"
                   id="checkIn"
                   name="checkIn"
                   value="<%= escapeHtml(checkIn) %>"
                   min="<%= escapeHtml(earliestCheckIn) %>"
                   required>
        </p>

        <p>
            <label for="checkOut">Check-out</label>
            <input type="date"
                   id="checkOut"
                   name="checkOut"
                   value="<%= escapeHtml(checkOut) %>"
                   required>
        </p>

        <p>
            <label for="typeId">Room type</label>
            <select id="typeId" name="typeId">
                <option value="">All room types</option>

                <% for (Object item : roomTypes) {
                    RoomTypeRow type = (RoomTypeRow) item;
                    boolean selected = Long.toString(type.typeId())
                            .equals(selectedTypeId);
                %>
                    <option value="<%= type.typeId() %>"
                            <%= selected ? "selected" : "" %>>
                        <%= escapeHtml(type.name()) %>
                    </option>
                <% } %>
            </select>
        </p>

        <button type="submit" class="btn">Search available rooms</button>
    </form>

    <% if (searched) { %>
        <section aria-labelledby="results-heading">
            <h2 id="results-heading">Available Rooms</h2>

            <% if (rooms.isEmpty()) { %>
                <p role="status">
                    No rooms are available for those dates and room type.
                    Please try another search.
                </p>
            <% } else { %>
                <p>
                    <%= rooms.size() %> room(s) available.
                    Prices below are per night.
                </p>

                <div style="overflow-x: auto;">
                    <table>
                        <caption>
                            Available rooms for
                            <%= escapeHtml(checkIn) %>
                            through
                            <%= escapeHtml(checkOut) %>
                        </caption>
                        <thead>
                        <tr>
                            <th scope="col">Room</th>
                            <th scope="col">Type</th>
                            <th scope="col">Floor</th>
                            <th scope="col">Capacity</th>
                            <th scope="col">Nightly price</th>
                            <th scope="col">Reservation</th>
                        </tr>
                        </thead>

                        <tbody>
                        <% for (Object item : rooms) {
                            RoomRow room = (RoomRow) item;
                        %>
                            <tr>
                                <td><%= escapeHtml(room.roomNumber()) %></td>
                                <td><%= escapeHtml(room.roomTypeName()) %></td>
                                <td><%= room.floor() %></td>
                                <td><%= room.capacity() %></td>
                                <td>$<%= escapeHtml(room.pricePerNight()) %></td>
                                <td>
                                    <form method="post"
                                          action="<%= escapeHtml(
                                                  contextPath
                                                  + "/guest/reservations") %>">
                                        <input type="hidden"
                                               name="action"
                                               value="create">
                                        <input type="hidden"
                                               name="roomId"
                                               value="<%= room.roomId() %>">
                                        <input type="hidden"
                                               name="checkIn"
                                               value="<%= escapeHtml(checkIn) %>">
                                        <input type="hidden"
                                               name="checkOut"
                                               value="<%= escapeHtml(checkOut) %>">

                                        <button type="submit" class="btn">
                                            Request booking
                                        </button>
                                    </form>
                                </td>
                            </tr>
                        <% } %>
                        </tbody>
                    </table>
                </div>

                <p>
                    Requests are subject to availability and Admin approval.
                    Your reservation total will be calculated by the server.
                </p>
            <% } %>
        </section>
    <% } %>
</main>
</body>
</html>