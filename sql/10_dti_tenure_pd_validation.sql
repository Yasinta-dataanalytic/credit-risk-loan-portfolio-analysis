-- 10_dti_tenure_pd_validation.sql
-- DTI analysis, loan tenure analysis and PD validation (BigQuery).
-- Default within 12 months of origination (MOB12) uses loans originated up to 2024-12-31,
-- so that every loan has had 12 months to default (n = 13,038).

-- =====================================================================
-- PART A. DTI ANALYSIS
-- =====================================================================

-- Query 1: default rate by DTI band
-- DTI = (existing monthly debt payments + new instalment) / monthly income, recorded at application.
WITH m12 AS (
  SELECT Loan_ID, MAX(Ever_Default_Flag) AS default_12m
  FROM `credit-risk-loan-portfolio.credit_risk.loan_monthly_snapshot_clean`
  WHERE Months_On_Book <= 12
  GROUP BY Loan_ID
)
SELECT
  CASE
    WHEN a.Debt_To_Income_Ratio <= 0.20 THEN '1. under 20%'
    WHEN a.Debt_To_Income_Ratio <= 0.30 THEN '2. 20-30%'
    WHEN a.Debt_To_Income_Ratio <= 0.40 THEN '3. 30-40%'
    WHEN a.Debt_To_Income_Ratio <= 0.45 THEN '4. 40-45%'
    WHEN a.Debt_To_Income_Ratio <= 0.50 THEN '5. 45-50%'
    ELSE '6. 50-55%'
  END AS dti_band,
  COUNT(*) AS loans,
  SUM(m.default_12m) AS defaults_12m,
  ROUND(100 * SAFE_DIVIDE(SUM(m.default_12m), COUNT(*)), 2) AS default_rate_12m_pct,
  COUNTIF(l.Default_Date IS NOT NULL) AS defaults_to_date,
  ROUND(AVG(l.Original_Loan_Amount) / 1e6, 2) AS avg_loan_tzs_m,
  ROUND(AVG(l.Annual_Interest_Rate), 2) AS avg_rate_pct,
  ROUND(AVG(l.Loan_Tenure_Months), 1) AS avg_tenure_months
FROM `credit-risk-loan-portfolio.credit_risk.loan_accounts_clean` l
JOIN `credit-risk-loan-portfolio.credit_risk.loan_applications_clean` a ON l.Application_ID = a.Application_ID
JOIN m12 m ON l.Loan_ID = m.Loan_ID
WHERE l.Loan_Origination_Date <= DATE '2024-12-31'
GROUP BY dti_band
ORDER BY dti_band;

-- Query 2: DTI x credit score (does DTI add information beyond the score?)
WITH m12 AS (
  SELECT Loan_ID, MAX(Ever_Default_Flag) AS default_12m
  FROM `credit-risk-loan-portfolio.credit_risk.loan_monthly_snapshot_clean`
  WHERE Months_On_Book <= 12
  GROUP BY Loan_ID
)
SELECT
  CASE
    WHEN a.Debt_To_Income_Ratio <= 0.20 THEN '1. under 20%'
    WHEN a.Debt_To_Income_Ratio <= 0.30 THEN '2. 20-30%'
    WHEN a.Debt_To_Income_Ratio <= 0.40 THEN '3. 30-40%'
    WHEN a.Debt_To_Income_Ratio <= 0.45 THEN '4. 40-45%'
    WHEN a.Debt_To_Income_Ratio <= 0.50 THEN '5. 45-50%'
    ELSE '6. 50-55%'
  END AS dti_band,
  CASE
    WHEN c.Credit_Score < 500 THEN 'a. under 500'
    WHEN c.Credit_Score < 600 THEN 'b. 500-599'
    WHEN c.Credit_Score < 700 THEN 'c. 600-699'
    ELSE 'd. 700+'
  END AS score_band,
  COUNT(*) AS loans,
  SUM(m.default_12m) AS defaults_12m,
  ROUND(100 * SAFE_DIVIDE(SUM(m.default_12m), COUNT(*)), 1) AS default_rate_12m_pct
FROM `credit-risk-loan-portfolio.credit_risk.loan_accounts_clean` l
JOIN `credit-risk-loan-portfolio.credit_risk.loan_applications_clean` a ON l.Application_ID = a.Application_ID
JOIN `credit-risk-loan-portfolio.credit_risk.customers_clean` c ON l.Customer_ID = c.Customer_ID
JOIN m12 m ON l.Loan_ID = m.Loan_ID
WHERE l.Loan_Origination_Date <= DATE '2024-12-31'
GROUP BY dti_band, score_band
ORDER BY dti_band, score_band;

-- Query 3: how DTI is used at approval (decided applications only)
SELECT
  CASE
    WHEN Debt_To_Income_Ratio <= 0.20 THEN '1. under 20%'
    WHEN Debt_To_Income_Ratio <= 0.30 THEN '2. 20-30%'
    WHEN Debt_To_Income_Ratio <= 0.40 THEN '3. 30-40%'
    WHEN Debt_To_Income_Ratio <= 0.45 THEN '4. 40-45%'
    WHEN Debt_To_Income_Ratio <= 0.50 THEN '5. 45-50%'
    WHEN Debt_To_Income_Ratio <= 0.55 THEN '6. 50-55%'
    WHEN Debt_To_Income_Ratio <= 0.60 THEN '7. 55-60%'
    WHEN Debt_To_Income_Ratio <= 0.70 THEN '8. 60-70%'
    ELSE '9. 70%+'
  END AS dti_band,
  COUNT(*) AS decided_applications,
  COUNTIF(Application_Status = 'Approved') AS approved,
  ROUND(100 * SAFE_DIVIDE(COUNTIF(Application_Status = 'Approved'), COUNT(*)), 1) AS approval_rate_pct
FROM `credit-risk-loan-portfolio.credit_risk.loan_applications_clean`
WHERE Application_Status IN ('Approved', 'Rejected')
GROUP BY dti_band
ORDER BY dti_band;

-- =====================================================================
-- PART B. LOAN TENURE ANALYSIS
-- =====================================================================

-- Query 4: risk, instalment burden and contractual interest by tenure band
-- Instalment / income = Monthly_Installment / Monthly_Income.
-- Contractual interest % of principal = (Monthly_Installment * Tenure - Principal) / Principal.
WITH m12 AS (
  SELECT Loan_ID, MAX(Ever_Default_Flag) AS default_12m
  FROM `credit-risk-loan-portfolio.credit_risk.loan_monthly_snapshot_clean`
  WHERE Months_On_Book <= 12
  GROUP BY Loan_ID
)
SELECT
  CASE
    WHEN l.Loan_Tenure_Months <= 6  THEN '1. up to 6'
    WHEN l.Loan_Tenure_Months <= 12 THEN '2. 7-12'
    WHEN l.Loan_Tenure_Months <= 24 THEN '3. 13-24'
    WHEN l.Loan_Tenure_Months <= 36 THEN '4. 25-36'
    WHEN l.Loan_Tenure_Months <= 60 THEN '5. 37-60'
    ELSE '6. over 60'
  END AS tenure_band,
  COUNT(*) AS loans,
  ROUND(AVG(l.Original_Loan_Amount) / 1e6, 2) AS avg_loan_tzs_m,
  ROUND(AVG(l.Annual_Interest_Rate), 2) AS avg_rate_pct,
  ROUND(AVG(l.Monthly_Installment), 0) AS avg_monthly_instalment,
  ROUND(100 * AVG(SAFE_DIVIDE(l.Monthly_Installment, c.Monthly_Income)), 1) AS avg_instalment_to_income_pct,
  ROUND(100 * AVG(SAFE_DIVIDE(l.Monthly_Installment * l.Loan_Tenure_Months - l.Original_Loan_Amount, l.Original_Loan_Amount)), 1) AS contractual_interest_pct_of_principal,
  SUM(m.default_12m) AS defaults_12m,
  ROUND(100 * SAFE_DIVIDE(SUM(m.default_12m), COUNT(*)), 2) AS default_rate_12m_pct
FROM `credit-risk-loan-portfolio.credit_risk.loan_accounts_clean` l
JOIN `credit-risk-loan-portfolio.credit_risk.customers_clean` c ON l.Customer_ID = c.Customer_ID
JOIN m12 m ON l.Loan_ID = m.Loan_ID
WHERE l.Loan_Origination_Date <= DATE '2024-12-31'
GROUP BY tenure_band
ORDER BY tenure_band;

-- Query 5: interest collected against credit loss, matured loans only (maturity on or before 2025-12-31)
-- Credit loss = write-offs + balance of loans still in default.
WITH interest AS (
  SELECT Loan_ID, SUM(Interest_Paid) AS interest_paid
  FROM `credit-risk-loan-portfolio.credit_risk.repayment_transactions_clean`
  GROUP BY Loan_ID
)
SELECT
  CASE
    WHEN l.Loan_Tenure_Months <= 6  THEN '1. up to 6'
    WHEN l.Loan_Tenure_Months <= 12 THEN '2. 7-12'
    WHEN l.Loan_Tenure_Months <= 24 THEN '3. 13-24'
    ELSE '4. 25-36'
  END AS tenure_band,
  COUNT(*) AS matured_loans,
  ROUND(SUM(l.Original_Loan_Amount) / 1e6, 1) AS originated_tzs_m,
  ROUND(SUM(COALESCE(i.interest_paid, 0)) / 1e6, 1) AS interest_collected_tzs_m,
  ROUND(SUM(l.Write_Off_Amount + IF(l.Loan_Status = 'Defaulted', l.Total_Outstanding_Balance, 0)) / 1e6, 1) AS credit_loss_tzs_m,
  COUNTIF(l.Default_Date IS NOT NULL) AS defaulted_loans,
  ROUND(100 * SAFE_DIVIDE(SUM(COALESCE(i.interest_paid, 0)), SUM(l.Original_Loan_Amount)), 1) AS interest_pct_of_principal,
  ROUND(100 * SAFE_DIVIDE(SUM(l.Write_Off_Amount + IF(l.Loan_Status = 'Defaulted', l.Total_Outstanding_Balance, 0)), SUM(l.Original_Loan_Amount)), 1) AS loss_pct_of_principal
FROM `credit-risk-loan-portfolio.credit_risk.loan_accounts_clean` l
LEFT JOIN interest i ON l.Loan_ID = i.Loan_ID
WHERE l.Loan_Maturity_Date <= DATE '2025-12-31'
GROUP BY tenure_band
ORDER BY tenure_band;

-- =====================================================================
-- PART C. PD VALIDATION
-- =====================================================================

-- Query 6: 12-month PD split by remaining term (the denominator fix)
-- loan-month = one snapshot row of one loan. Remaining term = Loan_Tenure_Months - Months_On_Book.
-- Do NOT filter on "12 forward rows exist": defaulted loans keep producing rows after maturity and repaid
-- loans do not, so that filter selects on the outcome.
WITH lm AS (
  SELECT
    s.Loan_ID,
    s.Snapshot_Date,
    s.DPD_Bucket,
    l.Loan_Product,
    l.Loan_Tenure_Months - s.Months_On_Book AS remaining_months,
    MAX(s.Default_Flag) OVER (
      PARTITION BY s.Loan_ID ORDER BY s.Snapshot_Date
      ROWS BETWEEN 1 FOLLOWING AND 12 FOLLOWING
    ) AS default_next_12m,
    s.Loan_Status_At_Snapshot
  FROM `credit-risk-loan-portfolio.credit_risk.loan_monthly_snapshot_clean` s
  JOIN `credit-risk-loan-portfolio.credit_risk.loan_accounts_clean` l ON s.Loan_ID = l.Loan_ID
)
SELECT
  IF(DPD_Bucket = 'Current', Loan_Product, DPD_Bucket) AS segment,
  IF(remaining_months >= 12, '12+ months', 'under 12 months') AS remaining_term,
  COUNT(*) AS loan_months,
  SUM(COALESCE(default_next_12m, 0)) AS defaults_next_12m,
  ROUND(100 * SAFE_DIVIDE(SUM(COALESCE(default_next_12m, 0)), COUNT(*)), 2) AS pd_12m_pct
FROM lm
WHERE Snapshot_Date <= DATE '2024-12-31'
  AND Loan_Status_At_Snapshot IN ('Active', 'Delinquent')
  AND DPD_Bucket <> '90+'
GROUP BY segment, remaining_term
ORDER BY segment, remaining_term;

-- Query 7: share of the book (31 Dec 2025 balance) with under 12 months remaining, by segment.
-- These are the weights used to blend the two PDs from Query 6.
SELECT
  IF(s.DPD_Bucket = 'Current', l.Loan_Product, s.DPD_Bucket) AS segment,
  ROUND(SUM(IF(l.Loan_Tenure_Months - s.Months_On_Book >= 12, s.Total_Outstanding_Balance, 0)) / 1e6, 1) AS balance_12plus_tzs_m,
  ROUND(SUM(IF(l.Loan_Tenure_Months - s.Months_On_Book < 12, s.Total_Outstanding_Balance, 0)) / 1e6, 1) AS balance_under12_tzs_m,
  ROUND(100 * SAFE_DIVIDE(SUM(IF(l.Loan_Tenure_Months - s.Months_On_Book < 12, s.Total_Outstanding_Balance, 0)), SUM(s.Total_Outstanding_Balance)), 1) AS pct_balance_under_12
FROM `credit-risk-loan-portfolio.credit_risk.loan_monthly_snapshot_clean` s
JOIN `credit-risk-loan-portfolio.credit_risk.loan_accounts_clean` l ON s.Loan_ID = l.Loan_ID
WHERE s.Snapshot_Date = DATE '2025-12-31'
  AND s.Loan_Status_At_Snapshot IN ('Active', 'Delinquent', 'Defaulted')
  AND s.DPD_Bucket <> '90+'
GROUP BY segment
ORDER BY segment;
