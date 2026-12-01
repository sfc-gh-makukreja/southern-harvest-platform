-- SLS-17: Semantic view for the CFO agent, with verified queries
-- Environment: TEST
-- Depends on agent/test/01_analytics_views.sql
-- Generated from GET_DDL after agent-studio audit/VQR work in DEV; edit the cortex_project YAML, redeploy, re-export.

create or replace semantic view SOUTHERN_HARVEST_TEST.CONSUMPTION.TASTYBYTES_CFO_SV
	tables (
		INVENTORY as SOUTHERN_HARVEST_TEST.CONSUMPTION.TRUCK_INVENTORY primary key (INVENTORY_ID) comment='Ingredient stock on hand per truck',
		SALES as SOUTHERN_HARVEST_TEST.CONSUMPTION.TASTYBYTES_ANALYTICS primary key (ORDER_ID,LINE_NUMBER) comment='Order lines (one row per item sold) with typical weather for that city and day of year',
		SHIFTS as SOUTHERN_HARVEST_TEST.CONSUMPTION.TRUCK_SHIFTS primary key (SHIFT_ID) comment='Employee shifts per truck with labour cost',
		TRUCKS as SOUTHERN_HARVEST_TEST.CONSUMPTION.DIM_TRUCK primary key (TRUCK_ID) comment='Food trucks with their city and country'
	)
	relationships (
		INVENTORY_TO_TRUCKS as INVENTORY(TRUCK_ID) references TRUCKS(TRUCK_ID),
		SALES_TO_TRUCKS as SALES(TRUCK_ID) references TRUCKS(TRUCK_ID),
		SHIFTS_TO_TRUCKS as SHIFTS(TRUCK_ID) references TRUCKS(TRUCK_ID)
	)
	facts (
		INVENTORY.ON_HAND as QUANTITY_ON_HAND comment='Quantity of the ingredient on hand',
		SALES.LINE_DISCOUNT as DISCOUNT comment='Discount amount on the order line',
		SALES.LINE_QUANTITY as QUANTITY comment='Units sold on the order line',
		SALES.LINE_REVENUE as LINE_TOTAL comment='Revenue for the order line after discount',
		SALES.TYPICAL_AVG_TEMP as TYPICAL_AVG_TEMP_F comment='Typical average air temperature (F) for the city on that day of year',
		SALES.TYPICAL_RAIN_PCT as TYPICAL_RAIN_CHANCE_PCT comment='Typical chance of rain (%) for the city on that day of year',
		SHIFTS.SHIFT_COST as LABOUR_COST comment='Hours worked x hourly rate',
		SHIFTS.SHIFT_HOURS as HOURS_WORKED comment='Hours worked in the shift'
	)
	dimensions (
		INVENTORY.BELOW_REORDER as BELOW_REORDER_LEVEL comment='TRUE when stock is at or below its reorder level',
		INVENTORY.INGREDIENT as INGREDIENT_NAME comment='Ingredient name',
		SALES.CUISINE_TYPE as CUISINE_TYPE comment='Cuisine type',
		SALES.CUSTOMER_ID as CUSTOMER_ID comment='Customer identifier',
		SALES.HAS_WEATHER as HAS_WEATHER comment='TRUE when typical weather is available for the city',
		SALES.ITEM_NAME as ITEM_NAME with synonyms=('menu item','product') comment='Menu item sold',
		SALES.MENU_NAME as MENU_NAME comment='Menu the item belongs to',
		SALES.ORDER_DATE as ORDER_DATE comment='Date of the order',
		SALES.ORDER_ID as ORDER_ID comment='Order identifier',
		SALES.ORDER_MONTH as DATE_TRUNC('MONTH', ORDER_DATE) comment='Month of the order',
		SALES.ORDER_STATUS as ORDER_STATUS comment='Order status',
		SALES.ORDER_WEEK as DATE_TRUNC('WEEK', ORDER_DATE) comment='Week of the order (starting Monday)',
		SALES.PAYMENT_METHOD as PAYMENT_METHOD comment='Payment method',
		SALES.WEATHER_BAND as CASE WHEN TYPICAL_AVG_TEMP_F IS NULL THEN 'No weather data'
                                 WHEN TYPICAL_AVG_TEMP_F >= 75 THEN 'Hot (75F+)'
                                 WHEN TYPICAL_AVG_TEMP_F >= 60 THEN 'Mild (60-75F)'
                                 ELSE 'Cool (<60F)' END comment='Typical temperature band for the city and day of year',
		SHIFTS.EMPLOYEE_ROLE as EMPLOYEE_ROLE comment='Role worked in the shift',
		SHIFTS.SHIFT_DATE as SHIFT_DATE comment='Date of the shift',
		TRUCKS.CITY as CITY with synonyms=('location','market') comment='City the truck operates in',
		TRUCKS.COUNTRY as COUNTRY comment='Country the truck operates in',
		TRUCKS.TRUCK_CONFIG as TRUCK_CONFIG comment='Truck configuration',
		TRUCKS.TRUCK_NAME as TRUCK_NAME with synonyms=('food truck','truck') comment='Name of the food truck'
	)
	metrics (
		INVENTORY.ITEMS_BELOW_REORDER as COUNT_IF(inventory.below_reorder) comment='Ingredients at or below reorder level',
		SALES.AVG_ORDER_VALUE as SUM(sales.line_revenue) / NULLIF(COUNT(DISTINCT sales.order_id), 0) comment='Average revenue per order',
		SALES.AVG_TYPICAL_TEMP as AVG(sales.typical_avg_temp) comment='Average typical temperature (F) across order lines',
		SALES.CUSTOMER_COUNT as COUNT(DISTINCT sales.customer_id) comment='Number of distinct customers',
		SALES.ORDER_COUNT as COUNT(DISTINCT sales.order_id) comment='Number of orders',
		SALES.TOTAL_DISCOUNT as SUM(sales.line_discount) comment='Total discounts given',
		SALES.TOTAL_REVENUE as SUM(sales.line_revenue) comment='Total revenue (sum of order line totals, excludes tips)',
		SALES.UNITS_SOLD as SUM(sales.line_quantity) comment='Total units sold',
		SHIFTS.TOTAL_LABOUR_COST as SUM(shifts.shift_cost) comment='Total labour cost',
		SHIFTS.TOTAL_LABOUR_HOURS as SUM(shifts.shift_hours) comment='Total hours worked'
	)
	comment='SLS-17: CFO view of TastyBytes food truck sales, labour, inventory and typical weather. Orders span 2024-07-10 to 2024-10-05.'
	ai_verified_queries (
		VQR_01 AS ( 
QUESTION 'Which food trucks had the highest sales last week?' 
VERIFIED_AT 1796083200
VERIFIED_BY 'crew-coder'
ONBOARDING_QUESTION true
SQL 'WITH last_week AS (SELECT DATE_TRUNC(''WEEK'', MAX(s0.order_date)) AS week_start FROM sales s0) SELECT t.truck_name, t.city, SUM(s.line_revenue) AS total_revenue, COUNT(DISTINCT s.order_id) AS order_count, MIN(lw.week_start) AS week_start FROM sales s JOIN trucks t ON s.truck_id = t.truck_id CROSS JOIN last_week lw WHERE s.order_date >= lw.week_start AND s.order_date < DATEADD(DAY, 7, lw.week_start) GROUP BY t.truck_name, t.city ORDER BY total_revenue DESC NULLS LAST'),
		VQR_02 AS ( 
QUESTION 'How did weather affect sales by location?' 
VERIFIED_AT 1796083200
VERIFIED_BY 'crew-coder'
ONBOARDING_QUESTION true
SQL 'SELECT t.city, s.weather_band, SUM(s.line_revenue) AS total_revenue, COUNT(DISTINCT s.order_id) AS order_count, SUM(s.line_revenue) / NULLIF(COUNT(DISTINCT s.order_id), 0) AS avg_order_value FROM sales s JOIN trucks t ON s.truck_id = t.truck_id GROUP BY t.city, s.weather_band ORDER BY t.city, total_revenue DESC NULLS LAST'),
		VQR_03 AS ( 
QUESTION 'What is total revenue and average order value by city?' 
VERIFIED_AT 1796083200
VERIFIED_BY 'crew-coder'
ONBOARDING_QUESTION true
SQL 'SELECT t.city, SUM(s.line_revenue) AS total_revenue, COUNT(DISTINCT s.order_id) AS order_count, SUM(s.line_revenue) / NULLIF(COUNT(DISTINCT s.order_id), 0) AS avg_order_value FROM sales s JOIN trucks t ON s.truck_id = t.truck_id GROUP BY t.city ORDER BY total_revenue DESC NULLS LAST'),
		VQR_04 AS ( 
QUESTION 'What is monthly revenue?' 
VERIFIED_AT 1796083200
VERIFIED_BY 'crew-coder'
ONBOARDING_QUESTION false
SQL 'SELECT s.order_month, SUM(s.line_revenue) AS total_revenue, COUNT(DISTINCT s.order_id) AS order_count FROM sales s GROUP BY s.order_month ORDER BY s.order_month'),
		VQR_05 AS ( 
QUESTION 'What are the top 5 menu items by revenue?' 
VERIFIED_AT 1796083200
VERIFIED_BY 'crew-coder'
ONBOARDING_QUESTION false
SQL 'SELECT s.item_name, SUM(s.line_revenue) AS total_revenue, SUM(s.line_quantity) AS units_sold FROM sales s GROUP BY s.item_name ORDER BY total_revenue DESC NULLS LAST LIMIT 5'),
		VQR_06 AS ( 
QUESTION 'What is labour cost compared with revenue for each truck?' 
VERIFIED_AT 1796083200
VERIFIED_BY 'crew-coder'
ONBOARDING_QUESTION true
SQL 'WITH rev AS (SELECT s.truck_id, SUM(s.line_revenue) AS total_revenue FROM sales s GROUP BY s.truck_id), lab AS (SELECT sh.truck_id, SUM(sh.shift_cost) AS total_labour_cost, SUM(sh.shift_hours) AS total_labour_hours FROM shifts sh GROUP BY sh.truck_id) SELECT t.truck_name, t.city, COALESCE(r.total_revenue, 0) AS total_revenue, COALESCE(l.total_labour_cost, 0) AS total_labour_cost, l.total_labour_hours, l.total_labour_cost / NULLIF(r.total_revenue, 0) AS labour_cost_to_revenue FROM trucks t LEFT JOIN rev r ON r.truck_id = t.truck_id LEFT JOIN lab l ON l.truck_id = t.truck_id ORDER BY total_revenue DESC NULLS LAST'),
		VQR_07 AS ( 
QUESTION 'Which trucks have ingredients below their reorder level?' 
VERIFIED_AT 1796083200
VERIFIED_BY 'crew-coder'
ONBOARDING_QUESTION true
SQL 'SELECT t.truck_name, t.city, i.ingredient, i.on_hand FROM inventory i JOIN trucks t ON i.truck_id = t.truck_id WHERE i.below_reorder = TRUE ORDER BY t.truck_name, i.ingredient'),
		VQR_08 AS ( 
QUESTION 'What share of revenue comes from each payment method?' 
VERIFIED_AT 1796083200
VERIFIED_BY 'crew-coder'
ONBOARDING_QUESTION false
SQL 'SELECT s.payment_method, SUM(s.line_revenue) AS total_revenue, SUM(s.line_revenue) / SUM(SUM(s.line_revenue)) OVER () AS revenue_share FROM sales s GROUP BY s.payment_method ORDER BY total_revenue DESC NULLS LAST'),
		VQR_09 AS ( 
QUESTION 'How much revenue did each country generate and how many customers did it serve?' 
VERIFIED_AT 1796083200
VERIFIED_BY 'crew-coder'
ONBOARDING_QUESTION false
SQL 'SELECT t.country, SUM(s.line_revenue) AS total_revenue, COUNT(DISTINCT s.customer_id) AS customer_count FROM sales s JOIN trucks t ON s.truck_id = t.truck_id GROUP BY t.country ORDER BY total_revenue DESC NULLS LAST'),
		VQR_10 AS ( 
QUESTION 'What were total discounts by truck?' 
VERIFIED_AT 1796083200
VERIFIED_BY 'crew-coder'
ONBOARDING_QUESTION false
SQL 'SELECT t.truck_name, SUM(s.line_discount) AS total_discount, SUM(s.line_revenue) AS total_revenue FROM sales s JOIN trucks t ON s.truck_id = t.truck_id GROUP BY t.truck_name ORDER BY total_discount DESC NULLS LAST')
	)
	with extension (CA='{"tables":[{"name":"INVENTORY","dimensions":[{"name":"BELOW_REORDER"},{"name":"INGREDIENT"}],"facts":[{"name":"ON_HAND"}],"metrics":[{"name":"ITEMS_BELOW_REORDER"}]},{"name":"SALES","dimensions":[{"name":"CUISINE_TYPE"},{"name":"CUSTOMER_ID"},{"name":"HAS_WEATHER"},{"name":"ITEM_NAME"},{"name":"MENU_NAME"},{"name":"ORDER_DATE"},{"name":"ORDER_ID"},{"name":"ORDER_MONTH"},{"name":"ORDER_STATUS"},{"name":"ORDER_WEEK"},{"name":"PAYMENT_METHOD"},{"name":"WEATHER_BAND"}],"facts":[{"name":"LINE_DISCOUNT"},{"name":"LINE_QUANTITY"},{"name":"LINE_REVENUE"},{"name":"TYPICAL_AVG_TEMP"},{"name":"TYPICAL_RAIN_PCT"}],"metrics":[{"name":"AVG_ORDER_VALUE"},{"name":"AVG_TYPICAL_TEMP"},{"name":"CUSTOMER_COUNT"},{"name":"ORDER_COUNT"},{"name":"TOTAL_DISCOUNT"},{"name":"TOTAL_REVENUE"},{"name":"UNITS_SOLD"}]},{"name":"SHIFTS","dimensions":[{"name":"EMPLOYEE_ROLE"},{"name":"SHIFT_DATE"}],"facts":[{"name":"SHIFT_COST"},{"name":"SHIFT_HOURS"}],"metrics":[{"name":"TOTAL_LABOUR_COST"},{"name":"TOTAL_LABOUR_HOURS"}]},{"name":"TRUCKS","dimensions":[{"name":"CITY"},{"name":"COUNTRY"},{"name":"TRUCK_CONFIG"},{"name":"TRUCK_NAME"}]}],"relationships":[{"name":"INVENTORY_TO_TRUCKS"},{"name":"SALES_TO_TRUCKS"},{"name":"SHIFTS_TO_TRUCKS"}]}');

-- Verification: revenue by truck through the semantic view
SELECT * FROM SEMANTIC_VIEW(
  SOUTHERN_HARVEST_TEST.CONSUMPTION.TASTYBYTES_CFO_SV
  DIMENSIONS trucks.truck_name, trucks.city
  METRICS sales.total_revenue, sales.order_count
) ORDER BY total_revenue DESC;
