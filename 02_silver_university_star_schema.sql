-- ============================================================================
-- 02_silver_university_star_schema.sql
-- Cleansed Star Schema Dimensions & Fact Table
-- ============================================================================

-- Dimension 1: Lecturers & Department Heads
CREATE OR REPLACE TABLE workspace.university_silver.dim_lecturers AS
SELECT DISTINCT
  lecturer_id,
  TRIM(lecturer_name) AS lecturer_name,
  academic_rank,
  is_dept_head,
  department_id,
  department_name,
  CAST(annual_salary_usd AS DECIMAL(12,2)) AS annual_salary_usd
FROM workspace.university_bronze.raw_lecturers;

-- Dimension 2: 90 Courses with Degree Level & Department Head Mapping
CREATE OR REPLACE TABLE workspace.university_silver.dim_courses AS
SELECT DISTINCT
  c.course_id,
  TRIM(c.course_title) AS course_title,
  c.degree_level,
  c.duration_years,
  CAST(c.semester_tuition_usd AS DECIMAL(12,2)) AS semester_tuition_usd,
  c.department_id,
  l.department_name,
  c.lead_lecturer_id,
  l.lecturer_name AS lead_lecturer_name,
  l.is_dept_head AS taught_by_dept_head,
  dh.lecturer_id AS department_head_id,
  dh.lecturer_name AS department_head_name
FROM workspace.university_bronze.raw_courses c
LEFT JOIN workspace.university_silver.dim_lecturers l
  ON c.lead_lecturer_id = l.lecturer_id
LEFT JOIN workspace.university_silver.dim_lecturers dh
  ON c.department_id = dh.department_id AND dh.is_dept_head = TRUE;

-- Fact Table: Student Enrollments & Tuition Ledger (9,000 records across 36 months)
CREATE OR REPLACE TABLE workspace.university_silver.fact_enrollments_tuition AS
SELECT
  e.enrollment_tx_id,
  e.student_id,
  e.student_name,
  e.student_country,
  e.course_id,
  c.course_title,
  c.degree_level,
  c.department_id,
  c.department_name,
  c.lead_lecturer_id,
  c.lead_lecturer_name,
  c.department_head_name,
  e.transaction_date,
  YEAR(e.transaction_date) AS fiscal_year,
  DATE_TRUNC('MONTH', e.transaction_date) AS billing_month,
  e.academic_semester,
  c.semester_tuition_usd AS fees_billed_usd,
  CAST(ROUND(c.semester_tuition_usd * e.payment_completion_ratio, 2) AS DECIMAL(12,2)) AS fees_paid_usd,
  CAST(ROUND(c.semester_tuition_usd - (c.semester_tuition_usd * e.payment_completion_ratio), 2) AS DECIMAL(12,2)) AS balance_due_usd,
  CASE
    WHEN ROUND(c.semester_tuition_usd - (c.semester_tuition_usd * e.payment_completion_ratio), 2) = 0 THEN 'Paid in Full'
    WHEN e.payment_completion_ratio = 0 THEN 'Unpaid / Overdue'
    ELSE 'Partial Balance Owing'
  END AS payment_status
FROM workspace.university_bronze.raw_student_enrollments e
INNER JOIN workspace.university_silver.dim_courses c
  ON e.course_id = c.course_id;
