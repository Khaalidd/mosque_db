-- =====================================================================
-- demo_3_accountant.sql      CONNECTION: accountant
-- Press F5 to run the whole file. The last two commands MUST fail.
-- =====================================================================

-- Allowed: the accountant can see the money
SELECT fund_id, fund_type, balance FROM mosque_admin.funds;

-- Not allowed: change a balance directly
UPDATE mosque_admin.funds SET balance = 1000000 WHERE fund_id = 6;

-- Not allowed: see the workers and their salaries
SELECT * FROM mosque_admin.staff;
