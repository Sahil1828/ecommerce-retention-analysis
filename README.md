# E-commerce Customer Retention and Sales Analysis

**Tools:** SQL Server (T-SQL) · Power BI (DAX) · Olist Brazilian e-commerce dataset

## Business problem
An online marketplace wants to know where its revenue comes from, whether customers come back, and whether delivery problems are hurting customer satisfaction.

## Key findings
- **Growth then plateau:** monthly revenue grew about 9x from Jan 2017 (R$0.11M) to Nov 2017 (R$0.99M), then levelled off at R$0.83M–0.98M a month through Aug 2018.
- **Revenue is spread out:** the top 5 categories bring in about 40% of revenue, and no single category dominates. Top category: `beleza_saude` (health and beauty), R$1.23M.
- **Retention is the main problem:** only **3.0%** of customers (2,801 of 93,358) placed a second order.
- **Late deliveries hurt reviews:** orders delivered after the estimated date average a **2.57** review score vs **4.29** for on-time orders. About 8% of delivered orders were late.
- **Where delivery is worst:** among states with 500+ orders, late rates are highest in MA (19.7%), CE (15.3%) and BA (14.0%). Among the ten biggest states, BA, RJ and ES are the highest. São Paulo is at 5.9%.

## Recommendation
Fix delivery times in the highest-late states first, then follow up with first-time buyers to lift repeat purchases.

## Dashboard
![Overview](overview.png)
![Delivery and Retention](delivery_retention.png)

The full PDF is in `olist_dashboard.pdf`.

## What I did
1. **Loaded** the CSV files into SQL Server.
2. **Checked data quality:**
   - 97% of orders are delivered, so revenue analysis uses delivered orders only.
   - 775 orders have no items (cancelled or unfinished).
   - 551 orders had more than one review, so I kept the latest review per order with `ROW_NUMBER()`.
3. **Analysed in SQL** with joins, CTEs, `CASE`, and window functions (`LAG`, `ROW_NUMBER`, `SUM() OVER`).
4. **Built a 2-page Power BI dashboard** with a data model (5 related tables), DAX measures, and custom theme.

## Files
| File | What it is |
|---|---|
| `olist_sql_analysis.sql` | Data quality checks and all analysis queries (Q1–Q5) |
| `olist_dashboard.pbix` | Power BI dashboard |
| `olist_dashboard.pdf` | Dashboard export |
| `overview.png`, `delivery_retention.png` | Dashboard screenshots |

## Notes and limits
- Revenue = sum of item price in Brazilian reais (R$), freight excluded.
- Sales analysis (Q1, Q2) covers Jan 2017 – Aug 2018. The 2016 months have too few orders to show a trend.
- Retention and delivery results (Q3–Q5) use all delivered orders (Sep 2016 – Aug 2018).
- "Late" means delivered after the estimated delivery date.
- Customers are identified by `customer_unique_id`, because `customer_id` is different for every order.
- This is a purchase-level retention view. The dataset has no browsing data, so it cannot show a click-by-click funnel.

## Data
[Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) on Kaggle. The raw CSV files are not included in this repository.
