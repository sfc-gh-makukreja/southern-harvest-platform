# Agent Runbook: Cortex AI Agents and Dashboards

## Overview
Cortex AI agents and Snowsight Dashboard artifacts for business analytics. SLS-17 (CFO agent) and SLS-22 (multi-tile dashboards in CoWork).

## What Exists

### Per-Environment Components (DEV, TEST, PROD)
**Schema:** `SOUTHERN_HARVEST_{ENV}.CONSUMPTION`

#### SLS-17: CFO Agent
- **Semantic View:** `TASTYBYTES_CFO_SV`
  - Single metric: `ORDER_VALUE`
  - Dimensions: order week, region, product, customer
  - Source: `TASTYBYTES.ORDERHEADER/ORDERDETAIL/MENUITEM`
- **Agent:** `TASTYBYTES_CFO_AGENT`
  - Answers order volume questions over `TASTYBYTES_CFO_SV`
  - Configured in `agent/{env}/cortex_project/TASTYBYTES_CFO_SV.sv.yaml`

#### SLS-22: Dashboard Artifacts
- **Views:** `SOUTHERN_HARVEST_{ENV}.CONSUMPTION`
  - `ORDER_FACT` - order value by week/region/product
  - `MARGIN_FACT` - **proxy** margin by product and customer (see Known Issues)
  - `SHIPMENT_FACT` - **proxy** on-time shipments by destination (see Known Issues)
  
- **Semantic View:** `TASTYBYTES_DASHBOARD_SV`
  - Metrics: `ORDER_VALUE`, `GROSS_MARGIN`, `ON_TIME_SHIPMENT_RATE`, `ORDER_COUNT`, `SHIPPED_RATE`, `AVG_RAIN_PCT`, `GROSS_MARGIN_PCT`
  - Weather dimension from `SOUTHERN_HARVEST_WEATHER.PWS_BI_SAMPLE.POINT_CLIMATOLOGY_DAY`
  
- **Dashboard File:** `agent/{env}/08_dashboard.dash`
  - Snowsight Dashboard version 2 format
  - Four tiles (six visualizations):
    - Orders by Week and Region
    - Gross Margin (PROXY) by Product
    - Shipments (PROXY on-time) by Destination
    - Order Value by Weather Band and Month
  - **Publishing:** Manual step in Snowsight Workspaces (see Deployment)

## Prerequisites

### Data Sources
- **TastyBytes:** `TASTYBYTES.ORDERHEADER`, `ORDERDETAIL`, `MENUITEM`, `CUSTOMER` (sample data, 25 orders)
- **Weather:** `SOUTHERN_HARVEST_WEATHER.PWS_BI_SAMPLE.POINT_CLIMATOLOGY_DAY` (see weather runbook)

### Grants (Manual)
The crew does not run grants. For dashboard viewers (e.g., `SOUTHERN_HARVEST_FINANCE_VIEWER`):

```sql
-- CFO agent and dashboard semantic views
GRANT SELECT ON SEMANTIC VIEW SOUTHERN_HARVEST_{ENV}.CONSUMPTION.TASTYBYTES_CFO_SV 
  TO <viewer_role>;
GRANT SELECT ON SEMANTIC VIEW SOUTHERN_HARVEST_{ENV}.CONSUMPTION.TASTYBYTES_DASHBOARD_SV 
  TO <viewer_role>;

-- Dashboard underlying views
GRANT SELECT ON VIEW SOUTHERN_HARVEST_{ENV}.CONSUMPTION.ORDER_FACT TO <viewer_role>;
GRANT SELECT ON VIEW SOUTHERN_HARVEST_{ENV}.CONSUMPTION.MARGIN_FACT TO <viewer_role>;
GRANT SELECT ON VIEW SOUTHERN_HARVEST_{ENV}.CONSUMPTION.SHIPMENT_FACT TO <viewer_role>;

-- Dashboard publish capability
GRANT MANAGE ACCESS ON DASHBOARD ARTIFACTS TO <publisher_role>;
```

## Deployment

### DEV and TEST
Automated deployment via crew or manual snowsql:

**Run as:** `SOUTHERN_HARVEST_{ENV}_ROLE`

```bash
cd /workspace/southern-harvest-platform
snowsql -c mkukreja -r SOUTHERN_HARVEST_DEV_ROLE -D ENV=dev \
  -f agent/dev/01_analytics_views.sql \
  -f agent/dev/02_sap_passthrough.sql \
  -f agent/dev/03_analytics_facts.sql \
  -f agent/dev/04_tasting_analytics.sql \
  -f agent/dev/05_eval.sql \
  -f agent/dev/06_dashboard_views.sql \
  -f agent/dev/07_dashboard_semantic_view.sql
```

Replace `dev` with `test` for TEST deployment. Files `01-05` are from SLS-17; `06-07` are SLS-22.

**Dashboard file (`08_dashboard.dash`):** Committed to git but **not** automatically deployed. See Publishing step below.

### PROD
Deployment occurs via GitHub Actions workflow after merge (deployer step).

**Run as:** `SOUTHERN_HARVEST_PROD_ROLE`

The workflow applies `agent/prod/*.sql` files in order. The dashboard file is committed but requires manual publishing (see below).

### Publishing Dashboard to CoWork (Manual)

The `.dash` file is a Snowsight Dashboard definition. **Publishing cannot be automated** (no CLI/API available as of 2024).

**Steps:**
1. Open Snowsight UI
2. Navigate to **Projects → Worksheets**
3. Open `agent/{env}/08_dashboard.dash`
4. Click **Publish artifact**
5. Select roles or users to share with (e.g., `SOUTHERN_HARVEST_FINANCE_VIEWER`)
6. Click **Create**
7. The published dashboard link opens in CoWork

**Verification:** Take a screenshot of the rendered dashboard in CoWork and attach to the PR.

**Grants required:**
- Viewer role needs `SELECT` on `TASTYBYTES_DASHBOARD_SV` and underlying tables
- Publisher needs `MANAGE ACCESS ON DASHBOARD ARTIFACTS`

## Health Checks

### Verify Agent Deployment
```sql
USE ROLE SOUTHERN_HARVEST_{ENV}_ROLE;
USE DATABASE SOUTHERN_HARVEST_{ENV};

-- 1. Verify semantic views
SHOW SEMANTIC VIEWS IN SCHEMA CONSUMPTION;
-- Expected: TASTYBYTES_CFO_SV, TASTYBYTES_DASHBOARD_SV

-- 2. Verify agent exists
SHOW AGENTS IN DATABASE SOUTHERN_HARVEST_{ENV};
-- Expected: TASTYBYTES_CFO_AGENT

-- 3. Test CFO agent query
SELECT * FROM SEMANTIC_VIEW(
  SOUTHERN_HARVEST_{ENV}.CONSUMPTION.TASTYBYTES_CFO_SV 
  DIMENSIONS order_week 
  METRICS order_value
) LIMIT 10;
-- Expected: 10-18 rows with order values by week
```

### Verify Dashboard Components
```sql
USE ROLE SOUTHERN_HARVEST_{ENV}_ROLE;
USE DATABASE SOUTHERN_HARVEST_{ENV};
USE SCHEMA CONSUMPTION;

-- 1. Verify dashboard views exist
SHOW VIEWS IN SCHEMA CONSUMPTION;
-- Expected: ORDER_FACT, MARGIN_FACT, SHIPMENT_FACT (among others)

-- 2. Verify dashboard semantic view metrics
DESCRIBE SEMANTIC VIEW TASTYBYTES_DASHBOARD_SV;
-- Expected: ORDER_VALUE, GROSS_MARGIN, ON_TIME_SHIPMENT_RATE, ORDER_COUNT, 
--           SHIPPED_RATE, AVG_RAIN_PCT, GROSS_MARGIN_PCT

-- 3. Test dashboard tile queries
-- Orders tile
SELECT * FROM SEMANTIC_VIEW(
  SOUTHERN_HARVEST_{ENV}.CONSUMPTION.TASTYBYTES_DASHBOARD_SV 
  DIMENSIONS order_week, order_region 
  METRICS order_value
) LIMIT 10;
-- Expected: 18 rows in DEV/TEST

-- Margins tile (PROXY)
SELECT * FROM SEMANTIC_VIEW(
  SOUTHERN_HARVEST_{ENV}.CONSUMPTION.TASTYBYTES_DASHBOARD_SV 
  DIMENSIONS product 
  METRICS gross_margin
) LIMIT 10;
-- Expected: 26 rows, all margin values 0.0000 (see Known Issues)

-- Shipments tile (PROXY)
SELECT * FROM SEMANTIC_VIEW(
  SOUTHERN_HARVEST_{ENV}.CONSUMPTION.TASTYBYTES_DASHBOARD_SV 
  DIMENSIONS destination 
  METRICS on_time_shipment_rate
) LIMIT 10;
-- Expected: 10 rows, on-time rate = 1.0 (see Known Issues)

-- Weather tile
SELECT * FROM SEMANTIC_VIEW(
  SOUTHERN_HARVEST_{ENV}.CONSUMPTION.TASTYBYTES_DASHBOARD_SV 
  DIMENSIONS weather_band, order_month 
  METRICS order_value
) LIMIT 10;
-- Expected: 11 rows

-- 4. Verify order value consistency
SELECT SUM(LINETOTAL) AS total_from_source
FROM TASTYBYTES.ORDERDETAIL;
-- Expected: 517.12 (matches ORDER_VALUE from semantic view)
```

### Verify Dashboard File
```bash
# Check dashboard file exists and is valid JSON
cd /workspace/southern-harvest-platform
cat agent/dev/08_dashboard.dash | jq '.version, .datasources | length, .tiles | length'
# Expected: version 2, 4 datasources, 4-6 tiles
```

## Rollback

### Remove Dashboard Components Only
```sql
USE ROLE SOUTHERN_HARVEST_{ENV}_ROLE;

-- Drop dashboard semantic view and views
DROP SEMANTIC VIEW IF EXISTS SOUTHERN_HARVEST_{ENV}.CONSUMPTION.TASTYBYTES_DASHBOARD_SV;
DROP VIEW IF EXISTS SOUTHERN_HARVEST_{ENV}.CONSUMPTION.ORDER_FACT;
DROP VIEW IF EXISTS SOUTHERN_HARVEST_{ENV}.CONSUMPTION.MARGIN_FACT;
DROP VIEW IF EXISTS SOUTHERN_HARVEST_{ENV}.CONSUMPTION.SHIPMENT_FACT;
```

**Dashboard artifact:** Unpublish in Snowsight UI (Projects → select dashboard → Unpublish).

### Remove Agent and All Components
```sql
USE ROLE SOUTHERN_HARVEST_{ENV}_ROLE;

-- Drop agent
DROP AGENT IF EXISTS SOUTHERN_HARVEST_{ENV}.CONSUMPTION.TASTYBYTES_CFO_AGENT;

-- Drop all semantic views
DROP SEMANTIC VIEW IF EXISTS SOUTHERN_HARVEST_{ENV}.CONSUMPTION.TASTYBYTES_CFO_SV;
DROP SEMANTIC VIEW IF EXISTS SOUTHERN_HARVEST_{ENV}.CONSUMPTION.TASTYBYTES_DASHBOARD_SV;

-- Drop dashboard views
DROP VIEW IF EXISTS SOUTHERN_HARVEST_{ENV}.CONSUMPTION.ORDER_FACT;
DROP VIEW IF EXISTS SOUTHERN_HARVEST_{ENV}.CONSUMPTION.MARGIN_FACT;
DROP VIEW IF EXISTS SOUTHERN_HARVEST_{ENV}.CONSUMPTION.SHIPMENT_FACT;

-- Drop other views (if rolling back SLS-17 completely)
DROP VIEW IF EXISTS SOUTHERN_HARVEST_{ENV}.CONSUMPTION.TASTING_EXPERIENCE_ANALYTICS_VW;
DROP VIEW IF EXISTS SOUTHERN_HARVEST_{ENV}.CONSUMPTION.SAP_S4HANA_SALES_HISTORY;
DROP VIEW IF EXISTS SOUTHERN_HARVEST_{ENV}.CONSUMPTION.SAP_S4HANA_ORDER_COST;
DROP VIEW IF EXISTS SOUTHERN_HARVEST_{ENV}.CONSUMPTION.ANALYTICS_ORDER_FACT;
DROP VIEW IF EXISTS SOUTHERN_HARVEST_{ENV}.CONSUMPTION.ANALYTICS_MENU_FACT;
DROP VIEW IF EXISTS SOUTHERN_HARVEST_{ENV}.CONSUMPTION.ANALYTICS_CUSTOMER_DIM;
```

## Known Issues & Gotchas

### 1. Margin Tile Shows 0.00 (PROXY)
**Issue:** `GROSS_MARGIN` metric returns 0.0000 for all products.

**Cause:** The sample data has no real cost information. `MENUITEM.BASEPRICE` equals the line price in `ORDERDETAIL`, so the calculated cost proxy equals revenue, resulting in zero margin.

**Calculation:** `MARGIN = LINETOTAL - (QUANTITY * BASEPRICE)`

**Impact:** The Gross Margin by Product tile is not meaningful with current data. It is labelled **PROXY** in the dashboard.

**Resolution:** Real margin requires SAP S/4HANA cost data, which does not exist in the repo or DEV (see `sap/` README-only stubs). This is a known data limitation, not a code defect. A follow-up ticket should integrate SAP cost data when available.

### 2. On-Time Equals Shipped Rate (PROXY)
**Issue:** `ON_TIME_SHIPMENT_RATE` shows 1.0 (100%) for most destinations.

**Cause:** Every completed order in the sample data has a 0-minute completion time (`COMPLETEDAT - ORDERDATE`). At any threshold (60 minutes used), 22 of 25 orders count as "on time."

**Calculation:** "On-time" = `COMPLETEDAT <= ORDERDATE + 60 minutes`

**Impact:** The Shipments by Destination tile shows on-time rate equal to the shipped rate. It is labelled **PROXY** in the dashboard.

**Resolution:** Real on-time metrics require actual shipment timestamps from SAP or another source. This is a known data limitation. The 60-minute threshold is arbitrary given the data quality.

### 3. Dashboard Publishing is Manual
**Issue:** The `.dash` file is committed to git but not automatically published to CoWork.

**Cause:** Snowflake does not provide CLI or API access for publishing Snowsight Dashboards as of 2024.

**Workaround:** Manual publishing in Snowsight Workspaces (see Deployment → Publishing step). The PR verification includes a screenshot of the published dashboard in CoWork as a manual check.

### 4. Dashboard Format Not Documented
**Issue:** The `.dash` file format (version 2) is not documented by Snowflake.

**How we got it:** Used Snowsight's dashboard builder (CoCo prompt in Workspaces) to generate a valid file, then swapped database names per environment.

**Risk:** Future Snowflake updates could change the format. The crew validated the DEV file by opening it in Workspaces. TEST and PROD files are database swaps and unrendered.

### 5. Only 25 Orders in Sample Data
**Issue:** Dashboard shows very limited data (25 orders from 2024-07-10 to 2024-10-05).

**Cause:** TastyBytes sample data is intentionally small.

**Impact:** 
- Orders tile: 18 rows (week × region)
- Margins tile: 26 rows (product)
- Shipments tile: 10 destinations
- Weather tile: 11 rows (5 truck cities)

**Resolution:** Production data would come from real order and shipment systems, not TastyBytes sample data.

### 6. Viewer Grants Not Automated
**Issue:** The crew does not run grants. Viewers (e.g., `SOUTHERN_HARVEST_FINANCE_VIEWER`) need manual grants on semantic views and underlying tables.

**Manual step:** See Prerequisites → Grants for the SQL to run.

**Risk:** Dashboard publishes successfully but viewers see errors if grants are missing. The README in each environment lists the required grants.

### 7. Branch Naming Convention Miss (SLS-22 Lesson)
**Issue:** PR #34 branch was `SLS-22-dashboard-artifacts` instead of `sfc-gh-makukreja/sls-22-dashboard-artifacts`.

**Cause:** Coder didn't check `factory.toml` or earlier branches for the naming convention. Reviewer didn't flag it.

**Impact:** PR checks were skipped because the branch name didn't match the crew's convention.

**Resolution:** Merged as-is after verification, lesson captured for future tickets. See lessons.md.

## Dev/Test/Prod Differences

| Aspect | DEV | TEST | PROD |
|--------|-----|------|------|
| Deployment role | `SOUTHERN_HARVEST_DEV_ROLE` | `SOUTHERN_HARVEST_TEST_ROLE` | `SOUTHERN_HARVEST_PROD_ROLE` |
| Database | `SOUTHERN_HARVEST_DEV` | `SOUTHERN_HARVEST_TEST` | `SOUTHERN_HARVEST_PROD` |
| Schema | `CONSUMPTION` | `CONSUMPTION` | `CONSUMPTION` |
| Agent | `TASTYBYTES_CFO_AGENT` | `TASTYBYTES_CFO_AGENT` | `TASTYBYTES_CFO_AGENT` |
| Semantic Views | 2 (CFO_SV, DASHBOARD_SV) | 2 (CFO_SV, DASHBOARD_SV) | 2 (CFO_SV, DASHBOARD_SV) |
| Dashboard File | `agent/dev/08_dashboard.dash` (rendered in Workspaces) | `agent/test/08_dashboard.dash` (database swap, unrendered) | `agent/prod/08_dashboard.dash` (database swap, unrendered) |
| Publishing | Manual in Snowsight | Manual in Snowsight | Manual in Snowsight |
| Sample Data | TastyBytes (25 orders) | TastyBytes (25 orders) | TastyBytes (25 orders) |

## Related Documentation
- **Specs:** 
  - `docs/specs/SLS-17-spec.md` (CFO agent)
  - `docs/specs/SLS-22-spec.md` (dashboard artifacts)
- **PRs:** 
  - #34 (SLS-22 dashboard implementation)
- **Weather Data:** See `docs/runbooks/weather.md` for `POINT_CLIMATOLOGY_DAY` dependency
