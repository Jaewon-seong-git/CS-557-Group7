<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="dao.RoomDAO" %>
<%!
    static String h(Object o) {
        if (o == null) return "";
        return o.toString().replace("&", "&amp;").replace("<", "&lt;")
                .replace(">", "&gt;").replace("\"", "&quot;").replace("'", "&#39;");
    }
%>
<%
    String ctx = request.getContextPath();
    RoomDAO.RoomRow room = (RoomDAO.RoomRow) request.getAttribute("room"); // null = adding
    java.util.List<RoomDAO.RoomTypeRow> roomTypes = (java.util.List<RoomDAO.RoomTypeRow>) request.getAttribute("roomTypes");
    String error = (String) request.getAttribute("error");
    boolean editing = (room != null);
    long typeId = editing ? room.typeId() : 0;
%>
<!DOCTYPE html>
<html>
<head>
  <title><%= editing ? "Edit Room" : "Add Room" %></title>
  <link rel="stylesheet" href="<%= ctx %>/css/style.css">
</head>
<body>
  <h1><%= editing ? "Edit Room" : "Add Room" %></h1>
  <a href="<%= ctx %>/admin/rooms">Back to rooms</a>

  <% if (error != null) { %><p style="color:red"><%= h(error) %></p><% } %>

  <form method="post" action="<%= ctx %>/admin/rooms">
    <input type="hidden" name="action" value="<%= editing ? "update" : "add" %>">
    <% if (editing) { %>
      <input type="hidden" name="roomId" value="<%= room.roomId() %>">
    <% } %>

    <p>
      Room number:
      <input type="text" name="roomNumber" value="<%= editing ? h(room.roomNumber()) : "" %>" required>
    </p>
    <p>
      Type:
      <select name="typeId">
      <% if (roomTypes != null) {
          for (RoomDAO.RoomTypeRow t : roomTypes) { %>
        <option value="<%= t.typeId() %>" <%= typeId == t.typeId() ? "selected" : "" %>><%= h(t.name()) %></option>
      <%   }
      } %>
      </select>
    </p>
    <p>
      Floor:
      <input type="number" name="floor" min="1" value="<%= editing ? room.floor() : "" %>" required>
    </p>

    <button type="submit"><%= editing ? "Save changes" : "Add room" %></button>
  </form>
</body>
</html>
