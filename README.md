# Flipkart Product Price Analysis — End-to-End Data Project

**Designed & Developed by: Akshara Sharma**

An end-to-end analytics project covering raw data ingestion, pandas cleaning, SQL exploration, and an interactive 3-page Power BI dashboard. The goal: understand discount patterns, price buckets, and consumer savings across ~20,000 Flipkart products.

---

## 1. Project Overview

| Stage | Tool | Output |
|---|---|---|
| Raw data | CSV (`fk.csv`) | 20,000 products, 14 columns (scraped Flipkart catalogue) |
| Cleaning | Python / Pandas | `fk_clean.csv` — 19,920 rows, 19 columns, quality-checked |
| Analysis | SQL Server | 20+ exploratory queries (price, discount, category, brand, ratings) |
| Visualization | Power BI | 3-page interactive dashboard (Summary / Category-wise / Brand-wise) |

**Pipeline flow:**

```
fk.csv (raw, messy)
   │  Pandas: dedup, null handling, type fixes, derived fields
   ▼
fk_clean.csv (analysis-ready)
   │  loaded into SQL Server
   ▼
SQL exploration (SQL_analysis.sql)
   │  key insights + measures
   ▼
Power BI (Dashboard.pbix) — 3 pages, KPIs, slicers, navigation
```

---

## 2. The Data

### 2.1 Raw file — `fk.csv` (20,000 × 14)

| Column | Notes |
|---|---|
| `uniq_id`, `pid` | Unique crawl id / product id |
| `crawl_timestamp` | When the product was crawled (Dec 2015 – Jun 2016) |
| `product_name`, `brand` | Text — brand had heavy nulls and inconsistent casing |
| `product_category_tree` | JSON-like string: `["Main Cat >> Sub Cat >> ..."]` |
| `retail_price`, `discounted_price` | In INR; ~78 rows null |
| `is_FK_Advantage_product` | Boolean flag |
| `product_rating`, `overall_rating` | Mostly the literal string `"No rating available"` |
| `description`, `product_specifications` | Free text / JSON blobs — not used in analysis |

### 2.2 Cleaned file — `fk_clean.csv` (19,920 × 19)

Derived fields added during cleaning:

| New column | Logic |
|---|---|
| `discount_pct` | `(retail_price − discounted_price) / retail_price × 100` |
| `has_rating` | `True` if `product_rating` is not null |
| `main_category` | First level parsed from `product_category_tree` |
| `sub_category_1` | Second level; `"Not Specified"` when missing |
| `crawl_month` / `crawl_month_name` | Period + display name from `crawl_timestamp` |

---

## 3. Data Cleaning with Pandas (`fk_prj.ipynb`)

**Questions this stage answers:** *Are there duplicate products? How much price/rating data is missing or inconsistent? What is the discount percentage of each product? How can we parse the category tree into usable levels? Which products are rated?*

Step-by-step, in the order performed:

1. **Load & profile** — `pd.read_csv`, `shape`, `describe()`, `isnull().sum()`.
   Findings: `retail_price`/`discounted_price` had 78 nulls; `brand` had 5,864 nulls; `product_specifications` had 14 nulls.
2. **Duplicate check** — 0 duplicate `uniq_id`s, but **4 duplicate `pid`s**. Sorted by `crawl_timestamp` and kept the first occurrence: `20,000 → 19,998`.
3. **Drop missing prices** — dropped the 78 rows with null `retail_price`/`discounted_price`: `19,998 → 19,920`.
4. **Price sanity check** — 0 rows where `discounted_price > retail_price` (good); 2,287 rows where they are equal (i.e. 0% discount — a real case, not an error).
5. **Derived: `discount_pct`** — computed per row. Stats: mean 40.5%, median 45%, max 96.5%.
6. **Ratings** — verified `product_rating == overall_rating` for all rows → dropped redundant `overall_rating`. Replaced `"No rating available"` with `NaN`, converted to numeric. Only **9.2% of products have ratings**.
7. **Brand cleanup** — normalized with `str.strip().str.title()` (3,485 → 3,356 unique brands); filled remaining 5,851 nulls with `"Unknown"`.
8. **Category parsing** — split `product_category_tree` on `" >> "` to create `main_category` and `sub_category_1`; filled 325 missing sub-categories with `"Not Specified"`.
9. **Timestamps** — converted `crawl_timestamp` to datetime; added `crawl_month` (period) and `crawl_month_name` (e.g. `Dec 2015`).
10. **Export** — `to_csv("fk_clean.csv", index=False)`.

---

## 4. SQL Analysis — Business Questions & Reasoning

Below are the **23 business questions** investigated in SQL Server (the full query code lives in `SQL_analysis.sql`), grouped into 9 themes. Each question is paired with the reasoning — *why* it was asked from a business standpoint, and how it feeds the dashboard.

### 4.1 Data discovery
**Q1. How much data do we have?**
*Why it matters:* Establishes the scale of the analysis and confirms the pipeline (raw → clean → SQL) worked end-to-end before any deeper queries.

**Q2. What are the main categories in the data?**
*Why it matters:* Catalog breadth determines what the category page of the dashboard should surface and where merchandising depth exists.

**Q3. Which brands are available in the data?**
*Why it matters:* Understands the brand universe before any brand-level analysis; the presence of 'Unknown' immediately flags a data-quality issue.

### 4.2 Price extremes & averages
**Q4. What is the cheapest and most expensive product?**
*Why it matters:* Bounding the price range frames the whole business context — the catalogue spans cheap consumables to premium assets, which explains why later analysis must use price *buckets* rather than raw averages.

**Q5. What are the average retail price and average discounted price?**
*Why it matters:* The gap between the two averages (≈ Rs. 1,000) is the headline consumer-savings number that anchors the KPIs on every dashboard page.

**Q6. What is the average discount percentage?**
*Why it matters:* A 41% average discount is a strong pricing signal — it tells us Flipkart's catalogue runs on aggressive MRP-vs-sell-price positioning, and sets the baseline against which categories and brands are compared.

### 4.3 Data-quality checks
**Q7. How many products are FK Advantage, and how many are not?**
*Why it matters:* Splits the catalogue into Flipkart-first-party-adjacent vs regular inventory — the basis for the True/False slicer on the brand page.

**Q8. How many products have a NULL rating, and how many have a rating of 0?**
*Why it matters:* Distinguishes "no rating yet" from "rated zero" — critical before any rating analysis, so averages are not diluted by missing data.

**Q9. How many products have brand = 'Unknown'?**
*Why it matters:* A 29% unknown-brand share is a data-quality red flag — it justifies excluding 'Unknown' from brand rankings and explains the brand-level HAVING filters used later.

**Q10. How many products have sub_category_1 = 'Not Specified'?**
*Why it matters:* Quantifies how much of the catalogue has an incomplete category tree — the same bucket the dashboard must keep visible rather than silently drop.

**Q11. Does any pid repeat?**
*Why it matters:* Guarantees every aggregation below counts each product once; the 4 duplicates were already removed in pandas, so this is a verification step, not a fix.

### 4.4 Category-level analysis
**Q12. How many products are in each category, largest first?**
*Why it matters:* Directly feeds the "Top 10 Categories by Product Count" chart on the dashboard — tells merchandising where inventory depth (and therefore consumer choice) is strongest.

**Q13. What are the average price and average discount per category?**
*Why it matters:* Compares pricing *and* promotional intensity category-by-category, which drives the category-page KPIs and reveals which categories are value-driven vs premium.

**Q14. Which categories average more than 50% discount (with at least 100 products)?**
*Why it matters:* The `HAVING` filter is the business guardrail — it flags categories that are *systematically* deep-discounted at meaningful scale, not tiny outliers. These are the categories where price, not brand, is the buying driver.

### 4.5 Window functions — top expensive products per sub-category
**Q15. What are the 3 most expensive products in each sub-category?**
*Why it matters:* A window-function ranking that exposes the premium ceiling of every sub-category — useful for spotting where each category can stretch into higher-margin price points, and a classic SQL-interview pattern to demonstrate.

### 4.6 Brand-level analysis
**Q16. Who are the top 10 brands by product count (excluding Unknown)?**
*Why it matters:* Excludes the 29% 'Unknown' noise so the ranking reflects *real* brand presence — this is what feeds the "Top 10 Brands by Product Count" chart on the dashboard.

**Q17. Which brands have the highest average discount (with at least 3 products)?**
*Why it matters:* Without the HAVING filter, a 100% discount on a single product would top the list — the minimum-count guard keeps the answer statistically meaningful. This powers the "Top 10 Brands by Avg Discount%" chart on the brand page.

### 4.7 Discount distribution
**Q18. How many products have no discount (0%)?**
*Why it matters:* Identifies the share of catalogue sold at full MRP — a baseline against which promotional activity is measured, and explains the "0" slab on the dashboard slicers.

**Q19. How many products fall in each discount slab (0%, 1–25%, 26–50%, 51–75%, 75%+)?**
*Why it matters:* Builds the discount-slab distribution that becomes the dashboard's discount slicer and the stacked area on the category page — it shows the promotional mix across the whole catalogue in one query.

### 4.8 Price buckets
**Q20. How many Budget (<500), Medium (500–2000) and Premium (2000+) products are there, and what is each bucket's average discount?**
*Why it matters:* Subquery-based bucketing answers a real merchandising question: which price tier dominates, and are deeper discounts concentrated in a specific tier? This same CASE logic is reused as a calculated column in Power BI (Price Bucket), keeping the two tools consistent.

### 4.9 Rating analysis
**Q21. What is the average rating, counting rated products only?**
*Why it matters:* Restricting to rated products gives the true satisfaction signal (3.81/5) instead of a diluted average — the number that lands on the dashboard KPI cards.

**Q22. What percentage of products are rated, by category?**
*Why it matters:* Reviews are concentrated in a few categories; knowing which categories have review coverage (and which don't) tells merchandising where consumer feedback is actually available to guide decisions.

**Q23. Which category has the highest average rating (with at least 30 rated products)?**
*Why it matters:* The sample-size floor (≥30 rated products) prevents a tiny category with 2 perfect ratings from topping the list — a minimum-viability guardrail so the ranking is commercially meaningful.

---

## 5. Power BI Dashboard (`Dashboard.pbix`)

Three-page layout with a consistent blue-yellow theme, navigation buttons, and shared slicers.

### Business questions the dashboard answers
- **Page 1 (Summary):** How many products are there, at what average price/discount, and what is the total consumer savings? Which categories and brands dominate the catalogue? How is price distributed across Budget/Medium/High?
- **Page 2 (Category-wise):** Which categories discount the most? How does discount intensity vary by month and slab? Which categories generate the most consumer savings, and how do price buckets differ across categories?
- **Page 3 (Brand-wise):** Which brands offer the highest discounts? How do brands position on the discount-vs-savings trade-off? Which brands deliver the top consumer savings?

### Page 1 — Summary (Flipkart Product Price Analysis)
- **KPI cards:** Total Products (20K) · Avg Rating (3.81) · Avg Discount% (41) · Consumer Savings (20M)
- **Top 10 Categories by Product Count** — horizontal bar (Clothing leads with ~6.2K)
- **Top 10 Brands by Product Count** — bar
- **Price Distribution** — pie (Budget / Medium / High)
- **Inventory Source** — donut (FK Advantage True vs False)
- **Slicers:** Months, Discount Slab · **Navigation:** Category-wise / Brand-wise

### Page 2 — Category-wise Price Analysis
- **KPI/slicers:** Discount slabs (0 / 1–25% / 26–50% / 51–75% / 75%+), Price buckets (Budget / Medium / High)
- **Category-wise Discount** — horizontal bar (top categories by avg discount)
- **Month × Discount Slab** — stacked area chart; shows heavy discounting in Dec/Jan with a mid-year dip (seasonality)
- **Category-wise Consumer Savings** — treemap (Jewellery is the biggest savings driver)
- **Category-wise Price Bucket table** — matrix of Budget/Medium/High counts by category with row-level filtering
- **Slicer management:** Clear all slicers button

### Page 3 — Brand-wise Price Analysis
- **KPI cards:** Top Brand (Allure Auto) · Avg Rating (3.85) · Avg Discount% (43) · Consumer Savings (17M)
- **Top 10 Brands by Avg Discount%** — horizontal bar (Rajcrafts 97%, Bling 95%…)
- **Brand Positioning: Discount vs Savings** — bubble scatter (x: avg discount%, y: consumer savings, bubble size: savings) — the key strategic visual
- **Top 5 Brands by Consumer Savings** — bar (Karatcraft 2.19M, Allure Auto 1.31M…)
- **Slicers:** Discount slabs, FK Advantage (True/False) · **Navigation:** Category-wise / Summary

### DAX measures & calculated columns
- **`discount_pct` is NOT a DAX measure** — it was already computed in pandas during cleaning and ships as a column in `fk_clean`. The "Avg Discount%" KPI simply takes `AVERAGE('fk_clean'[discount_pct])`.
- **`Consumer Savings` is the genuine DAX measure** (no such column exists in the cleaned data, so it is calculated in Power BI):
```dax
Consumer Savings = SUMX ( 'fk_clean', 'fk_clean'[retail_price] - 'fk_clean'[discounted_price] )
```
- **Calculated column `Price Bucket`** (Budget < 500 / Medium 500–2000 / Premium ≥ 2000) — mirrors the SQL CASE logic, reused by the price-distribution pie and the category matrix.
- **`discount slab`** grouping (0 / 1–25% / 26–50% / 51–75% / 75%+) — reused by the slicers and the stacked area.

*(Note: measure names are as built in the model — confirm against your `.pbix` DAX pane.)*

---

## 6. Key Findings

1. **~95% of the catalogue sits in the medium price bucket (₹500–2000)** — Flipkart's price core is mid-market.
2. **Average discount is ~41%** of MRP; 2,287 products (~11%) have no discount at all.
3. **Consumer savings total ≈ ₹20M** across the dataset; on the brand view, top-5 brands account for ~₹5.9M.
4. **Clothing is the biggest category** (~6.2K products), followed by Jewellery (3.5K), Footwear (1.2K), and Mobiles & Accessories (1.1K).
5. **Seasonality:** discount intensity spikes in Dec–Jan (festive/sale season) and dips mid-year — visible in the month × slab stacked area.
6. **Brand strategy split (scatter):** *Karatcraft* delivers the highest savings (₹2.19M) at a moderate discount, while *Allure Auto* (top brand by product count) pairs a very high ~72% discount with ₹1.31M savings — high-discount, high-savings brands vs low-discount, low-savings brands.
7. **Ratings are sparse:** only 9.2% of products carry a rating; average rated score is **3.81/5**.
8. **Data quality handled:** 4 duplicate pids removed, 78 missing-price rows dropped, 5,851 null brands labelled `Unknown`, sub-categories with missing levels labelled `Not Specified`.

---

## 7. Files

| File | What |
|---|---|
| `fk.csv` | Raw scraped data (20K × 14) |
| `fk_clean.xls` | Cleaned, analysis-ready data (19,920 × 19) |
| `fk_prj.ipynb` | Pandas cleaning notebook (reproducible) |
| `SQL_analysis.sql` | Full SQL query set (SQL Server) |
| `Dashboard.pbix` | Power BI dashboard (3 pages, slicers, navigation) |

**Tech stack:** Python (pandas) · SQL Server · Power BI · Excel

*Questions or feedback: akshara.sharma [add your email/GitHub]*
