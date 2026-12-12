# Hotel Reservation Management System

Eclipse Dynamic Web Project for COMPSCI 557 Group 7. The implementation baseline is Java 17, Jakarta Servlet 6, Apache Tomcat 10.1, and MySQL 8.0 or later.

## Project Layout

- `src/main/java/dao`: database connection (`DBConnection.java`) and DAO operations (`UserDAO`, `RoomDAO`, `ReservationDAO`)
- `src/main/java/servlet`: authentication (`Login`, `Logout`, `Registration`) and Admin/Guest endpoints
- `src/main/java/filter`: guest/admin route authorization (`RoleFilter`)
- `src/main/java/util`: shared input validation
- `src/main/webapp`: web resources; JSP views belong under `WEB-INF/views`
- `sql/Group_7_Database_Script.sql`: consolidated, repeatable MySQL setup script (schema, seed data, stored procedures/triggers, and least-privilege grants)
- `sql/tests`: Role 3 boundary test scripts for stored procedures and triggers
- `docs/PROJECT_RULES.md`: PM implementation baseline and cross-role contracts
- `src/main/webapp/META-INF/context.xml.example`: local Tomcat JNDI pool template

## Open in Eclipse

1. Clone the repository to a local folder.
2. In Eclipse choose **File > Import > General > Existing Projects into Workspace**.
3. Select the cloned repository root and import `HotelReservationSystem`.
4. In Project Explorer, right-click the project and choose **Refresh**. Expand `Java Resources > src/main/java`.
5. Select **Project > Clean** if Eclipse reports stale build output.

Keep `.project`, `.classpath`, and `.settings` in Git so the Eclipse project configuration stays consistent. Do not commit the Eclipse workspace `.metadata` folder.

## Local Database and Tomcat Setup

1. Run **`sql/Group_7_Database_Script.sql`** in MySQL 8.0+ (Workbench or CLI). The single script executes in the required order:
   1. Schema creation (`hotel_reservation` database, 5 tables, composite indexes, and 2 views)
   2. Seed data insertion (sample room types, rooms, demo users, and sample reservations/payment — loaded before payment triggers)
   3. Stored procedures and triggers installation (3 procedures and 2 enforcement triggers)
   4. Least-privilege user creation and grants (`hotel_admin` and `hotel_guest`)
2. Put MySQL Connector/J (`.jar`) in Tomcat 10.1's `lib` folder and restart Tomcat.
3. Copy `src/main/webapp/META-INF/context.xml.example` to `context.xml` in `src/main/webapp/META-INF/`.
4. Set the local DB name (`hotel_reservation`) and credentials for `hotel_admin` and `hotel_guest` in `context.xml`. Keep real credentials only in the git-ignored `context.xml`.
5. In Eclipse right-click the project, choose **Run As > Run on Server**, then select **Tomcat v10.1**.

## Team Roles & Final Status

- **Role 1 — Jaewon Seong (Auth, DAO Layer & Integration):** Core DAOs (`DBConnection`, `UserDAO`, `RoomDAO`, `ReservationDAO`), authentication servlets, `RoleFilter`, `docs/PROJECT_RULES.md`, SQL script consolidation, and end-to-end integration.
- **Role 2 — Grant Ross (MySQL Schema, Views & Grants):** Normalized 5-table schema, integrity constraints, composite indexes, views, seed data, and least-privilege account grants.
- **Role 3 — J Jesus Flores-Rios (Stored Procedures & Triggers):** `sp_create_reservation`, `sp_cancel_reservation`, `sp_expire_overdue` (cursor-based expiry), 2 enforcement triggers, and boundary test suite (`sql/tests/`).
- **Role 4 — Techin Wasakul (Admin Web UI & CRUD Views):** Admin room CRUD, dynamic `RoomType` pricing, reservation approval, status/refund overrides, guest directory, and shared stylesheet.
- **Role 5 — Hudayfa A Sharif (Guest Web UI & Booking Flow):** Guest profile, 7-day advance cutoff room search, booking creation, My Bookings history, simulated payment, and cancellation flow.

## Demo Credentials

- **Admin:** `admin@example.com` / `admin1234`
- **Guest:** `guest@example.com` / `guest1234`

## Deployment Notes

- Place `mysql-connector-j` (`.jar`) inside Tomcat's `lib/` directory before starting the server.
- Access the app at `http://localhost:8080/HotelReservationSystem/login`.
