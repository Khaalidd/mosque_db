-- =====================================================================
-- 07_concurrency.sql         RUN AS: MOSQUE_ADMIN, in TWO sessions
-- DO NOT run this file with F5. Follow it step by step.
--
-- Open two separate connections (see the setup guide): SESSION A and
-- SESSION B. Run each step in the session written above it, in order.
-- Run this line first in both sessions:
SET SERVEROUTPUT ON
-- =====================================================================


-- #####################################################################
-- TEST 1: THE PROBLEM  (Lost Update)
-- Fund 4 has 20000. A pays 200 and B pays 300. Correct result: 19500
-- #####################################################################

-- [A1] read the balance                                     -> 20000
SELECT balance FROM funds WHERE fund_id = 4;

-- [B1] read the balance                                     -> 20000
SELECT balance FROM funds WHERE fund_id = 4;

-- [A2] A calculates 20000 - 200 and writes the result
UPDATE funds SET balance = 19800 WHERE fund_id = 4;
COMMIT;

-- [B2] B still thinks the balance is 20000, writes 20000 - 300
UPDATE funds SET balance = 19700 WHERE fund_id = 4;
COMMIT;

-- [A3] the result is wrong: 200 was lost                    -> 19700
SELECT balance FROM funds WHERE fund_id = 4;

-- [A4] put the correct starting value back
UPDATE funds SET balance = 20000 WHERE fund_id = 4;
COMMIT;


-- #####################################################################
-- TEST 2: THE SOLUTION  (exclusive row lock with FOR UPDATE)
-- #####################################################################

-- [A1] read AND lock the row                                -> 20000
SELECT balance FROM funds WHERE fund_id = 4 FOR UPDATE;

-- [B1] B tries the same. B WAITS: the row is locked by A.
SELECT balance FROM funds WHERE fund_id = 4 FOR UPDATE;

-- [A2] A finishes. COMMIT releases the lock, and B continues.
UPDATE funds SET balance = 19800 WHERE fund_id = 4;
COMMIT;

--      Look at session B now: it shows the new value        -> 19800

-- [B2] B calculates from the correct value: 19800 - 300
UPDATE funds SET balance = 19500 WHERE fund_id = 4;
COMMIT;

-- [A3] both payments are there                              -> 19500
SELECT balance FROM funds WHERE fund_id = 4;

-- [A4] put the starting value back
UPDATE funds SET balance = 20000 WHERE fund_id = 4;
COMMIT;


-- #####################################################################
-- TEST 3: THE LAST SEAT  (the same lock inside register_person)
-- Activity 3 has 3 places and 2 are taken. Two users want the last one.
-- #####################################################################

-- [A1] one seat is left                                     -> 1
SELECT activity_pkg.seats_left(3) AS seats FROM dual;

-- [A2] lock the activity, like register_person does, and stop there
SELECT title FROM activities WHERE activity_id = 3 FOR UPDATE;

-- [B1] B registers person 8. B WAITS for A.
BEGIN
  activity_pkg.register_person(3, 8);
END;
/

-- [A3] A registers person 1. It commits, so B continues.
--                                    -> Ahmed Ali is registered
BEGIN
  activity_pkg.register_person(3, 1);
END;
/

--      Look at session B now         -> Sorry, Tajweed Workshop is full.

-- [A4] the capacity was respected                           -> 3
SELECT COUNT(*) FROM registrations WHERE activity_id = 3;

-- [A5] free the seat, so the test can be repeated
BEGIN
  activity_pkg.cancel_registration(3, 1);
END;
/


-- #####################################################################
-- TEST 4: NO DIRTY READ  (MVCC: Oracle keeps the old version of a row)
-- #####################################################################

-- [A1] change without COMMIT
UPDATE mosques SET capacity = 9999 WHERE mosque_id = 2;

-- [B1] B does not wait, and sees the old committed value    -> 1200
SELECT capacity FROM mosques WHERE mosque_id = 2;

-- [A2] cancel the change. B never saw the wrong value.
ROLLBACK;


-- #####################################################################
-- TEST 5: NON-REPEATABLE READ and the SERIALIZABLE isolation level
-- #####################################################################

-- [A1] normal level (READ COMMITTED), first read            -> 500
SELECT capacity FROM mosques WHERE mosque_id = 3;

-- [B1]
UPDATE mosques SET capacity = 600 WHERE mosque_id = 3;
COMMIT;

-- [A2] second read in the same transaction: changed!        -> 600
SELECT capacity FROM mosques WHERE mosque_id = 3;
COMMIT;

-- [A3] now with SERIALIZABLE, first read                    -> 600
SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
SELECT capacity FROM mosques WHERE mosque_id = 3;

-- [B2]
UPDATE mosques SET capacity = 500 WHERE mosque_id = 3;
COMMIT;

-- [A4] second read: still the same value                    -> 600
SELECT capacity FROM mosques WHERE mosque_id = 3;

-- [A5] end the transaction, then read the new value         -> 500
COMMIT;
SELECT capacity FROM mosques WHERE mosque_id = 3;
