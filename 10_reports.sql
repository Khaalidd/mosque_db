-- =====================================================================
-- 10_reports.sql             RUN AS: MOSQUE_ADMIN
-- CONCEPT: relational algebra written as SQL
-- =====================================================================
SET LINESIZE 150

-- 1) SELECTION (sigma): choose rows
--    sigma status='OPEN' (ACTIVITIES)
SELECT * FROM activities WHERE status = 'OPEN';

-- 2) PROJECTION (pi): choose columns, without duplicates
--    pi governorate (CITIES)
SELECT DISTINCT governorate FROM cities;

-- 3) JOIN: workers with their mosque and job
--    pi full_name, job_title, mosque_name (STAFF |x| JOBS |x| MOSQUES)
SELECT s.full_name, j.job_title, m.mosque_name
FROM   staff s
JOIN   jobs j    ON j.job_id    = s.job_id
JOIN   mosques m ON m.mosque_id = s.mosque_id
ORDER  BY m.mosque_name, s.full_name;

-- 4) UNION: people who take part in an activity OR in a Quran circle
SELECT person_id FROM registrations
UNION
SELECT person_id FROM circle_students;

-- 5) DIFFERENCE (Oracle writes it MINUS): people who registered in an
--    activity but never donated
SELECT person_id FROM registrations
MINUS
SELECT person_id FROM donations WHERE person_id IS NOT NULL;

-- 6) DIVISION ("for all"): students who memorized ALL of the last three
--    surahs (112, 113, 114). In words: there is no required surah that
--    this student has not passed.
SELECT p.full_name
FROM   persons p
WHERE  NOT EXISTS (
         SELECT surah_no FROM surahs WHERE surah_no IN (112, 113, 114)
         MINUS
         SELECT surah_no FROM memorization
         WHERE  person_id = p.person_id AND grade >= 50);

-- 7) Money summary for each mosque
SELECT m.mosque_name, SUM(f.balance) AS total_balance
FROM   mosques m JOIN funds f ON f.mosque_id = m.mosque_id
GROUP  BY m.mosque_name;

-- 8) Grades with the stored function
SELECT p.full_name, s.surah_name, z.grade, grade_label(z.grade) AS result
FROM   memorization z
JOIN   persons p ON p.person_id = z.person_id
JOIN   surahs  s ON s.surah_no  = z.surah_no
ORDER  BY p.full_name, s.surah_no;

-- 9) Who changed what, and when
SELECT user_name, action_name, object_name, record_id, old_value, new_value,
       TO_CHAR(action_time, 'YYYY-MM-DD HH24:MI') AS action_time
FROM   audit_log
ORDER  BY action_time;
