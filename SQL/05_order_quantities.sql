-- SIMULATED DATA: ordering cost and holding rate are assumptions
CREATE TABLE cost_simulated (
    cat_id         text          PRIMARY KEY,
    ordering_cost  numeric(8,2)  NOT NULL,  -- per order, in US dollars
    holding_rate   numeric(4,2)  NOT NULL   -- share of unit price, per year
);

INSERT INTO cost_simulated VALUES
    ('FOODS', 20, 0.35),
    ('HOUSEHOLD', 25, 0.25),
    ('HOBBIES', 40, 0.20);

CREATE VIEW order_quantities AS
WITH latest_price AS (
    SELECT DISTINCT ON (item_id) item_id, sell_price
    FROM sales
    ORDER BY item_id, sale_date DESC
),
calc AS (
    SELECT r.item_id, r.cat_id, r.avg_daily_demand, r.reorder_point,
           p.sell_price,
           CEIL(SQRT(2 * r.avg_daily_demand * 365 * c.ordering_cost
                     / (c.holding_rate * p.sell_price))) AS order_quantity
    FROM reorder_points r
    JOIN latest_price p ON p.item_id = r.item_id
    JOIN cost_simulated c ON c.cat_id = r.cat_id
)
SELECT *, ROUND(order_quantity / avg_daily_demand, 1) AS days_of_supply
FROM calc;

SELECT * FROM order_quantities ORDER BY days_of_supply DESC;