# 01. Data Validation

**Goal:** Before any analysis, confirm that the data loaded into BigQuery is complete, that keys are clean, and that headline KPIs reconcile to the independent calculation made when the dataset was generated.

**Script:** [`sql/01_data_validation.sql`](../sql/01_data_validation.sql) | **Reporting date:** 31-Dec-2025 | **Data:** synthetic, TZS

---

## Q1. Did every table load completely?

```sql
SELECT 'customers' AS table_name, COUNT(*) AS n FROM `credit-risk-loan-portfolio.credit_risk.customers`
UNION ALL SELECT 'loan_applications', COUNT(*) FROM `credit-risk-loan-portfolio.credit_risk.loan_applications`
UNION ALL SELECT 'loan_accounts', COUNT(*) FROM `credit-risk-loan-portfolio.credit_risk.loan_accounts`
UNION ALL SELECT 'repayment_transactions', COUNT(*) FROM `credit-risk-loan-portfolio.credit_risk.repayment_transactions`
UNION ALL SELECT 'loan_recovery', COUNT(*) FROM `credit-risk-loan-portfolio.credit_risk.loan_recovery`
UNION ALL SELECT 'branches', COUNT(*) FROM `credit-risk-loan-portfolio.credit_risk.branches`
UNION ALL SELECT 'loan_loss_assumptions', COUNT(*) FROM `credit-risk-loan-portfolio.credit_risk.loan_loss_assumptions`
UNION ALL SELECT 'loan_monthly_snapshot', COUNT(*) FROM `credit-risk-loan-portfolio.credit_risk.loan_monthly_snapshot`
UNION ALL SELECT 'data_exceptions_log', COUNT(*) FROM `credit-risk-loan-portfolio.credit_risk.data_exceptions_log`;
```

**Result**

![Row counts]
<img width="1005" height="610" alt="01_row_counts" src="https://github.com/user-attachments/assets/cc38df3c-c3e5-4d77-8195-01575c76f5b4" />


**Insight:** All 9 tables match the expected row counts exactly (12,500 customers, 23,826 applications, 17,804 loans, 257,549 repayments, 1,964 recoveries, 30 branches, 86,301 loss assumptions, 296,100 monthly snapshots, 360 logged exceptions). Nothing was truncated during upload. The first attempt at loading the exceptions log had 361 rows because the header was read as data; it was corrected before analysis.

**Recommendation:** Always reconcile row counts against the source before analysis. A silent load error (a header read as data, a truncated file) would distort every KPI downstream.

---

## Q2. Do the headline portfolio KPIs reconcile?

```sql
SELECT
  COUNT(*) AS on_book_loans,
  ROUND(SUM(Principal_Outstanding) / 1e9, 2) AS principal_outstanding_tzs_bn,
  ROUND(SAFE_DIVIDE(SUM(IF(Days_Past_Due >= 30, Principal_Outstanding, 0)),
                    SUM(Principal_Outstanding)) * 100, 2) AS par30_pct,
  ROUND(SAFE_DIVIDE(SUM(IF(Days_Past_Due >= 90, Principal_Outstanding, 0)),
                    SUM(Principal_Outstanding)) * 100, 2) AS par90_pct,
  ROUND(SAFE_DIVIDE(SUM(IF(Loan_Status = 'Defaulted', Total_Outstanding_Balance, 0)),
                    SUM(Total_Outstanding_Balance)) * 100, 2) AS npl_ratio_pct
FROM `credit-risk-loan-portfolio.credit_risk.loan_accounts`
WHERE Loan_Status IN ('Active', 'Delinquent', 'Defaulted');
```

**Result**

![Headline KPIs]
<img width="945" height="552" alt="01_headline_kpis" src="https://github.com/user-attachments/assets/63ab5ff2-ecd5-4d04-a8f8-875a75e86807" />


**Insight:** 10,282 loans are on the books with TZS 72.40bn of principal outstanding. PAR30 is 5.25%, PAR90 is 4.12% and the NPL ratio is 4.21%. These match the independently computed values exactly. PAR30 is about 1.1 percentage points higher than PAR90, which is the share of the book in early-stage delinquency (30-89 days past due) that has not yet defaulted. NPL (4.21%) and PAR90 (4.12%) are close but not identical, because NPL is status-based and includes overdue interest while PAR90 is principal-based.

**Recommendation:** An NPL ratio of 4.21% is below the 5% level often used as a benchmark for acceptable asset quality, but it is close to it, and the 1.1-point gap between PAR30 and PAR90 shows a pipeline of loans that can still migrate into default. Credit monitoring should focus on the 30-89 day bucket, which is analysed next.

---

## Q3. Are primary keys unique?

```sql
SELECT 'customers' AS table_name, COUNT(*) - COUNT(DISTINCT Customer_ID) AS duplicate_keys
FROM `credit-risk-loan-portfolio.credit_risk.customers`
UNION ALL SELECT 'loan_accounts', COUNT(*) - COUNT(DISTINCT Loan_ID)
FROM `credit-risk-loan-portfolio.credit_risk.loan_accounts`
UNION ALL SELECT 'repayment_transactions', COUNT(*) - COUNT(DISTINCT Payment_ID)
FROM `credit-risk-loan-portfolio.credit_risk.repayment_transactions`;
```

**Result**

![Primary keys]
<img width="1019" height="610" alt="01_primary_keys" src="https://github.com/user-attachments/assets/af575580-37ac-4b0a-beaf-4ff803b19831" />


**Insight:** There are 0 duplicate keys in customers, loan accounts and repayment transactions. Joins on these keys will not multiply rows.

**Recommendation:** Duplicate keys inflate sums and counts silently after a JOIN, so this check should run before any analysis that joins these tables.

---

## Q4. Does every loan belong to a customer?

```sql
SELECT COUNT(*) AS orphan_loans
FROM `credit-risk-loan-portfolio.credit_risk.loan_accounts` l
LEFT JOIN `credit-risk-loan-portfolio.credit_risk.customers` c USING (Customer_ID)
WHERE c.Customer_ID IS NULL;
```

**Result**

![Orphan loans]
<img width="1019" height="610" alt="01_primary_keys" src="https://github.com/user-attachments/assets/9935db50-878f-4514-a9eb-51a095ab6fce" />


**Insight:** There are 0 orphan loans. Every loan links to a customer record, so segment analysis by customer attributes (income, employment, region) will cover the whole portfolio.

**Recommendation:** Proceed to data cleaning. The raw data contains 360 documented formatting exceptions (casing, region spelling, abbreviations, one income field), which must be fixed in clean views before any segment analysis.

---

## Conclusion
The data is complete, keys are unique, relationships are intact and the headline KPIs reconcile. The dataset is fit for analysis once formatting exceptions are cleaned (next step: `sql/02_data_cleaning.sql`).
