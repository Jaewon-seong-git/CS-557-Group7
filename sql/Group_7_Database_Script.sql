-- ============================================================================
-- COMPSCI 557: Introduction to Database Systems — Group 7
-- Project: Hotel Reservation System
-- File: Group_7_Database_Script.sql
-- Target DBMS: MySQL 8.0+
--
-- Execution Order:
--   1. Schema (Database, Tables, Indexes, Views)       [Role 2: Grant Ross]
--   2. Seed Data (Sample RoomTypes, Rooms, Users, etc.) [Role 2: Grant Ross]
--      * Must run BEFORE triggers so confirmed demo payment loads cleanly.
--   3. Stored Procedures & Triggers                    [Role 3: J Jesus Flores-Rios]
--   4. Least-Privilege Users & Grants                  [Role 2: Grant Ross]
--
-- Consolidated & Verified by: Role 1 (Jaewon Seong)
-- ============================================================================


-- ============================================================================
-- SECTION 1: SCHEMA (DATABASE, TABLES, INDEXES, VIEWS)
-- ============================================================================

DROP DATABASE IF EXISTS hotel_reservation;
CREATE DATABASE hotel_reservation;
USE hotel_reservation;

CREATE TABLE `User` (
    user_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    email VARCHAR(255) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    name VARCHAR(100) NOT NULL,
    phone VARCHAR(30),
    role VARCHAR(10) NOT NULL DEFAULT 'GUEST',
    CONSTRAINT chk_user_role CHECK (role IN ('ADMIN', 'GUEST'))
);

CREATE TABLE RoomType (
    type_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(50) NOT NULL UNIQUE,
    description TEXT,
    capacity INT NOT NULL,
    price_per_night DECIMAL(10,2) NOT NULL,
    CONSTRAINT chk_roomtype_capacity CHECK (capacity >= 1),
    CONSTRAINT chk_roomtype_price CHECK (price_per_night >= 0)
);

CREATE TABLE Room (
    room_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    room_number VARCHAR(20) NOT NULL UNIQUE,
    type_id BIGINT NOT NULL,
    floor INT NOT NULL,
    CONSTRAINT fk_room_type
        FOREIGN KEY (type_id) REFERENCES RoomType(type_id)
        ON DELETE RESTRICT
);

CREATE TABLE Reservation (
    reservation_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    guest_id BIGINT NOT NULL,
    room_id BIGINT NOT NULL,
    check_in DATE NOT NULL,
    check_out DATE NOT NULL,
    status VARCHAR(10) NOT NULL DEFAULT 'PENDING',
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    total_price DECIMAL(10,2) NOT NULL,

    CONSTRAINT fk_reservation_guest
        FOREIGN KEY (guest_id) REFERENCES `User`(user_id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_reservation_room
        FOREIGN KEY (room_id) REFERENCES Room(room_id)
        ON DELETE RESTRICT,

    CONSTRAINT chk_reservation_dates
        CHECK (check_out > check_in),

    CONSTRAINT chk_reservation_status
        CHECK (status IN ('PENDING', 'APPROVED', 'CONFIRMED', 'CANCELLED')),

    CONSTRAINT chk_reservation_price
        CHECK (total_price >= 0)
);

CREATE TABLE Payment (
    payment_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    reservation_id BIGINT NOT NULL UNIQUE,
    amount DECIMAL(10,2) NOT NULL,
    payment_status VARCHAR(20) NOT NULL DEFAULT 'PAID',
    paid_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    refund_amount DECIMAL(10,2) NOT NULL DEFAULT 0,
    refunded_at TIMESTAMP NULL DEFAULT NULL,

    CONSTRAINT fk_payment_reservation
        FOREIGN KEY (reservation_id) REFERENCES Reservation(reservation_id)
        ON DELETE CASCADE,

    CONSTRAINT chk_payment_amount
        CHECK (amount >= 0),

    CONSTRAINT chk_payment_refund
        CHECK (refund_amount >= 0 AND refund_amount <= amount),

    CONSTRAINT chk_payment_status
        CHECK (payment_status IN (
            'PAID', 'PARTIALLY_REFUNDED', 'REFUNDED', 'VOID'
        ))
);

CREATE INDEX idx_reservation_room_dates
    ON Reservation (room_id, check_in, check_out);

CREATE INDEX idx_reservation_status_checkin
    ON Reservation (status, check_in);

CREATE VIEW Available_Rooms_View AS
SELECT
    rm.room_id,
    rm.room_number,
    rm.type_id,
    rt.name AS room_type_name,
    rm.floor,
    rt.capacity,
    rt.price_per_night
FROM Room rm
JOIN RoomType rt ON rm.type_id = rt.type_id;

CREATE VIEW Active_Guest_Summary_View AS
SELECT
    u.user_id,
    u.name,
    u.email,
    u.phone,
    COUNT(r.reservation_id) AS active_reservation_count
FROM `User` u
LEFT JOIN Reservation r
    ON r.guest_id = u.user_id
    AND r.status IN ('PENDING', 'APPROVED', 'CONFIRMED')
WHERE u.role = 'GUEST'
GROUP BY u.user_id, u.name, u.email, u.phone;


-- ============================================================================
-- SECTION 2: SEED DATA (DEVELOPMENT & DEMO SAMPLE DATA)
-- Note: Executed BEFORE payment triggers so the pre-confirmed demo booking
--       and its payment record load without triggering APPROVED-only checks.
-- ============================================================================

USE hotel_reservation;

-- Sample capacities and prices
INSERT INTO RoomType (name, description, capacity, price_per_night)
VALUES
    ('Standard', 'Standard room for two guests', 2, 100.00),
    ('Deluxe', 'Deluxe room for four guests', 4, 150.00),
    ('Suite', 'Suite for six guests', 6, 250.00);

-- Sample room inventory
INSERT INTO Room (room_number, type_id, floor)
SELECT '101', type_id, 1 FROM RoomType WHERE name = 'Standard'
UNION ALL
SELECT '102', type_id, 1 FROM RoomType WHERE name = 'Standard'
UNION ALL
SELECT '201', type_id, 2 FROM RoomType WHERE name = 'Deluxe'
UNION ALL
SELECT '202', type_id, 2 FROM RoomType WHERE name = 'Deluxe'
UNION ALL
SELECT '301', type_id, 3 FROM RoomType WHERE name = 'Suite'
UNION ALL
SELECT '302', type_id, 3 FROM RoomType WHERE name = 'Suite';

-- Demo users (passwords stored as PBKDF2-SHA256 hashes)
INSERT INTO `User` (email, password_hash, name, phone, role)
VALUES
(
    'admin@example.com',
    'pbkdf2-sha256$210000$2gJDLMAoH2eY+B0F0SKYag==$w91MarmEo2dOz94+Y5iJtN+1kqKU9LgVcmslzDu48YM=',
    'Demo Admin',
    NULL,
    'ADMIN'
),
(
    'guest@example.com',
    'pbkdf2-sha256$210000$IdBX3N5DXJgjncEAe5qQvw==$Qnkn0zL4qtMGfCAtaXeLuZFNyeKiQF6CFHoSVe7XAr0=',
    'Demo Guest',
    NULL,
    'GUEST'
);

-- Sample reservations covering all four statuses
INSERT INTO Reservation
    (guest_id, room_id, check_in, check_out, status, total_price)
SELECT
    u.user_id,
    rm.room_id,
    DATE_ADD(CURRENT_DATE, INTERVAL 30 DAY),
    DATE_ADD(CURRENT_DATE, INTERVAL 33 DAY),
    sample.status,
    rt.price_per_night * 3
FROM (
    SELECT '101' AS room_number, 'PENDING' AS status
    UNION ALL
    SELECT '102', 'APPROVED'
    UNION ALL
    SELECT '201', 'CONFIRMED'
    UNION ALL
    SELECT '202', 'CANCELLED'
) AS sample
JOIN Room rm ON rm.room_number = sample.room_number
JOIN RoomType rt ON rt.type_id = rm.type_id
JOIN `User` u ON u.email = 'guest@example.com';

-- Sample payment for the confirmed demo booking
INSERT INTO Payment (reservation_id, amount, payment_status)
SELECT r.reservation_id, r.total_price, 'PAID'
FROM Reservation r
JOIN `User` u ON u.user_id = r.guest_id
JOIN Room rm ON rm.room_id = r.room_id
WHERE u.email = 'guest@example.com'
  AND rm.room_number = '201'
  AND r.status = 'CONFIRMED';


-- ============================================================================
-- SECTION 3: STORED PROCEDURES & TRIGGERS
-- ============================================================================

USE hotel_reservation;

DROP TRIGGER IF EXISTS trg_reservation_before_insert;
DROP TRIGGER IF EXISTS trg_payment_after_insert;

DROP PROCEDURE IF EXISTS sp_create_reservation;
DROP PROCEDURE IF EXISTS sp_cancel_reservation;
DROP PROCEDURE IF EXISTS sp_expire_overdue;

DELIMITER $$

-- ----------------------------------------------------------------------------
-- TRIGGER 1: PREVENT OVERLAPPING OR INVALID RESERVATIONS
-- ----------------------------------------------------------------------------
CREATE TRIGGER trg_reservation_before_insert
BEFORE INSERT ON Reservation
FOR EACH ROW
BEGIN
    IF NEW.check_in IS NULL
       OR NEW.check_out IS NULL
       OR NEW.check_out <= NEW.check_in THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Check-out must be after check-in';
    END IF;

    IF DATEDIFF(NEW.check_in, CURRENT_DATE()) < 7 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Check-in must be at least 7 days away';
    END IF;

    IF NEW.status IN ('PENDING','APPROVED','CONFIRMED')
       AND EXISTS (
           SELECT 1
           FROM Reservation r
           WHERE r.room_id = NEW.room_id
             AND r.status IN ('PENDING','APPROVED','CONFIRMED')
             AND r.check_in < NEW.check_out
             AND r.check_out > NEW.check_in
       ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Room already booked for these dates';
    END IF;
END$$

-- ----------------------------------------------------------------------------
-- PROCEDURE 1: CREATE RESERVATION
-- ----------------------------------------------------------------------------
CREATE PROCEDURE sp_create_reservation(
    IN p_guest_id BIGINT,
    IN p_room_id BIGINT,
    IN p_check_in DATE,
    IN p_check_out DATE,
    OUT p_reservation_id BIGINT,
    OUT p_total_price DECIMAL(10,2),
    OUT p_status_msg VARCHAR(255)
)
BEGIN
    DECLARE v_room_id BIGINT DEFAULT NULL;
    DECLARE v_rate DECIMAL(10,2) DEFAULT NULL;
    DECLARE v_guest_count INT DEFAULT 0;
    DECLARE v_conflicts INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SET p_reservation_id = NULL;
    SET p_total_price = NULL;
    SET p_status_msg = NULL;

    IF p_guest_id IS NULL OR p_guest_id <= 0
       OR p_room_id IS NULL OR p_room_id <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Guest and room IDs must be positive';
    END IF;

    IF p_check_in IS NULL OR p_check_out IS NULL
       OR p_check_out <= p_check_in THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Check-out must be after check-in';
    END IF;

    IF DATEDIFF(p_check_in, CURRENT_DATE()) < 7 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Check-in must be at least 7 days away';
    END IF;

    START TRANSACTION;

    -- Lock the room to serialize same-room bookings.
    SELECT rm.room_id, rt.price_per_night
    INTO v_room_id, v_rate
    FROM Room rm
    JOIN RoomType rt ON rt.type_id = rm.type_id
    WHERE rm.room_id = p_room_id
    FOR UPDATE;

    IF v_room_id IS NULL OR v_rate IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Room does not exist or has no rate';
    END IF;

    SELECT COUNT(*)
    INTO v_guest_count
    FROM `User`
    WHERE user_id = p_guest_id
      AND role = 'GUEST';

    IF v_guest_count = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Guest does not exist or is not a guest';
    END IF;

    SELECT COUNT(*)
    INTO v_conflicts
    FROM Reservation
    WHERE room_id = p_room_id
      AND status IN ('PENDING','APPROVED','CONFIRMED')
      AND check_in < p_check_out
      AND check_out > p_check_in;

    IF v_conflicts > 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Room is unavailable for these dates';
    END IF;

    SET p_total_price =
        v_rate * DATEDIFF(p_check_out, p_check_in);

    INSERT INTO Reservation (
        guest_id,
        room_id,
        check_in,
        check_out,
        status,
        total_price
    )
    VALUES (
        p_guest_id,
        p_room_id,
        p_check_in,
        p_check_out,
        'PENDING',
        p_total_price
    );

    SET p_reservation_id = LAST_INSERT_ID();
    SET p_status_msg = 'SUCCESS';

    COMMIT;
END$$

-- ----------------------------------------------------------------------------
-- TRIGGER 2: VERIFY PAYMENT AND CONFIRM RESERVATION
-- ----------------------------------------------------------------------------
CREATE TRIGGER trg_payment_after_insert
AFTER INSERT ON Payment
FOR EACH ROW
BEGIN
    DECLARE v_status VARCHAR(10) DEFAULT NULL;
    DECLARE v_check_in DATE DEFAULT NULL;
    DECLARE v_total DECIMAL(10,2) DEFAULT NULL;

    SELECT r.status, r.check_in, r.total_price
    INTO v_status, v_check_in, v_total
    FROM Reservation r
    WHERE r.reservation_id = NEW.reservation_id;

    IF v_status IS NULL OR v_status <> 'APPROVED' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Payment requires APPROVED reservation';
    END IF;

    IF DATEDIFF(v_check_in, CURRENT_DATE()) < 7 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Payment requires 7-day advance booking';
    END IF;

    IF NEW.payment_status IS NULL
       OR NEW.payment_status <> 'PAID'
       OR NEW.amount IS NULL
       OR v_total IS NULL
       OR NEW.amount <> v_total THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Payment must be PAID for full reservation total';
    END IF;

    UPDATE Reservation
    SET status = 'CONFIRMED'
    WHERE reservation_id = NEW.reservation_id
      AND status = 'APPROVED';
END$$

-- ----------------------------------------------------------------------------
-- PROCEDURE 2: CANCEL RESERVATION (WITH TIERED REFUND POLICY)
-- Guest ownership must be verified in Java before calling this procedure.
-- ----------------------------------------------------------------------------
CREATE PROCEDURE sp_cancel_reservation(
    IN p_reservation_id BIGINT,
    OUT p_refund_amount DECIMAL(10,2),
    OUT p_status_msg VARCHAR(255)
)
BEGIN
    DECLARE v_check_in DATE DEFAULT NULL;
    DECLARE v_status VARCHAR(10) DEFAULT NULL;
    DECLARE v_days INT DEFAULT NULL;
    DECLARE v_payment_id BIGINT DEFAULT NULL;
    DECLARE v_paid DECIMAL(10,2) DEFAULT NULL;
    DECLARE v_payment_status VARCHAR(20) DEFAULT NULL;
    DECLARE v_prior_refund DECIMAL(10,2) DEFAULT 0.00;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SET p_refund_amount = 0.00;
    SET p_status_msg = NULL;

    IF p_reservation_id IS NULL OR p_reservation_id <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Reservation ID must be positive';
    END IF;

    START TRANSACTION;

    SELECT check_in, status
    INTO v_check_in, v_status
    FROM Reservation
    WHERE reservation_id = p_reservation_id
    FOR UPDATE;

    IF v_status IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Reservation not found';
    END IF;

    IF v_status = 'CANCELLED' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Reservation already cancelled';
    END IF;

    SET v_days = DATEDIFF(v_check_in, CURRENT_DATE());

    IF v_days <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Cannot cancel on or after check-in';
    END IF;

    -- Payment may not exist for unpaid reservations.
    SELECT payment_id,
           amount,
           payment_status,
           COALESCE(refund_amount, 0)
    INTO v_payment_id,
         v_paid,
         v_payment_status,
         v_prior_refund
    FROM Payment
    WHERE reservation_id = p_reservation_id
    FOR UPDATE;

    IF v_payment_id IS NOT NULL THEN

        IF v_payment_status <> 'PAID'
           OR v_prior_refund <> 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Payment already refunded or not eligible';
        END IF;

        SET p_refund_amount = CASE
            WHEN v_days > 7 THEN v_paid
            WHEN v_days BETWEEN 3 AND 7
                THEN ROUND(v_paid * 0.50, 2)
            ELSE 0.00
        END;

        UPDATE Payment
        SET refund_amount = p_refund_amount,
            refunded_at = CASE
                WHEN p_refund_amount > 0
                    THEN CURRENT_TIMESTAMP
                ELSE NULL
            END,
            payment_status = CASE
                WHEN p_refund_amount = v_paid
                    THEN 'REFUNDED'
                WHEN p_refund_amount > 0
                    THEN 'PARTIALLY_REFUNDED'
                ELSE 'PAID'
            END
        WHERE payment_id = v_payment_id;

    END IF;

    UPDATE Reservation
    SET status = 'CANCELLED'
    WHERE reservation_id = p_reservation_id;

    SET p_status_msg = 'SUCCESS';

    COMMIT;
END$$

-- ----------------------------------------------------------------------------
-- PROCEDURE 3: EXPIRE OVERDUE UNPAID BOOKINGS
-- ----------------------------------------------------------------------------
CREATE PROCEDURE sp_expire_overdue(
    OUT p_cancelled_count INT
)
BEGIN
    DECLARE v_done BOOLEAN DEFAULT FALSE;
    DECLARE v_reservation_id BIGINT;
    DECLARE v_changed INT DEFAULT 0;

    DECLARE cur_expire CURSOR FOR
        SELECT r.reservation_id
        FROM Reservation r
        WHERE r.status IN ('PENDING','APPROVED')
          AND DATEDIFF(r.check_in, CURRENT_DATE()) < 7
          AND NOT EXISTS (
              SELECT 1
              FROM Payment p
              WHERE p.reservation_id = r.reservation_id
          );

    DECLARE CONTINUE HANDLER FOR NOT FOUND
        SET v_done = TRUE;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SET p_cancelled_count = 0;

    START TRANSACTION;

    OPEN cur_expire;

    expiry_loop: LOOP

        FETCH cur_expire INTO v_reservation_id;

        IF v_done THEN
            LEAVE expiry_loop;
        END IF;

        UPDATE Reservation r
        SET r.status = 'CANCELLED'
        WHERE r.reservation_id = v_reservation_id
          AND r.status IN ('PENDING','APPROVED')
          AND DATEDIFF(r.check_in, CURRENT_DATE()) < 7
          AND NOT EXISTS (
              SELECT 1
              FROM Payment p
              WHERE p.reservation_id = r.reservation_id
          );

        SET v_changed = ROW_COUNT();

        SET p_cancelled_count =
            p_cancelled_count + v_changed;

    END LOOP;

    CLOSE cur_expire;

    COMMIT;
END$$

DELIMITER ;


-- ============================================================================
-- SECTION 4: LEAST-PRIVILEGE DATABASE USERS & GRANTS
-- Note: CREATE USER IF NOT EXISTS preserves existing local passwords if the
--       accounts already exist, while allowing clean execution on a fresh DB.
--       Update passwords to match your local Tomcat context.xml as needed.
-- ============================================================================

CREATE USER IF NOT EXISTS 'hotel_admin'@'localhost' IDENTIFIED BY 'HotelAdmin#557!';
CREATE USER IF NOT EXISTS 'hotel_guest'@'localhost' IDENTIFIED BY 'HotelGuest#557!';

-- Admin: room inventory, pricing, bookings, refunds, and guest directory
GRANT SELECT, INSERT, UPDATE, DELETE ON hotel_reservation.Room
    TO 'hotel_admin'@'localhost';
GRANT SELECT, UPDATE (price_per_night) ON hotel_reservation.RoomType
    TO 'hotel_admin'@'localhost';
GRANT SELECT, UPDATE (status) ON hotel_reservation.Reservation
    TO 'hotel_admin'@'localhost';
GRANT SELECT, UPDATE (refund_amount, payment_status) ON hotel_reservation.Payment
    TO 'hotel_admin'@'localhost';
GRANT SELECT (user_id, name, email, phone, role), UPDATE (name, email, phone)
    ON hotel_reservation.`User` TO 'hotel_admin'@'localhost';
GRANT SELECT ON hotel_reservation.Active_Guest_Summary_View
    TO 'hotel_admin'@'localhost';

-- Guest: login, registration, profile, room search, bookings, and payment
GRANT SELECT, INSERT (name, email, phone, password_hash, role),
    UPDATE (name, email, phone)
    ON hotel_reservation.`User` TO 'hotel_guest'@'localhost';
GRANT SELECT ON hotel_reservation.Available_Rooms_View
    TO 'hotel_guest'@'localhost';
GRANT SELECT ON hotel_reservation.RoomType
    TO 'hotel_guest'@'localhost';
GRANT SELECT ON hotel_reservation.Reservation
    TO 'hotel_guest'@'localhost';
GRANT SELECT (reservation_id, amount), INSERT (reservation_id, amount)
    ON hotel_reservation.Payment TO 'hotel_guest'@'localhost';

-- Stored procedure execution privileges
GRANT EXECUTE ON PROCEDURE hotel_reservation.sp_create_reservation
    TO 'hotel_guest'@'localhost';
GRANT EXECUTE ON PROCEDURE hotel_reservation.sp_cancel_reservation
    TO 'hotel_guest'@'localhost';
GRANT EXECUTE ON PROCEDURE hotel_reservation.sp_expire_overdue
    TO 'hotel_admin'@'localhost';

FLUSH PRIVILEGES;
