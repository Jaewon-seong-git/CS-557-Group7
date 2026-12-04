<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <title>Hotel Reservation System - Register</title>
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/style.css">
</head><body>
    <h2>Guest Registration</h2>

    <% if (request.getAttribute("errorMessage") != null) { %>
        <p style="color: red;"><%= request.getAttribute("errorMessage") %></p>
    <% } %>

    <form action="${pageContext.request.contextPath}/register" method="post">
        <div>
            <label for="name">Full Name:</label>
            <input type="text" id="name" name="name" required />
        </div>
        <div style="margin-top: 8px;">
            <label for="email">Email:</label>
            <input type="email" id="email" name="email" required />
        </div>
        <div style="margin-top: 8px;">
            <label for="phone">Phone (optional):</label>
            <input type="text" id="phone" name="phone" />
        </div>
        <div style="margin-top: 8px;">
            <label for="password">Password (min 8 chars):</label>
            <input type="password" id="password" name="password" minlength="8" required />
        </div>
        <div style="margin-top: 12px;">
            <button type="submit">Register</button>
        </div>
    </form>

    <p style="margin-top: 16px;">
        Already have an account? <a href="${pageContext.request.contextPath}/login">Back to Login</a>
    </p>
</body>
</html>
