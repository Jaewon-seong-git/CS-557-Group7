<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <title>Hotel Reservation System - Login</title>
</head>
<body>
    <h2>Hotel Reservation System Login</h2>

    <% if (request.getAttribute("errorMessage") != null) { %>
        <p style="color: red;"><%= request.getAttribute("errorMessage") %></p>
    <% } %>

    <form action="${pageContext.request.contextPath}/login" method="post">
        <div>
            <label for="email">Email:</label>
            <input type="email" id="email" name="email" required />
        </div>
        <div style="margin-top: 8px;">
            <label for="password">Password:</label>
            <input type="password" id="password" name="password" required />
        </div>
        <div style="margin-top: 12px;">
            <button type="submit">Login</button>
        </div>
    </form>
</body>
</html>
