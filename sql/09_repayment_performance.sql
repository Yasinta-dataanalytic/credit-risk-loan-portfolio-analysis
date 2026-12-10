-- 09_repayment_performance.sql
-- Scheduled payments only (Payment_Type = 'Scheduled').

-- Query 1: payment status mix and collection efficiency by due quarter
SELECT
  DATE_TRUNC(Due_Date, QUARTER) AS due_quarter,
  COUNT(*) AS scheduled_payments,
  ROUND(100 * COUNTIF(Payment_Status = 'On-Time')   / COUNT(*), 1) AS on_time_pct,
  ROUND(100 * COUNTIF(Payment_Status = 'Late')      / COUNT(*), 1) AS late_pct,
  ROUND(100 * COUNTIF(Payment_Status = 'Partial')   / COUNT(*), 1) AS partial_pct,
  ROUND(100 * COUNTIF(Payment_Status = 'Missed')    / COUNT(*), 1) AS missed_pct,
  ROUND(100 * COUNTIF(Payment_Status = 'Recovered') / COUNT(*), 1) AS recovered_pct,
  ROUND(100 * SAFE_DIVIDE(SUM(Total_Payment), SUM(Scheduled_Installment_Amount)), 1) AS collection_efficiency_pct
FROM `credit-risk-loan-portfolio.credit_risk.repayment_transactions_clean`
WHERE Payment_Type = 'Scheduled'
GROUP BY due_quarter
ORDER BY due_quarter;

-- Query 2: on-time rate by payment method (payments made), weak vs other vintages
WITH p AS (
  SELECT
    p.Payment_Method,
    p.Payment_Status,
    p.Days_Delayed,
    l.Loan_Origination_Date BETWEEN DATE '2023-07-01' AND DATE '2024-06-30' AS is_weak
  FROM `credit-risk-loan-portfolio.credit_risk.repayment_transactions_clean` p
  JOIN `credit-risk-loan-portfolio.credit_risk.loan_accounts_clean` l
    ON p.Loan_ID = l.Loan_ID
  WHERE p.Payment_Type = 'Scheduled'
    AND p.Payment_Method IS NOT NULL
)
SELECT
  Payment_Method,
  COUNT(*) AS payments_made,
  ROUND(100 * COUNTIF(Payment_Status = 'On-Time') / COUNT(*), 1) AS on_time_pct,
  ROUND(100 * COUNTIF(Payment_Status = 'Late')    / COUNT(*), 1) AS late_pct,
  ROUND(100 * COUNTIF(Payment_Status = 'Partial') / COUNT(*), 1) AS partial_pct,
  ROUND(AVG(IF(Payment_Status = 'Late', Days_Delayed, NULL)), 1) AS avg_days_late,
  ROUND(100 * SAFE_DIVIDE(COUNTIF(is_weak AND Payment_Status = 'On-Time'), COUNTIF(is_weak)), 1) AS on_time_weak_vintages,
  ROUND(100 * SAFE_DIVIDE(COUNTIF(NOT is_weak AND Payment_Status = 'On-Time'), COUNTIF(NOT is_weak)), 1) AS on_time_other_vintages
FROM p
GROUP BY Payment_Method
ORDER BY on_time_pct DESC;
