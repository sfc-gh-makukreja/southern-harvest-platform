-- SLS-17: Semantic view for the CFO agent
-- Environment: PROD
-- Depends on agent/prod/01_analytics_views.sql

USE ROLE SYSADMIN;

CREATE OR REPLACE SEMANTIC VIEW SOUTHERN_HARVEST_PROD.CONSUMPTION.TASTYBYTES_CFO_SV
  TABLES (
    trucks AS SOUTHERN_HARVEST_PROD.CONSUMPTION.DIM_TRUCK
      PRIMARY KEY (TRUCK_ID)
      COMMENT = 'Food trucks with their city and country',
    sales AS SOUTHERN_HARVEST_PROD.CONSUMPTION.TASTYBYTES_ANALYTICS
      PRIMARY KEY (ORDER_ID, LINE_NUMBER)
      COMMENT = 'Order lines (one row per item sold) with typical weather for that city and day of year',
    shifts AS SOUTHERN_HARVEST_PROD.CONSUMPTION.TRUCK_SHIFTS
      PRIMARY KEY (SHIFT_ID)
      COMMENT = 'Employee shifts per truck with labour cost',
    inventory AS SOUTHERN_HARVEST_PROD.CONSUMPTION.TRUCK_INVENTORY
      PRIMARY KEY (INVENTORY_ID)
      COMMENT = 'Ingredient stock on hand per truck'
  )
  RELATIONSHIPS (
    sales_to_trucks     AS sales (TRUCK_ID)     REFERENCES trucks,
    shifts_to_trucks    AS shifts (TRUCK_ID)    REFERENCES trucks,
    inventory_to_trucks AS inventory (TRUCK_ID) REFERENCES trucks
  )
  FACTS (
    sales.line_revenue      AS LINE_TOTAL   COMMENT = 'Revenue for the order line after discount',
    sales.line_quantity     AS QUANTITY     COMMENT = 'Units sold on the order line',
    sales.line_discount     AS DISCOUNT     COMMENT = 'Discount amount on the order line',
    sales.typical_avg_temp  AS TYPICAL_AVG_TEMP_F      COMMENT = 'Typical average air temperature (F) for the city on that day of year',
    sales.typical_rain_pct  AS TYPICAL_RAIN_CHANCE_PCT COMMENT = 'Typical chance of rain (%) for the city on that day of year',
    shifts.shift_hours      AS HOURS_WORKED COMMENT = 'Hours worked in the shift',
    shifts.shift_cost       AS LABOUR_COST  COMMENT = 'Hours worked x hourly rate',
    inventory.on_hand       AS QUANTITY_ON_HAND COMMENT = 'Quantity of the ingredient on hand'
  )
  DIMENSIONS (
    trucks.truck_name    AS TRUCK_NAME   WITH SYNONYMS = ('food truck', 'truck') COMMENT = 'Name of the food truck',
    trucks.city          AS CITY         WITH SYNONYMS = ('location', 'market') COMMENT = 'City the truck operates in',
    trucks.country       AS COUNTRY      COMMENT = 'Country the truck operates in',
    trucks.truck_config  AS TRUCK_CONFIG COMMENT = 'Truck configuration',
    sales.order_id       AS ORDER_ID     COMMENT = 'Order identifier',
    sales.order_date     AS ORDER_DATE   COMMENT = 'Date of the order',
    sales.order_month    AS DATE_TRUNC('MONTH', ORDER_DATE) COMMENT = 'Month of the order',
    sales.order_week     AS DATE_TRUNC('WEEK', ORDER_DATE)  COMMENT = 'Week of the order (starting Monday)',
    sales.order_status   AS ORDER_STATUS   COMMENT = 'Order status',
    sales.payment_method AS PAYMENT_METHOD COMMENT = 'Payment method',
    sales.customer_id    AS CUSTOMER_ID    COMMENT = 'Customer identifier',
    sales.item_name      AS ITEM_NAME      WITH SYNONYMS = ('menu item', 'product') COMMENT = 'Menu item sold',
    sales.menu_name      AS MENU_NAME      COMMENT = 'Menu the item belongs to',
    sales.cuisine_type   AS CUISINE_TYPE   COMMENT = 'Cuisine type',
    sales.has_weather    AS HAS_WEATHER    COMMENT = 'TRUE when typical weather is available for the city',
    sales.weather_band   AS CASE WHEN TYPICAL_AVG_TEMP_F IS NULL THEN 'No weather data'
                                 WHEN TYPICAL_AVG_TEMP_F >= 75 THEN 'Hot (75F+)'
                                 WHEN TYPICAL_AVG_TEMP_F >= 60 THEN 'Mild (60-75F)'
                                 ELSE 'Cool (<60F)' END
                         COMMENT = 'Typical temperature band for the city and day of year',
    shifts.shift_date    AS SHIFT_DATE    COMMENT = 'Date of the shift',
    shifts.employee_role AS EMPLOYEE_ROLE COMMENT = 'Role worked in the shift',
    inventory.ingredient AS INGREDIENT_NAME COMMENT = 'Ingredient name',
    inventory.below_reorder AS BELOW_REORDER_LEVEL COMMENT = 'TRUE when stock is at or below its reorder level'
  )
  METRICS (
    sales.total_revenue     AS SUM(sales.line_revenue)  COMMENT = 'Total revenue (sum of order line totals, excludes tips)',
    sales.units_sold        AS SUM(sales.line_quantity) COMMENT = 'Total units sold',
    sales.total_discount    AS SUM(sales.line_discount) COMMENT = 'Total discounts given',
    sales.order_count       AS COUNT(DISTINCT sales.order_id) COMMENT = 'Number of orders',
    sales.customer_count    AS COUNT(DISTINCT sales.customer_id) COMMENT = 'Number of distinct customers',
    sales.avg_order_value   AS SUM(sales.line_revenue) / NULLIF(COUNT(DISTINCT sales.order_id), 0) COMMENT = 'Average revenue per order',
    sales.avg_typical_temp  AS AVG(sales.typical_avg_temp) COMMENT = 'Average typical temperature (F) across order lines',
    shifts.total_labour_hours AS SUM(shifts.shift_hours) COMMENT = 'Total hours worked',
    shifts.total_labour_cost AS SUM(shifts.shift_cost)  COMMENT = 'Total labour cost',
    inventory.items_below_reorder AS COUNT_IF(inventory.below_reorder) COMMENT = 'Ingredients at or below reorder level'
  )
  COMMENT = 'SLS-17: CFO view of TastyBytes food truck sales, labour, inventory and typical weather. Orders span 2024-07-10 to 2024-10-05.';

GRANT SELECT ON SEMANTIC VIEW SOUTHERN_HARVEST_PROD.CONSUMPTION.TASTYBYTES_CFO_SV TO ROLE SOUTHERN_HARVEST_PROD_ROLE;

-- Verification: revenue by truck through the semantic view
SELECT * FROM SEMANTIC_VIEW(
  SOUTHERN_HARVEST_PROD.CONSUMPTION.TASTYBYTES_CFO_SV
  DIMENSIONS trucks.truck_name, trucks.city
  METRICS sales.total_revenue, sales.order_count
) ORDER BY total_revenue DESC;
