-- ============================================================================
-- 03_gold_university_marts.sql
-- Gold Analytics Marts for Ernest International University
-- ============================================================================

-- 1. Monthly Financial & Enrollment Trend Mart (36 Months)
CREATE OR REPLACE TABLE workspace.university_gold.gold_monthly_tuition_summary AS
SELECT
  billing_month,
  fiscal_year,
  academic_semester,
  degree_level,
  department_name,
  department_head_name,
  COUNT(DISTINCT enrollment_tx_id) AS total_enrollments,
  COUNT(DISTINCT student_id) AS unique_students,
  SUM(fees_billed_usd) AS total_fees_billed_usd,
  SUM(fees_paid_usd) AS total_fees_paid_usd,
  SUM(balance_due_usd) AS total_balance_due_usd,
  ROUND((SUM(fees_paid_usd) / NULLIF(SUM(fees_billed_usd), 0)) * 100, 2) AS collection_rate_pct
FROM workspace.university_silver.fact_enrollments_tuition
GROUP BY ALL;

-- 2. Course & Lecturer Performance Mart (All 90 Courses)
CREATE OR REPLACE TABLE workspace.university_gold.gold_course_lecturer_performance AS
SELECT
  c.course_id,
  c.course_title,
  c.degree_level,
  c.department_name,
  c.lead_lecturer_name,
  c.taught_by_dept_head,
  c.department_head_name,
  COUNT(f.enrollment_tx_id) AS total_enrollments,
  SUM(f.fees_billed_usd) AS total_billed_usd,
  SUM(f.fees_paid_usd) AS total_collected_usd,
  SUM(f.balance_due_usd) AS outstanding_balance_usd,
  SUM(CASE WHEN f.balance_due_usd > 0 THEN 1 ELSE 0 END) AS accounts_with_balance_owing
FROM workspace.university_silver.dim_courses c
LEFT JOIN workspace.university_silver.fact_enrollments_tuition f
  ON c.course_id = f.course_id
GROUP BY ALL;

-- 3. Student Receivables / Owing Balance Watchlist
CREATE OR REPLACE TABLE workspace.university_gold.gold_student_balances_owing AS
SELECT
  student_id,
  student_name,
  student_country,
  degree_level,
  department_name,
  COUNT(enrollment_tx_id) AS billed_terms,
  SUM(fees_billed_usd) AS total_billed_usd,
  SUM(fees_paid_usd) AS total_paid_usd,
  SUM(balance_due_usd) AS total_balance_owing_usd,
  MAX(payment_status) AS latest_status
FROM workspace.university_silver.fact_enrollments_tuition
GROUP BY ALL
HAVING SUM(balance_due_usd) > 0;
