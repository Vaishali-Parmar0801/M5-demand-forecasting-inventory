# Demand Forecasting & Inventory Optimization (Walmart M5)

Forecasting what each Walmart store will sell, and deciding **how much stock to keep and when to reorder**.

**Tools:** Python (pandas, NumPy, SciPy, statsforecast, hierarchicalforecast, matplotlib) · PostgreSQL · Excel

---

## Key results

| | Result |
|---|---|
| 📉 Empty-shelf days | **2.96% → 0.44%** (85% fewer) |
| 🛒 Customer demand served | **96.3% → 99.2%** |
| 💰 Total inventory cost | **$74,837 → $51,833 per year** (about $23,000 saved) |
| 🔗 Gap between forecast levels | **29.5 units/day → 0** |
| 🎯 Forecast accuracy (Total level) | MinT is **11.8% more accurate** than "repeat last week" |
| ✅ SQL vs Python check | **0 mismatches** across 1,400 product-stores |

---

## The business problem

- Stores use one simple rule: **every week, order enough for 3 weeks of sales**, the same for every product.
- Fast sellers run out, while slow sellers fill the backroom: **2.96%** of product-days have an empty shelf.
- Forecasts for products, stores and states are made separately and **don't add up** (up to 29.5 units/day apart).

**Goal:** forecast better at every level, then turn the forecast into a smarter stock policy.

---

## Data

[Walmart M5 Forecasting dataset (Kaggle)](https://www.kaggle.com/competitions/m5-forecasting-accuracy/data)

| What | Number |
|---|---|
| Products x stores | 30,490 (3,049 products in 10 stores) |
| Days of sales | 1,941 (2011 to 2016) |
| States | California, Texas, Wisconsin |
| Categories | FOODS, HOUSEHOLD, HOBBIES |
| Files | `sales_train_evaluation.csv`, `calendar.csv`, `sell_prices.csv` |

> The raw CSV files are **not included** in this repository because they are too large for GitHub (up to 194 MB).
> Download them from Kaggle and place them in the `Raw_Data/` folder.

---

## Project steps

### 1. Data quality & cleaning
- **68%** of product-days have zero sales (59.5% after removing days before a product launched)
- **5 Christmas days** have almost no sales because stores were closed. **2,800** values were replaced with the average of the same weekday one week before and after
- Sample of **140 products** (20 per department) × 10 stores = **1,400 series**, from 28 April 2014
- **1,058,400** clean rows · **0** missing prices
- Train / test split: last **28 days** kept for testing (1,401,909 training units, 59,363 test units)

### 2. Exploratory analysis
- FOODS brings **55%** of revenue ($2.18M of $3.98M)
- **CA_3** is the biggest store (217,818 units)
- Saturday and Sunday are the busiest days

### 3. Hypothesis tests

| Idea tested | Result | Difference | p-value | Verdict |
|---|---|---|---|---|
| SNAP days sell more (CA) | 869 vs 829 | +4.8% | 0.0016 | ✅ True |
| SNAP days sell more (TX) | 656 vs 610 | +7.5% | 0.000001 | ✅ True |
| SNAP days sell more (WI) | 510 vs 433 | +17.7% | < 0.000001 | ✅ True |
| Weekends sell more | 2,323 vs 1,767 | +31.5% | < 0.000001 | ✅ True |
| Event days change sales | 1,882 vs 1,929 | −2.4% | 0.26 | ❌ Not proven |
| Lower price sells more | 9.42 vs 9.22 | +2.2% | 0.76 | ❌ Not proven |

### 4. Hierarchical forecasting
Forecasts at **6 levels** (1,514 series): Total (1) → State (3) → Store (10) → Store + Category (30) → Store + Department (70) → Product + Store (1,400).

- **Model:** AutoETS (learns trend + weekly pattern). **Benchmark:** SeasonalNaive (repeat last week)
- **Reconciliation:** BottomUp and **MinT**, which adjust the forecasts so all levels add up

| Level (RMSE, lower is better) | Repeat last week | Base | BottomUp | **MinT** |
|---|---|---|---|---|
| Total | 173.1 | 156.3 | 153.8 | **152.8** |
| State | 76.7 | 75.5 | 73.5 | **72.2** |
| Store | 32.0 | **27.0** | 27.4 | 27.1 |
| Product-Store | 1.72 | 1.32 | 1.32 | **1.31** |
| Gap between levels | 0 | 29.5 units | 0 | **0** |

MinT is the most accurate at **5 of 6 levels**, and its numbers always add up.

### 5. Inventory policy
For every product-store, using the MinT forecast:

| | Meaning | Average (95% / 99%) |
|---|---|---|
| **Safety stock** | extra stock in case demand is high or the truck is late | 5.5 / 7.8 units |
| **Reorder point** | "when stock falls to this, order now" | 11.2 / 13.5 units |
| **Order size** | best amount per order, fitted to backroom space and full cases | 19.6 / 14.8 units |

Each store gets only **90%** of today's backroom space (141 to 347 cubic feet).

### 6. Simulation: new policy vs old rule
100 runs × 182 days, with the same random demand for every policy:

| | Old rule | New 95% | New 99% |
|---|---|---|---|
| Demand served | 96.29% | 98.65% | **99.18%** |
| Empty-shelf days | 2.96% | 0.67% | **0.44%** |
| Lost units / year | 28,728 | 10,441 | **6,362** |
| Holding cost / year | $15,357 | **$12,834** | $12,953 |
| Ordering cost / year | $59,481 | **$28,939** | $38,880 |
| **Total cost / year** | $74,837 | **$41,773** | $51,833 |

### 7. SQL validation (PostgreSQL)
- Loaded the 1,400 product-store policies into the `inventory_policy` table
- Recalculated safety stock in SQL: **0 mismatches** with Python
- Store-level summary: CA_3 needs the most safety stock (1,530 units), CA_4 the least (787)

---

## Recommendations

1. **One forecast for everyone (MinT):** removes the 29.5-unit gap and is the most accurate.
2. **Replace the 3-week rule:** 85% fewer empty shelves, about $23,000 a year saved.
3. **Stock up before weekends and SNAP days:** +31.5% on weekends, +17.7% on SNAP days in Wisconsin.
4. **No extra stock for small price cuts or events:** no proof they increase sales.
5. **99% service for best sellers, 95% for slow sellers:** 99% sells 4,079 more units a year but costs $9,941 more in ordering.

---

## Repository structure

```
├── Hierarchical_Forecasting_Optimization.ipynb  # full analysis: cleaning → EDA → tests → forecasting → inventory → simulation
├── retail_db.sql                    # PostgreSQL tables, analysis queries and SQL-vs-Python validation
├── M5_Project_Presentation.pdf      # 13-slide project presentation
├── Charts/                          # all charts saved from the notebook
├── Proceed_Data/
│   └── M5_clean_data.xlsx           # clean data: cleaning log, store/category/item summaries, weekly sales
├── output/
│   ├── M5_results.xlsx              # hypothesis tests, forecast accuracy, inventory policy, capacity, simulation
│   └── inventory_policy.csv         # 1,400 product-store policies (loaded into PostgreSQL)
└── Raw_Data/                        # put the Kaggle CSV files here (not uploaded, too large)
```

> `Proceed_Data/M5_clean_daily.csv` (160 MB, one row per product-store-day) is created by the notebook but not uploaded, because it is too large for GitHub.

---

## How to run

1. Download the M5 data from Kaggle and put `calendar.csv`, `sales_train_evaluation.csv` and `sell_prices.csv` in `Raw_Data/` (update the file paths in the notebook's loading cell if needed).
2. Install the libraries:
   ```
   pip install pandas numpy scipy matplotlib openpyxl statsforecast hierarchicalforecast
   ```
3. Open `Hierarchical_Forecasting_Optimization.ipynb` and click **Restart & Run All** (about 5 minutes).
4. For SQL: create a `retail_db` database in PostgreSQL, run `retail_db.sql`, and import `output/inventory_policy.csv` into the `inventory_policy` table (CSV, header on).

---

## Assumptions & limitations

- M5 has no cost data. These values are **assumptions**:
  - unit cost = 70% of price
  - holding cost 25% per year
  - $1 per order
  - delivery time: FOODS 3 days, HOUSEHOLD 5, HOBBIES 7
  - case packs: FOODS 6, HOUSEHOLD 4, HOBBIES 2
- The analysis uses a sample of **140 products**, not all 3,049.
- The simulation uses demand from the **last 28 days** only.
- Events and price changes were tested on total sales, not per product.
