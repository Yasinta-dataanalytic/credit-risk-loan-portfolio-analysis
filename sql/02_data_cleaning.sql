-- =====================================================================
-- 02_data_cleaning.sql
-- Purpose: Fix documented formatting exceptions via clean VIEWS.
-- Raw tables are never modified. Exceptions are listed in data_exceptions_log (360 rows).
-- =====================================================================

CREATE OR REPLACE VIEW `credit-risk-loan-portfolio.credit_risk.customers_clean` AS
SELECT * REPLACE (
  CASE UPPER(TRIM(Gender)) WHEN 'M' THEN 'Male' WHEN 'F' THEN 'Female' ELSE INITCAP(TRIM(Gender)) END AS Gender,
  CASE WHEN UPPER(TRIM(Residential_Region)) IN ('DSM','DAR ES SALAAM') THEN 'Dar es Salaam'
       ELSE INITCAP(TRIM(Residential_Region)) END AS Residential_Region,
  INITCAP(TRIM(Occupation)) AS Occupation,
  Monthly_Income * 12 AS Annual_Income
)
FROM `credit-risk-loan-portfolio.credit_risk.customers`;

CREATE OR REPLACE VIEW `credit-risk-loan-portfolio.credit_risk.loan_applications_clean` AS
SELECT * REPLACE (
  CASE WHEN TRIM(Rejection_Reason) = 'High DTI' THEN 'High Debt-to-Income Ratio'
       ELSE TRIM(Rejection_Reason) END AS Rejection_Reason
)
FROM `credit-risk-loan-portfolio.credit_risk.loan_applications`;

CREATE OR REPLACE VIEW `credit-risk-loan-portfolio.credit_risk.loan_accounts_clean` AS
SELECT * REPLACE (
  CASE WHEN LOWER(TRIM(Collateral_Type)) = 'vehicle' THEN 'Vehicle'
       ELSE TRIM(Collateral_Type) END AS Collateral_Type
)
FROM `credit-risk-loan-portfolio.credit_risk.loan_accounts`;

CREATE OR REPLACE VIEW `credit-risk-loan-portfolio.credit_risk.repayment_transactions_clean` AS
SELECT * REPLACE (
  CASE UPPER(TRIM(Payment_Method))
    WHEN 'BANK TRF' THEN 'Bank Transfer'
    WHEN 'BANK TRANSFER' THEN 'Bank Transfer'
    WHEN 'MOBILE MONEY' THEN 'Mobile Money'
    ELSE TRIM(Payment_Method) END AS Payment_Method
)
FROM `credit-risk-loan-portfolio.credit_risk.repayment_transactions`;
