# 07. Delinquency Migration (Roll Rates)

**Business question:** How do loans move between delinquency buckets from one month to the next, where is the point of no return, and did the weak vintages (originated Jul 2023 to Jun 2024) roll forward faster?

**Concepts:** A **DPD bucket** groups loans by days past due (Current, 1-29, 30-59, 60-89, 90+). A **roll rate** is the percentage of loans in one bucket that move to another bucket by the next month-end. Moving to a worse bucket is a *roll forward*; moving back to Current is a *cure*. Closed and written-off loans are excluded.

---

## Query 1: Roll-rate matrix (whole portfolio)

```sql
WITH s AS (
  SELECT
    Loan_ID,
    DPD_Bucket AS bucket_from,
    Loan_Status_At_Snapshot AS status_from,
    LEAD(DPD_Bucket) OVER (PARTITION BY Loan_ID ORDER BY Snapshot_Date) AS bucket_to,
    LEAD(Loan_Status_At_Snapshot) OVER (PARTITION BY Loan_ID ORDER BY Snapshot_Date) AS status_to
  FROM `credit-risk-loan-portfolio.credit_risk.loan_monthly_snapshot`
)
SELECT
  bucket_from,
  COUNT(*) AS loan_months,
  ROUND(100 * COUNTIF(bucket_to = 'Current') / COUNT(*), 1) AS to_current_pct,
  ROUND(100 * COUNTIF(bucket_to = '1-29')    / COUNT(*), 1) AS to_1_29_pct,
  ROUND(100 * COUNTIF(bucket_to = '30-59')   / COUNT(*), 1) AS to_30_59_pct,
  ROUND(100 * COUNTIF(bucket_to = '60-89')   / COUNT(*), 1) AS to_60_89_pct,
  ROUND(100 * COUNTIF(bucket_to = '90+')     / COUNT(*), 1) AS to_90_plus_pct
FROM s
WHERE bucket_to IS NOT NULL
  AND status_from NOT IN ('Closed', 'Written Off')
  AND status_to   NOT IN ('Closed', 'Written Off')
GROUP BY bucket_from
ORDER BY CASE bucket_from
  WHEN 'Current' THEN 1 WHEN '1-29' THEN 2 WHEN '30-59' THEN 3
  WHEN '60-89' THEN 4 ELSE 5 END;
```
<img width="520" height="127" alt="07_roll_rate_matrix" src="https://github.com/user-attachments/assets/e59e895d-175c-44db-9620-65d161815f8e" />


**Insight:**
- **Current loans are stable:** 97.5% stay Current; 2.4% roll to 1-29, and none jump straight to 60-89 or 90+.
- **1-29 is a crossroads:** 43.3% cure, 54.5% roll to 30-59.
- **30-59:** 49.7% cure, 47.4% roll to 60-89.
- **60-89 is the point of no return:** only 18.7% cure, **79.9% roll to 90+** (default).
- **90+ is absorbing:** 100% stay in 90+ in this data.
- **Chain of risk:** a loan entering 1-29 has roughly a 20% chance of reaching 90+ (54.5% x 47.4% x 79.9%, main path only).

**Recommendation:**
1. Start collections at 1-29 and 30-59, where about half of borrowers still cure.
2. Provision heavily for loans in 60-89, since about 80% become defaults.
3. Track the **Current to 1-29 roll rate** monthly as an early-warning indicator. A rise above the normal 2.4% signals stress before the NPL ratio moves.

---

## Query 2: Roll rates, weak vintages vs other vintages

```sql
WITH s AS (
  SELECT
    Loan_ID,
    DPD_Bucket AS bucket_from,
    Loan_Status_At_Snapshot AS status_from,
    LEAD(DPD_Bucket) OVER (PARTITION BY Loan_ID ORDER BY Snapshot_Date) AS bucket_to,
    LEAD(Loan_Status_At_Snapshot) OVER (PARTITION BY Loan_ID ORDER BY Snapshot_Date) AS status_to
  FROM `credit-risk-loan-portfolio.credit_risk.loan_monthly_snapshot`
),
g AS (
  SELECT s.*,
    IF(l.Loan_Origination_Date BETWEEN DATE '2023-07-01' AND DATE '2024-06-30',
       'Weak vintages', 'Other vintages') AS vintage_group
  FROM s
  JOIN `credit-risk-loan-portfolio.credit_risk.loan_accounts` l USING (Loan_ID)
  WHERE bucket_to IS NOT NULL
    AND status_from NOT IN ('Closed', 'Written Off')
    AND status_to   NOT IN ('Closed', 'Written Off')
)
SELECT
  vintage_group,
  ROUND(100 * SAFE_DIVIDE(COUNTIF(bucket_from = 'Current' AND bucket_to = '1-29'),
                          COUNTIF(bucket_from = 'Current')), 2) AS current_to_1_29_pct,
  ROUND(100 * SAFE_DIVIDE(COUNTIF(bucket_from = '1-29' AND bucket_to = '30-59'),
                          COUNTIF(bucket_from = '1-29')), 1) AS b1_29_to_30_59_pct,
  ROUND(100 * SAFE_DIVIDE(COUNTIF(bucket_from = '30-59' AND bucket_to = '60-89'),
                          COUNTIF(bucket_from = '30-59')), 1) AS b30_59_to_60_89_pct,
  ROUND(100 * SAFE_DIVIDE(COUNTIF(bucket_from = '60-89' AND bucket_to = '90+'),
                          COUNTIF(bucket_from = '60-89')), 1) AS b60_89_to_90_plus_pct
FROM g
GROUP BY vintage_group
ORDER BY vintage_group DESC;
```
<img width="463" height="122" alt="07_roll_rate_by_vintage_group" src="https://github.com/user-attachments/assets/ef88bc4e-d8f1-4bca-b104-ca5d0d35375e" />


| Transition | Weak vintages | Other vintages | Difference |
|---|---|---|---|
| Current to 1-29 | 2.78% | 2.24% | +0.5 pp |
| 1-29 to 30-59 | 57.7% | 52.5% | +5.2 pp |
| 30-59 to 60-89 | 51.6% | 44.3% | +7.3 pp |
| 60-89 to 90+ | 82.6% | 77.6% | +5.0 pp |

**Insight:**
- **The weak vintages are worse at every stage.** More borrowers start missing payments (+0.5 pp) and fewer cure at each step (+5 to +7 pp roll forward).
- **The effect compounds.** The chance that a loan entering 1-29 reaches 90+ is about **24.6%** in the weak vintages (57.7% x 51.6% x 82.6%) against about **18.0%** in the others (52.5% x 44.3% x 77.6%).
- Together with the higher entry rate into delinquency, the weak vintages produce roughly 1.7 times as many eventual defaults per month for each Current loan (about 0.68% against 0.40%, approximate).

**Recommendation:**
1. Report roll rates by vintage every month. The Current to 1-29 rate of a new vintage shows the problem months before it appears in default rates.
2. For the stress scenario in the Excel model, raise the roll rates at each stage by 5 to 7 pp.
3. Investigate collections performance for these vintages (contact rates, promise-to-pay results). The data cannot say whether the lower cure rate comes from borrower stress or weaker collections.

---

## Conclusion
Delinquency is easiest to stop early: half of the borrowers in 1-29 and 30-59 cure, but once a loan reaches 60-89 about 80% become defaults. The weak vintages lose at every step, starting from more first missed payments and ending with lower cure rates, which is why their defaults add up to far more.

## Caveat
The data is synthetic and the weak-vintage effect was built in on purpose (disclosed in the README). In this data no loan cures from 90+, whereas real banks see some recoveries through restructuring, so the 60-89 to 90+ rate may be a little higher here than in practice. The vintage comparison does not control for loan age: the weak vintages were observed at different months on book than older vintages. The chain probabilities multiply the main path only and ignore small side movements.
