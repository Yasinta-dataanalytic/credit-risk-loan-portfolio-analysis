-- =====================================================================
-- 02_data_cleaning.sql
-- Purpose: Fix documented formatting exceptions via clean VIEWS.
-- Raw tables are never modified. Exceptions are listed in data_exceptions_log (360 rows).
-- Method: text columns with casing/whitespace variants are mapped to the most
-- frequent spelling of the same value (case-insensitive, trimmed), so legitimate
-- values such as "IT Officer" or "Events and Celebrations" are preserved.
-- =====================================================================

-- customers_clean: gender, region, occupation, annual income
CREATE OR REPLACE VIEW `credit-risk-loan-portfolio.credit_risk.customers_clean` AS
WITH occ_counts AS (
  SELECT TRIM(Occupation) AS v, COUNT(*) AS n
  FROM `credit-risk-loan-portfolio.credit_risk.customers`
  GROUP BY v
),
occ_canon AS (
  SELECT LOWER(v) AS k, ARRAY_AGG(v ORDER BY n DESC LIMIT 1)[OFFSET(0)] AS canonical
  FROM occ_counts
  GROUP BY k
)
SELECT c.* REPLACE (
  CASE UPPER(TRIM(c.Gender)) WHEN 'M' THEN 'Male' WHEN 'F' THEN 'Female' ELSE INITCAP(TRIM(c.Gender)) END AS Gender,
  CASE WHEN UPPER(TRIM(c.Residential_Region)) IN ('DSM', 'DAR ES SALAAM') THEN 'Dar es Salaam'
       ELSE INITCAP(TRIM(c.Residential_Region)) END AS Residential_Region,
  o.canonical AS Occupation,
  c.Monthly_Income * 12 AS Annual_Income
)
FROM `credit-risk-loan-portfolio.credit_risk.customers` c
LEFT JOIN occ_canon o ON LOWER(TRIM(c.Occupation)) = o.k;

-- loan_applications_clean: loan purpose casing, rejection reason label
CREATE OR REPLACE VIEW `credit-risk-loan-portfolio.credit_risk.loan_applications_clean` AS
WITH purpose_counts AS (
  SELECT TRIM(Loan_Purpose) AS v, COUNT(*) AS n
  FROM `credit-risk-loan-portfolio.credit_risk.loan_applications`
  GROUP BY v
),
purpose_canon AS (
  SELECT LOWER(v) AS k, ARRAY_AGG(v ORDER BY n DESC LIMIT 1)[OFFSET(0)] AS canonical
  FROM purpose_counts
  GROUP BY k
)
SELECT a.* REPLACE (
  p.canonical AS Loan_Purpose,
  CASE WHEN TRIM(a.Rejection_Reason) = 'High DTI' THEN 'High Debt-to-Income Ratio'
       ELSE TRIM(a.Rejection_Reason) END AS Rejection_Reason
)
FROM `credit-risk-loan-portfolio.credit_risk.loan_applications` a
LEFT JOIN purpose_canon p ON LOWER(TRIM(a.Loan_Purpose)) = p.k;

-- loan_accounts_clean: collateral type casing
CREATE OR REPLACE VIEW `credit-risk-loan-portfolio.credit_risk.loan_accounts_clean` AS
SELECT * REPLACE (
  CASE WHEN LOWER(TRIM(Collateral_Type)) = 'vehicle' THEN 'Vehicle'
       ELSE TRIM(Collateral_Type) END AS Collateral_Type
)
FROM `credit-risk-loan-portfolio.credit_risk.loan_accounts`;

-- repayment_transactions_clean: payment method labels and casing
CREATE OR REPLACE VIEW `credit-risk-loan-portfolio.credit_risk.repayment_transactions_clean` AS
SELECT * REPLACE (
  CASE UPPER(TRIM(Payment_Method))
    WHEN 'BANK TRF' THEN 'Bank Transfer'
    WHEN 'BANK TRANSFER' THEN 'Bank Transfer'
    WHEN 'MOBILE MONEY' THEN 'Mobile Money'
    ELSE TRIM(Payment_Method) END AS Payment_Method
)
FROM `credit-risk-loan-portfolio.credit_risk.repayment_transactions`;
