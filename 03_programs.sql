-- =====================================================================
-- 03_programs.sql            RUN AS: MOSQUE_ADMIN
-- CONCEPTS: function, procedure, IN / OUT / IN OUT parameters, packages
--           (specification + body), %TYPE, %ROWTYPE, IF, CASE, LOOP,
--           WHILE, FOR, implicit / explicit cursors, cursor FOR LOOP,
--           predefined and user-defined exceptions, dynamic SQL,
--           row locks with FOR UPDATE, COMMIT and ROLLBACK
--
-- How errors work here: each procedure is one whole transaction. If a
-- rule is broken it does ROLLBACK and prints a clear message.
-- =====================================================================
SET SERVEROUTPUT ON
SET DEFINE OFF

-- ------------------------------------------------ standalone function
-- CASE: turns a number grade into a word. It can be used inside SELECT.
CREATE OR REPLACE FUNCTION grade_label (p_grade IN NUMBER)
RETURN VARCHAR2
IS
  v_label VARCHAR2(20);
BEGIN
  CASE
    WHEN p_grade >= 90 THEN v_label := 'Excellent';
    WHEN p_grade >= 75 THEN v_label := 'Very good';
    WHEN p_grade >= 50 THEN v_label := 'Pass';
    ELSE v_label := 'Repeat';
  END CASE;
  RETURN v_label;
END;
/

-- ------------------------------------------- standalone procedure
-- DYNAMIC SQL: the user chooses which column to search, so the SQL text
-- is built at runtime. The column comes from our own fixed list, and the
-- value is a BIND VARIABLE (:x), so SQL injection is not possible.
CREATE OR REPLACE PROCEDURE find_person (
  p_search_by IN VARCHAR2,        -- 'NAME', 'PHONE' or 'EMAIL'
  p_value     IN VARCHAR2
)
IS
  v_column     VARCHAR2(30);
  v_id         persons.person_id%TYPE;
  v_name       persons.full_name%TYPE;
  e_bad_column EXCEPTION;
BEGIN
  CASE p_search_by
    WHEN 'NAME'  THEN v_column := 'full_name';
    WHEN 'PHONE' THEN v_column := 'phone';
    WHEN 'EMAIL' THEN v_column := 'email';
    ELSE RAISE e_bad_column;
  END CASE;

  EXECUTE IMMEDIATE
    'SELECT person_id, full_name FROM persons WHERE ' || v_column || ' = :x'
    INTO v_id, v_name
    USING p_value;

  DBMS_OUTPUT.PUT_LINE('Found person ' || v_id || ': ' || v_name);
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    DBMS_OUTPUT.PUT_LINE('No person was found.');
  WHEN TOO_MANY_ROWS THEN
    DBMS_OUTPUT.PUT_LINE('More than one person was found. Search by phone.');
  WHEN e_bad_column THEN
    DBMS_OUTPUT.PUT_LINE('You can search by NAME, PHONE or EMAIL only.');
END;
/

-- =====================================================================
-- PACKAGE 1: mosque_pkg    mosques, workers, people, events
-- =====================================================================
CREATE OR REPLACE PACKAGE mosque_pkg IS
  PROCEDURE clean_phone (p_phone IN OUT VARCHAR2);

  PROCEDURE add_person (
    p_person_id IN persons.person_id%TYPE,
    p_name      IN persons.full_name%TYPE,
    p_gender    IN persons.gender%TYPE,
    p_phone     IN VARCHAR2,
    p_email     IN persons.email%TYPE);

  PROCEDURE add_staff (
    p_staff_id    IN staff.staff_id%TYPE,
    p_mosque_id   IN staff.mosque_id%TYPE,
    p_job_id      IN staff.job_id%TYPE,
    p_name        IN staff.full_name%TYPE,
    p_national_id IN staff.national_id%TYPE,
    p_salary      IN staff.salary%TYPE);

  PROCEDURE raise_salaries (
    p_mosque_id IN  mosques.mosque_id%TYPE,
    p_percent   IN  NUMBER,
    p_count     OUT NUMBER);

  PROCEDURE add_event (
    p_event_id  IN events.event_id%TYPE,
    p_mosque_id IN events.mosque_id%TYPE,
    p_staff_id  IN events.staff_id%TYPE,
    p_name      IN events.event_name%TYPE,
    p_type      IN events.event_type%TYPE,
    p_start     IN DATE,
    p_end       IN DATE);

  FUNCTION yearly_salary_cost (p_mosque_id IN NUMBER) RETURN NUMBER;

  PROCEDURE print_mosque (p_mosque_id IN mosques.mosque_id%TYPE);
END mosque_pkg;
/

CREATE OR REPLACE PACKAGE BODY mosque_pkg IS

  -- IN OUT: a phone goes in, the same phone without spaces or dashes comes out
  PROCEDURE clean_phone (p_phone IN OUT VARCHAR2) IS
  BEGIN
    p_phone := REPLACE(REPLACE(p_phone, ' ', ''), '-', '');
  END clean_phone;

  PROCEDURE add_person (
    p_person_id IN persons.person_id%TYPE,
    p_name      IN persons.full_name%TYPE,
    p_gender    IN persons.gender%TYPE,
    p_phone     IN VARCHAR2,
    p_email     IN persons.email%TYPE)
  IS
    v_phone VARCHAR2(50) := p_phone;
  BEGIN
    clean_phone(v_phone);
    INSERT INTO persons (person_id, full_name, gender, phone, email)
    VALUES (p_person_id, p_name, p_gender, v_phone, p_email);
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Person added: ' || p_name);
  EXCEPTION
    WHEN DUP_VAL_ON_INDEX THEN
      ROLLBACK;
      DBMS_OUTPUT.PUT_LINE('This ID, phone or email is already used.');
  END add_person;

  PROCEDURE add_staff (
    p_staff_id    IN staff.staff_id%TYPE,
    p_mosque_id   IN staff.mosque_id%TYPE,
    p_job_id      IN staff.job_id%TYPE,
    p_name        IN staff.full_name%TYPE,
    p_national_id IN staff.national_id%TYPE,
    p_salary      IN staff.salary%TYPE)
  IS
    v_mosque mosques.mosque_name%TYPE;
    v_job    jobs.job_title%TYPE;
  BEGIN
    -- NO_DATA_FOUND is raised here if the mosque or the job is wrong
    SELECT mosque_name INTO v_mosque FROM mosques WHERE mosque_id = p_mosque_id;
    SELECT job_title   INTO v_job    FROM jobs    WHERE job_id    = p_job_id;

    INSERT INTO staff (staff_id, mosque_id, job_id, full_name, national_id, salary, hire_date)
    VALUES (p_staff_id, p_mosque_id, p_job_id, p_name, p_national_id, p_salary, SYSDATE);
    COMMIT;
    DBMS_OUTPUT.PUT_LINE(p_name || ' added as ' || v_job || ' in ' || v_mosque);
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      ROLLBACK;
      DBMS_OUTPUT.PUT_LINE('The mosque or the job does not exist.');
    WHEN DUP_VAL_ON_INDEX THEN
      ROLLBACK;
      DBMS_OUTPUT.PUT_LINE('This staff ID or national ID is already used.');
  END add_staff;

  -- OUT parameter + SQL%ROWCOUNT (implicit cursor attribute)
  PROCEDURE raise_salaries (
    p_mosque_id IN  mosques.mosque_id%TYPE,
    p_percent   IN  NUMBER,
    p_count     OUT NUMBER)
  IS
    e_bad_percent EXCEPTION;
  BEGIN
    p_count := 0;
    IF p_percent <= 0 OR p_percent > 50 THEN
      RAISE e_bad_percent;
    END IF;

    UPDATE staff
    SET    salary = salary + salary * p_percent / 100
    WHERE  mosque_id = p_mosque_id;

    p_count := SQL%ROWCOUNT;
    COMMIT;
  EXCEPTION
    WHEN e_bad_percent THEN
      DBMS_OUTPUT.PUT_LINE('The raise must be more than 0 and at most 50 percent.');
  END raise_salaries;

  PROCEDURE add_event (
    p_event_id  IN events.event_id%TYPE,
    p_mosque_id IN events.mosque_id%TYPE,
    p_staff_id  IN events.staff_id%TYPE,
    p_name      IN events.event_name%TYPE,
    p_type      IN events.event_type%TYPE,
    p_start     IN DATE,
    p_end       IN DATE)
  IS
    v_mosque    mosques.mosque_name%TYPE;
    v_organizer staff.full_name%TYPE;
    e_bad_dates EXCEPTION;
  BEGIN
    IF p_end < p_start THEN
      RAISE e_bad_dates;
    END IF;
    SELECT mosque_name INTO v_mosque    FROM mosques WHERE mosque_id = p_mosque_id;
    SELECT full_name   INTO v_organizer FROM staff   WHERE staff_id  = p_staff_id;

    INSERT INTO events (event_id, mosque_id, staff_id, event_name, event_type, start_date, end_date)
    VALUES (p_event_id, p_mosque_id, p_staff_id, p_name, p_type, p_start, p_end);
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Event added: ' || p_name || ' in ' || v_mosque ||
                         ', organizer ' || v_organizer);
  EXCEPTION
    WHEN e_bad_dates THEN
      DBMS_OUTPUT.PUT_LINE('The event cannot end before it starts.');
    WHEN NO_DATA_FOUND THEN
      DBMS_OUTPUT.PUT_LINE('The mosque or the organizer does not exist.');
    WHEN DUP_VAL_ON_INDEX THEN
      ROLLBACK;
      DBMS_OUTPUT.PUT_LINE('This event ID is already used.');
  END add_event;

  FUNCTION yearly_salary_cost (p_mosque_id IN NUMBER) RETURN NUMBER IS
    v_total NUMBER;
  BEGIN
    SELECT SUM(salary) INTO v_total FROM staff WHERE mosque_id = p_mosque_id;
    IF v_total IS NULL THEN          -- a mosque with no workers
      v_total := 0;
    END IF;
    RETURN v_total * 12;
  END yearly_salary_cost;

  -- %ROWTYPE for one whole row, cursor FOR LOOP for many rows
  PROCEDURE print_mosque (p_mosque_id IN mosques.mosque_id%TYPE) IS
    v_mosque mosques%ROWTYPE;
    CURSOR c_staff IS
      SELECT s.full_name, j.job_title
      FROM   staff s JOIN jobs j ON j.job_id = s.job_id
      WHERE  s.mosque_id = p_mosque_id
      ORDER  BY s.staff_id;
  BEGIN
    SELECT * INTO v_mosque FROM mosques WHERE mosque_id = p_mosque_id;
    DBMS_OUTPUT.PUT_LINE(v_mosque.mosque_name || ', capacity ' || v_mosque.capacity);
    FOR r IN c_staff LOOP
      DBMS_OUTPUT.PUT_LINE('  - ' || r.full_name || ' (' || r.job_title || ')');
    END LOOP;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      DBMS_OUTPUT.PUT_LINE('Mosque not found.');
  END print_mosque;

END mosque_pkg;
/

-- =====================================================================
-- PACKAGE 2: activity_pkg    activities, lessons, participants
-- =====================================================================
CREATE OR REPLACE PACKAGE activity_pkg IS
  FUNCTION seats_left      (p_activity_id IN NUMBER) RETURN NUMBER;
  FUNCTION attendance_rate (p_activity_id IN NUMBER) RETURN NUMBER;

  PROCEDURE register_person (
    p_activity_id IN activities.activity_id%TYPE,
    p_person_id   IN persons.person_id%TYPE);

  PROCEDURE cancel_registration (
    p_activity_id IN activities.activity_id%TYPE,
    p_person_id   IN persons.person_id%TYPE);

  PROCEDURE mark_attended (
    p_activity_id IN activities.activity_id%TYPE,
    p_person_id   IN persons.person_id%TYPE);

  PROCEDURE create_weekly_lessons (
    p_first_id   IN activities.activity_id%TYPE,
    p_mosque_id  IN activities.mosque_id%TYPE,
    p_staff_id   IN activities.staff_id%TYPE,
    p_title      IN activities.title%TYPE,
    p_first_date IN DATE,
    p_weeks      IN NUMBER);

  PROCEDURE print_participants (p_activity_id IN activities.activity_id%TYPE);
END activity_pkg;
/

CREATE OR REPLACE PACKAGE BODY activity_pkg IS

  FUNCTION seats_left (p_activity_id IN NUMBER) RETURN NUMBER IS
    v_capacity activities.capacity%TYPE;
    v_taken    NUMBER;
  BEGIN
    SELECT capacity INTO v_capacity FROM activities WHERE activity_id = p_activity_id;
    SELECT COUNT(*) INTO v_taken FROM registrations WHERE activity_id = p_activity_id;
    RETURN v_capacity - v_taken;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RETURN 0;
  END seats_left;

  -- ZERO_DIVIDE: happens when nobody registered for the activity
  FUNCTION attendance_rate (p_activity_id IN NUMBER) RETURN NUMBER IS
    v_all  NUMBER;
    v_came NUMBER;
  BEGIN
    SELECT COUNT(*) INTO v_all  FROM registrations
    WHERE  activity_id = p_activity_id;
    SELECT COUNT(*) INTO v_came FROM registrations
    WHERE  activity_id = p_activity_id AND attended = 'Y';
    RETURN ROUND(v_came / v_all * 100, 1);
  EXCEPTION
    WHEN ZERO_DIVIDE THEN
      RETURN 0;
  END attendance_rate;

  -- CONCURRENCY CONTROL: FOR UPDATE locks the activity row, so two users
  -- can never take the last seat together. The second user waits, then
  -- counts the seats again after the first user has finished.
  PROCEDURE register_person (
    p_activity_id IN activities.activity_id%TYPE,
    p_person_id   IN persons.person_id%TYPE)
  IS
    v_activity activities%ROWTYPE;
    v_name     persons.full_name%TYPE;
    e_not_open EXCEPTION;
    e_full     EXCEPTION;
  BEGIN
    SELECT * INTO v_activity
    FROM   activities
    WHERE  activity_id = p_activity_id
    FOR UPDATE;

    SELECT full_name INTO v_name FROM persons WHERE person_id = p_person_id;

    IF v_activity.status <> 'OPEN' THEN
      RAISE e_not_open;
    ELSIF seats_left(p_activity_id) <= 0 THEN
      RAISE e_full;
    END IF;

    INSERT INTO registrations (activity_id, person_id)
    VALUES (p_activity_id, p_person_id);
    COMMIT;                                   -- saves and releases the lock
    DBMS_OUTPUT.PUT_LINE(v_name || ' is registered in ' || v_activity.title);
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      ROLLBACK;
      DBMS_OUTPUT.PUT_LINE('The activity or the person does not exist.');
    WHEN DUP_VAL_ON_INDEX THEN
      ROLLBACK;
      DBMS_OUTPUT.PUT_LINE(v_name || ' is already registered.');
    WHEN e_not_open THEN
      ROLLBACK;
      DBMS_OUTPUT.PUT_LINE('This activity is not open for registration.');
    WHEN e_full THEN
      ROLLBACK;
      DBMS_OUTPUT.PUT_LINE('Sorry, ' || v_activity.title || ' is full.');
  END register_person;

  -- SQL%NOTFOUND: TRUE when the DELETE did not remove any row
  PROCEDURE cancel_registration (
    p_activity_id IN activities.activity_id%TYPE,
    p_person_id   IN persons.person_id%TYPE)
  IS
  BEGIN
    DELETE FROM registrations
    WHERE  activity_id = p_activity_id AND person_id = p_person_id;

    IF SQL%NOTFOUND THEN
      DBMS_OUTPUT.PUT_LINE('There is no such registration.');
    ELSE
      DBMS_OUTPUT.PUT_LINE('The registration was cancelled.');
    END IF;
    COMMIT;
  END cancel_registration;

  -- SQL%FOUND: TRUE when the UPDATE changed a row
  PROCEDURE mark_attended (
    p_activity_id IN activities.activity_id%TYPE,
    p_person_id   IN persons.person_id%TYPE)
  IS
  BEGIN
    UPDATE registrations
    SET    attended = 'Y'
    WHERE  activity_id = p_activity_id AND person_id = p_person_id;

    IF SQL%FOUND THEN
      DBMS_OUTPUT.PUT_LINE('Attendance saved.');
    ELSE
      DBMS_OUTPUT.PUT_LINE('There is no such registration.');
    END IF;
    COMMIT;
  END mark_attended;

  -- Numeric FOR LOOP: we know how many weeks we need
  PROCEDURE create_weekly_lessons (
    p_first_id   IN activities.activity_id%TYPE,
    p_mosque_id  IN activities.mosque_id%TYPE,
    p_staff_id   IN activities.staff_id%TYPE,
    p_title      IN activities.title%TYPE,
    p_first_date IN DATE,
    p_weeks      IN NUMBER)
  IS
  BEGIN
    FOR i IN 1..p_weeks LOOP
      INSERT INTO activities (activity_id, mosque_id, staff_id, title,
                              activity_type, activity_date, capacity)
      VALUES (p_first_id + i - 1, p_mosque_id, p_staff_id,
              p_title || ' ' || i, 'LESSON', p_first_date + 7 * (i - 1), 50);
    END LOOP;
    COMMIT;                                   -- all the lessons, or none
    DBMS_OUTPUT.PUT_LINE(p_weeks || ' weekly lessons were created.');
  EXCEPTION
    WHEN DUP_VAL_ON_INDEX THEN
      ROLLBACK;
      DBMS_OUTPUT.PUT_LINE('One of the lesson IDs is already used. Nothing was saved.');
  END create_weekly_lessons;

  -- Explicit cursor: DECLARE, OPEN, FETCH, CLOSE
  PROCEDURE print_participants (p_activity_id IN activities.activity_id%TYPE) IS
    CURSOR c_people IS
      SELECT p.full_name, r.attended
      FROM   registrations r JOIN persons p ON p.person_id = r.person_id
      WHERE  r.activity_id = p_activity_id
      ORDER  BY p.full_name;
    v_name     persons.full_name%TYPE;
    v_attended registrations.attended%TYPE;
  BEGIN
    OPEN c_people;
    LOOP
      FETCH c_people INTO v_name, v_attended;
      EXIT WHEN c_people%NOTFOUND;
      DBMS_OUTPUT.PUT_LINE('  ' || v_name || ', attended: ' || v_attended);
    END LOOP;
    CLOSE c_people;
  END print_participants;

END activity_pkg;
/

-- =====================================================================
-- PACKAGE 3: quran_pkg    memorization circles
-- =====================================================================
CREATE OR REPLACE PACKAGE quran_pkg IS
  PROCEDURE join_circle (
    p_circle_id IN circles.circle_id%TYPE,
    p_person_id IN persons.person_id%TYPE);

  PROCEDURE record_surah (
    p_circle_id IN memorization.circle_id%TYPE,
    p_person_id IN memorization.person_id%TYPE,
    p_surah_no  IN memorization.surah_no%TYPE,
    p_grade     IN NUMBER);

  FUNCTION ayahs_memorized (p_person_id IN NUMBER) RETURN NUMBER;

  PROCEDURE print_progress (p_circle_id IN circles.circle_id%TYPE);
END quran_pkg;
/

CREATE OR REPLACE PACKAGE BODY quran_pkg IS

  PROCEDURE join_circle (
    p_circle_id IN circles.circle_id%TYPE,
    p_person_id IN persons.person_id%TYPE)
  IS
    v_circle circles%ROWTYPE;
    v_name   persons.full_name%TYPE;
    v_count  NUMBER;
    e_full   EXCEPTION;
  BEGIN
    SELECT * INTO v_circle FROM circles WHERE circle_id = p_circle_id FOR UPDATE;
    SELECT full_name INTO v_name FROM persons WHERE person_id = p_person_id;
    SELECT COUNT(*) INTO v_count FROM circle_students WHERE circle_id = p_circle_id;

    IF v_count >= v_circle.capacity THEN
      RAISE e_full;
    END IF;

    INSERT INTO circle_students (circle_id, person_id)
    VALUES (p_circle_id, p_person_id);
    COMMIT;
    DBMS_OUTPUT.PUT_LINE(v_name || ' joined ' || v_circle.circle_name);
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      ROLLBACK;
      DBMS_OUTPUT.PUT_LINE('The circle or the person does not exist.');
    WHEN DUP_VAL_ON_INDEX THEN
      ROLLBACK;
      DBMS_OUTPUT.PUT_LINE(v_name || ' is already in this circle.');
    WHEN e_full THEN
      ROLLBACK;
      DBMS_OUTPUT.PUT_LINE('This circle is full.');
  END join_circle;

  PROCEDURE record_surah (
    p_circle_id IN memorization.circle_id%TYPE,
    p_person_id IN memorization.person_id%TYPE,
    p_surah_no  IN memorization.surah_no%TYPE,
    p_grade     IN NUMBER)
  IS
    v_joined        circle_students.joined_on%TYPE;
    v_surah         surahs.surah_name%TYPE;
    e_invalid_grade EXCEPTION;
  BEGIN
    IF p_grade < 0 OR p_grade > 100 THEN
      RAISE e_invalid_grade;
    END IF;
    SELECT joined_on  INTO v_joined FROM circle_students
    WHERE  circle_id = p_circle_id AND person_id = p_person_id;
    SELECT surah_name INTO v_surah  FROM surahs WHERE surah_no = p_surah_no;

    INSERT INTO memorization (circle_id, person_id, surah_no, grade)
    VALUES (p_circle_id, p_person_id, p_surah_no, p_grade);
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Surah ' || v_surah || ' saved: ' || grade_label(p_grade));
  EXCEPTION
    WHEN e_invalid_grade THEN
      DBMS_OUTPUT.PUT_LINE('The grade must be between 0 and 100.');
    WHEN NO_DATA_FOUND THEN
      DBMS_OUTPUT.PUT_LINE('The student is not in this circle, or the surah is not in the list.');
    WHEN DUP_VAL_ON_INDEX THEN
      ROLLBACK;
      DBMS_OUTPUT.PUT_LINE('This surah is already recorded for this student.');
  END record_surah;

  FUNCTION ayahs_memorized (p_person_id IN NUMBER) RETURN NUMBER IS
    v_total NUMBER;
  BEGIN
    -- DISTINCT: a surah done in two circles is still one surah
    SELECT SUM(ayah_count) INTO v_total
    FROM   surahs
    WHERE  surah_no IN (SELECT DISTINCT surah_no
                        FROM   memorization
                        WHERE  person_id = p_person_id AND grade >= 50);
    IF v_total IS NULL THEN
      v_total := 0;
    END IF;
    RETURN v_total;
  END ayahs_memorized;

  PROCEDURE print_progress (p_circle_id IN circles.circle_id%TYPE) IS
    CURSOR c_students IS
      SELECT p.person_id, p.full_name
      FROM   circle_students cs JOIN persons p ON p.person_id = cs.person_id
      WHERE  cs.circle_id = p_circle_id
      ORDER  BY p.full_name;
  BEGIN
    FOR r IN c_students LOOP
      DBMS_OUTPUT.PUT_LINE('  ' || r.full_name || ': ' ||
                           ayahs_memorized(r.person_id) || ' ayahs memorized');
    END LOOP;
  END print_progress;

END quran_pkg;
/

-- =====================================================================
-- PACKAGE 4: finance_pkg    donations, expenses, transfers, maintenance
-- =====================================================================
CREATE OR REPLACE PACKAGE finance_pkg IS
  -- Public exception: also used by a trigger in script 04
  e_protected EXCEPTION;

  PROCEDURE add_donation (
    p_donation_id IN  donations.donation_id%TYPE,
    p_fund_id     IN  donations.fund_id%TYPE,
    p_person_id   IN  donations.person_id%TYPE,     -- NULL = anonymous
    p_amount      IN  donations.amount%TYPE,
    p_item_name   IN  donations.item_name%TYPE,     -- NULL = cash
    p_new_balance OUT funds.balance%TYPE);

  PROCEDURE add_expense (
    p_expense_id  IN expenses.expense_id%TYPE,
    p_fund_id     IN expenses.fund_id%TYPE,
    p_category    IN expenses.category%TYPE,
    p_description IN expenses.description%TYPE,
    p_amount      IN expenses.amount%TYPE);

  PROCEDURE transfer_money (
    p_transfer_id IN fund_transfers.transfer_id%TYPE,
    p_from_fund   IN funds.fund_id%TYPE,
    p_to_fund     IN funds.fund_id%TYPE,
    p_amount      IN fund_transfers.amount%TYPE);

  PROCEDURE report_maintenance (
    p_maintenance_id IN maintenance.maintenance_id%TYPE,
    p_staff_id       IN maintenance.reported_by%TYPE,
    p_description    IN maintenance.description%TYPE);

  PROCEDURE finish_maintenance (
    p_maintenance_id IN maintenance.maintenance_id%TYPE,
    p_expense_id     IN expenses.expense_id%TYPE,
    p_fund_id        IN funds.fund_id%TYPE,
    p_cost           IN expenses.amount%TYPE);

  FUNCTION calculated_balance (p_fund_id IN NUMBER) RETURN NUMBER;

  FUNCTION months_to_target (
    p_fund_id IN NUMBER,
    p_target  IN NUMBER,
    p_monthly IN NUMBER) RETURN NUMBER;

  PROCEDURE print_funds;
END finance_pkg;
/

CREATE OR REPLACE PACKAGE BODY finance_pkg IS

  -- PRIVATE exceptions and helper: they are not in the specification,
  -- so nobody outside this package can use them (encapsulation).
  e_bad_amount EXCEPTION;
  e_no_money   EXCEPTION;
  e_zakat_rule EXCEPTION;
  e_done       EXCEPTION;
  e_wrong_fund EXCEPTION;

  -- Locks one fund, checks the rules and takes the money out.
  -- It does NOT commit: the calling procedure finishes the transaction.
  PROCEDURE take_money (
    p_fund_id  IN funds.fund_id%TYPE,
    p_amount   IN NUMBER,
    p_category IN VARCHAR2)
  IS
    v_fund funds%ROWTYPE;
  BEGIN
    IF p_amount <= 0 THEN
      RAISE e_bad_amount;
    END IF;
    SELECT * INTO v_fund FROM funds WHERE fund_id = p_fund_id FOR UPDATE;

    IF v_fund.fund_type = 'ZAKAT' AND p_category <> 'CHARITY' THEN
      RAISE e_zakat_rule;
    ELSIF v_fund.balance < p_amount THEN
      RAISE e_no_money;
    END IF;

    UPDATE funds SET balance = balance - p_amount WHERE fund_id = p_fund_id;
  END take_money;

  PROCEDURE add_donation (
    p_donation_id IN  donations.donation_id%TYPE,
    p_fund_id     IN  donations.fund_id%TYPE,
    p_person_id   IN  donations.person_id%TYPE,
    p_amount      IN  donations.amount%TYPE,
    p_item_name   IN  donations.item_name%TYPE,
    p_new_balance OUT funds.balance%TYPE)
  IS
    v_fund funds%ROWTYPE;
    v_name persons.full_name%TYPE := 'Anonymous';
    v_type donations.donation_type%TYPE;
  BEGIN
    IF p_amount <= 0 THEN
      RAISE e_bad_amount;
    END IF;
    IF p_item_name IS NULL THEN
      v_type := 'CASH';
    ELSE
      v_type := 'IN_KIND';
    END IF;

    SELECT * INTO v_fund FROM funds WHERE fund_id = p_fund_id FOR UPDATE;
    IF p_person_id IS NOT NULL THEN
      SELECT full_name INTO v_name FROM persons WHERE person_id = p_person_id;
    END IF;

    INSERT INTO donations (donation_id, fund_id, person_id, donation_type, amount, item_name)
    VALUES (p_donation_id, p_fund_id, p_person_id, v_type, p_amount, p_item_name);

    p_new_balance := v_fund.balance;
    IF v_type = 'CASH' THEN                  -- items do not add cash
      p_new_balance := v_fund.balance + p_amount;
      UPDATE funds SET balance = p_new_balance WHERE fund_id = p_fund_id;
    END IF;
    COMMIT;
    DBMS_OUTPUT.PUT_LINE(v_type || ' donation of ' || p_amount || ' saved. Donor: ' || v_name);
  EXCEPTION
    WHEN e_bad_amount THEN
      DBMS_OUTPUT.PUT_LINE('The amount must be more than zero.');
    WHEN NO_DATA_FOUND THEN
      ROLLBACK;
      DBMS_OUTPUT.PUT_LINE('The fund or the donor does not exist.');
    WHEN DUP_VAL_ON_INDEX THEN
      ROLLBACK;
      DBMS_OUTPUT.PUT_LINE('This donation ID is already used.');
  END add_donation;

  PROCEDURE add_expense (
    p_expense_id  IN expenses.expense_id%TYPE,
    p_fund_id     IN expenses.fund_id%TYPE,
    p_category    IN expenses.category%TYPE,
    p_description IN expenses.description%TYPE,
    p_amount      IN expenses.amount%TYPE)
  IS
  BEGIN
    take_money(p_fund_id, p_amount, p_category);
    INSERT INTO expenses (expense_id, fund_id, category, description, amount)
    VALUES (p_expense_id, p_fund_id, p_category, p_description, p_amount);
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Expense saved: ' || p_description || ', ' || p_amount);
  EXCEPTION
    WHEN e_bad_amount THEN
      ROLLBACK;
      DBMS_OUTPUT.PUT_LINE('The amount must be more than zero.');
    WHEN e_no_money THEN
      ROLLBACK;
      DBMS_OUTPUT.PUT_LINE('There is not enough money in this fund.');
    WHEN e_zakat_rule THEN
      ROLLBACK;
      DBMS_OUTPUT.PUT_LINE('Zakat money can be used for CHARITY only.');
    WHEN NO_DATA_FOUND THEN
      ROLLBACK;
      DBMS_OUTPUT.PUT_LINE('The fund does not exist.');
    WHEN DUP_VAL_ON_INDEX THEN
      ROLLBACK;
      DBMS_OUTPUT.PUT_LINE('This expense ID is already used. The money was returned.');
  END add_expense;

  -- The "bank transfer" example of the lectures: two updates that must
  -- both happen or both be cancelled.
  -- DEADLOCK PREVENTION: both rows are locked first, always in fund_id
  -- order. This is also two-phase locking: take all the locks, do the
  -- work, and release everything at COMMIT or ROLLBACK.
  PROCEDURE transfer_money (
    p_transfer_id IN fund_transfers.transfer_id%TYPE,
    p_from_fund   IN funds.fund_id%TYPE,
    p_to_fund     IN funds.fund_id%TYPE,
    p_amount      IN fund_transfers.amount%TYPE)
  IS
    CURSOR c_lock IS
      SELECT fund_id FROM funds
      WHERE  fund_id IN (p_from_fund, p_to_fund)
      ORDER  BY fund_id
      FOR UPDATE;
    v_id   funds.fund_id%TYPE;
    v_rows NUMBER := 0;
  BEGIN
    OPEN c_lock;
    LOOP
      FETCH c_lock INTO v_id;
      EXIT WHEN c_lock%NOTFOUND;
      v_rows := v_rows + 1;
    END LOOP;
    CLOSE c_lock;
    IF v_rows <> 2 THEN
      RAISE e_wrong_fund;
    END IF;

    take_money(p_from_fund, p_amount, 'TRANSFER');
    UPDATE funds SET balance = balance + p_amount WHERE fund_id = p_to_fund;
    INSERT INTO fund_transfers (transfer_id, from_fund_id, to_fund_id, amount)
    VALUES (p_transfer_id, p_from_fund, p_to_fund, p_amount);
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Transfer of ' || p_amount || ' is done.');
  EXCEPTION
    WHEN e_wrong_fund THEN
      ROLLBACK;
      DBMS_OUTPUT.PUT_LINE('Choose two different funds that exist.');
    WHEN e_bad_amount THEN
      ROLLBACK;
      DBMS_OUTPUT.PUT_LINE('The amount must be more than zero.');
    WHEN e_no_money THEN
      ROLLBACK;
      DBMS_OUTPUT.PUT_LINE('There is not enough money in this fund.');
    WHEN e_zakat_rule THEN
      ROLLBACK;
      DBMS_OUTPUT.PUT_LINE('Zakat money cannot be moved to another fund.');
    WHEN DUP_VAL_ON_INDEX THEN
      ROLLBACK;
      DBMS_OUTPUT.PUT_LINE('This transfer ID is already used. Nothing was moved.');
  END transfer_money;

  PROCEDURE report_maintenance (
    p_maintenance_id IN maintenance.maintenance_id%TYPE,
    p_staff_id       IN maintenance.reported_by%TYPE,
    p_description    IN maintenance.description%TYPE)
  IS
    v_mosque_id staff.mosque_id%TYPE;
  BEGIN
    SELECT mosque_id INTO v_mosque_id FROM staff WHERE staff_id = p_staff_id;
    INSERT INTO maintenance (maintenance_id, mosque_id, reported_by, description)
    VALUES (p_maintenance_id, v_mosque_id, p_staff_id, p_description);
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Maintenance request ' || p_maintenance_id || ' saved.');
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      DBMS_OUTPUT.PUT_LINE('The worker does not exist.');
    WHEN DUP_VAL_ON_INDEX THEN
      ROLLBACK;
      DBMS_OUTPUT.PUT_LINE('This request ID is already used.');
  END report_maintenance;

  -- Three changes in one transaction: take money, save the expense,
  -- close the request.
  PROCEDURE finish_maintenance (
    p_maintenance_id IN maintenance.maintenance_id%TYPE,
    p_expense_id     IN expenses.expense_id%TYPE,
    p_fund_id        IN funds.fund_id%TYPE,
    p_cost           IN expenses.amount%TYPE)
  IS
    v_request     maintenance%ROWTYPE;
    v_fund_mosque funds.mosque_id%TYPE;
  BEGIN
    SELECT * INTO v_request FROM maintenance
    WHERE  maintenance_id = p_maintenance_id FOR UPDATE;
    SELECT mosque_id INTO v_fund_mosque FROM funds WHERE fund_id = p_fund_id;

    IF v_request.status = 'DONE' THEN
      RAISE e_done;
    ELSIF v_fund_mosque <> v_request.mosque_id THEN
      RAISE e_wrong_fund;
    END IF;

    take_money(p_fund_id, p_cost, 'MAINTENANCE');
    INSERT INTO expenses (expense_id, fund_id, maintenance_id, category, description, amount)
    VALUES (p_expense_id, p_fund_id, p_maintenance_id, 'MAINTENANCE', v_request.description, p_cost);
    UPDATE maintenance
    SET    status = 'DONE', completed_on = SYSDATE
    WHERE  maintenance_id = p_maintenance_id;
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Maintenance request ' || p_maintenance_id || ' is done, cost ' || p_cost);
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      ROLLBACK;
      DBMS_OUTPUT.PUT_LINE('The request or the fund does not exist.');
    WHEN e_done THEN
      ROLLBACK;
      DBMS_OUTPUT.PUT_LINE('This request is already done.');
    WHEN e_wrong_fund THEN
      ROLLBACK;
      DBMS_OUTPUT.PUT_LINE('The fund belongs to another mosque.');
    WHEN e_bad_amount THEN
      ROLLBACK;
      DBMS_OUTPUT.PUT_LINE('The cost must be more than zero.');
    WHEN e_no_money THEN
      ROLLBACK;
      DBMS_OUTPUT.PUT_LINE('There is not enough money in this fund.');
    WHEN e_zakat_rule THEN
      ROLLBACK;
      DBMS_OUTPUT.PUT_LINE('Zakat money cannot pay for maintenance.');
    WHEN DUP_VAL_ON_INDEX THEN
      ROLLBACK;
      DBMS_OUTPUT.PUT_LINE('This expense ID is already used. Nothing was saved.');
  END finish_maintenance;

  -- What the balance should be, calculated from the original records
  FUNCTION calculated_balance (p_fund_id IN NUMBER) RETURN NUMBER IS
    v_donated  NUMBER;
    v_spent    NUMBER;
    v_sent     NUMBER;
    v_received NUMBER;
  BEGIN
    SELECT SUM(amount) INTO v_donated  FROM donations
    WHERE  fund_id = p_fund_id AND donation_type = 'CASH';
    SELECT SUM(amount) INTO v_spent    FROM expenses       WHERE fund_id = p_fund_id;
    SELECT SUM(amount) INTO v_sent     FROM fund_transfers WHERE from_fund_id = p_fund_id;
    SELECT SUM(amount) INTO v_received FROM fund_transfers WHERE to_fund_id = p_fund_id;
    -- SUM of no rows is NULL, so change NULL to 0
    IF v_donated  IS NULL THEN v_donated  := 0; END IF;
    IF v_spent    IS NULL THEN v_spent    := 0; END IF;
    IF v_sent     IS NULL THEN v_sent     := 0; END IF;
    IF v_received IS NULL THEN v_received := 0; END IF;
    RETURN v_donated - v_spent - v_sent + v_received;
  END calculated_balance;

  -- WHILE LOOP: we do not know in advance how many months we need
  FUNCTION months_to_target (
    p_fund_id IN NUMBER,
    p_target  IN NUMBER,
    p_monthly IN NUMBER) RETURN NUMBER
  IS
    v_balance funds.balance%TYPE;
    v_months  NUMBER := 0;
  BEGIN
    IF p_monthly <= 0 THEN
      RETURN NULL;                           -- the target is never reached
    END IF;
    SELECT balance INTO v_balance FROM funds WHERE fund_id = p_fund_id;
    WHILE v_balance < p_target LOOP
      v_balance := v_balance + p_monthly;
      v_months  := v_months + 1;
    END LOOP;
    RETURN v_months;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RETURN NULL;
  END months_to_target;

  PROCEDURE print_funds IS
    CURSOR c_funds IS
      SELECT f.fund_id, m.mosque_name, f.fund_type, f.balance
      FROM   funds f JOIN mosques m ON m.mosque_id = f.mosque_id
      ORDER  BY f.fund_id;
  BEGIN
    FOR r IN c_funds LOOP
      DBMS_OUTPUT.PUT_LINE('  ' || r.fund_id || ' | ' || r.mosque_name || ' | ' ||
                           r.fund_type || ' | ' || r.balance);
    END LOOP;
  END print_funds;

END finance_pkg;
/
