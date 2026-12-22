-- =====================================================================
-- 06_transactions.sql        RUN AS: MOSQUE_ADMIN
-- CONCEPTS: COMMIT, ROLLBACK, SAVEPOINT, data consistency
-- =====================================================================
SET SERVEROUTPUT ON

-- ---------- 1) ROLLBACK: undo a mistake that was not committed -------
SELECT COUNT(*) AS before_delete FROM memorization;
-- mistake: no WHERE!
DELETE FROM memorization;
-- Result: 0
SELECT COUNT(*) AS after_delete FROM memorization;
ROLLBACK;
-- Result: same as before
SELECT COUNT(*) AS after_rollback FROM memorization;

-- ---------- 2) COMMIT: after it, ROLLBACK cannot undo the change -----
UPDATE mosques SET capacity = 850 WHERE mosque_id = 1;
COMMIT;
-- too late, nothing to undo
ROLLBACK;
-- Result: 850
SELECT capacity FROM mosques WHERE mosque_id = 1;

-- ---------- 3) SAVEPOINT: undo only a part of the transaction --------
-- A family of three registers in activity 4. Person 1 is typed twice by
-- mistake. We go back to the savepoint and lose only the wrong step.
DECLARE
  v_count NUMBER;
BEGIN
  DELETE FROM registrations WHERE activity_id = 4;     -- clean start

  INSERT INTO registrations (activity_id, person_id) VALUES (4, 1);
  INSERT INTO registrations (activity_id, person_id) VALUES (4, 2);
  SAVEPOINT two_people_saved;

  BEGIN
    UPDATE registrations SET attended = 'Y' WHERE activity_id = 4;  -- wrong step
    INSERT INTO registrations (activity_id, person_id) VALUES (4, 1);
  EXCEPTION
    WHEN DUP_VAL_ON_INDEX THEN
      ROLLBACK TO two_people_saved;              -- undoes the wrong UPDATE only
      DBMS_OUTPUT.PUT_LINE('Duplicate person: went back to the savepoint.');
  END;

  INSERT INTO registrations (activity_id, person_id) VALUES (4, 3);
  COMMIT;

  SELECT COUNT(*) INTO v_count FROM registrations WHERE activity_id = 4;
  DBMS_OUTPUT.PUT_LINE('People registered in activity 4: ' || v_count);   -- -> 3
END;
/
-- Result: all N
SELECT person_id, attended FROM registrations WHERE activity_id = 4;

-- ---------- 4) Consistency: a transfer is all or nothing -------------
-- Transfer ID 1 already exists (script 05), so the LAST step fails.
-- The two balance updates before it must be cancelled too.
SELECT fund_id, balance FROM funds WHERE fund_id IN (1, 3) ORDER BY fund_id;
BEGIN
  finance_pkg.transfer_money(1, 1, 3, 500);      -- -> Nothing was moved.
END;
/
SELECT fund_id, balance FROM funds WHERE fund_id IN (1, 3) ORDER BY fund_id;
