SELECT 
	item_id,
	cat_id,
	COUNT(*) AS days_on_sale,
	SUM(units_sold) AS total_units,
	ROUND(AVG(units_sold),2) AS avg_daily_demand,
	MAX(units_sold) AS max_daily_demand,
	ROUND(STDDEV_SAMP(units_sold),2) AS std_daily_demand
FROM sales
WHERE sale_date > DATE '2016-05-22' - 365
GROUP BY item_id, cat_id
ORDER BY avg_daily_demand DESC;