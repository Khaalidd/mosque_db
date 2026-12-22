-- =====================================================================
-- 04_triggers.sql            RUN AS: MOSQUE_ADMIN
-- CONCEPTS: BEFORE / AFTER triggers, row level / statement level,
--           :OLD and :NEW, auditing (user, action, object, time)
-- =====================================================================
SET DEFINE OFF

-- 1) BEFORE + row level: sets values before they are stored.
CREATE OR REPLACE TRIGGER trg_persons_clean
BEFORE INSERT OR UPDATE ON persons
FOR EACH ROW
BEGIN
  :NEW.full_name := TRIM(:NEW.full_name);
  :NEW.email     := LOWER(TRIM(:NEW.email));
END;
/

-- 2) AFTER + row level: the salary audit example of Lecture 5.
--    Raising 4 salaries writes 4 rows in the log.
CREATE OR REPLACE TRIGGER trg_salary_audit
AFTER UPDATE OF salary ON staff
FOR EACH ROW
BEGIN
  INSERT INTO audit_log (user_name, action_name, object_name, record_id, old_value, new_value)
  VALUES (USER, 'UPDATE', 'STAFF.SALARY', :OLD.staff_id, :OLD.salary, :NEW.salary);
END;
/

-- 3) AFTER + row level: every change of a fund balance is recorded.
CREATE OR REPLACE TRIGGER trg_funds_audit
AFTER UPDATE OF balance ON funds
FOR EACH ROW
BEGIN
  INSERT INTO audit_log (user_name, action_name, object_name, record_id, old_value, new_value)
  VALUES (USER, 'UPDATE', 'FUNDS.BALANCE', :OLD.fund_id, :OLD.balance, :NEW.balance);
END;
/

-- 4) BEFORE + row level: enforces a business rule.
--    A donation is a financial record, so it can never be deleted.
--    The exception stops the DELETE.
CREATE OR REPLACE TRIGGER trg_donations_protect
BEFORE DELETE ON donations
FOR EACH ROW
BEGIN
  RAISE finance_pkg.e_protected;
END;
/

-- 5) AFTER + STATEMENT level (there is no FOR EACH ROW):
--    one log row for each DELETE command, however many rows it removes.
CREATE OR REPLACE TRIGGER trg_registrations_delete
AFTER DELETE ON registrations
BEGIN
  INSERT INTO audit_log (user_name, action_name, object_name)
  VALUES (USER, 'DELETE', 'REGISTRATIONS');
END;
/

-- Check: every program must be VALID. This must show "no rows selected".
SELECT object_name, object_type FROM user_objects WHERE status <> 'VALID';
