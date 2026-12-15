# Step 10: DTI, loan tenure, PD validation and a stronger forecast

**Question:** Does affordability (DTI) and loan duration explain credit risk? Is the 12-month PD measured on the right horizon and denominator? Are the forecast and ECL assumptions defensible?

**Data:** 13,038 loans originated up to Dec 2024 (so each had 12 months to default), 296,100 loan-months, 31 Dec 2025 book of TZS 72,500.5m. Synthetic dataset. SQL: `sql/10_dti_tenure_pd_validation.sql` (7 queries, tested on the project CSVs). Model: `excel/Credit_Risk_Financial_Model.xlsx` (new sheets: `DTI_Analysis`, `Tenure_Analysis`, `PD_Adjustment`, `PD_Validation`, `ECL_Methodology`, `Assumptions_Rationale`).

## 1. DTI analysis

| DTI at application | Loans | Default within 12m | Relative risk |
|---|---|---|---|
| under 20% | 2,247 | 3.6% | 0.58 |
| 20-30% | 3,175 | 5.5% | 0.88 |
| 30-40% | 3,343 | 6.5% | 1.03 |
| 40-45% | 1,359 | 7.8% | 1.25 |
| 45-50% | 1,956 | 7.6% | 1.22 |
| 50-55% | 958 | 9.2% | 1.47 |

- **Insight:** default risk is 2.5 times higher at DTI 50-55% than under 20%. After controlling for product, credit score, tenure and instalment burden (logistic regression, n = 13,038), +10 points of DTI multiplies the odds of default by **1.20** (p < 0.001). Credit score is stronger (+50 points: odds x 0.66).
- **Affordability policy:** no application at DTI 55% or more is approved; below 55% approval rates barely change (91% under 20%, 85% at 50-55%). DTI is a cut-off, not a pricing or limit input.
- **Policy test:** rejecting applications at DTI 45% or more would remove 22% of loans and avoid about TZS 1,372m of credit loss, but forgo about TZS 3,459m of net spread income (net effect about -TZS 2,088m over the loans' lives). A blanket tighter cap does not pay here.
- **Recommendation:** use DTI as a PD driver and for risk-based pricing or lower limits above 40%, not as a tighter hard cap. Adding DTI and credit score to product lifts loan-level AUC from 0.65 to 0.72.

## 2. Loan tenure analysis

| Tenure (months) | Default within 12m | Contractual interest, % of principal | Net after credit loss, % p.a. (matured loans) |
|---|---|---|---|
| up to 6 | 9.0% | 5.6% | 0.7% |
| 7-12 | 9.9% | 10.8% | 9.9% |
| 13-24 | 6.5% | 20.3% | 13.8% |
| 25-36 | 3.8% | 31.7% | 17.0% (2022 vintages only) |
| 37-60 | 2.0% | 45.4% | not matured |
| over 60 | 1.2% (433 loans) | 121.5% | not matured |

- **Insight:** short loans are the riskiest and the least profitable. Loans of 6 months or less collected 5.3% of principal in interest and lost 5.1% to defaults. After funding and operating cost (example hurdle 13.5% a year), loans up to 12 months are below the hurdle, 13-24 months are thin (+0.3 points) and 25-36 months are adequate.
- **Product mix matters, but not only:** short loans are mostly Agriculture, Personal and Education. After controlling for product, score and DTI each extra year of tenure still multiplies the odds of default by 0.73. Instalment-to-income adds nothing once DTI is in the model (p = 0.13).
- **Book view (31 Dec 2025):** NPL ratio is 29.7% for loans of 6 months or less, 14.6% for 7-12, 9.1% for 13-24, 5.5% for 25-36, 3.1% for 37-60 and 1.2% for over 60.
- **Recommendation:** review pricing and minimum tenure for sub-12-month Personal and Agriculture loans; cap instalment burden through DTI.
- **Caution:** matured 25-36 month loans were all originated in 2022 (before the weak vintages, n = 512), so their loss is understated. Product mix is not controlled in the economics table.

## 3. PD validation (and a correction)

- **Definition now written down:** probability that a loan in a DPD bucket at a month-end reaches 90+ DPD within the next 12 months, or before the loan ends if less than 12 months remain.
- **Problem found:** the first PD pooled every loan-month. 32% of Current loan-months had under 12 months of contractual life left, but only 9% of the Current balance at 31 Dec 2025 does, so the pooled PD described a different mix from the book being provisioned.
- **Trap avoided:** filtering to loan-months with a complete 12-month window gives 5.24% for Current, but that filter selects on the outcome (defaulted loans keep producing rows after maturity, repaid loans do not). Remaining term is known at the observation date, so it is a valid split.
- **Fix (method 2, now the default):** PD is measured separately for loans with 12+ months and under 12 months remaining and weighted by the book mix. Current PD rises 0% to 15% by product (Education +15%, SME +9%, Personal +10%); delinquent-bucket PDs fall (1-29: 25.2% to 22.2%; 30-59: 41.8% to 36.8%; 60-89: 81.7% to 79.4%). Net effect on total Base EL is small: **+0.7%** (TZS 3,669.0m to 3,693.2m). Switch back with `Inputs!B12 = 1`.
- **Tests:**

| Test | Result | Status |
|---|---|---|
| Out-of-time calibration (train to Dec 2023, test 2024), observed / predicted | 0.94 overall, 0.92 Current | Pass |
| Worst segment | Asset Finance 1.33, Home Loan 0.77 (few defaults) | Watch |
| Monotonic (Current < 1-29 < 30-59 < 60-89) | Yes | Pass |
| Precision (loan-clustered bootstrap) | Home Loan 31 defaults, interval 0.1% to 1.4%; design effect 6 to 8 for products | Watch |
| Discrimination (AUC), segment PD | 0.74 | Pass |
| Discrimination, product-only Current PD | 0.64 | Fail: add DTI and credit score |

- **Cross-check against the dataset's rule-based PD (table 07):** observed early-arrears PDs are close (22% against 20%, 37% against 40%, 79% against 74%); for High and Very High risk performing loans the table is conservative (7.1% and 12.5% assumed against 5.5% and 9.8% observed).

## 4. ECL methodology made explicit (`ECL_Methodology`)

- Assumption register for PD, LGD, EAD and staging: definition, segmentation, sample, method, scenario treatment, limitation, validation status.
- Segment map: product decides PD, collateral decides LGD, the cell is the EAD. Base EL by segment and by DPD bucket, with indicative stages: Stage 1 EAD TZS 68,619m with coverage 1.65%; Stage 2 TZS 831m with 27.9%; Stage 3 TZS 3,050m with 76.3%.
- LGD range is now evidenced: 95% bootstrap interval 58% to 71% around 64.7%; by default period 59% to 77%; the 0.90 / 1.15 multipliers sit inside that range.
- Stays **not IFRS 9**: no lifetime PD for Stage 2, no macro overlay, no discounting.

## 5. Forecast assumptions (`Assumptions_Rationale`)

- Each driver has a rationale, 2023-2025 history and a benchmark. Base follows 2025 actuals: disbursements 55% of opening balance (about TZS 39.9bn, inside the 2023-25 range of TZS 35.8bn to 41.2bn), repayments 41%, write-offs 28% of opening NPL, recoveries 34%, yield 17.25%.
- Sector context (Bank of Tanzania and others): average lending rate about 15%, deposit rate about 9%, sector NPL ratio 2.8% at Dec 2025 (5% tolerance), net interest margin median 7.7%. Central Bank Rate was cut to 5.75% in July 2025 and raised to 6.25% in July 2026.
- **What matters most for 2026 Base profit (swing, TZS m):** funding cost +/-1 point 1,073; yield +/-1 point 1,028; NPL ratio (scenario range) 877; ECL rate 542; operating cost 536. Recoveries matter least (15).

## Headline numbers after this step (TZS m)

| | Optimistic | Base | Conservative |
|---|---|---|---|
| Total EL at 31 Dec 2025 | 3,100.1 | 3,693.2 | 4,505.3 |
| Net profit 2026F | 1,455.0 | 729.9 | (259.4) |
| Net profit 2027F | 1,070.6 | 813.0 | 667.6 |

Figures with the original pooled PD (Base EL 3,669.0; Base 2026 profit 731.8) are reproduced by setting `Inputs!B12 = 1`.

## Limitations

- Synthetic data, including a weak vintage built in on purpose; do not generalise to a real bank.
- Funding cost, operating cost and tax are example assumptions; the dataset has no cost, fee or funding data.
- Policy and tenure economics are undiscounted, lifetime and approximate (average balance = principal x tenure / 2).
- AUC is in-sample. Home Loan and Asset Finance PDs rest on few defaults.
