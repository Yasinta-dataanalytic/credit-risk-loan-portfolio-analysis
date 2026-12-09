# 08. Recoveries and Loss Given Default (LGD)

**Business question:** After a loan defaults, how much does the bank recover, and how much is lost? Which collateral and which collection methods work?

**Concepts:** **EAD** (Exposure at Default) is the balance on the day the loan defaults. **Recovery rate** = net recoveries (after collection costs) / EAD. **LGD** (Loss Given Default) = 100% - recovery rate. LGD feeds the formula **EL = PD x LGD x EAD** in the Excel model.

**Method:** EAD is the outstanding balance at the first month-end with `Default_Flag = 1` (the current balance cannot be used because recoveries already reduced it). Only loans that defaulted up to **30 Jun 2024** are included (502 loans), because later defaults are still being worked out and would look like larger losses than they are (loans defaulted in 2025 had recovered only about 9%).

---

## Query 1: Recovery rate and LGD by collateral type

```sql
WITH d AS (
  SELECT
    Loan_ID,
    ARRAY_AGG(Total_Outstanding_Balance ORDER BY Snapshot_Date LIMIT 1)[OFFSET(0)] AS ead
  FROM `credit-risk-loan-portfolio.credit_risk.loan_monthly_snapshot`
  WHERE Default_Flag = 1
  GROUP BY Loan_ID
),
r AS (
  SELECT Loan_ID, SUM(Net_Recovery_Amount) AS net_recovered
  FROM `credit-risk-loan-portfolio.credit_risk.loan_recovery`
  GROUP BY Loan_ID
)
SELECT
  l.Collateral_Type,
  COUNT(*) AS defaulted_loans,
  ROUND(SUM(d.ead) / 1e6, 1) AS ead_tzs_m,
  ROUND(SUM(IFNULL(r.net_recovered, 0)) / 1e6, 1) AS net_recovered_tzs_m,
  ROUND(100 * SAFE_DIVIDE(SUM(IFNULL(r.net_recovered, 0)), SUM(d.ead)), 1) AS recovery_rate_pct,
  ROUND(100 - 100 * SAFE_DIVIDE(SUM(IFNULL(r.net_recovered, 0)), SUM(d.ead)), 1) AS lgd_pct
FROM `credit-risk-loan-portfolio.credit_risk.loan_accounts_clean` l
JOIN d ON l.Loan_ID = d.Loan_ID
LEFT JOIN r ON l.Loan_ID = r.Loan_ID
WHERE l.Default_Date <= DATE '2024-06-30'
GROUP BY l.Collateral_Type
ORDER BY lgd_pct DESC;
```
<img width="581" height="255" alt="08_lgd_by_collateral" src="https://github.com/user-attachments/assets/ea8cb408-fdc1-4cff-a4cf-d36d95c1072a" />


**Insight:**
- **Portfolio LGD is 64.7%.** The bank recovered 35.3% (TZS 778.8M of TZS 2,205.7M EAD): about TZS 65 lost for every TZS 100 that defaulted.
- **Unsecured loans lose the most:** Guarantor (LGD 90.8%) and None/Unsecured (90.7%). Together they are 285 of the 502 defaulted loans (57%) and TZS 831M of EAD.
- **A guarantor adds almost nothing:** recovery 9.2% against 9.3% for loans with no security at all.
- **Real collateral helps a lot:** Land (Farm) LGD 29.3%, Equipment 35.6%, Residential Property 42.3%, Commercial Property 46.5%, Vehicle 48.7%, Business Stock 49.0%, Crops/Warehouse Receipt 51.1%.
- **Salary Assignment:** LGD 68.3% (recovery 31.7%), better than unsecured but well behind physical collateral.

**Recommendation:**
1. Use these observed LGDs by collateral type as the **Base** scenario in the Excel model (for example 91% for unsecured, 29% for farm land), and a higher LGD for the **Conservative** scenario.
2. For unsecured lending, limit exposure or price for the loss, because almost every shilling that defaults is lost.
3. Do not count a personal guarantee as meaningful security in credit decisions.

---

## Query 2: Recoveries by collection method

```sql
SELECT
  r.Recovery_Method,
  COUNT(*) AS recovery_payments,
  COUNT(DISTINCT r.Loan_ID) AS loans,
  ROUND(SUM(r.Recovery_Amount) / 1e6, 1) AS gross_tzs_m,
  ROUND(SUM(r.Recovery_Cost) / 1e6, 1) AS cost_tzs_m,
  ROUND(100 * SAFE_DIVIDE(SUM(r.Recovery_Cost), SUM(r.Recovery_Amount)), 1) AS cost_pct_of_gross,
  ROUND(SUM(r.Net_Recovery_Amount) / 1e6, 1) AS net_tzs_m,
  ROUND(100 * SUM(r.Net_Recovery_Amount) / SUM(SUM(r.Net_Recovery_Amount)) OVER (), 1) AS share_of_net_pct
FROM `credit-risk-loan-portfolio.credit_risk.loan_recovery` r
JOIN `credit-risk-loan-portfolio.credit_risk.loan_accounts_clean` l
  ON r.Loan_ID = l.Loan_ID
WHERE l.Default_Date <= DATE '2024-06-30'
GROUP BY r.Recovery_Method
ORDER BY net_tzs_m DESC;
```
<img width="547" height="153" alt="08_recoveries_by_method" src="https://github.com/user-attachments/assets/916de232-ee86-4f82-aa68-c230a159013b" />


The screenshot is cut off after `cost_pct_of_gross`; net recovery = gross - cost, and the share is net divided by the total of TZS 778.8M.

| Method | Loans | Gross (TZS M) | Cost % | Net (TZS M) | Share of net |
|---|---|---|---|---|---|
| Collateral Sale | 118 | 589.0 | 8.9% | 536.3 | 68.9% |
| Cash Collection | 271 | 117.1 | 3.6% | 112.9 | 14.5% |
| Restructured Repayment | 135 | 46.0 | 2.0% | 45.1 | 5.8% |
| Legal Settlement | 170 | 49.9 | 13.5% | 43.2 | 5.5% |
| Salary Attachment | 23 | 41.9 | 1.5% | 41.3 | 5.3% |

**Insight:**
- **Collateral sales deliver 69% of all net recoveries** from only 118 loans (about TZS 5.0M per sale against about TZS 0.27M per cash payment).
- **Legal settlement is the most expensive** (13.5% of gross) and brings only 5.5% of net recoveries.
- **Salary attachment is the cheapest** (1.5%) but reaches only 23 loans. Cash collection reaches the most loans (271) at a low 3.6% cost.

**Recommendation:**
1. Enforce collateral quickly and keep collateral valuations and legal documents current, since this is where most of the money is recovered.
2. Use legal action selectively, for larger balances, because of its high cost.
3. Start cash collection and restructuring early (low cost, wide reach), and secure salary assignment where possible.

---

## Conclusion
Recovery depends mostly on security. Physical collateral recovers 50% to 70% of the exposure, while unsecured and guaranteed loans recover less than 10%. The overall LGD is 64.7%, and collateral sales are the single most important recovery channel.

## Caveat
The data is synthetic. Recovery amounts are not discounted for the time taken to collect (a real LGD discounts recoveries at the loan's effective interest rate), and time to recovery is not analysed here. Fixed Deposit (Cash Cover) shows only 32.7% recovery on 6 loans, which is unusually low for cash cover and would be investigated in a real bank; Residential Property has only 11 loans. Small groups give unstable rates. Observed LGD is used as an input to the Excel model; it is not an IFRS 9 LGD estimate.
