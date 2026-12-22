-- =====================================================================
-- 08b_test_as_accountant.sql RUN AS: ACCOUNTANT1 (password Account123)
-- Two commands here MUST fail. That is the proof that security works.
-- =====================================================================
SET SERVEROUTPUT ON

-- Allowed: read the funds
SELECT fund_id, fund_type, balance FROM mosque_admin.funds ORDER BY fund_id;

-- Allowed: add a donation through the package
DECLARE
  v_balance NUMBER;
BEGIN
  mosque_admin.finance_pkg.add_donation(20, 6, NULL, 400, NULL, v_balance);
  DBMS_OUTPUT.PUT_LINE('New balance: ' || v_balance);
END;
/

-- MUST FAIL (ORA-01031 or ORA-41900): no UPDATE privilege on the table
UPDATE mosque_admin.funds SET balance = 1000000 WHERE fund_id = 6;

-- MUST FAIL (ORA-00942): the accountant cannot see workers and salaries
SELECT * FROM mosque_admin.staff;

-- Afterwards, run this as MOSQUE_ADMIN. The log shows ACCOUNTANT1:
--   SELECT * FROM audit_log WHERE user_name = 'ACCOUNTANT1';
