-- Protection period = simulated lead time + 1 day review period
CREATE OR REPLACE VIEW reorder_points AS
WITH demand AS (
    SELECT item_id, cat_id,
           AVG(units_sold)         AS avg_demand,
           STDDEV_SAMP(units_sold) AS std_demand,
           MAX(units_sold)         AS max_demand
    FROM sales
    WHERE sale_date > DATE '2016-05-22' - 365
    GROUP BY item_id, cat_id
),
calc AS (
    SELECT d.*, s.avg_lead_time_days AS lead_time, s.max_lead_time_days,
           s.avg_lead_time_days + 1 AS protection_days,
           s.z_score * SQRT(
               (s.avg_lead_time_days + 1) * POWER(d.std_demand, 2)
             + POWER(d.avg_demand, 2) * POWER(s.std_lead_time_days, 2)
           ) AS safety_stock
    FROM demand d
    JOIN supplier_simulated s ON s.cat_id = d.cat_id
)
SELECT item_id, cat_id,
       ROUND(avg_demand, 2)                                 AS avg_daily_demand,
       lead_time                                            AS simulated_lead_time_days,
       CEIL(safety_stock)                                   AS safety_stock,
       CEIL(avg_demand * protection_days + safety_stock)    AS reorder_point,
       CEIL(max_demand * max_lead_time_days
            - avg_demand * lead_time)                       AS max_avg_safety_stock
FROM calc;

SELECT status, COUNT(*) FROM reorder_list GROUP BY status ORDER BY status;