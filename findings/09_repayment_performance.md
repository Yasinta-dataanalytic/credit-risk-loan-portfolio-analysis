# 09. Repayment Performance

**Business question:** Do customers pay on time and in full, and does this differ by quarter, payment method or vintage?

**Measures:** **On-time rate** (share of payments made on or before the due date), **late, partial and missed rates**, and **collection efficiency** (cash received / scheduled instalment amount). Only `Scheduled` payments are used; `Shortfall Catch-up` and `Early Settlement` do not measure performance against the schedule. A `Recovered` payment is a late catch-up of a missed instalment, not a post-default recovery.

---

## Query 1: Repayment performance by due quarter

```sql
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
```
<img width="547" height="248" alt="09_repayment_by_quarter_1" src="https://github.com/user-attachments/assets/c2a97a22-f944-495d-b905-cd0ec49dfe49" />

<img width="548" height="247" alt="09_repayment_by_quarter_2" src="https://github.com/user-attachments/assets/f19ed9b6-65b1-4d2d-a120-e69a9bfd3331" />


**Insight:**
- **Payment behaviour is stable across the portfolio.** On-time rate stays between 92.7% and 94.5% in almost every quarter (late 2.6% to 3.5%, partial 1.1% to 1.4%, missed 1.1% to 2.0%).
- **Collection efficiency is 97.4% to 99.2%:** customers pay almost every shilling scheduled.
- **The weak vintages are barely visible here.** In 2023-Q3 to 2024-Q2 on-time rate was 93.8%, 93.2%, 93.1% and 92.9%, less than 1 pp from other quarters; the lowest collection efficiency is 2024-Q2 (97.4%) with the highest missed rate (2.0%).
- 2022-Q1 has only 545 payments and should not be compared.
- **Why the problem is hidden:** these rates pool all loans, and most loans are healthy. A loan defaults after about three consecutive missed payments (90+ DPD), so a portfolio missed rate of 1% to 2% can hide a small group of loans with serious trouble. Vintage analysis and roll rates (Steps 04 and 07) work at loan level and find what these averages miss.

**Recommendation:** Do not rely on the portfolio on-time rate as the only health indicator. Track repayment by vintage and segment, and use PAR and roll rates as the early-warning measures for management.

---

## Query 2: On-time rate by payment method

```sql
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
```
<img width="563" height="155" alt="09_repayment_by_method" src="https://github.com/user-attachments/assets/754f2b92-ff97-4407-8c7a-722ef5bc003c" />


**Insight:**
- **Salary Deduction is the most reliable method:** 97.1% on time (late 1.5%) against 94.4% to 94.6% for the other four methods (late 3.5% to 3.6%), about +2.5 pp.
- **Salary Deduction held up in the weak vintages** (97.1% vs 97.2% in other vintages). The other four methods fell by about 0.7 to 0.8 pp (for example Mobile Money 94.1% vs 94.8%, Bank Transfer 93.9% vs 94.8%).
- **Late payments are mild:** when customers pay late, it is about 6 days late on average, for every method.
- **Mobile Money is the largest channel** (74,142 payments, about 30% of payments made).
- This agrees with Step 06: Salary-Backed loans and permanent employees had the lowest defaults.

**Recommendation:** Promote payroll deduction (salary assignment) for employed borrowers, since it is the most reliable and cheapest channel. For Mobile Money, Bank Transfer and Standing Order, use automatic reminders a few days before the due date.

---

## Note on missed payments
<img width="583" height="194" alt="09_missed_payments_have_no_method" src="https://github.com/user-attachments/assets/87c1c4a3-7af4-4618-8f9f-50ec7613ad42" />


My first version of Query 2 also compared the missed rate by payment method, and returned 0% for every method and 100% for a `null` method (3,694 payments). This is correct behaviour: **a missed payment has no payment method**, because nothing was paid. Missed payments can therefore not be compared by method. The corrected query above compares payments actually made.

## Conclusion
Customers pay reliably overall (about 93% on time, collection efficiency about 98%) and the weak vintages show only a small drop in payment behaviour, because the damage sits in a small group of loans that stop paying. Payroll deduction is the most dependable repayment channel.

## Caveat
The data is synthetic and the weak-vintage effect was built in on purpose (disclosed in the README). Method differences of under 1 pp should be read with care. Payment statistics are pooled over loans of different ages, so they do not control for loan age.
