# Who Is Really Churning? Customer Retention Analysis

**An end-to-end customer analytics project: SQL Server, Python (pandas) and Power BI**

A UK online gift retailer has thousands of customers but no clear view of who drives revenue or who is drifting away. The usual shortcut is to call a customer "churned" after 90 days without a purchase. This project tests whether that rule actually works, and recommends what the business should do for each customer group.

![Dashboard cover](images/01_home.png)

---

## Key findings

1. **Champions are 22% of customers but 68% of revenue** (1,291 of 5,878 customers; £11.8M of £17.4M).
2. **A fixed 90-day churn rule is unreliable.** About 19% of gaps between a customer's purchases are longer than 90 days. In a backtest, 36% of customers flagged as churned at 90 days bought again within six months.
3. **Three risk tiers describe customers better than one yes/no label:**

   | Tier | Days since last purchase | Customers (backtest, 10 Jun 2011) | Came back  by 9 Dec 2011 |
   |---|---|---|---|
   | Active | 0–90 | 1,986 | 76.1% |
   | Dormant | 91–180 | 653 | 54.5% |
   | Churned | over 180 | 2,330 | 30.5% |

As at 10 Dec 2011, the live customer base is 2,889 Active, 591 Dormant and 2,398 Churned.

4. **591 dormant customers** (409 Loyal and 182 Needs Attention, £1.06M past spend) are the best win-back target. 821 At Risk customers (£1.59M past spend) are worth a small, measured offer.
5. **Retention is seasonal.** Customers first seen in November and December 2010 (Christmas shoppers) retained worst, with about 5–13% buying again in months 2–6 against roughly 15–30% for most cohorts.

---

## Dashboard

| Business Overview | Customer Segments | Retention & Churn |
|---|---|---|
| ![Overview](images/02_overview.png) | ![Segments](images/03_segments.png) | ![Retention](images/04_retention.png) |

The Power BI file (`customer_retention.pbix`) and a PDF export of the full dashboard are in [`dashboard/`](dashboard/). Open the `.pbix` in Power BI Desktop; if it asks, update the data source paths to the CSV files in [`data/`](data/) (Home → Transform data → Data source settings → Change Source).

---

## Business questions

1. Which customer segments contribute the most revenue?
2. How long do customers usually wait between purchases?
3. How does the churn rate change with a 90, 120 or 180 day cutoff, and which cutoff is most suitable?
4. Of the customers acquired each month, how many return later?
5. What should the business do for each segment, and how will it measure success?

---

## Tools

| Stage | Tool | Used for |
|---|---|---|
| Data cleaning | SQL Server (T-SQL) | Combining files, type conversion, deduplication, filtering |
| Analysis | Python (pandas, Jupyter) | RFM scoring, churn tests, backtest, cohort retention |
| Visualisation | Power BI Desktop | 4-page interactive dashboard, DAX measures |

---

## Data

- **Source:** [Online Retail II, UCI Machine Learning Repository](https://archive.ics.uci.edu/dataset/502/online+retail+ii)
- **Content:** real transactions from a UK-based online retailer of gift-ware, 1 December 2009 to 9 December 2011. The retailer is anonymous in the dataset.
- **Raw size:** 1,067,371 rows
- **After cleaning:** 779,425 rows, 5,878 customers, £17.37M revenue

The raw dataset is not included in this repository. Download it from the link above.

---

## Method

### 1. Cleaning (SQL Server)

I measured each data problem before removing anything:

| Problem | Rows affected | Treatment |
|---|---|---|
| No customer ID | 243,007 | Excluded from customer analysis |
| Cancelled invoices (start with "C") | 19,494 | Excluded |
| Zero or negative quantity | 22,950 | Excluded |
| Zero or negative price | 6,207 | Excluded |
| Exact duplicate rows | 34,335 | One copy kept (`ROW_NUMBER()`) |

These problems overlap, so the row counts do not add up to the rows removed. Script: [`sql/01_data_cleaning.sql`](sql/01_data_cleaning.sql)

### 2. RFM segmentation (Python)

Each customer gets three numbers, measured to a snapshot date of **10 December 2011** (the day after the last sale):

- **Recency:** days since last purchase
- **Frequency:** number of distinct invoices
- **Monetary:** total spend (quantity × price)

Each is scored 1 to 5 with quintiles (`pd.qcut`), then rules assign six segments: Champions, Loyal, At Risk, New, Needs Attention and Lost.

### 3. Testing the churn rule (my main addition)

- **Gap analysis:** days between each customer's purchases. Median 31 days; 19.3% of gaps exceed 90 days.
- **Cutoff comparison:** share of customers marked churned is 50.9% at 90 days, 46.9% at 120 and 40.8% at 180.
- **Backtest:** status is measured on 10 June 2011, then I check who bought again before 9 December 2011 (about six months, including Christmas).

| Cutoff | Flagged as churned | Came back later |
|---|---|---|
| Over 90 days | 2,983 | 35.7% |
| Over 120 days | 2,682 | 33.2% |
| Over 180 days | 2,330 | 30.5% |

No single cutoff is clean, so I propose the three tiers shown in the key findings.

### 4. Cohort retention

Customers are grouped by their first purchase month, and I track the share who buy again 1 to 12 months later. December 2011 is excluded because the data stops on 9 December.

### 5. Action plan

The dashboard includes a playbook with a recommended action and success measure for each segment.

| Segment | Customers | Revenue share | Action | Success measure |
|---|---|---|---|---|
| Champions | 1,291 | 68.1% | Reward and retain | Stay Active; repeat purchase rate |
| Loyal | 1,415 | 15.5% | Upsell, push towards Champion | % upgraded to Champions |
| At Risk | 821 | 9.1% | Targeted win-back offer | Reactivation rate |
| Needs Attention | 388 | 1.2% | Reminder before they go dormant | Buy again within 90 days |
| New | 441 | 2.3% | Welcome series, second-order incentive | Second order within 60 days |
| Lost | 1,522 | 3.8% | Low-cost email only | Reactivation vs campaign cost |

---

## Power BI model

| Table | One row per | Purpose |
|---|---|---|
| `customer_rfm` | customer | Segments, status, spend |
| `transactions` | sales line | Revenue by month and country |
| `cohort_retention` | cohort and month | Retention heatmap |
| `backtest_tiers` | risk tier | Tier chart |
| `backtest_cutoffs` | cutoff | Cutoff chart |

`customer_rfm` relates to `transactions` on `Customer_ID` (one to many). The other tables stand alone because each feeds one visual. DAX measures include `Total Revenue`, `Total Customers`, `% Active`, `Churn Rate 90d/120d/180d` and the text measures `Recommended Action` and `Success Measure`.

---

## Repository structure

```
customer-retention-analysis/
├── README.md
├── sql/
│   └── 01_data_cleaning.sql
├── notebooks/
│   └── 02_rfm_churn_cohort.ipynb
├── data/
│   ├── customer_rfm.csv
│   ├── cohort_retention.csv
│   ├── backtest_tiers.csv
│   ├── backtest_cutoffs.csv
│   └── transactions.zip
├── dashboard/
│   ├── customer_retention.pbix
│   └── customer-retention-dashboard.pdf
└── images/
```

`transactions.zip` contains `transactions.csv` (58 MB, zipped to fit GitHub's upload limit); unzip it before use. The raw UCI dataset and `RetailCleaned.csv` are not included. They can be recreated with the steps below.

---

## How to reproduce

1. Download the dataset from UCI and load both CSV files into SQL Server as tables `sales_2009_2010` and `sales_2010_2011` (all columns as text).
2. Run `sql/01_data_cleaning.sql`. It creates `RetailCombined` (1,067,371 rows) and `RetailCleaned` (779,425 rows).
3. Export `RetailCleaned` from SSMS (**Save Results As** CSV) as `RetailCleaned.csv`. Do not open or save it in Excel, which damages the date column.
4. Run `notebooks/02_rfm_churn_cohort.ipynb` from top to bottom. It writes the CSV files used by Power BI.
5. Open `dashboard/customer_retention.pbix` and point its data sources to the CSV files in `data/` (unzip `transactions.zip` first). To rebuild from scratch instead, load the CSVs into a new Power BI file and relate `customer_rfm[Customer_ID]` to `transactions[Customer_ID]` (one to many); the other tables stand alone.

---

## Limitations

- Likely wholesale customers are not identified, so Champions may be inflated by a few large business buyers.
- The backtest uses a single date, and its six-month window includes Christmas.
- Cancellations and returns are excluded rather than netted off revenue.
- The recommended actions are suggestions. The data cannot show what would actually win a customer back.
- Customer status is a snapshot as at 10 December 2011, so the month slicer filters transactions but does not change a customer's status.
- Segment and Status both depend on Recency, so some overlap is built in. For example, all Champions are Active.
- The data covers 2009 to 2011, so patterns may differ today.

---

## Next steps

- Flag likely wholesale buyers and analyse them separately.
- Repeat the backtest at several dates to check the tiers are stable.
- Run an A/B test on a win-back offer for the dormant group.

---

## Credit

The base workflow (SQL cleaning, RFM scoring and a Power BI dashboard) follows the tutorial **"Complete Data Analyst Project: SQL, Python & Power BI"** by Mansi Goel (YouTube: Mansi G.; [GitHub: the-mansi-goel/IKEA](https://github.com/the-mansi-goel/IKEA)).

**My additions:** a stricter cleaning process with measured data problems, a test of the 90-day churn rule (gap analysis, cutoff comparison and backtest), a three-tier risk model, cohort retention analysis, a segment action plan, and a new dashboard design, written up as a separate report.

---

## Author

**Rutuja Bhadirge**

[LinkedIn](https://www.linkedin.com/in/rutuja-bhadirge/) · [GitHub](https://github.com/rutuja-bhadirge) · bhadirgerutuja@gmail.com
