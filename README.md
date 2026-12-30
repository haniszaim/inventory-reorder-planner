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
| Order | 9 | Stock is at or below the reorder point |
| OK | 26 | No action needed |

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

**Protection period:** stock is checked once a day, so it must cover the lead time plus one
review day.

**Safety stock**, covering both higher demand and late delivery:

```text
Z x sqrt(protection period x demand std^2 + average demand^2 x lead time std^2)
```

**Reorder point:**

```text
average daily demand x protection period + safety stock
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

## Why these choices

| Choice | Reason |
|---|---|
| Best sellers in each category | Stockouts on fast sellers lose the most sales, and a mix allows categories to be compared |
| Last 365 days of demand | Recent sales matter most, and a full year includes every season once |
| Statistical safety stock, not max-average | Max-average is driven by one unusual day and would hold far more stock |
| Different service levels | Food sells fastest, so its stockouts lose the most sales. Slower hobby items can accept more risk |
| Cap on days of supply | Food can expire, and the order formula does not know that |
| Backtest | A formula's target is only a claim until it is tested on sales it has not seen |
| Monthly recalculation | Demand changed between years, so fixed reorder points went out of date |
| Measuring stock cost | Higher service needs money, and a manager has to weigh the two |

## What the analysis showed

- **Lead time matters as much as sales volume.** HOBBIES_1_048 sells 13.72 units a day and
  has a reorder point of 207. FOODS_3_252 sells 38.65 units a day and has a reorder point
  of 232. The hobby item's simulated lead time is 10 days, against 3 for the food item.
- **The choice of safety stock method matters.** For FOODS_3_090, the max-average method
  gives 1,151 units and the statistical method gives 142. Max-average is driven by the
  single busiest day.
- **Assumptions need a sense check.** My first ordering costs ($20 to $40 per product per
  order) produced orders covering more than 200 days. A store shares delivery costs across
  many products, so I lowered the cost and added a days-of-supply cap.

## Backtest: the targets were not met

I calculated reorder points from one year of sales (24 May 2014 to 23 May 2015), then
replayed the following year (to 22 May 2016) day by day, with simulated lead times.

- **Cycle service level:** share of order cycles with no lost sales before delivery.
- **Fill rate:** share of units demanded that were sold.

| Category | Target cycle service | Achieved | Fill rate |
|---|---|---|---|
| Foods | 98% | 83% | 98.4% |
| Household | 95% | 55% | 93.1% |
| Hobbies | 90% | 49% | 96.0% |

To find the causes, I changed one thing at a time:

| Cycle service | Original | Add one review day | Hindsight demand | Both |
|---|---|---|---|---|
| Foods | 83% | 94% | 82% | 95% |
| Household | 55% | 64% | 86% | 93% |
| Hobbies | 49% | 54% | 77% | 86% |

- **Review period.** Stock is checked once a day, so orders are often placed after stock is
  already below the reorder point. The formula ignored this. It was the main cause for Foods.
- **Demand shift.** Household demand in the test year was 45% higher than in the training
  year. Hobbies was 10% higher and Foods 6% lower.
- **Still unexplained.** All categories stay below target even with both changes. Uneven
  daily demand and weekday patterns are possible reasons that I have not tested.

"Hindsight demand" calculates reorder points from the test year itself. It only shows how
much the demand shift matters and could not be done in practice.

Because of this test, the SQL formula and dashboard now include the review day.

### Testing a remedy for the demand shift

I then recalculated the reorder points at the start of each month, using only sales from
before that month (review day included).

| Category | Target | Fixed all year | Monthly, last 365 days | Monthly, last 90 days |
|---|---|---|---|---|
| Foods | 98% | 94.2% | 94.3% | 93.6% |
| Household | 95% | 63.6% | 78.7% | 91.3% |
| Hobbies | 90% | 53.8% | 66.5% | 83.0% |

Monthly updates from recent sales helped Household and Hobbies a lot, but made little
difference to Foods. All three categories remain below target.

Treat this as promising, not proven:

- I compared the two window lengths on the test year itself, which favours the better one.

#### What the higher service costs

Average stock value over the test year, in USD at selling price:

| Category | Original formula | With review day | Monthly, last 90 days |
|---|---|---|---|
| Foods | 5,333 | 6,462 | 6,025 |
| Household | 2,753 | 2,996 | 3,519 |
| Hobbies | 2,614 | 2,793 | 3,654 |
| **Total** | **10,700** | **12,251** | **13,198** |

Compared with reorder points fixed for the year (review day included), monthly updates hold
about 8% more stock. Household cycle service rises from 64% to 91% and Hobbies from 54% to
83%. Foods holds 7% less stock with almost the same service. Compared with the original
formula, both changes together need about 23% more stock.

Selling price stands in for purchase cost, which M5 does not include. I have not estimated
the cost of a lost sale, so I cannot say whether the extra stock pays for itself.

The dashboard does **not** use monthly updates. It calculates from the last 365 days.

## Limitations

- **Service levels are not achieved.** See the backtest above.
- **Favourable product selection.** The 50 products were chosen using sales from the test
  year, so the backtest is not fully independent of them.
- **One simulated run.** The backtest uses one set of random lead times.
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
5. Run the other files in `SQL/` in numerical order, `02` to `08`. File `06` revises the
   assumptions made in `05`, and `08` adds the review day to `04`.
6. In Power BI, connect to the database and load `public.reorder_list`.
7. Run `2-backtest.ipynb` to repeat the backtest.
