-- SLS-22: dashboard semantic view
-- Environment: TEST

CREATE OR REPLACE SEMANTIC VIEW SOUTHERN_HARVEST_TEST.CONSUMPTION.TASTYBYTES_DASHBOARD_SV
  TABLES (
    FACT AS SOUTHERN_HARVEST_TEST.CONSUMPTION.DASHBOARD_FACT PRIMARY KEY (ORDER_ID, LINE_NUMBER)
      COMMENT = 'Order lines with proxy margin and shipment flags'
  )
  FACTS (
    FACT.LINE_VALUE AS LINE_TOTAL COMMENT = 'Order line value after discount',
    FACT.LINE_MARGIN AS GROSS_MARGIN_AMT COMMENT = 'PROXY margin: line total minus quantity x menu item base price',
    FACT.LINE_QTY AS QUANTITY COMMENT = 'Units on the line',
    FACT.RAIN_PCT AS TYPICAL_RAIN_CHANCE_PCT COMMENT = 'Typical chance of rain (%)',
    FACT.AVG_TEMP AS TYPICAL_AVG_TEMP_F COMMENT = 'Typical average temperature (F)'
  )
  DIMENSIONS (
    FACT.ORDER_WEEK AS DATE_TRUNC('WEEK', ORDER_DATE) COMMENT = 'Week of the order (Monday)',
    FACT.ORDER_MONTH AS DATE_TRUNC('MONTH', ORDER_DATE) COMMENT = 'Month of the order',
    FACT.REGION AS REGION COMMENT = 'Country of the truck (region proxy)',
    FACT.DESTINATION AS DESTINATION COMMENT = 'City of the truck (destination proxy)',
    FACT.PRODUCT AS PRODUCT WITH SYNONYMS = ('menu item') COMMENT = 'Menu item sold',
    FACT.CUSTOMER_ID AS CUSTOMER_ID COMMENT = 'Customer identifier',
    FACT.ORDER_ID AS ORDER_ID COMMENT = 'Order identifier',
    FACT.WEATHER_BAND AS CASE WHEN TYPICAL_AVG_TEMP_F IS NULL THEN 'No weather data'
                              WHEN TYPICAL_AVG_TEMP_F >= 75 THEN 'Hot (75F+)'
                              WHEN TYPICAL_AVG_TEMP_F >= 60 THEN 'Mild (60-75F)'
                              ELSE 'Cool (<60F)' END COMMENT = 'Typical temperature band for the city and day of year'
  )
  METRICS (
    FACT.ORDER_VALUE AS SUM(fact.line_value) COMMENT = 'Total order value',
    FACT.ORDER_COUNT AS COUNT(DISTINCT fact.order_id) COMMENT = 'Number of orders',
    FACT.GROSS_MARGIN AS SUM(fact.line_margin) COMMENT = 'PROXY gross margin (no SAP cost data yet)',
    FACT.GROSS_MARGIN_PCT AS SUM(fact.line_margin) / NULLIF(SUM(fact.line_value), 0) COMMENT = 'PROXY gross margin as share of order value',
    FACT.ON_TIME_SHIPMENT_RATE AS COUNT(DISTINCT IFF(fact.is_on_time, fact.order_id, NULL)) / NULLIF(COUNT(DISTINCT fact.order_id), 0) COMMENT = 'PROXY: share of orders completed within 60 minutes',
    FACT.SHIPPED_RATE AS COUNT(DISTINCT IFF(fact.is_shipped, fact.order_id, NULL)) / NULLIF(COUNT(DISTINCT fact.order_id), 0) COMMENT = 'Share of orders with a completion time (shipped vs ordered)',
    FACT.AVG_RAIN_PCT AS AVG(fact.rain_pct) COMMENT = 'Average typical chance of rain (%)'
  )
  COMMENT = 'SLS-22: dashboard tiles for Orders, Margins, Shipments, Weather';
