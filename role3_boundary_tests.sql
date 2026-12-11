-- Run ONLY on a disposable, freshly seeded local hotel_reservation database.
-- Procedures commit internally. This script changes test data and is not a rollback-only test.
USE hotel_reservation;
DROP PROCEDURE IF EXISTS role3_boundary_test;
DELIMITER $$
CREATE PROCEDURE role3_boundary_test()
BEGIN
 DECLARE g BIGINT;
 DECLARE rm BIGINT;
 DECLARE rid BIGINT;
 DECLARE price DECIMAL(10,2);
 DECLARE refund DECIMAL(10,2);
 DECLARE msg VARCHAR(255);
 DECLARE days_left INT;
 DECLARE i INT DEFAULT 1;
 DECLARE expected DECIMAL(10,2);
 DECLARE caught BOOLEAN DEFAULT FALSE;
 DECLARE err VARCHAR(255);
 DECLARE actual_status VARCHAR(20);
 DECLARE expired INT;
 DECLARE again_count INT;
 DECLARE pending_id BIGINT;
 DECLARE approved_id BIGINT;
 DECLARE keep_id BIGINT;
 DECLARE paid_id BIGINT;
 SELECT user_id INTO g FROM `User` WHERE email='guest@example.com';
 SELECT room_id INTO rm FROM Room WHERE room_number='301';
 IF g IS NULL OR rm IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Demo guest or room 301 missing'; END IF;
 DROP TEMPORARY TABLE IF EXISTS role3_results;
 CREATE TEMPORARY TABLE role3_results(test_name VARCHAR(100), expected_result VARCHAR(255), actual_result VARCHAR(255), result VARCHAR(10));
 -- Create and pay while eligible, then shift dates to simulate elapsed time.
 WHILE i <= 7 DO
  SET days_left=ELT(i,8,7,3,2,1,0,-1);
  CALL sp_create_reservation(g,rm,CURRENT_DATE()+INTERVAL 40 DAY,CURRENT_DATE()+INTERVAL 41 DAY,rid,price,msg);
  UPDATE Reservation SET status='APPROVED' WHERE reservation_id=rid;
  INSERT INTO Payment(reservation_id,amount,payment_status,paid_at) VALUES(rid,price,'PAID',CURRENT_TIMESTAMP);
  SELECT status INTO actual_status FROM Reservation WHERE reservation_id=rid;
  INSERT INTO role3_results VALUES(CONCAT('Payment confirmation ',i),'CONFIRMED',actual_status,IF(actual_status='CONFIRMED','PASS','FAIL'));
  UPDATE Reservation SET check_in=DATE_ADD(CURRENT_DATE(),INTERVAL days_left DAY),check_out=DATE_ADD(CURRENT_DATE(),INTERVAL (days_left+1) DAY) WHERE reservation_id=rid;
  SET caught=FALSE; SET err=NULL; SET refund=NULL;
  BEGIN
   DECLARE CONTINUE HANDLER FOR SQLSTATE '45000' BEGIN GET DIAGNOSTICS CONDITION 1 err=MESSAGE_TEXT; SET caught=TRUE; END;
   CALL sp_cancel_reservation(rid,refund,msg);
  END;
  SELECT status INTO actual_status FROM Reservation WHERE reservation_id=rid;
  IF days_left<=0 THEN
   INSERT INTO role3_results VALUES(CONCAT('Cancel at day ',days_left),'45000; remains CONFIRMED',CONCAT(COALESCE(err,'no error'),'; ',actual_status),IF(caught AND err='Cannot cancel on or after check-in' AND actual_status='CONFIRMED','PASS','FAIL'));
  ELSE
   SET expected=CASE WHEN days_left>7 THEN price WHEN days_left>=3 THEN ROUND(price*0.5,2) ELSE 0 END;
   INSERT INTO role3_results VALUES(CONCAT('Cancel at day ',days_left),CONCAT(expected,'; CANCELLED'),CONCAT(COALESCE(refund,-1),'; ',actual_status),IF(NOT caught AND refund=expected AND actual_status='CANCELLED' AND EXISTS(SELECT 1 FROM Payment WHERE reservation_id=rid AND refund_amount=expected),'PASS','FAIL'));
  END IF;
  SET i=i+1;
 END WHILE;
 CALL sp_create_reservation(g,rm,CURRENT_DATE()+INTERVAL 50 DAY,CURRENT_DATE()+INTERVAL 51 DAY,pending_id,price,msg);
 CALL sp_create_reservation(g,rm,CURRENT_DATE()+INTERVAL 52 DAY,CURRENT_DATE()+INTERVAL 53 DAY,approved_id,price,msg);
 CALL sp_create_reservation(g,rm,CURRENT_DATE()+INTERVAL 54 DAY,CURRENT_DATE()+INTERVAL 55 DAY,keep_id,price,msg);
 CALL sp_create_reservation(g,rm,CURRENT_DATE()+INTERVAL 56 DAY,CURRENT_DATE()+INTERVAL 57 DAY,paid_id,price,msg);
 UPDATE Reservation SET status='APPROVED' WHERE reservation_id IN (approved_id,paid_id);
 INSERT INTO Payment(reservation_id,amount,payment_status,paid_at) VALUES(paid_id,price,'PAID',CURRENT_TIMESTAMP);
 -- Deliberately simulate time passing in test fixtures only.
 UPDATE Reservation SET check_in=CURRENT_DATE()+INTERVAL 6 DAY,check_out=CURRENT_DATE()+INTERVAL 7 DAY WHERE reservation_id IN (pending_id,approved_id,paid_id);
 UPDATE Reservation SET check_in=CURRENT_DATE()+INTERVAL 7 DAY,check_out=CURRENT_DATE()+INTERVAL 8 DAY WHERE reservation_id=keep_id;
 CALL sp_expire_overdue(expired);
 CALL sp_expire_overdue(again_count);
 INSERT INTO role3_results SELECT 'Expiry: pending at 6 days','CANCELLED',status,IF(status='CANCELLED','PASS','FAIL') FROM Reservation WHERE reservation_id=pending_id;
 INSERT INTO role3_results SELECT 'Expiry: approved at 6 days','CANCELLED',status,IF(status='CANCELLED','PASS','FAIL') FROM Reservation WHERE reservation_id=approved_id;
 INSERT INTO role3_results SELECT 'Expiry: pending at 7 days','PENDING',status,IF(status='PENDING','PASS','FAIL') FROM Reservation WHERE reservation_id=keep_id;
 INSERT INTO role3_results SELECT 'Expiry: paid at 6 days','CONFIRMED',status,IF(status='CONFIRMED','PASS','FAIL') FROM Reservation WHERE reservation_id=paid_id;
 INSERT INTO role3_results VALUES('Expiry repeat','0',CAST(again_count AS CHAR),IF(again_count=0,'PASS','FAIL'));
 SELECT expired AS first_expiry_count,again_count AS repeat_expiry_count;
 SELECT * FROM role3_results;
 SELECT result,COUNT(*) AS tests FROM role3_results GROUP BY result;
END$$
DELIMITER ;
CALL role3_boundary_test();
DROP PROCEDURE role3_boundary_test;
