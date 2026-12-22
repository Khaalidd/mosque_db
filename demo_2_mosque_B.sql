-- =====================================================================
-- demo_2_mosque_B.sql        CONNECTION: mosque_B
-- The second user. Use it after BLOCK 6 of demo_1_mosque.sql.
-- Select the lines below with the mouse, then press F5.
-- It will WAIT and look stuck. That is the point of the demo.
-- =====================================================================
SET SERVEROUTPUT ON
BEGIN
  activity_pkg.register_person(3, 8);
END;
/
