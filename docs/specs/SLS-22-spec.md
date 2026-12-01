# SLS-22: Act 5 Multi-tile dashboard artifacts in CoWork

## Summary
Execs (CFO first) get a pre-built four-tile dashboard (Orders, Margins, Shipments, Weather) in CoWork, backed by one semantic view. Parent epic SLS-16. Depends on SLS-17 (agent, CFO semantic view), SLS-18 (weather), SLS-20 (orders), all merged.

## Area
`agent` (files under `agent/dev|test|prod/`). Run as `SOUTHERN_HARVEST_<ENV>_ROLE`, same as SLS-17 files.

## Outcome
`SOUTHERN_HARVEST_<ENV>.CONSUMPTION.TASTYBYTES_DASHBOARD_SV` exists with metrics ORDER_VALUE, GROSS_MARGIN, ON_TIME_SHIPMENT_RATE and a weather dimension, and a committed dashboard artifact definition lists the four tile queries.

## Data reality (checked in DEV on origin/main, 2026-12-01)
- No SAP margin, cost or shipment tables exist. `sap/*` holds READMEs only.
- TASTYBYTES has MENUITEM.BASEPRICE (a cost proxy), ORDERHEADER.COMPLETEDAT/ORDERDATE/ORDERSTATUS, no shipment or port data.
- 25 orders, 2024-07-10 to 2024-10-05. Weather is climatology for 5 cities only.
- So: **margin = LINE_TOTAL - QUANTITY x BASEPRICE (proxy, not SAP)**; **on-time = completed within 60 minutes of order (proxy)**; **destination = truck city, region = country**. Put "PROXY" in every related comment. Coder: check the COMPLETEDAT-ORDERDATE distribution in DEV and, if 60 min makes every order on-time or none, pick the median as threshold and log it in `decisions`.

## Files (repeat for dev, test, prod; replace SOUTHERN_HARVEST_DEV with the env database)
| Path | Content |
|---|---|
| `agent/<env>/06_dashboard_views.sql` | view DASHBOARD_FACT |
| `agent/<env>/07_dashboard_semantic_view.sql` | semantic view TASTYBYTES_DASHBOARD_SV |
| `agent/<env>/08_dashboard.dash` | Snowsight Dashboard file (replaces the earlier 08_dashboard_artifact.md): four tiles (chart tiles are Vega-Lite; a table tile is fine for Shipments), each running the exact SEMANTIC_VIEW query below, 12-column grid. The docs don't publish a .dash schema, so Coder drafts it and marks it "needs validation in Workspaces" in the PR |
| `agent/<env>/README.md` | append steps 6-8 |

SLS-17 objects (TASTYBYTES_CFO_SV, TASTYBYTES_CFO_AGENT, TASTYBYTES_ANALYTICS) are not modified.

## DDL (DEV shown)
```sql
CREATE OR REPLACE VIEW SOUTHERN_HARVEST_DEV.CONSUMPTION.DASHBOARD_FACT
  COMMENT = 'SLS-22: order-line grain for dashboard tiles. PROXY measures: margin uses MENUITEM.BASEPRICE as cost, on-time uses COMPLETEDAT within 60 min of ORDERDATE; no SAP data yet'
AS
SELECT
  a.ORDER_ID,
  a.LINE_NUMBER,
  a.ORDER_DATE,
  a.ORDER_STATUS,
  a.CUSTOMER_ID,
  a.TRUCK_ID,
  a.CITY                                   AS DESTINATION,
  a.COUNTRY                                AS REGION,
  a.ITEM_NAME                              AS PRODUCT,
  a.QUANTITY,
  a.LINE_TOTAL,
  od.QUANTITY * mi.BASEPRICE               AS ESTIMATED_COST,
  a.LINE_TOTAL - od.QUANTITY * mi.BASEPRICE AS GROSS_MARGIN_AMT,
  oh.COMPLETEDAT                           AS COMPLETED_AT,
  (oh.COMPLETEDAT IS NOT NULL)             AS IS_SHIPPED,
  (oh.COMPLETEDAT IS NOT NULL
    AND DATEDIFF('minute', oh.ORDERDATE, oh.COMPLETEDAT) <= 60) AS IS_ON_TIME,
  a.TYPICAL_AVG_TEMP_F,
  a.TYPICAL_RAIN_CHANCE_PCT,
  a.HAS_WEATHER
FROM SOUTHERN_HARVEST_DEV.CONSUMPTION.TASTYBYTES_ANALYTICS a
JOIN SOUTHERN_HARVEST_DEV.TASTYBYTES.ORDERHEADER oh ON oh.ORDERID = a.ORDER_ID
JOIN SOUTHERN_HARVEST_DEV.TASTYBYTES.ORDERDETAIL od ON od.ORDERID = a.ORDER_ID AND od.LINENUMBER = a.LINE_NUMBER
LEFT JOIN SOUTHERN_HARVEST_DEV.TASTYBYTES.MENUITEM mi ON mi.MENUITEMID = od.MENUITEMID;

CREATE OR REPLACE SEMANTIC VIEW SOUTHERN_HARVEST_DEV.CONSUMPTION.TASTYBYTES_DASHBOARD_SV
  TABLES (
    FACT AS SOUTHERN_HARVEST_DEV.CONSUMPTION.DASHBOARD_FACT PRIMARY KEY (ORDER_ID, LINE_NUMBER)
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
```
Note: IS_SHIPPED / IS_ON_TIME must be exposed as facts or dimensions if the semantic view compiler rejects raw column references in metrics; add `FACT.IS_ON_TIME AS IS_ON_TIME` and `FACT.IS_SHIPPED AS IS_SHIPPED` as dimensions in that case and log it. For TEST and PROD change only the database name (TEST reads TEST's TASTYBYTES schema; confirm it is loaded, else log it).

## Publishing (manual, human step; the crew cannot automate it)
Per the Snowflake Dashboards docs: open `08_dashboard.dash` in a Snowsight Workspace, click **Publish artifact**, pick roles/users, **Create**; the link opens in CoWork. CoCo Desktop and CoWork cannot create, edit or publish dashboards. Tile SQL runs with the viewer's rights, so the viewing role needs SELECT on TASTYBYTES_DASHBOARD_SV, DASHBOARD_FACT and the underlying tables; sharing needs `MANAGE ACCESS ON DASHBOARD ARTIFACTS`. The crew must NOT run grants (hard stop): list the needed grants in the PR for a person. Add these steps to each env README.

## Tile queries (go in `08_dashboard.dash`)
1. Orders: `SELECT * FROM SEMANTIC_VIEW(<db>.CONSUMPTION.TASTYBYTES_DASHBOARD_SV DIMENSIONS fact.order_week, fact.region METRICS fact.order_value, fact.order_count) ORDER BY 1;` (line chart; also by product)
2. Margins: `... DIMENSIONS fact.product METRICS fact.gross_margin, fact.gross_margin_pct` and `... DIMENSIONS fact.customer_id METRICS fact.gross_margin` (bar)
3. Shipments: `... DIMENSIONS fact.destination METRICS fact.shipped_rate, fact.on_time_shipment_rate` (bar)
4. Weather: `... DIMENSIONS fact.weather_band, fact.order_month METRICS fact.order_value, fact.avg_rain_pct` (stacked bar)

## Acceptance checks (DEV then TEST; role SOUTHERN_HARVEST_<ENV>_ROLE, DB SOUTHERN_HARVEST_<ENV>)
1. `SHOW SEMANTIC VIEWS IN DATABASE SOUTHERN_HARVEST_<ENV>;` returns TASTYBYTES_CFO_SV and TASTYBYTES_DASHBOARD_SV.
2. `DESCRIBE SEMANTIC VIEW ...TASTYBYTES_DASHBOARD_SV;` lists ORDER_VALUE, GROSS_MARGIN, ON_TIME_SHIPMENT_RATE and WEATHER_BAND.
3-6. Each of the four tile queries returns at least 1 row (Orders, Margins, Shipments, Weather); ORDER_VALUE summed across all rows equals `SELECT SUM(LINETOTAL) FROM <db>.TASTYBYTES.ORDERDETAIL`.
7. `SHOW AGENTS IN DATABASE SOUTHERN_HARVEST_<ENV>;` returns TASTYBYTES_CFO_AGENT.
8. `08_dashboard.dash` exists in the env folder and contains all four tile queries (grep for the four metric sets).

Not crew-checkable: publishing the .dash from Workspaces and the CoWork render screenshot per environment (ticket check 4); a human does both and attaches the screenshot to the PR. PROD checks run by Field Engineer after the deployer step.

## Out of scope
Power BI repointing; new data sources beyond orders, margins, shipments, weather; row-level security; real SAP margin/shipment data (follow-up once SAP data lands); changing the SLS-17 agent.
