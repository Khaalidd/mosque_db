-- =====================================================================
-- 01_tables.sql              RUN AS: MOSQUE_ADMIN
-- CONCEPTS: Entities -> tables, primary keys, foreign keys,
--           NOT NULL / UNIQUE / CHECK, normalization 1NF to 4NF
-- Parent tables come first, because a foreign key needs its parent.
-- =====================================================================

-- ---------- Requirement 1: mosques and their workers -----------------

-- 3NF: city_name -> governorate is not a fact about a mosque,
-- so the city has its own table (removes a transitive dependency).
CREATE TABLE cities (
  city_id      NUMBER(5)     CONSTRAINT pk_cities PRIMARY KEY,
  city_name    VARCHAR2(50)  NOT NULL,
  governorate  VARCHAR2(50)  NOT NULL,
  CONSTRAINT uq_cities UNIQUE (city_name, governorate)
);

CREATE TABLE mosques (
  mosque_id     NUMBER(5)     CONSTRAINT pk_mosques PRIMARY KEY,
  mosque_name   VARCHAR2(100) NOT NULL,
  city_id       NUMBER(5)     NOT NULL,
  address       VARCHAR2(150) NOT NULL,
  capacity      NUMBER(6)     NOT NULL,
  opened_on     DATE,
  CONSTRAINT fk_mosques_city FOREIGN KEY (city_id) REFERENCES cities (city_id),
  CONSTRAINT uq_mosques      UNIQUE (mosque_name, city_id),
  CONSTRAINT ck_mosques_cap  CHECK (capacity > 0)
);

CREATE TABLE jobs (
  job_id     NUMBER(3)    CONSTRAINT pk_jobs PRIMARY KEY,
  job_title  VARCHAR2(40) NOT NULL CONSTRAINT uq_jobs UNIQUE
);

CREATE TABLE staff (
  staff_id     NUMBER(6)     CONSTRAINT pk_staff PRIMARY KEY,
  mosque_id    NUMBER(5)     NOT NULL,
  job_id       NUMBER(3)     NOT NULL,
  full_name    VARCHAR2(100) NOT NULL,
  national_id  VARCHAR2(14)  NOT NULL CONSTRAINT uq_staff_nid UNIQUE,
  salary       NUMBER(10,2)  NOT NULL,
  hire_date    DATE          NOT NULL,
  CONSTRAINT fk_staff_mosque FOREIGN KEY (mosque_id) REFERENCES mosques (mosque_id),
  CONSTRAINT fk_staff_job    FOREIGN KEY (job_id)    REFERENCES jobs (job_id),
  CONSTRAINT ck_staff_nid    CHECK (LENGTH(national_id) = 14),
  CONSTRAINT ck_staff_salary CHECK (salary >= 0)
);

-- 1NF: one worker can have many phones, so there is one phone per row
-- instead of a list such as '0100..., 0111...' in one cell.
CREATE TABLE staff_phones (
  staff_id  NUMBER(6),
  phone     VARCHAR2(15),
  CONSTRAINT pk_staff_phones PRIMARY KEY (staff_id, phone),
  CONSTRAINT fk_phones_staff FOREIGN KEY (staff_id) REFERENCES staff (staff_id)
);

-- People from the community: participants, Quran students and donors.
-- One person is stored once, even if they do all three.
CREATE TABLE persons (
  person_id   NUMBER(8)     CONSTRAINT pk_persons PRIMARY KEY,
  full_name   VARCHAR2(100) NOT NULL,
  gender      CHAR(1)       NOT NULL,
  birth_date  DATE,
  phone       VARCHAR2(15)  CONSTRAINT uq_persons_phone UNIQUE,
  email       VARCHAR2(100) CONSTRAINT uq_persons_email UNIQUE,
  CONSTRAINT ck_persons_gender CHECK (gender IN ('M', 'F'))
);

-- ---------- Requirements 2 and 3: activities and participants --------

CREATE TABLE activities (
  activity_id     NUMBER(8)     CONSTRAINT pk_activities PRIMARY KEY,
  mosque_id       NUMBER(5)     NOT NULL,
  staff_id        NUMBER(6)     NOT NULL,          -- who presents it
  title           VARCHAR2(100) NOT NULL,
  activity_type   VARCHAR2(12)  NOT NULL,
  activity_date   DATE          NOT NULL,          -- DATE also keeps the time
  capacity        NUMBER(5)     NOT NULL,
  status          VARCHAR2(10)  DEFAULT 'OPEN' NOT NULL,
  CONSTRAINT fk_act_mosque FOREIGN KEY (mosque_id) REFERENCES mosques (mosque_id),
  CONSTRAINT fk_act_staff  FOREIGN KEY (staff_id)  REFERENCES staff (staff_id),
  CONSTRAINT ck_act_type   CHECK (activity_type IN ('LESSON','LECTURE','COURSE','COMPETITION')),
  CONSTRAINT ck_act_cap    CHECK (capacity > 0),
  CONSTRAINT ck_act_status CHECK (status IN ('OPEN','CLOSED','CANCELLED'))
);

-- M:N relationship PERSONS <-> ACTIVITIES becomes its own table.
-- 2NF: registered_on and attended depend on the WHOLE key.
CREATE TABLE registrations (
  activity_id    NUMBER(8),
  person_id      NUMBER(8),
  registered_on  DATE    DEFAULT SYSDATE NOT NULL,
  attended       CHAR(1) DEFAULT 'N' NOT NULL,
  CONSTRAINT pk_registrations PRIMARY KEY (activity_id, person_id),
  CONSTRAINT fk_reg_activity  FOREIGN KEY (activity_id) REFERENCES activities (activity_id),
  CONSTRAINT fk_reg_person    FOREIGN KEY (person_id)   REFERENCES persons (person_id),
  CONSTRAINT ck_reg_attended  CHECK (attended IN ('Y', 'N'))
);

-- ---------- Requirement 4: Quran memorization circles ----------------

CREATE TABLE circles (
  circle_id    NUMBER(6)    CONSTRAINT pk_circles PRIMARY KEY,
  mosque_id    NUMBER(5)    NOT NULL,
  staff_id     NUMBER(6)    NOT NULL,              -- the teacher (muhaffiz)
  circle_name  VARCHAR2(80) NOT NULL,
  capacity     NUMBER(3)    NOT NULL,
  CONSTRAINT fk_circles_mosque FOREIGN KEY (mosque_id) REFERENCES mosques (mosque_id),
  CONSTRAINT fk_circles_staff  FOREIGN KEY (staff_id)  REFERENCES staff (staff_id),
  CONSTRAINT uq_circles        UNIQUE (mosque_id, circle_name),
  CONSTRAINT ck_circles_cap    CHECK (capacity > 0)
);

-- 4NF: the days of a circle and the students of a circle are two
-- independent lists, so they are kept in two separate tables.
CREATE TABLE circle_days (
  circle_id   NUMBER(6),
  day_name    VARCHAR2(9),
  start_time  VARCHAR2(5) NOT NULL,
  CONSTRAINT pk_circle_days PRIMARY KEY (circle_id, day_name),
  CONSTRAINT fk_days_circle FOREIGN KEY (circle_id) REFERENCES circles (circle_id),
  CONSTRAINT ck_days_name   CHECK (day_name IN ('SATURDAY','SUNDAY','MONDAY',
                              'TUESDAY','WEDNESDAY','THURSDAY','FRIDAY'))
);

CREATE TABLE circle_students (
  circle_id  NUMBER(6),
  person_id  NUMBER(8),
  joined_on  DATE DEFAULT SYSDATE NOT NULL,
  CONSTRAINT pk_circle_students PRIMARY KEY (circle_id, person_id),
  CONSTRAINT fk_cs_circle FOREIGN KEY (circle_id) REFERENCES circles (circle_id),
  CONSTRAINT fk_cs_person FOREIGN KEY (person_id) REFERENCES persons (person_id)
);

CREATE TABLE surahs (
  surah_no     NUMBER(3)    CONSTRAINT pk_surahs PRIMARY KEY,
  surah_name   VARCHAR2(30) NOT NULL CONSTRAINT uq_surahs UNIQUE,
  ayah_count   NUMBER(3)    NOT NULL,
  CONSTRAINT ck_surahs_no   CHECK (surah_no BETWEEN 1 AND 114),
  CONSTRAINT ck_surahs_ayah CHECK (ayah_count > 0)
);

-- 2NF: surah_name depends only on surah_no (part of the key),
-- so it stays in SURAHS and is not repeated here.
CREATE TABLE memorization (
  circle_id     NUMBER(6),
  person_id     NUMBER(8),
  surah_no      NUMBER(3),
  completed_on  DATE      DEFAULT SYSDATE NOT NULL,
  grade         NUMBER(3) NOT NULL,
  CONSTRAINT pk_memorization PRIMARY KEY (circle_id, person_id, surah_no),
  CONSTRAINT fk_mem_student  FOREIGN KEY (circle_id, person_id)
                             REFERENCES circle_students (circle_id, person_id),
  CONSTRAINT fk_mem_surah    FOREIGN KEY (surah_no) REFERENCES surahs (surah_no),
  CONSTRAINT ck_mem_grade    CHECK (grade BETWEEN 0 AND 100)
);

-- ---------- Requirements 5 and 6: money and maintenance --------------

-- Each mosque has separate funds. Zakat money must stay separate.
-- DESIGN TRADE-OFF: balance could be calculated from the other tables.
-- We store it so it can be locked and read quickly, and the function
-- finance_pkg.calculated_balance checks that it is still correct.
CREATE TABLE funds (
  fund_id    NUMBER(6)    CONSTRAINT pk_funds PRIMARY KEY,
  mosque_id  NUMBER(5)    NOT NULL,
  fund_type  VARCHAR2(12) NOT NULL,
  balance    NUMBER(12,2) DEFAULT 0 NOT NULL,
  CONSTRAINT fk_funds_mosque FOREIGN KEY (mosque_id) REFERENCES mosques (mosque_id),
  CONSTRAINT uq_funds        UNIQUE (mosque_id, fund_type),
  CONSTRAINT ck_funds_type   CHECK (fund_type IN ('GENERAL','ZAKAT','MAINTENANCE')),
  CONSTRAINT ck_funds_bal    CHECK (balance >= 0)
);

-- person_id can be empty: the donor may want to stay anonymous
-- (optional participation in the relationship).
CREATE TABLE donations (
  donation_id    NUMBER(8)     CONSTRAINT pk_donations PRIMARY KEY,
  fund_id        NUMBER(6)     NOT NULL,
  person_id      NUMBER(8),
  donation_type  VARCHAR2(7)   DEFAULT 'CASH' NOT NULL,
  amount         NUMBER(12,2)  NOT NULL,          -- estimated value if IN_KIND
  item_name      VARCHAR2(100),                   -- only for IN_KIND
  donation_date  DATE          DEFAULT SYSDATE NOT NULL,
  CONSTRAINT fk_don_fund   FOREIGN KEY (fund_id)   REFERENCES funds (fund_id),
  CONSTRAINT fk_don_person FOREIGN KEY (person_id) REFERENCES persons (person_id),
  CONSTRAINT ck_don_amount CHECK (amount > 0),
  CONSTRAINT ck_don_type   CHECK (
       (donation_type = 'CASH'    AND item_name IS NULL)
    OR (donation_type = 'IN_KIND' AND item_name IS NOT NULL))
);

CREATE TABLE fund_transfers (
  transfer_id    NUMBER(8)    CONSTRAINT pk_transfers PRIMARY KEY,
  from_fund_id   NUMBER(6)    NOT NULL,
  to_fund_id     NUMBER(6)    NOT NULL,
  amount         NUMBER(12,2) NOT NULL,
  transfer_date  DATE         DEFAULT SYSDATE NOT NULL,
  CONSTRAINT fk_tr_from   FOREIGN KEY (from_fund_id) REFERENCES funds (fund_id),
  CONSTRAINT fk_tr_to     FOREIGN KEY (to_fund_id)   REFERENCES funds (fund_id),
  CONSTRAINT ck_tr_amount CHECK (amount > 0),
  CONSTRAINT ck_tr_funds  CHECK (from_fund_id <> to_fund_id)
);

CREATE TABLE maintenance (
  maintenance_id  NUMBER(8)     CONSTRAINT pk_maintenance PRIMARY KEY,
  mosque_id       NUMBER(5)     NOT NULL,
  reported_by     NUMBER(6)     NOT NULL,
  description     VARCHAR2(200) NOT NULL,
  reported_on     DATE          DEFAULT SYSDATE NOT NULL,
  completed_on    DATE,
  status          VARCHAR2(6)   DEFAULT 'OPEN' NOT NULL,
  CONSTRAINT fk_mnt_mosque FOREIGN KEY (mosque_id)   REFERENCES mosques (mosque_id),
  CONSTRAINT fk_mnt_staff  FOREIGN KEY (reported_by) REFERENCES staff (staff_id),
  CONSTRAINT ck_mnt_status CHECK (
       (status = 'OPEN' AND completed_on IS NULL)
    OR (status = 'DONE' AND completed_on IS NOT NULL))
);

CREATE TABLE expenses (
  expense_id      NUMBER(8)     CONSTRAINT pk_expenses PRIMARY KEY,
  fund_id         NUMBER(6)     NOT NULL,
  maintenance_id  NUMBER(8),                      -- only for repair expenses
  category        VARCHAR2(12)  NOT NULL,
  description     VARCHAR2(200) NOT NULL,
  amount          NUMBER(12,2)  NOT NULL,
  expense_date    DATE          DEFAULT SYSDATE NOT NULL,
  CONSTRAINT fk_exp_fund   FOREIGN KEY (fund_id)        REFERENCES funds (fund_id),
  CONSTRAINT fk_exp_mnt    FOREIGN KEY (maintenance_id) REFERENCES maintenance (maintenance_id),
  CONSTRAINT ck_exp_amount CHECK (amount > 0),
  CONSTRAINT ck_exp_cat    CHECK (category IN ('UTILITIES','SUPPLIES','MAINTENANCE','CHARITY','OTHER'))
);

-- ---------- Requirement 7: events and occasions ----------------------

CREATE TABLE events (
  event_id     NUMBER(8)     CONSTRAINT pk_events PRIMARY KEY,
  mosque_id    NUMBER(5)     NOT NULL,
  staff_id     NUMBER(6)     NOT NULL,             -- organizer
  event_name   VARCHAR2(100) NOT NULL,
  event_type   VARCHAR2(10)  NOT NULL,
  start_date   DATE          NOT NULL,
  end_date     DATE          NOT NULL,
  CONSTRAINT fk_ev_mosque FOREIGN KEY (mosque_id) REFERENCES mosques (mosque_id),
  CONSTRAINT fk_ev_staff  FOREIGN KEY (staff_id)  REFERENCES staff (staff_id),
  CONSTRAINT ck_ev_type   CHECK (event_type IN ('RAMADAN','EID','WEDDING','FUNERAL','CEREMONY','OTHER')),
  CONSTRAINT ck_ev_dates  CHECK (end_date >= start_date)
);

-- ---------- Auditing: who did what, on which object, and when --------
-- Filled only by triggers. Like SALARY_AUDIT in Lecture 5 it is a plain
-- log with no primary key: two identical actions are two valid rows.
CREATE TABLE audit_log (
  user_name    VARCHAR2(128) NOT NULL,
  action_name  VARCHAR2(10)  NOT NULL,
  object_name  VARCHAR2(30)  NOT NULL,
  record_id    NUMBER,
  old_value    NUMBER,
  new_value    NUMBER,
  action_time  DATE DEFAULT SYSDATE NOT NULL
);
