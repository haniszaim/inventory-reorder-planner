# Inventory Reorder Planner

A planner that tells a store **what** to reorder, **when**, and **how much**, built for
store CA_1 and 50 of its products.

> Sales and prices come from the M5 Walmart dataset. **Stock levels, suppliers, lead times
> and costs are simulated.** The results demonstrate the method. They are not findings
> about Walmart.

![Dashboard](Dashboard.png)

## Result

For the simulated stock position on 22 May 2016:

| Status | Products | Meaning |
|---|---|---|
| Urgent | 15 | Stock runs out before a normal delivery could arrive |
| Order | 6 | Stock is at or below the reorder point |
| OK | 29 | No action needed |

Urgent items need more than a normal order, such as a faster delivery or a substitute.

## Data

| Data | Source |
|---|---|
| Daily unit sales, calendar, weekly prices | [M5 Forecasting Accuracy](https://www.kaggle.com/competitions/m5-forecasting-accuracy) (Kaggle) |
| Lead times and service levels | Simulated (`supplier_simulated`) |
| Ordering cost, holding rate, days-of-supply cap | Simulated (`cost_simulated`) |
| Stock on hand | Simulated (`stock_simulated`) |

**Product selection:** the best sellers by units in the last 365 days of data, with 17 from
Foods, 17 from Hobbies and 16 from Household. 16 of the 17 food products come from one
department (FOODS_3).

## Method

### 1. Prepare the data (Python, pandas)

1. Keep store CA_1.
2. Select the 50 products.
3. Reshape from one column per day to one row per product per day.
4. Join dates, events and weekly prices.
5. Remove days with no price, when the product was not on sale.

| Check | Result |
|---|---|
| Rows after reshaping (50 products x 1,941 days) | 97,050 |
| Rows removed (no price, zero units sold) | 12,593 |
| Rows in the clean file | 84,457 |
| Total units unchanged by cleaning | Yes |

### 2. Calculate (PostgreSQL)

Demand figures use the last 365 days of data.

**Safety stock**, covering both higher demand and late delivery:

```text
Z x sqrt(lead time x demand std^2 + average demand^2 x lead time std^2)
```

**Reorder point:**

```text
average daily demand x lead time + safety stock
```

**Order quantity** (Economic Order Quantity), limited by a maximum number of days of supply:

```text
sqrt(2 x annual demand x ordering cost / (holding rate x unit price))
```

### Simulated assumptions

| Category | Lead time, days (average / std) | Service level | Ordering cost (USD) | Holding rate per year | Max days of supply |
|---|---|---|---|---|---|
| Foods | 3 / 0.5 | 98% | 2.00 | 35% | 14 |
| Household | 7 / 1.5 | 95% | 2.50 | 25% | 60 |
| Hobbies | 10 / 2.0 | 90% | 3.00 | 20% | 90 |

### 3. Present (Power BI)

Counts by status, a category filter, and a list of products sorted by urgency.

## What the analysis showed

- **Lead time matters as much as sales volume.** HOBBIES_1_048 sells 13.72 units a day and
  has a reorder point of 192. FOODS_3_252 sells 38.65 units a day and has a reorder point
  of 186. The hobby item's simulated lead time is 10 days, against 3 for the food item.
- **The choice of safety stock method matters.** For FOODS_3_090, the max-average method
  gives 1,151 units and the statistical method gives 126. Max-average is driven by the
  single busiest day.
- **Assumptions need a sense check.** My first ordering costs ($20 to $40 per product per
  order) produced orders covering more than 200 days. A store shares delivery costs across
  many products, so I lowered the cost and added a days-of-supply cap.

## Limitations

- **Not backtested.** The service levels are targets. I have not yet replayed past sales to
  count how often these reorder points would have run out.
- **Simulated inputs.** Stock is spread between zero and twice the reorder point, so the
  number of urgent items reflects that choice.
- **Hidden lost sales.** M5 has no stock records, so some zero-sales days may be days when
  a product had run out.
- **Simple demand model.** It assumes roughly normal daily demand and does not model
  weekday, seasonal or event effects.
- **No stock on order.** Deliveries already on the way are ignored.
- **Simplified ordering.** One supplier per category, selling price used in place of
  purchase cost, and no case sizes or shelf space limits.

## How to run

Requirements: Python with pandas and Jupyter, PostgreSQL with pgAdmin, and Power BI Desktop.

1. Download the M5 data from Kaggle and unzip it into
   `data/raw/m5-forecasting-accuracy/`. The raw files are never edited.
2. Run `1-step1.ipynb` from the project folder. It writes `data/processed/sales_clean.csv`.
3. In pgAdmin, create a database named `inventory_planner`.
4. Run `SQL/01_create_table.sql`, then import `sales_clean.csv` into the `sales` table
   (format CSV, header on).
5. Run the other files in `SQL/` in numerical order, `02` to `07`. File `06` revises the
   assumptions made in `05`.
6. In Power BI, connect to the database and load `public.reorder_list`.
