# 02. Data Cleaning

**Goal:** Find and fix the formatting inconsistencies in the raw data without ever modifying the raw tables. Cleaning is done in SQL **views** (`*_clean`), and every later analysis reads from those views.

**Script:** [`sql/02_data_cleaning.sql`](../sql/02_data_cleaning.sql) | **Raw data:** [`data/`](../data) | **Exceptions documented in:** `99_data_exceptions_log.csv` (360 rows)

---

## Q1. Which categorical columns contain inconsistent values?

```sql
SELECT 'Gender' AS column_name, Gender AS value, COUNT(*) AS n
FROM `credit-risk-loan-portfolio.credit_risk.customers` GROUP BY 2
UNION ALL
SELECT 'Residential_Region', Residential_Region, COUNT(*)
FROM `credit-risk-loan-portfolio.credit_risk.customers` GROUP BY 2
UNION ALL
SELECT 'Collateral_Type', Collateral_Type, COUNT(*)
FROM `credit-risk-loan-portfolio.credit_risk.loan_accounts` GROUP BY 2
UNION ALL
SELECT 'Payment_Method', Payment_Method, COUNT(*)
FROM `credit-risk-loan-portfolio.credit_risk.repayment_transactions` GROUP BY 2
UNION ALL
SELECT 'Rejection_Reason', Rejection_Reason, COUNT(*)
FROM `credit-risk-loan-portfolio.credit_risk.loan_applications` GROUP BY 2
ORDER BY column_name, value;
```

**Result**

<img width="1919" height="911" alt="02_eda_categories_1" src="https://github.com/user-attachments/assets/3c5e04dc-b3e6-4d7b-b5d5-8b068d2121e5" />

<img width="1918" height="990" alt="02_eda_categories_2" src="https://github.com/user-attachments/assets/17914912-31a7-4468-a653-f942e3eabaec" />

<img width="1869" height="964" alt="02_eda_categories_3" src="https://github.com/user-attachments/assets/3a153972-f2f4-4f4a-829a-007d1c34c99f" />

**Insight:** The same category appears under several spellings. Gender uses `M` and `F` next to `Male` and `Female`; Collateral_Type has `vehicle` next to `Vehicle`; Payment_Method has `Bank Trf`, `MOBILE MONEY`, `Mobile money` and `mobile money` next to the standard labels; Rejection_Reason has `High DTI` next to `High Debt-to-Income Ratio`; and Dar es Salaam is spelled `DSM`, `Dar Es Salaam` and `dar es salaam`. Left alone, a GROUP BY would split one category into several rows and understate each one.

The NULLs in Payment_Method (3,694) and Rejection_Reason (17,975) are legitimate: they belong to missed instalments and to applications that were not rejected, so they are left unchanged.

**Recommendation:** Profile every categorical column before grouping on it. In a real bank these errors should also be prevented at source, using drop-down lists and reference tables at data capture.

---

## Q2. How many records were affected, and are they fixed?

Cleaning views were created for customers, loan applications, loan accounts and repayment transactions:
<img width="1423" height="810" alt="02_views_created" src="https://github.com/user-attachments/assets/d988b523-3b34-480b-81dd-cbdf9912a0a0" />


```sql
SELECT 'Gender not Male/Female' AS issue,
  (SELECT COUNT(*) FROM `credit-risk-loan-portfolio.credit_risk.customers` WHERE Gender NOT IN ('Male','Female')) AS raw_rows,
  (SELECT COUNT(*) FROM `credit-risk-loan-portfolio.credit_risk.customers_clean` WHERE Gender NOT IN ('Male','Female')) AS clean_rows
UNION ALL SELECT 'Region DSM / Dar Es Salaam',
  (SELECT COUNT(*) FROM `credit-risk-loan-portfolio.credit_risk.customers` WHERE Residential_Region IN ('DSM','Dar Es Salaam')),
  (SELECT COUNT(*) FROM `credit-risk-loan-portfolio.credit_risk.customers_clean` WHERE Residential_Region IN ('DSM','Dar Es Salaam'))
UNION ALL SELECT 'Annual_Income <> Monthly x 12',
  (SELECT COUNT(*) FROM `credit-risk-loan-portfolio.credit_risk.customers` WHERE Annual_Income <> Monthly_Income * 12),
  (SELECT COUNT(*) FROM `credit-risk-loan-portfolio.credit_risk.customers_clean` WHERE Annual_Income <> Monthly_Income * 12)
UNION ALL SELECT 'Collateral "vehicle" (lowercase)',
  (SELECT COUNT(*) FROM `credit-risk-loan-portfolio.credit_risk.loan_accounts` WHERE Collateral_Type = 'vehicle'),
  (SELECT COUNT(*) FROM `credit-risk-loan-portfolio.credit_risk.loan_accounts_clean` WHERE Collateral_Type = 'vehicle')
UNION ALL SELECT 'Payment method variants',
  (SELECT COUNT(*) FROM `credit-risk-loan-portfolio.credit_risk.repayment_transactions` WHERE Payment_Method IN ('Bank Trf','MOBILE MONEY','Mobile money','mobile money')),
  (SELECT COUNT(*) FROM `credit-risk-loan-portfolio.credit_risk.repayment_transactions_clean` WHERE Payment_Method IN ('Bank Trf','MOBILE MONEY','Mobile money','mobile money'))
UNION ALL SELECT 'Rejection reason "High DTI"',
  (SELECT COUNT(*) FROM `credit-risk-loan-portfolio.credit_risk.loan_applications` WHERE Rejection_Reason = 'High DTI'),
  (SELECT COUNT(*) FROM `credit-risk-loan-portfolio.credit_risk.loan_applications_clean` WHERE Rejection_Reason = 'High DTI');
```

**Result**

<img width="1652" height="890" alt="02_before_after_rows" src="https://github.com/user-attachments/assets/ad41a8aa-6439-4c78-96d4-15d6a4270e22" />



**Insight:** Every issue drops to **0** rows in the clean views: 25 gender abbreviations, 21 region variants (`DSM`, `Dar Es Salaam`), 20 customers whose Annual_Income had been keyed as a monthly amount, 15 lowercase collateral labels, 130 payment-method variants and 40 non-standard rejection reasons. The Annual_Income error matters most: for those 20 customers (0.16% of customers) income was understated twelve-fold, which would have distorted any income or DTI based segmentation.

**Recommendation:** Use only the `*_clean` views for all later analysis. Raw tables stay untouched so every fix is traceable and reversible.

---

## Q3. Did cleaning remove duplicate spellings without damaging valid values?

```sql
SELECT 'Occupation (distinct values)' AS check_name,
  (SELECT COUNT(DISTINCT Occupation) FROM `credit-risk-loan-portfolio.credit_risk.customers`) AS raw_values,
  (SELECT COUNT(DISTINCT Occupation) FROM `credit-risk-loan-portfolio.credit_risk.customers_clean`) AS clean_values
UNION ALL SELECT 'Loan_Purpose (distinct values)',
  (SELECT COUNT(DISTINCT Loan_Purpose) FROM `credit-risk-loan-portfolio.credit_risk.loan_applications`),
  (SELECT COUNT(DISTINCT Loan_Purpose) FROM `credit-risk-loan-portfolio.credit_risk.loan_applications_clean`)
UNION ALL SELECT 'Residential_Region (distinct values)',
  (SELECT COUNT(DISTINCT Residential_Region) FROM `credit-risk-loan-portfolio.credit_risk.customers`),
  (SELECT COUNT(DISTINCT Residential_Region) FROM `credit-risk-loan-portfolio.credit_risk.customers_clean`)
UNION ALL SELECT 'Payment_Method (distinct values)',
  (SELECT COUNT(DISTINCT Payment_Method) FROM `credit-risk-loan-portfolio.credit_risk.repayment_transactions`),
  (SELECT COUNT(DISTINCT Payment_Method) FROM `credit-risk-loan-portfolio.credit_risk.repayment_transactions_clean`);
```

**Result**
<img width="1171" height="832" alt="02_distinct_values" src="https://github.com/user-attachments/assets/91cf1f27-f321-4de2-a3b6-02c8b04c57a9" />


```sql
SELECT DISTINCT Occupation
FROM `credit-risk-loan-portfolio.credit_risk.customers_clean`
WHERE LOWER(Occupation) LIKE 'it %';
```
<img width="1509" height="838" alt="02_it_officer" src="https://github.com/user-attachments/assets/d714e7e8-e4bb-411a-a9e2-1b923fe7f0f3" />


**Insight:** The number of distinct values falls to the true number of categories: Occupation 83 to 35, Loan_Purpose 28 to 19, Residential_Region 15 to 12 (the 12 regions in the data) and Payment_Method 9 to 5 (Mobile Money, Bank Transfer, Salary Deduction, Standing Order, Cash at Branch). A second check confirms that valid values were not damaged: `IT Officer` remains `IT Officer`.

Design decision: a first version of the script used `INITCAP`, which would have turned `IT Officer` into `It Officer`. The final script maps every casing or spacing variant to the most frequent spelling of the same value, so legitimate capitalisation is preserved.

**Recommendation:** When standardising text, map variants to an observed canonical value instead of applying a blanket case rule, and always run a check on known edge cases such as acronyms.

---

## Conclusion
All 360 documented formatting exceptions are resolved in the `*_clean` views, and no valid values were altered. The dataset is ready for analysis. Next: PAR and NPL trend by month (`sql/03_par_npl_trend.sql`).
