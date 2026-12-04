# Credit Risk & Loan Portfolio Performance Analysis

End-to-end analysis of a **synthetic** Tanzanian commercial-bank loan book (TZS, January 2022 - December 2025) using **BigQuery SQL**, **Excel financial modeling** and **Power BI**.

> Status: work in progress. Currently at the SQL stage (data loaded, cleaning in progress).

## Business problem
A bank's loan book grows only as fast as its credit quality allows. Risk and monitoring teams must know how healthy the portfolio is, where deterioration is coming from, and how much loss to expect. This project simulates that work for a retail and SME lending portfolio.

## Business questions
**Portfolio health**
1. How large is the loan book, and how has it grown by product, region and branch?
2. What are the PAR30, PAR90 and NPL ratio today, and how have they moved month by month?

**Where does risk come from?**

3. Which products, regions, branches and borrower segments (income, DTI, credit score, employment) have the highest default rates?
4. Which origination vintages perform worst, and how quickly do loans deteriorate after disbursement (months on book)?
5. How do loans move between delinquency buckets (Current, 1-29, 30-59, 60-89, 90+ days)?

**Recoveries and losses**

6. How much is recovered after default, and how does recovery differ by collateral type and recovery method?
7. What is the illustrative expected loss (PD x LGD x EAD), and how does it change under Optimistic, Base and Conservative scenarios?

**Decisions**

8. Does loan pricing reflect risk? Where should the bank tighten credit policy?
## Data
Synthetic relational dataset (no real bank or customer): 12,500 customers, 23,826 applications, 17,804 loans, 257,549 repayments, 1,964 recoveries, 30 branches, 296,100 monthly snapshots. Raw files are in [`data/`](data); documentation (dictionary, ERD, glossary, validation) is in `docs/`.

Reconciliation on 31-Dec-2025: gross principal outstanding TZS 72.4bn, NPL ratio 4.21%, PAR30 5.25%, PAR90 4.12%.

Raw data contains 360 deliberate formatting errors (inconsistent casing, region spelling, abbreviations, one income field keyed monthly). They are documented in `99_data_exceptions_log.csv` and fixed with SQL views, never by editing raw files.

## Tools and approach
| Stage | Tool | Output |
|---|---|---|
| 1. Load and validate | BigQuery | Tables reconciled to expected row counts and KPIs |
| 2. EDA and cleaning | BigQuery SQL | `*_clean` views |
| 3. Analysis | BigQuery SQL (CTEs, window functions) | PAR/NPL trend, vintage, segments, recoveries |
| 4. Financial model | Excel | Amortization, expected loss, pricing, scenarios |
| 5. Dashboard | Power BI | 5-page risk monitoring report |

## Repository structure
| Folder | Content |
|---|---|
| `data/` | Raw synthetic CSV files (large files zipped for GitHub's 25 MB limit) |
| `sql/` | BigQuery scripts in run order |
| `docs/` | Data dictionary, ERD, glossary, validation report |
| `excel/` | Financial model (coming) |
| `powerbi/` | Dashboard and screenshots (coming) |

## Progress
- [x] Data loaded to BigQuery and reconciled
- [ ] Data cleaning views
- [ ] PAR / NPL trend, vintage and segment analysis
- [ ] Excel financial model
- [ ] Power BI dashboard
- [ ] Key findings and recommendations

## Key findings
Coming as each stage is completed.

## Limitations
The data is synthetic and does not represent any real bank. PD, LGD and Expected Loss are **illustrative rule-based assumptions**, not statistically estimated and not an IFRS 9 allowance. The book starts in January 2022 with no legacy loans, so early NPL is low, and the most recent vintages have had little time to default.
