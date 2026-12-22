-- =====================================================================
-- 00_create_users.sql        RUN AS: SYSTEM   (service name FREEPDB1)
-- Creates the project owner, two example employees and two roles.
-- CONCEPT: Authentication (a password proves WHO you are)
--          Roles + least privilege (Database Security lecture)
-- The passwords below are for practice only. Change them if you like.
-- =====================================================================
SET SERVEROUTPUT ON

-- 1) Owner of all the project tables and programs
CREATE USER mosque_admin IDENTIFIED BY Mosque123
  DEFAULT TABLESPACE users QUOTA UNLIMITED ON users;

GRANT CREATE SESSION, CREATE TABLE, CREATE PROCEDURE, CREATE TRIGGER
  TO mosque_admin;

-- Needed only for the backup in script 09
GRANT READ, WRITE ON DIRECTORY data_pump_dir TO mosque_admin;

-- 2) Two employees who will use the system
CREATE USER accountant1 IDENTIFIED BY Account123;
CREATE USER teacher1    IDENTIFIED BY Teacher123;
GRANT CREATE SESSION TO accountant1;
GRANT CREATE SESSION TO teacher1;

-- 3) Roles: create a role, then give the role to the user.
--    The privileges inside each role are granted in script 08.
CREATE ROLE finance_role;
CREATE ROLE teacher_role;
GRANT finance_role TO accountant1;
GRANT teacher_role TO teacher1;
