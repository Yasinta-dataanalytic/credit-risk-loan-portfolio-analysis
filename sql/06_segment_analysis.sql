-- 06_segment_analysis.sql
-- Where is the risk? MOB 12 default rate by segment, weak vintages (2023-07 to 2024-06) vs other vintages.
-- Only loans originated up to 2024-12-31 are used, so every loan has 12 months of history.

-- Query 1: by product
SELECT
  Loan_Product,
  COUNT(*) AS loans,
  ROUND(100 * SAFE_DIVIDE(
    COUNTIF(DATE_DIFF(Default_Date, Loan_Origination_Date, MONTH) <= 12), COUNT(*)), 2) AS default_mob12_pct,
  ROUND(100 * SAFE_DIVIDE(
    COUNTIF(is_weak AND DATE_DIFF(Default_Date, Loan_Origination_Date, MONTH) <= 12),
    COUNTIF(is_weak)), 2) AS weak_vintages_pct,
  ROUND(100 * SAFE_DIVIDE(
    COUNTIF(NOT is_weak AND DATE_DIFF(Default_Date, Loan_Origination_Date, MONTH) <= 12),
    COUNTIF(NOT is_weak)), 2) AS other_vintages_pct,
  ROUND(100 * COUNTIF(is_weak) / SUM(COUNTIF(is_weak)) OVER (), 1) AS share_of_weak_loans_pct
FROM (
  SELECT *,
    Loan_Origination_Date BETWEEN DATE '2023-07-01' AND DATE '2024-06-30' AS is_weak
  FROM `credit-risk-loan-portfolio.credit_risk.loan_accounts_clean`
  WHERE Loan_Origination_Date <= DATE '2024-12-31'
)
GROUP BY Loan_Product
ORDER BY default_mob12_pct DESC;

-- Query 2: by region
SELECT
  c.Residential_Region,
  COUNT(*) AS loans,
  ROUND(100 * SAFE_DIVIDE(
    COUNTIF(DATE_DIFF(l.Default_Date, l.Loan_Origination_Date, MONTH) <= 12), COUNT(*)), 2) AS default_mob12_pct,
  ROUND(100 * SAFE_DIVIDE(
    COUNTIF(is_weak AND DATE_DIFF(l.Default_Date, l.Loan_Origination_Date, MONTH) <= 12),
    COUNTIF(is_weak)), 2) AS weak_vintages_pct,
  ROUND(100 * SAFE_DIVIDE(
    COUNTIF(NOT is_weak AND DATE_DIFF(l.Default_Date, l.Loan_Origination_Date, MONTH) <= 12),
    COUNTIF(NOT is_weak)), 2) AS other_vintages_pct,
  ROUND(100 * COUNTIF(is_weak) / SUM(COUNTIF(is_weak)) OVER (), 1) AS share_of_weak_loans_pct
FROM (
  SELECT *,
    Loan_Origination_Date BETWEEN DATE '2023-07-01' AND DATE '2024-06-30' AS is_weak
  FROM `credit-risk-loan-portfolio.credit_risk.loan_accounts_clean`
  WHERE Loan_Origination_Date <= DATE '2024-12-31'
) l
JOIN `credit-risk-loan-portfolio.credit_risk.customers_clean` c
  ON l.Customer_ID = c.Customer_ID
GROUP BY c.Residential_Region
ORDER BY default_mob12_pct DESC;

-- Query 3: by credit score band
SELECT
  CASE
    WHEN c.Credit_Score < 550 THEN '1. Below 550'
    WHEN c.Credit_Score < 600 THEN '2. 550-599'
    WHEN c.Credit_Score < 650 THEN '3. 600-649'
    WHEN c.Credit_Score < 700 THEN '4. 650-699'
    ELSE '5. 700+'
  END AS credit_score_band,
  COUNT(*) AS loans,
  ROUND(100 * SAFE_DIVIDE(
    COUNTIF(DATE_DIFF(l.Default_Date, l.Loan_Origination_Date, MONTH) <= 12), COUNT(*)), 2) AS default_mob12_pct,
  ROUND(100 * SAFE_DIVIDE(
    COUNTIF(is_weak AND DATE_DIFF(l.Default_Date, l.Loan_Origination_Date, MONTH) <= 12),
    COUNTIF(is_weak)), 2) AS weak_vintages_pct,
  ROUND(100 * SAFE_DIVIDE(
    COUNTIF(NOT is_weak AND DATE_DIFF(l.Default_Date, l.Loan_Origination_Date, MONTH) <= 12),
    COUNTIF(NOT is_weak)), 2) AS other_vintages_pct
FROM (
  SELECT *,
    Loan_Origination_Date BETWEEN DATE '2023-07-01' AND DATE '2024-06-30' AS is_weak
  FROM `credit-risk-loan-portfolio.credit_risk.loan_accounts_clean`
  WHERE Loan_Origination_Date <= DATE '2024-12-31'
) l
JOIN `credit-risk-loan-portfolio.credit_risk.customers_clean` c
  ON l.Customer_ID = c.Customer_ID
GROUP BY credit_score_band
ORDER BY credit_score_band;

-- Query 4: by employment status
SELECT
  c.Employment_Status,
  COUNT(*) AS loans,
  ROUND(100 * SAFE_DIVIDE(
    COUNTIF(DATE_DIFF(l.Default_Date, l.Loan_Origination_Date, MONTH) <= 12), COUNT(*)), 2) AS default_mob12_pct,
  ROUND(100 * SAFE_DIVIDE(
    COUNTIF(is_weak AND DATE_DIFF(l.Default_Date, l.Loan_Origination_Date, MONTH) <= 12),
    COUNTIF(is_weak)), 2) AS weak_vintages_pct,
  ROUND(100 * SAFE_DIVIDE(
    COUNTIF(NOT is_weak AND DATE_DIFF(l.Default_Date, l.Loan_Origination_Date, MONTH) <= 12),
    COUNTIF(NOT is_weak)), 2) AS other_vintages_pct
FROM (
  SELECT *,
    Loan_Origination_Date BETWEEN DATE '2023-07-01' AND DATE '2024-06-30' AS is_weak
  FROM `credit-risk-loan-portfolio.credit_risk.loan_accounts_clean`
  WHERE Loan_Origination_Date <= DATE '2024-12-31'
) l
JOIN `credit-risk-loan-portfolio.credit_risk.customers_clean` c
  ON l.Customer_ID = c.Customer_ID
GROUP BY c.Employment_Status
ORDER BY default_mob12_pct DESC;
