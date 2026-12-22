-- =====================================================================
-- 05_demo_programs.sql       RUN AS: MOSQUE_ADMIN
-- Calls every program once, with correct and with wrong input.
-- The comment after -> is the result you should see on a new database.
-- Running it twice prints "already used" messages. That is normal.
-- =====================================================================
SET SERVEROUTPUT ON
SET DEFINE OFF

-- ===== Requirement 1: mosques and workers ============================
BEGIN
  mosque_pkg.print_mosque(1);                    -- -> name and 4 workers
  mosque_pkg.print_mosque(99);                   -- -> Mosque not found.
  mosque_pkg.add_staff(302, 3, 3, 'Laila Amin', '29509090000009', 7000);
                                                 -- -> Laila Amin added
  mosque_pkg.add_staff(303, 3, 9, 'Wrong Job', '29509090000010', 7000);
                                                 -- -> job does not exist
END;
/

-- OUT parameter, and the salary audit trigger
DECLARE
  v_count NUMBER;
BEGIN
  mosque_pkg.raise_salaries(1, 10, v_count);
  DBMS_OUTPUT.PUT_LINE(v_count || ' salaries were raised.');       -- -> 4
  mosque_pkg.raise_salaries(1, 80, v_count);     -- -> at most 50 percent
END;
/
-- Result: 4 rows
SELECT user_name, action_name, object_name, record_id, old_value, new_value
FROM   audit_log
WHERE  object_name = 'STAFF.SALARY';

-- A function used inside a SELECT
SELECT mosque_name, mosque_pkg.yearly_salary_cost(mosque_id) AS yearly_cost
FROM   mosques;

-- IN OUT parameter + the BEFORE trigger (name trimmed, email in small letters)
BEGIN
  mosque_pkg.add_person(9, '  Karim Zaki  ', 'M', '0120-000 0009', 'KARIM@Example.com');
END;
/
SELECT person_id, full_name, phone, email FROM persons WHERE person_id = 9;

-- Dynamic SQL
BEGIN
  find_person('PHONE', '01200000003');           -- -> Fatma Hossam
  find_person('EMAIL', 'nobody@example.com');    -- -> No person was found.
  find_person('SALARY', '5');                    -- -> NAME, PHONE or EMAIL only
END;
/

-- ===== Requirements 2 and 3: activities and participants =============
BEGIN
  activity_pkg.create_weekly_lessons(101, 3, 301, 'Friday Lesson',
      TO_DATE('2027-01-01 13:30','YYYY-MM-DD HH24:MI'), 4);  -- -> 4 lessons
  activity_pkg.register_person(1, 8);            -- -> Salma Wael is registered
  activity_pkg.register_person(1, 8);            -- -> already registered
  activity_pkg.register_person(2, 6);            -- -> not open
  activity_pkg.register_person(1, 77);           -- -> does not exist
  activity_pkg.mark_attended(1, 1);              -- -> Attendance saved.
  activity_pkg.cancel_registration(1, 5);        -- -> cancelled
  activity_pkg.cancel_registration(1, 5);        -- -> no such registration
  DBMS_OUTPUT.PUT_LINE('Seats left in activity 1: ' || activity_pkg.seats_left(1));
                                                 -- -> 98
  DBMS_OUTPUT.PUT_LINE('Participants of activity 2:');
  activity_pkg.print_participants(2);            -- -> 4 names
  DBMS_OUTPUT.PUT_LINE('Attendance: ' || activity_pkg.attendance_rate(2) || '%');
                                                 -- -> 75%
  DBMS_OUTPUT.PUT_LINE('Attendance with no participants: ' ||
                       activity_pkg.attendance_rate(5) || '%');    -- -> 0%
END;
/

-- ===== Requirement 4: Quran circles ==================================
BEGIN
  quran_pkg.join_circle(1, 9);                   -- -> Karim Zaki joined
  quran_pkg.join_circle(1, 9);                   -- -> already in this circle
  quran_pkg.record_surah(1, 9, 112, 85);         -- -> Al-Ikhlas: Very good
  quran_pkg.record_surah(1, 9, 113, 120);        -- -> between 0 and 100
  quran_pkg.record_surah(2, 9, 113, 80);         -- -> not in this circle
  quran_pkg.print_progress(1);                   -- -> 3 students
END;
/

-- ===== Requirements 5 and 6: donations, expenses, maintenance ========
DECLARE
  v_balance funds.balance%TYPE;
BEGIN
  DBMS_OUTPUT.PUT_LINE('Funds before:');
  finance_pkg.print_funds;
  finance_pkg.add_donation(7, 3, 5,    2500, NULL, v_balance);    -- cash
  DBMS_OUTPUT.PUT_LINE('New balance: ' || v_balance);             -- -> 5500
  finance_pkg.add_donation(8, 1, NULL, 1500, '30 Quran copies', v_balance);
  DBMS_OUTPUT.PUT_LINE('Balance did not change: ' || v_balance);  -- -> 13800
  finance_pkg.add_donation(9, 1, 5,    -50,  NULL, v_balance);    -- -> more than zero

  finance_pkg.add_expense(3, 1, 'SUPPLIES',  'Cleaning supplies', 800);    -- -> saved
  finance_pkg.add_expense(4, 1, 'OTHER',     'Too expensive',     900000); -- -> not enough
  finance_pkg.add_expense(5, 2, 'UTILITIES', 'Water bill',        300);    -- -> CHARITY only

  finance_pkg.transfer_money(1, 1, 3, 2000);     -- -> Transfer is done
  finance_pkg.transfer_money(2, 2, 1, 1000);     -- -> Zakat cannot be moved

  finance_pkg.report_maintenance(3, 104, 'Repair the main door');
  finance_pkg.finish_maintenance(1, 6, 3, 1800); -- -> request 1 is done
  finance_pkg.finish_maintenance(1, 7, 3, 1800); -- -> already done
  finance_pkg.finish_maintenance(2, 8, 3, 500);  -- -> belongs to another mosque

  DBMS_OUTPUT.PUT_LINE('Months until fund 3 has 10000, with 750 a month: ' ||
                       finance_pkg.months_to_target(3, 10000, 750));       -- -> 6
  DBMS_OUTPUT.PUT_LINE('Funds after:');
  finance_pkg.print_funds;
END;
/

-- Check: the saved balance equals the calculated balance in every fund
SELECT fund_id, balance, finance_pkg.calculated_balance(fund_id) AS calculated
FROM   funds
ORDER  BY fund_id;

-- The trigger does not allow deleting a donation
BEGIN
  DELETE FROM donations WHERE donation_id = 1;
  DBMS_OUTPUT.PUT_LINE('Deleted');               -- this line is never reached
EXCEPTION
  WHEN finance_pkg.e_protected THEN
    DBMS_OUTPUT.PUT_LINE('A donation is a financial record. It cannot be deleted.');
END;
/

-- ===== Requirement 7: events =========================================
BEGIN
  mosque_pkg.add_event(4, 1, 101, 'Eid Al-Fitr Prayer', 'EID',
                       DATE '2027-03-10', DATE '2027-03-10');   -- -> Event added
  mosque_pkg.add_event(5, 1, 101, 'Wrong Dates', 'OTHER',
                       DATE '2027-03-10', DATE '2027-03-01');   -- -> cannot end before it starts
END;
/
