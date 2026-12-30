-- SIMULATED DATA: stock levels are generated, not real records
CREATE TABLE stock_simulated AS
SELECT item_id,
       ROUND(reorder_point * 2
             * (('x' || substr(md5(item_id), 1, 7))::bit(28)::int % 1000)
             / 1000.0)::integer AS stock_on_hand,
       DATE '2016-05-22' AS as_of_date
FROM reorder_points;

CREATE VIEW reorder_list AS
SELECT r.item_id, r.cat_id, s.stock_on_hand AS simulated_stock,
       r.reorder_point,
       ROUND(s.stock_on_hand / r.avg_daily_demand, 1) AS days_of_stock_left,
       r.simulated_lead_time_days,
       CASE
           WHEN s.stock_on_hand / r.avg_daily_demand < r.simulated_lead_time_days
               THEN '1 URGENT'
           WHEN s.stock_on_hand <= r.reorder_point THEN '2 ORDER'
           ELSE '3 OK'
       END AS status,
       CASE WHEN s.stock_on_hand <= r.reorder_point
            THEN q.order_quantity ELSE 0
       END AS suggested_order
FROM reorder_points r
JOIN stock_simulated s ON s.item_id = r.item_id
JOIN order_quantities q ON q.item_id = r.item_id;

SELECT * FROM reorder_list ORDER BY status, days_of_stock_left;