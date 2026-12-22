-- =====================================================================
-- 08_security.sql            RUN AS: MOSQUE_ADMIN  (part 1 and 2)
-- CONCEPTS: authorization, GRANT, REVOKE, roles, least privilege,
--           SQL injection and bind variables, auditing
-- =====================================================================
SET SERVEROUTPUT ON
SET DEFINE OFF

-- ---------- PART 1: privileges for each role -------------------------
-- The accountant can READ the money tables, but can change them only
-- through finance_pkg. A direct UPDATE of a balance is not possible.
GRANT SELECT  ON funds       TO finance_role;
GRANT SELECT  ON donations   TO finance_role;
GRANT SELECT  ON expenses    TO finance_role;
GRANT EXECUTE ON finance_pkg TO finance_role;

-- The teacher works only with the Quran circles
GRANT SELECT  ON circles         TO teacher_role;
GRANT SELECT  ON circle_students TO teacher_role;
GRANT SELECT  ON memorization    TO teacher_role;
GRANT SELECT  ON surahs          TO teacher_role;
GRANT EXECUTE ON quran_pkg       TO teacher_role;

-- Give a privilege by mistake, then take it back
GRANT  DELETE ON memorization TO   teacher_role;
REVOKE DELETE ON memorization FROM teacher_role;

-- Check what each role can do
SELECT grantee, table_name, privilege
FROM   user_tab_privs_made
WHERE  grantee IN ('FINANCE_ROLE', 'TEACHER_ROLE')
ORDER  BY grantee, table_name;

-- ---------- PART 2: SQL injection ------------------------------------
-- The "attacker" types this text instead of a phone number.
DECLARE
  v_input VARCHAR2(100) := 'x'' OR ''1''=''1';    -- becomes: x' OR '1'='1
  v_count NUMBER;
BEGIN
  -- WRONG: the input is glued into the SQL text and becomes code
  EXECUTE IMMEDIATE
    'SELECT COUNT(*) FROM persons WHERE phone = ''' || v_input || ''''
    INTO v_count;
  DBMS_OUTPUT.PUT_LINE('Unsafe query found ' || v_count || ' people (everyone!)');

  -- RIGHT: the bind variable keeps the input as data
  EXECUTE IMMEDIATE
    'SELECT COUNT(*) FROM persons WHERE phone = :x'
    INTO v_count USING v_input;
  DBMS_OUTPUT.PUT_LINE('Safe query found ' || v_count || ' people');   -- -> 0
END;
/
