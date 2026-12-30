-- SIMULATED DATA: revised assumptions
ALTER TABLE cost_simulated ADD COLUMN max_days_of_supply integer;

UPDATE cost_simulated SET ordering_cost = 2.00, max_days_of_supply = 14 WHERE cat_id = 'FOODS';
UPDATE cost_simulated SET ordering_cost = 2.50, max_days_of_supply = 60 WHERE cat_id = 'HOUSEHOLD';
UPDATE cost_simulated SET ordering_cost = 3.00, max_days_of_supply = 90 WHERE cat_id = 'HOBBIES';

CREATE OR REPLACE VIEW order_quantities AS
WITH latest_price AS (
    SELECT DISTINCT ON (item_id) item_id, sell_price
    FROM sales
    ORDER BY item_id, sale_date DESC
),
calc AS (
    SELECT r.item_id, r.cat_id, r.avg_daily_demand, r.reorder_point,
           p.sell_price, c.max_days_of_supply,
           CEIL(SQRT(2 * r.avg_daily_demand * 365 * c.ordering_cost
                     / (c.holding_rate * p.sell_price))) AS eoq_quantity
    FROM reorder_points r
    JOIN latest_price p ON p.item_id = r.item_id
    JOIN cost_simulated c ON c.cat_id = r.cat_id
),
capped AS (
    SELECT *,
           LEAST(eoq_quantity,
                 CEIL(avg_daily_demand * max_days_of_supply)) AS order_quantity
    FROM calc
)
SELECT item_id, cat_id, avg_daily_demand, reorder_point, sell_price,
       order_quantity,
       ROUND(order_quantity / avg_daily_demand, 1) AS days_of_supply,
       eoq_quantity, max_days_of_supply
FROM capped;

SELECT * FROM order_quantities ORDER BY days_of_supply DESC;