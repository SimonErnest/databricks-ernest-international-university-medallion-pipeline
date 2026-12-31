# Ernest International University — Academic & Tuition Lakehouse Pipeline

An end-to-end **Databricks SQL Medallion Architecture** data engineering and analytics project modeled for **Ernest International University**. The pipeline ingests, transforms, and governs **36 months (Jan 2024 – Dec 2026)** of student enrollments, faculty leadership, academic programs, and tuition fee collections into an **AI/BI Executive Dashboard** and a natural-language **Databricks Genie Space**.

---

## Business Scope & Data Model

* **36-Month Longitudinal Coverage:** 9,000 enrollment and tuition billing records spanning 6 academic semesters (`2024-S1` through `2026-S2`).
* **90 Academic Courses:** Multi-tier curriculum covering **Diploma** (20 courses), **Undergraduate** (35 courses), **Master's** (23 courses), and **PhD** (12 courses) programs across 6 faculties.
* **Faculty & Department Leadership:** 30 lecturers, including **6 Department Heads** (`is_dept_head = TRUE`) who both teach courses and oversee departmental academic and financial performance.
* **Tuition Receivables & Balances:** Tracks `fees_billed_usd`, `fees_paid_usd`, and `balance_due_usd` to identify partial-payment accounts, overdue balances, and student debt recovery rates.

---

## Architecture Diagram

```mermaid
flowchart LR
    subgraph Bronze ["1. Bronze Layer (university_bronze)"]
        direction TB
        B1[("raw_lecturers")]
        B2[("raw_courses")]
        B3[("raw_student_enrollments")]
    end

    subgraph Silver ["2. Silver Layer (university_silver)"]
        direction TB
        S1[("dim_lecturers")]
        S2[("dim_courses")]
        S3[("fact_enrollments_tuition")]
        S1 --> S2
        S2 --> S3
    end

    subgraph Gold ["3. Gold Layer (university_gold)"]
        direction TB
        G1[("gold_monthly_tuition_summary")]
        G2[("gold_course_lecturer_performance")]
        G3[("gold_student_balances_owing")]
    end

    subgraph Semantic ["4. Semantic & Consumption Layer"]
        direction TB
        M1{{"academic_finance_metrics<br/>(Unity Catalog Metric View)"}}
        M2(["vw_bi_university_scorecard"])
        C1["AI/BI Executive Dashboard"]
        C2["Databricks Genie Space"]
        M1 --> C1
        M2 --> C1
        M1 --> C2
    end

    B1 --> S1
    B2 --> S2
    B3 --> S3

    S3 --> G1
    S2 --> G2
    S3 --> G2
    S3 --> G3

    S3 --> M1
    S3 --> M2
    G3 --> C1
    G2 --> C2
    G3 --> C2
```

---

## Repository Structure

| File | Layer | Description |
| :--- | :--- | :--- |
| `01_bronze_university_ingestion.sql` | **Bronze** | Creates `university_bronze`, `university_silver`, and `university_gold` schemas and generates 36 months of raw faculty, 90-course catalog, and student tuition ledger records. |
| `02_silver_university_star_schema.sql` | **Silver** | Cleanses and models data into a Star Schema (`dim_lecturers`, `dim_courses`, `fact_enrollments_tuition`) with exact billed, paid, and balance-due calculations. |
| `03_gold_university_marts.sql` | **Gold** | Builds aggregated business marts for 36-month financial trends, course/lecturer performance, and a student balance-owing watchlist. |
| `04_university_semantic_metrics.sql` | **Semantic / BI** | Defines the governed Unity Catalog Metric View (`academic_finance_metrics`) and BI scorecard view powering the dashboard and Genie space. |

---

## AI/BI Dashboard & Databricks Genie

### Executive AI/BI Dashboard
* **KPI Counters:** Total Fees Billed, Total Fees Paid, Total Balance Due, Fee Collection Rate (%), and Unique Enrolled Students.
* **36-Month Tuition Trend:** Monthly comparison of tuition collected vs. unpaid balances across `2024–2026`.
* **Degree Level Breakdown:** Revenue and outstanding receivables segmented by Diploma, Undergraduate, Master's, and PhD programs.
* **Department Head & Student Watchlist Tables:** Tracks collection performance by Department Head alongside top student accounts with outstanding balances.


<img width="1152" height="655" alt="P041" src="https://github.com/user-attachments/assets/a8c994cc-c384-4845-8620-6a45bb60a958" />
<img width="1488" height="707" alt="P042" src="https://github.com/user-attachments/assets/51602302-0d09-4ff7-9c99-b28326b80cb7" />
<img width="1482" height="706" alt="P043" src="https://github.com/user-attachments/assets/35f3618e-05f8-461e-a9db-2c8de41a20e1" />


### Self-Service Analytics with Databricks Genie
Connected to `academic_finance_metrics`, `gold_course_lecturer_performance`, and `gold_student_balances_owing` to answer natural-language questions such as:
* *"What is the total fees paid vs. balance due by degree level across all 36 months?"*
* *"Which Department Head oversees the department with the highest outstanding student balance?"*
* *"List the top 10 PhD and Master's courses by total tuition collected."*

<img width="765" height="628" alt="GP041" src="https://github.com/user-attachments/assets/55ad1deb-7bbd-4f93-9b76-0c0db038aa76" />
<img width="1111" height="442" alt="GP042" src="https://github.com/user-attachments/assets/52960686-1fcb-4714-a91b-17f096f0da1f" />
<img width="780" height="597" alt="GP043" src="https://github.com/user-attachments/assets/6d20f017-7420-4cda-8552-567b59ad401a" />
<img width="748" height="565" alt="GP044" src="https://github.com/user-attachments/assets/547a1978-0069-47bf-9eab-5b9fc90cb600" />





