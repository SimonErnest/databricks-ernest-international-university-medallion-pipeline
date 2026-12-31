-- ============================================================================
-- 04_university_semantic_metrics.sql
-- Unity Catalog Metric View & BI Scorecard View
-- ============================================================================

CREATE OR REPLACE VIEW workspace.university_gold.academic_finance_metrics
WITH METRICS
LANGUAGE YAML
AS $$
  version: 0.1
  source: workspace.university_silver.fact_enrollments_tuition
  dimensions:
    - name: Billing Month
      expr: billing_month
    - name: Fiscal Year
      expr: fiscal_year
    - name: Academic Semester
      expr: academic_semester
    - name: Degree Level
      expr: degree_level
    - name: Department Name
      expr: department_name
    - name: Department Head
      expr: department_head_name
    - name: Lead Lecturer
      expr: lead_lecturer_name
    - name: Course Title
      expr: course_title
    - name: Payment Status
      expr: payment_status
    - name: Student Country
      expr: student_country
  measures:
    - name: Total Fees Billed
      expr: SUM(fees_billed_usd)
    - name: Total Fees Paid
      expr: SUM(fees_paid_usd)
    - name: Total Balance Due
      expr: SUM(balance_due_usd)
    - name: Fee Collection Rate
      expr: (SUM(fees_paid_usd) / NULLIF(SUM(fees_billed_usd), 0)) * 100
    - name: Total Enrollments
      expr: COUNT(enrollment_tx_id)
    - name: Unique Students
      expr: COUNT(DISTINCT student_id)
    - name: Students Owing Balance
      expr: COUNT(DISTINCT CASE WHEN balance_due_usd > 0 THEN student_id END)
$$;

-- Executive Department & Degree Scorecard View for AI/BI Dashboard Tables
CREATE OR REPLACE VIEW workspace.university_gold.vw_bi_university_scorecard AS
SELECT
  department_name,
  department_head_name,
  degree_level,
  COUNT(DISTINCT course_id) AS active_courses,
  COUNT(DISTINCT student_id) AS total_students,
  SUM(fees_billed_usd) AS fees_billed_usd,
  SUM(fees_paid_usd) AS fees_paid_usd,
  SUM(balance_due_usd) AS balance_due_usd,
  ROUND((SUM(fees_paid_usd) / NULLIF(SUM(fees_billed_usd), 0)) * 100, 2) AS collection_rate_pct
FROM workspace.university_silver.fact_enrollments_tuition
GROUP BY ALL;
