-- 05_vintage_drivers.sql
-- Did credit policy / loan mix change for the weak vintages (2023-Q3 to 2024-Q2)?

-- Query 1: origination mix by vintage
SELECT
  DATE_TRUNC(l.Loan_Origination_Date, QUARTER) AS vintage_quarter,
  COUNT(*) AS loans,
  ROUND(AVG(c.Credit_Score), 0) AS avg_credit_score,
  ROUND(AVG(a.Debt_To_Income_Ratio), 2) AS avg_dti,
  ROUND(100 * AVG(IF(a.Risk_Category IN ('High', 'Very High'), 1, 0)), 1) AS high_risk_pct,
  ROUND(AVG(l.Annual_Interest_Rate), 2) AS avg_rate_pct,
  ROUND(100 * AVG(IF(l.Loan_Product = 'Agriculture Loan', 1, 0)), 1) AS agriculture_pct,
  ROUND(100 * AVG(IF(l.Loan_Product = 'SME Working Capital Loan', 1, 0)), 1) AS sme_pct,
  ROUND(AVG(l.Original_Loan_Amount) / 1e6, 2) AS avg_loan_tzs_m
FROM `credit-risk-loan-portfolio.credit_risk.loan_accounts_clean` l
JOIN `credit-risk-loan-portfolio.credit_risk.loan_applications_clean` a
  ON l.Application_ID = a.Application_ID
JOIN `credit-risk-loan-portfolio.credit_risk.customers_clean` c
  ON l.Customer_ID = c.Customer_ID
GROUP BY vintage_quarter
ORDER BY vintage_quarter;

-- Query 2: approval rate by application quarter
SELECT
  DATE_TRUNC(Application_Date, QUARTER) AS application_quarter,
  COUNTIF(Application_Status != 'Pending') AS decided_applications,
  ROUND(100 * SAFE_DIVIDE(COUNTIF(Application_Status = 'Approved'),
                          COUNTIF(Application_Status != 'Pending')), 1) AS approval_rate_pct
FROM `credit-risk-loan-portfolio.credit_risk.loan_applications_clean`
GROUP BY application_quarter
ORDER BY application_quarter;
