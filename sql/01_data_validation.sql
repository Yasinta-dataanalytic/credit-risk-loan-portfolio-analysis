-- =====================================================================
-- 01_data_validation.sql
-- Project: Credit Risk & Loan Portfolio Performance Analysis
-- Purpose: Confirm tables loaded correctly and headline KPIs reconcile
-- Reporting date: 2025-12-31 | Currency: TZS | Data: synthetic
-- =====================================================================

-- 1) Row counts (expected: 12,500 / 23,826 / 17,804 / 257,549 / 1,964 / 30 / 86,301 / 296,100)
SELECT 'customers' AS table_name, COUNT(*) AS n FROM `credit-risk-loan-portfolio.credit_risk.customers`
UNION ALL SELECT 'loan_applications', COUNT(*) FROM `credit-risk-loan-portfolio.credit_risk.loan_applications`
UNION ALL SELECT 'loan_accounts', COUNT(*) FROM `credit-risk-loan-portfolio.credit_risk.loan_accounts`
UNION ALL SELECT 'repayment_transactions', COUNT(*) FROM `credit-risk-loan-portfolio.credit_risk.repayment_transactions`
UNION ALL SELECT 'loan_recovery', COUNT(*) FROM `credit-risk-loan-portfolio.credit_risk.loan_recovery`
UNION ALL SELECT 'branches', COUNT(*) FROM `credit-risk-loan-portfolio.credit_risk.branches`
UNION ALL SELECT 'loan_loss_assumptions', COUNT(*) FROM `credit-risk-loan-portfolio.credit_risk.loan_loss_assumptions`
UNION ALL SELECT 'loan_monthly_snapshot', COUNT(*) FROM `credit-risk-loan-portfolio.credit_risk.loan_monthly_snapshot`
UNION ALL SELECT 'data_exceptions_log', COUNT(*) FROM `credit-risk-loan-portfolio.credit_risk.data_exceptions_log`;

-- 2) Headline portfolio KPIs on 2025-12-31 (on-book loans only)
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

-- 3) Primary key check: duplicates should be 0 for each table
SELECT 'customers' AS table_name, COUNT(*) - COUNT(DISTINCT Customer_ID) AS duplicate_keys
FROM `credit-risk-loan-portfolio.credit_risk.customers`
UNION ALL SELECT 'loan_accounts', COUNT(*) - COUNT(DISTINCT Loan_ID)
FROM `credit-risk-loan-portfolio.credit_risk.loan_accounts`
UNION ALL SELECT 'repayment_transactions', COUNT(*) - COUNT(DISTINCT Payment_ID)
FROM `credit-risk-loan-portfolio.credit_risk.repayment_transactions`;

-- 4) Foreign key check: orphan loans (loans with no matching customer) should be 0
SELECT COUNT(*) AS orphan_loans
FROM `credit-risk-loan-portfolio.credit_risk.loan_accounts` l
LEFT JOIN `credit-risk-loan-portfolio.credit_risk.customers` c USING (Customer_ID)
WHERE c.Customer_ID IS NULL;
