-- =====================================================================
-- 99_reset.sql               RUN AS: SYSTEM   (service name FREEPDB1)
-- WARNING: deletes the whole project (users, tables, data, programs).
-- Use it only to start again from script 00.
-- Disconnect MOSQUE_ADMIN, ACCOUNTANT1 and TEACHER1 first.
-- =====================================================================
DROP USER mosque_admin CASCADE;
DROP USER accountant1;
DROP USER teacher1;
DROP ROLE finance_role;
DROP ROLE teacher_role;
