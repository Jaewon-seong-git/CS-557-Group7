# DAO and Local Database Setup

`DBConnection` expects two Tomcat-managed JNDI DataSources:

- `java:comp/env/jdbc/HotelGuestDB`
- `java:comp/env/jdbc/HotelAdminDB`

They point to the `hotel_reservation` MySQL database using separate least-privilege DB accounts (`hotel_guest` and `hotel_admin`). When running standalone tests outside Tomcat (e.g., via `main()` in Eclipse), `DBConnection` automatically falls back to a local `DriverManager` connection targeting `jdbc:mysql://localhost:3306/hotel_reservation`.

The role in an HTTP session is enforced by `RoleFilter`; DAO ownership queries and cancellation/payment flows also rely on the guest ID from the session, never a guest ID supplied by a form.

## Setup Steps

1. Install MySQL Connector/J in Tomcat 10.1's `lib` directory and restart Tomcat.
2. Run the consolidated database script **`sql/Group_7_Database_Script.sql`** in MySQL 8.0+ (this creates the `hotel_reservation` schema, views, indexes, demo seed data, triggers, stored procedures, and least-privilege `hotel_admin` / `hotel_guest` accounts in the required execution order).
3. Copy `src/main/webapp/META-INF/context.xml.example` to `context.xml` in `src/main/webapp/META-INF/`.
4. Set the local database name (`hotel_reservation`) and both account credentials in `context.xml` to match your MySQL setup. Never commit the resulting `context.xml`.

## Schema and Routine Alignment

SQL mappings and exact procedure signatures are specified in `docs/PROJECT_RULES.md`. The current DAO implementation aligns with:

- `User`: `name`, `email`, `phone`, `password_hash`, `role`
- `RoomType` & `Room`: pricing/capacity on `RoomType`, room inventory on `Room`, and `Available_Rooms_View`
- `Reservation`: `guest_id`, `total_price` quote snapshot, and 7-argument `sp_create_reservation` / 3-argument `sp_cancel_reservation` calls
- `Payment`: `amount`, `refund_amount`, and `payment_status` (`PAID`, `PARTIALLY_REFUNDED`, `REFUNDED`, `VOID`), with `payment_method` omitted
