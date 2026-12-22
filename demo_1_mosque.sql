-- =====================================================================
-- demo_1_mosque.sql          CONNECTION: mosque
-- The main file for the discussion.
-- HOW TO RUN A BLOCK: select its lines with the mouse, then press F5.
-- Run ONE block at a time. Do not run the whole file.
-- =====================================================================


-- ===== BLOCK 0: PREPARE (before the discussion, not in front of them)
-- Puts the demo data back to the start. You can run it many times.
SET SERVEROUTPUT ON
ROLLBACK;
DELETE FROM registrations WHERE activity_id = 5 AND person_id = 2;
DELETE FROM registrations WHERE activity_id = 3 AND person_id NOT IN (3, 6);
UPDATE funds SET balance = finance_pkg.calculated_balance(fund_id)
WHERE  balance <> finance_pkg.calculated_balance(fund_id);
COMMIT;
SELECT activity_pkg.seats_left(3) AS must_be_1 FROM dual;
SELECT COUNT(*) AS must_be_4_or_more FROM events;
-- ===== END OF BLOCK 0


-- ===== BLOCK 1: THE TABLES
SELECT mosque_id, mosque_name, capacity FROM mosques;
SELECT staff_id, full_name, mosque_id, job_id, salary FROM staff;
-- ===== END OF BLOCK 1


-- ===== BLOCK 2: ORACLE REFUSES WRONG DATA (this error is expected)
INSERT INTO memorization (circle_id, person_id, surah_no, grade)
VALUES (1, 2, 1, 150);
-- ===== END OF BLOCK 2


-- ===== BLOCK 3: OUR PROGRAMS
SET SERVEROUTPUT ON
DECLARE
  v_id      donations.donation_id%TYPE;
  v_balance funds.balance%TYPE;
BEGIN
  mosque_pkg.print_mosque(1);
  activity_pkg.register_person(5, 2);
  activity_pkg.register_person(5, 2);
  SELECT MAX(donation_id) + 1 INTO v_id FROM donations;
  finance_pkg.add_donation(v_id, 1, 5, 100, NULL, v_balance);
  DBMS_OUTPUT.PUT_LINE('New balance: ' || v_balance);
  finance_pkg.add_expense(9999, 2, 'UTILITIES', 'Water bill', 50);
END;
/
-- ===== END OF BLOCK 3


-- ===== BLOCK 4: TRIGGERS (work alone, nobody calls them)
SET SERVEROUTPUT ON
UPDATE staff SET salary = salary + 100 WHERE staff_id = 201;
SELECT user_name, object_name, record_id, old_value, new_value
FROM   audit_log
WHERE  object_name = 'STAFF.SALARY' AND record_id = 201;
ROLLBACK;
BEGIN
  DELETE FROM donations WHERE donation_id = 1;
EXCEPTION
  WHEN finance_pkg.e_protected THEN
    DBMS_OUTPUT.PUT_LINE('A donation is a financial record. It cannot be deleted.');
END;
/
-- ===== END OF BLOCK 4


-- ===== BLOCK 5: TRANSACTION (undo a big mistake)
SELECT COUNT(*) AS before_mistake FROM memorization;
DELETE FROM memorization;
SELECT COUNT(*) AS after_mistake FROM memorization;
ROLLBACK;
SELECT COUNT(*) AS after_rollback FROM memorization;
-- ===== END OF BLOCK 5


-- ===== BLOCK 6: TWO USERS, ONE SEAT.  First half: user A starts
SELECT activity_pkg.seats_left(3) AS seats_left FROM dual;
SELECT title FROM activities WHERE activity_id = 3 FOR UPDATE;
-- ===== END OF BLOCK 6        Now go to demo_2_mosque_B.sql


-- ===== BLOCK 7: TWO USERS, ONE SEAT.  Second half: user A finishes
SET SERVEROUTPUT ON
BEGIN
  activity_pkg.register_person(3, 1);
END;
/
SELECT COUNT(*) AS people_registered FROM registrations WHERE activity_id = 3;
-- ===== END OF BLOCK 7        Now look at demo_2_mosque_B.sql again


-- ===== BLOCK 8: A REPORT ("for all" question, relational division)
SELECT p.full_name
FROM   persons p
WHERE  NOT EXISTS (
         SELECT surah_no FROM surahs WHERE surah_no IN (112, 113, 114)
         MINUS
         SELECT surah_no FROM memorization
         WHERE  person_id = p.person_id AND grade >= 50);
-- ===== END OF BLOCK 8


-- ===== BLOCK 9: BACKUP.  The accident: lose a table
SELECT event_name, start_date FROM events;
DROP TABLE events;
SELECT event_name, start_date FROM events;
-- ===== END OF BLOCK 9        Now go to Command Prompt, command 2


-- ===== BLOCK 10: BACKUP.  The table is back
SELECT event_name, start_date FROM events;
-- ===== END OF BLOCK 10


-- ===== EMERGENCY ONLY: if the restore in Command Prompt fails,
-- this takes the table back out of Oracle's recycle bin.
FLASHBACK TABLE events TO BEFORE DROP;
-- ===== END OF EMERGENCY
