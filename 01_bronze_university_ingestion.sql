-- ============================================================================
-- 01_bronze_university_ingestion.sql
-- Ernest International University | 36-Month Raw Data Ingestion (2024–2026)
-- ============================================================================

CREATE SCHEMA IF NOT EXISTS workspace.university_bronze;
CREATE SCHEMA IF NOT EXISTS workspace.university_silver;
CREATE SCHEMA IF NOT EXISTS workspace.university_gold;

-- 1. Raw Departments & Lecturers (30 Lecturers; 6 are Department Heads)
CREATE OR REPLACE TABLE workspace.university_bronze.raw_lecturers AS
WITH dept_list AS (
  SELECT explode(array(
    named_struct('dept_id', 'DEPT-01', 'dept_name', 'Computer Science & AI'),
    named_struct('dept_id', 'DEPT-02', 'dept_name', 'Business & Economics'),
    named_struct('dept_id', 'DEPT-03', 'dept_name', 'Engineering & Robotics'),
    named_struct('dept_id', 'DEPT-04', 'dept_name', 'Health & Life Sciences'),
    named_struct('dept_id', 'DEPT-05', 'dept_name', 'Law & International Relations'),
    named_struct('dept_id', 'DEPT-06', 'dept_name', 'Arts, Media & Design')
  )) AS d
),
seq AS (
  SELECT explode(sequence(1, 30)) AS seq_id
)
SELECT
  CONCAT('LEC-', LPAD(CAST(s.seq_id AS STRING), 3, '0')) AS lecturer_id,
  CONCAT('Dr. ', element_at(array('Elena','Marcus','Tariq','Sophia','Mateo','Priya','Liam','Nadia','Lucas','Amara'), (s.seq_id % 10) + 1),
         ' ', element_at(array('Vance','Okafor','Silva','Chen','Patel','Almeida','Kowalski','Mensah','Rostova','Santos'), ((s.seq_id * 3) % 10) + 1)) AS lecturer_name,
  CASE WHEN s.seq_id <= 6 THEN 'Department Head'
       WHEN s.seq_id <= 18 THEN 'Senior Lecturer'
       ELSE 'Lecturer' END AS academic_rank,
  CASE WHEN s.seq_id <= 6 THEN TRUE ELSE FALSE END AS is_dept_head,
  CONCAT('DEPT-0', CAST(((s.seq_id - 1) % 6) + 1 AS STRING)) AS department_id,
  element_at(array(
    'Computer Science & AI', 'Business & Economics', 'Engineering & Robotics',
    'Health & Life Sciences', 'Law & International Relations', 'Arts, Media & Design'
  ), ((s.seq_id - 1) % 6) + 1) AS department_name,
  ROUND(65000 + (s.seq_id * 1850) + (CASE WHEN s.seq_id <= 6 THEN 22000 ELSE 0 END), 2) AS annual_salary_usd,
  CURRENT_TIMESTAMP() AS _ingested_at
FROM seq s;

-- 2. Raw Course Catalog (90 Courses across Diploma, Undergraduate, Masters, PhD)
CREATE OR REPLACE TABLE workspace.university_bronze.raw_courses AS
WITH seq AS (
  SELECT explode(sequence(1, 90)) AS course_num
)
SELECT
  CONCAT('CRS-', LPAD(CAST(course_num AS STRING), 3, '0')) AS course_id,
  CONCAT(
    element_at(array('Applied','Advanced','Foundations of','Modern','Global','Strategic','Clinical','Computational','Quantitative','Executive'), (course_num % 10) + 1),
    ' ',
    element_at(array('Data Systems','Corporate Finance','Mechatronics','Public Health','International Law','Digital Media','Machine Learning','Econometrics','Biotechnology','Organizational Leadership','Cybersecurity','Supply Chain','Renewable Energy','Macroeconomics','Constitutional Policy'), ((course_num * 7) % 15) + 1),
    ' ', CAST(course_num AS STRING)
  ) AS course_title,
  CASE
    WHEN course_num <= 20 THEN 'Diploma'
    WHEN course_num <= 55 THEN 'Undergraduate'
    WHEN course_num <= 78 THEN 'Masters'
    ELSE 'PhD'
  END AS degree_level,
  CASE
    WHEN course_num <= 20 THEN 1
    WHEN course_num <= 55 THEN 3
    WHEN course_num <= 78 THEN 2
    ELSE 4
  END AS duration_years,
  CASE
    WHEN course_num <= 20 THEN ROUND(2200 + (course_num * 45), 2)
    WHEN course_num <= 55 THEN ROUND(4800 + (course_num * 60), 2)
    WHEN course_num <= 78 THEN ROUND(7500 + (course_num * 85), 2)
    ELSE ROUND(9800 + (course_num * 95), 2)
  END AS semester_tuition_usd,
  CONCAT('DEPT-0', CAST(((course_num - 1) % 6) + 1 AS STRING)) AS department_id,
  CONCAT('LEC-', LPAD(CAST(((course_num - 1) % 30) + 1 AS STRING), 3, '0')) AS lead_lecturer_id,
  CURRENT_TIMESTAMP() AS _ingested_at
FROM seq;

-- 3. Raw Student Enrollments & Tuition Transactions (36 Months: Jan 2024 – Dec 2026)
CREATE OR REPLACE TABLE workspace.university_bronze.raw_student_enrollments AS
WITH months AS (
  SELECT explode(sequence(DATE '2024-01-01', DATE '2026-12-01', INTERVAL 1 MONTH)) AS billing_month
),
student_batch AS (
  SELECT explode(sequence(1, 250)) AS batch_id
)
SELECT
  CONCAT('ENR-', DATE_FORMAT(m.billing_month, 'yyyyMM'), '-', LPAD(CAST(b.batch_id AS STRING), 4, '0')) AS enrollment_tx_id,
  CONCAT('STU-', LPAD(CAST(((b.batch_id * 17 + MONTH(m.billing_month) * 13) % 1800) + 1 AS STRING), 5, '0')) AS student_id,
  CONCAT(
    element_at(array('Lucas','Gabriel','Sofia','Isabella','Arthur','Helena','Noah','Alice','Theo','Laura','David','Maya','Samuel','Clara','Daniel'), (b.batch_id % 15) + 1),
    ' ',
    element_at(array('Oliveira','Silva','Costa','Pereira','Rodrigues','Alves','Lima','Gomes','Ribeiro','Martins','Carvalho','Almeida'), ((b.batch_id * 5) % 12) + 1)
  ) AS student_name,
  element_at(array('Brazil','Nigeria','United Kingdom','India','United States','Germany','Canada','Ghana','Portugal','Japan'), (b.batch_id % 10) + 1) AS student_country,
  CONCAT('CRS-', LPAD(CAST(((b.batch_id * 7 + MONTH(m.billing_month) * 3 + YEAR(m.billing_month)) % 90) + 1 AS STRING), 3, '0')) AS course_id,
  m.billing_month AS transaction_date,
  CASE WHEN MONTH(m.billing_month) BETWEEN 1 AND 6 THEN CONCAT(YEAR(m.billing_month), '-S1')
       ELSE CONCAT(YEAR(m.billing_month), '-S2') END AS academic_semester,
  -- Payment ratio simulates full payment (1.0), partial payment (0.40 - 0.85), or unpaid (0.0)
  CASE
    WHEN (b.batch_id + MONTH(m.billing_month)) % 11 = 0 THEN 0.00
    WHEN (b.batch_id + MONTH(m.billing_month)) % 4 = 0 THEN ROUND(0.45 + ((b.batch_id % 4) * 0.10), 2)
    ELSE 1.00
  END AS payment_completion_ratio,
  CASE WHEN (b.batch_id + MONTH(m.billing_month)) % 11 = 0 THEN 'Overdue'
       WHEN (b.batch_id + MONTH(m.billing_month)) % 4 = 0 THEN 'Partial Balance'
       ELSE 'Paid in Full' END AS raw_payment_status,
  CURRENT_TIMESTAMP() AS _ingested_at
FROM months m
CROSS JOIN student_batch b;
