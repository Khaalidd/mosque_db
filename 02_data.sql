-- =====================================================================
-- 02_data.sql                RUN AS: MOSQUE_ADMIN
-- Sample data. All names and numbers are invented.
-- CONCEPT: INSERT, then COMMIT to make the rows permanent
-- =====================================================================

INSERT INTO cities VALUES (1, 'Nasr City', 'Cairo');
INSERT INTO cities VALUES (2, 'Dokki',     'Giza');
INSERT INTO cities VALUES (3, 'Smouha',    'Alexandria');

INSERT INTO mosques VALUES (1, 'Al-Rahma Mosque', 1, '12 Garden Street', 800,  DATE '1998-03-15');
INSERT INTO mosques VALUES (2, 'Al-Noor Mosque',  2, '5 Nile Street',    1200, DATE '1985-07-01');
INSERT INTO mosques VALUES (3, 'Al-Huda Mosque',  3, '20 Sea Road',      500,  DATE '2010-11-20');

INSERT INTO jobs VALUES (1, 'Imam');
INSERT INTO jobs VALUES (2, 'Muezzin');
INSERT INTO jobs VALUES (3, 'Quran Teacher');
INSERT INTO jobs VALUES (4, 'Accountant');
INSERT INTO jobs VALUES (5, 'Maintenance Worker');

INSERT INTO staff VALUES (101, 1, 1, 'Mahmoud Hassan', '28001010000001', 9000, DATE '2010-01-10');
INSERT INTO staff VALUES (102, 1, 3, 'Yusuf Adel',     '28502020000002', 7000, DATE '2015-09-01');
INSERT INTO staff VALUES (103, 1, 4, 'Samir Fathy',    '29003030000003', 6500, DATE '2018-02-15');
INSERT INTO staff VALUES (104, 1, 5, 'Hany Lotfy',     '29204040000004', 5000, DATE '2020-06-01');
INSERT INTO staff VALUES (201, 2, 1, 'Khalid Mostafa', '27905050000005', 9500, DATE '2008-04-20');
INSERT INTO staff VALUES (202, 2, 3, 'Amina Saleh',    '28806060000006', 7200, DATE '2016-10-05');
INSERT INTO staff VALUES (203, 2, 2, 'Tarek Gamal',    '29107070000007', 5500, DATE '2019-01-01');
INSERT INTO staff VALUES (301, 3, 1, 'Ibrahim Nabil',  '28308080000008', 8800, DATE '2011-11-25');

INSERT INTO staff_phones VALUES (101, '01000000101');
INSERT INTO staff_phones VALUES (101, '01100000101');
INSERT INTO staff_phones VALUES (102, '01000000102');
INSERT INTO staff_phones VALUES (201, '01000000201');
INSERT INTO staff_phones VALUES (202, '01000000202');
INSERT INTO staff_phones VALUES (301, '01000000301');

INSERT INTO persons VALUES (1, 'Ahmed Ali',      'M', DATE '2005-05-10', '01200000001', 'ahmed@example.com');
INSERT INTO persons VALUES (2, 'Omar Sayed',     'M', DATE '2010-08-21', '01200000002', 'omar@example.com');
INSERT INTO persons VALUES (3, 'Fatma Hossam',   'F', DATE '1999-12-02', '01200000003', 'fatma@example.com');
INSERT INTO persons VALUES (4, 'Mariam Tamer',   'F', DATE '2012-03-30', '01200000004', NULL);
INSERT INTO persons VALUES (5, 'Hassan Ragab',   'M', DATE '1975-01-18', '01200000005', 'hassan@example.com');
INSERT INTO persons VALUES (6, 'Nour Essam',     'F', DATE '2008-07-07', '01200000006', 'nour@example.com');
INSERT INTO persons VALUES (7, 'Ali Mahrous',    'M', DATE '2011-09-14', '01200000007', NULL);
INSERT INTO persons VALUES (8, 'Salma Wael',     'F', DATE '1990-04-25', '01200000008', 'salma@example.com');

-- Activity 3 has only 3 places. It is used to show the "last seat" problem.
INSERT INTO activities VALUES (1, 1, 101, 'Tafsir Lesson',        'LESSON',      TO_DATE('2027-01-08 19:00','YYYY-MM-DD HH24:MI'), 100, 'OPEN');
INSERT INTO activities VALUES (2, 1, 101, 'Fiqh of Prayer',       'COURSE',      TO_DATE('2026-11-20 18:00','YYYY-MM-DD HH24:MI'), 40,  'CLOSED');
INSERT INTO activities VALUES (3, 2, 201, 'Tajweed Workshop',     'COURSE',      TO_DATE('2027-01-15 17:00','YYYY-MM-DD HH24:MI'), 3,   'OPEN');
INSERT INTO activities VALUES (4, 2, 201, 'Seerah Lecture',       'LECTURE',     TO_DATE('2027-01-22 20:00','YYYY-MM-DD HH24:MI'), 200, 'OPEN');
INSERT INTO activities VALUES (5, 3, 301, 'Youth Quran Contest',  'COMPETITION', TO_DATE('2027-02-05 16:00','YYYY-MM-DD HH24:MI'), 30,  'OPEN');

INSERT INTO registrations VALUES (1, 1, DATE '2026-12-10', 'N');
INSERT INTO registrations VALUES (1, 5, DATE '2026-12-11', 'N');
INSERT INTO registrations VALUES (2, 1, DATE '2026-11-10', 'Y');
INSERT INTO registrations VALUES (2, 3, DATE '2026-11-11', 'Y');
INSERT INTO registrations VALUES (2, 5, DATE '2026-11-12', 'N');
INSERT INTO registrations VALUES (2, 8, DATE '2026-11-12', 'Y');
INSERT INTO registrations VALUES (3, 3, DATE '2026-12-12', 'N');
INSERT INTO registrations VALUES (3, 6, DATE '2026-12-13', 'N');

INSERT INTO circles VALUES (1, 1, 102, 'Boys Beginners',  15);
INSERT INTO circles VALUES (2, 2, 202, 'Girls Beginners', 12);

INSERT INTO circle_days VALUES (1, 'SATURDAY',  '16:00');
INSERT INTO circle_days VALUES (1, 'TUESDAY',   '16:00');
INSERT INTO circle_days VALUES (2, 'SUNDAY',    '17:00');
INSERT INTO circle_days VALUES (2, 'WEDNESDAY', '17:00');

INSERT INTO circle_students VALUES (1, 2, DATE '2026-09-05');
INSERT INTO circle_students VALUES (1, 7, DATE '2026-09-05');
INSERT INTO circle_students VALUES (2, 4, DATE '2026-09-06');
INSERT INTO circle_students VALUES (2, 6, DATE '2026-09-06');

-- Al-Fatihah and Juz Amma (surahs 78 to 114)
INSERT INTO surahs VALUES (1, 'Al-Fatihah', 7);
INSERT INTO surahs VALUES (78, 'An-Naba', 40);
INSERT INTO surahs VALUES (79, 'An-Naziat', 46);
INSERT INTO surahs VALUES (80, 'Abasa', 42);
INSERT INTO surahs VALUES (81, 'At-Takwir', 29);
INSERT INTO surahs VALUES (82, 'Al-Infitar', 19);
INSERT INTO surahs VALUES (83, 'Al-Mutaffifin', 36);
INSERT INTO surahs VALUES (84, 'Al-Inshiqaq', 25);
INSERT INTO surahs VALUES (85, 'Al-Buruj', 22);
INSERT INTO surahs VALUES (86, 'At-Tariq', 17);
INSERT INTO surahs VALUES (87, 'Al-Ala', 19);
INSERT INTO surahs VALUES (88, 'Al-Ghashiyah', 26);
INSERT INTO surahs VALUES (89, 'Al-Fajr', 30);
INSERT INTO surahs VALUES (90, 'Al-Balad', 20);
INSERT INTO surahs VALUES (91, 'Ash-Shams', 15);
INSERT INTO surahs VALUES (92, 'Al-Layl', 21);
INSERT INTO surahs VALUES (93, 'Ad-Duha', 11);
INSERT INTO surahs VALUES (94, 'Ash-Sharh', 8);
INSERT INTO surahs VALUES (95, 'At-Tin', 8);
INSERT INTO surahs VALUES (96, 'Al-Alaq', 19);
INSERT INTO surahs VALUES (97, 'Al-Qadr', 5);
INSERT INTO surahs VALUES (98, 'Al-Bayyinah', 8);
INSERT INTO surahs VALUES (99, 'Az-Zalzalah', 8);
INSERT INTO surahs VALUES (100, 'Al-Adiyat', 11);
INSERT INTO surahs VALUES (101, 'Al-Qariah', 11);
INSERT INTO surahs VALUES (102, 'At-Takathur', 8);
INSERT INTO surahs VALUES (103, 'Al-Asr', 3);
INSERT INTO surahs VALUES (104, 'Al-Humazah', 9);
INSERT INTO surahs VALUES (105, 'Al-Fil', 5);
INSERT INTO surahs VALUES (106, 'Quraysh', 4);
INSERT INTO surahs VALUES (107, 'Al-Maun', 7);
INSERT INTO surahs VALUES (108, 'Al-Kawthar', 3);
INSERT INTO surahs VALUES (109, 'Al-Kafirun', 6);
INSERT INTO surahs VALUES (110, 'An-Nasr', 3);
INSERT INTO surahs VALUES (111, 'Al-Masad', 5);
INSERT INTO surahs VALUES (112, 'Al-Ikhlas', 4);
INSERT INTO surahs VALUES (113, 'Al-Falaq', 5);
INSERT INTO surahs VALUES (114, 'An-Nas', 6);

INSERT INTO memorization VALUES (1, 2, 112, DATE '2026-09-20', 95);
INSERT INTO memorization VALUES (1, 2, 113, DATE '2026-09-27', 90);
INSERT INTO memorization VALUES (1, 2, 114, DATE '2026-10-04', 88);
INSERT INTO memorization VALUES (1, 7, 114, DATE '2026-10-04', 72);
INSERT INTO memorization VALUES (2, 4, 112, DATE '2026-09-21', 60);
INSERT INTO memorization VALUES (2, 6, 112, DATE '2026-09-21', 98);
INSERT INTO memorization VALUES (2, 6, 113, DATE '2026-09-28', 97);
INSERT INTO memorization VALUES (2, 6, 114, DATE '2026-10-05', 99);

-- balance = cash donations - expenses (see the rows below)
INSERT INTO funds VALUES (1, 1, 'GENERAL',     13800);
INSERT INTO funds VALUES (2, 1, 'ZAKAT',       8000);
INSERT INTO funds VALUES (3, 1, 'MAINTENANCE', 3000);
INSERT INTO funds VALUES (4, 2, 'GENERAL',     20000);
INSERT INTO funds VALUES (5, 2, 'ZAKAT',       0);
INSERT INTO funds VALUES (6, 3, 'GENERAL',     5000);

INSERT INTO donations VALUES (1, 1, 5,    'CASH',    15000, NULL, DATE '2026-10-01');
INSERT INTO donations VALUES (2, 2, 3,    'CASH',    10000, NULL, DATE '2026-10-10');
INSERT INTO donations VALUES (3, 3, NULL, 'CASH',    3000,  NULL, DATE '2026-11-02');
INSERT INTO donations VALUES (4, 1, 8,    'IN_KIND', 4000,  '10 prayer carpets', DATE '2026-11-05');
INSERT INTO donations VALUES (5, 4, 5,    'CASH',    20000, NULL, DATE '2026-11-15');
INSERT INTO donations VALUES (6, 6, NULL, 'CASH',    5000,  NULL, DATE '2026-12-01');

INSERT INTO maintenance VALUES (1, 1, 104, 'Air conditioner is leaking', DATE '2026-12-05', NULL, 'OPEN');
INSERT INTO maintenance VALUES (2, 2, 203, 'Replace two speakers',       DATE '2026-12-08', NULL, 'OPEN');

INSERT INTO expenses VALUES (1, 1, NULL, 'UTILITIES', 'Electricity bill, November', 1200, DATE '2026-12-01');
INSERT INTO expenses VALUES (2, 2, NULL, 'CHARITY',   'Support for two families',   2000, DATE '2026-11-20');

INSERT INTO events VALUES (1, 1, 101, 'Ramadan Iftar Table', 'RAMADAN',  DATE '2027-02-10', DATE '2027-03-08');
INSERT INTO events VALUES (2, 2, 201, 'Quran Graduates Day', 'CEREMONY', DATE '2027-01-29', DATE '2027-01-29');
INSERT INTO events VALUES (3, 3, 301, 'Wedding Ceremony',    'WEDDING',  DATE '2027-01-14', DATE '2027-01-14');

COMMIT;
