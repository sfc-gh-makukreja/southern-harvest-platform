# Weather Runbook: Marketplace Data Products

## Overview
Snowflake Marketplace weather data (listing GZSOZ1LLD8) integrated via pass-through views. SLS-18.

## What Exists

### Shared Marketplace Database (All Environments)
**Database:** `SOUTHERN_HARVEST_WEATHER`
- **Provider:** The Weather Network For Business
- **Listing ID:** `GZSOZ1LLD8`
- **Mounted once**, shared by DEV, TEST, and PROD
- **Schema:** `PWS_BI_SAMPLE`
- **Tables (provider-managed, read-only):**
  - `POINT_HISTORY_DAY` - historical daily weather by location
  - `POINT_FORECAST_DAY` - forecast daily weather by location
  - `POINT_CLIMATOLOGY_DAY` - climatology daily weather by location

**Grants on Shared Database:**
```sql
GRANT IMPORTED PRIVILEGES ON DATABASE SOUTHERN_HARVEST_WEATHER 
  TO SOUTHERN_HARVEST_DEV_ROLE;
GRANT IMPORTED PRIVILEGES ON DATABASE SOUTHERN_HARVEST_WEATHER 
  TO SOUTHERN_HARVEST_TEST_ROLE;
GRANT IMPORTED PRIVILEGES ON DATABASE SOUTHERN_HARVEST_WEATHER 
  TO SOUTHERN_HARVEST_PROD_ROLE;
GRANT IMPORTED PRIVILEGES ON DATABASE SOUTHERN_HARVEST_WEATHER 
  TO SYSADMIN;
```

### Per-Environment Schemas (DEV, TEST, PROD)
**Schema:** `SOUTHERN_HARVEST_{ENV}.WEATHER`
- Three pass-through views (`SELECT *` from provider tables)
- **Views:**
  - `POINT_HISTORY_DAY` → `SOUTHERN_HARVEST_WEATHER.PWS_BI_SAMPLE.POINT_HISTORY_DAY`
  - `POINT_FORECAST_DAY` → `SOUTHERN_HARVEST_WEATHER.PWS_BI_SAMPLE.POINT_FORECAST_DAY`
  - `POINT_CLIMATOLOGY_DAY` → `SOUTHERN_HARVEST_WEATHER.PWS_BI_SAMPLE.POINT_CLIMATOLOGY_DAY`

**Grants per Environment:**
```sql
GRANT USAGE ON SCHEMA SOUTHERN_HARVEST_{ENV}.WEATHER 
  TO SOUTHERN_HARVEST_{ENV}_ROLE;
GRANT SELECT ON ALL VIEWS IN SCHEMA SOUTHERN_HARVEST_{ENV}.WEATHER 
  TO SOUTHERN_HARVEST_{ENV}_ROLE;
```

## Prerequisites

### One-Time Manual Step (ACCOUNTADMIN)
Before any deployment, accept the marketplace listing's legal terms:

```sql
USE ROLE ACCOUNTADMIN;
CALL SYSTEM$ACCEPT_LEGAL_TERMS('DATA_EXCHANGE_LISTING', 'GZSOZ1LLD8');
```

This must be done **once** before the first deployment to any environment. After this, all deployments are automated.

## Deployment

### DEV and TEST
Both environments use **automated deployment** (no manual intervention):

**Run as:** `ACCOUNTADMIN` (via `weather/{env}/01_marketplace_grant.sql`)

1. Mount marketplace database (idempotent after legal terms accepted)
2. Grant IMPORTED PRIVILEGES to SYSADMIN and environment roles
3. Create environment `.WEATHER` schema
4. Create three pass-through views
5. Grant USAGE and SELECT to environment role

**Command:**
```bash
cd /workspace/southern-harvest-platform
snowsql -c southern_harvest -r ACCOUNTADMIN -D ENV=dev \
  -f weather/dev/01_marketplace_grant.sql \
  -f weather/dev/02_weather_views.sql
```

Replace `dev` with `test` for TEST deployment.

### PROD
PROD deployment has **two phases**:

#### Phase 1: Manual ACCOUNTADMIN Grant (Before Merge)
The PROD environment's `01_marketplace_grant.sql` **does not** mount or grant as ACCOUNTADMIN. It only **checks** that the grant exists. This must be done **before** any merge that touches `weather/prod/`:

```sql
USE ROLE ACCOUNTADMIN;

-- Mount if not already mounted
CREATE DATABASE IF NOT EXISTS SOUTHERN_HARVEST_WEATHER 
  FROM SHARE GZSOZ1LLD8;

-- Grant to roles
GRANT IMPORTED PRIVILEGES ON DATABASE SOUTHERN_HARVEST_WEATHER TO SYSADMIN;
GRANT IMPORTED PRIVILEGES ON DATABASE SOUTHERN_HARVEST_WEATHER 
  TO SOUTHERN_HARVEST_DEV_ROLE;
GRANT IMPORTED PRIVILEGES ON DATABASE SOUTHERN_HARVEST_WEATHER 
  TO SOUTHERN_HARVEST_TEST_ROLE;
GRANT IMPORTED PRIVILEGES ON DATABASE SOUTHERN_HARVEST_WEATHER 
  TO SOUTHERN_HARVEST_PROD_ROLE;
```

#### Phase 2: Automated Deployment (After Merge)
Once the manual grant is done, the GitHub Actions workflow runs:

**Run as:** `SYSADMIN` (via `deploy-prod.yml`)

1. Check that IMPORTED PRIVILEGES grant exists (fails fast if missing)
2. Create `SOUTHERN_HARVEST_PROD.WEATHER` schema
3. Create three pass-through views
4. Grant USAGE and SELECT to `SOUTHERN_HARVEST_PROD_ROLE`

**Command (manual run):**
```bash
cd /workspace/southern-harvest-platform
snowsql -c southern_harvest -r SYSADMIN -D ENV=prod \
  -f weather/prod/01_marketplace_grant.sql \
  -f weather/prod/02_weather_views.sql
```

## Health Checks

### Verify Deployment
Run as the environment role:

```sql
USE ROLE SOUTHERN_HARVEST_{ENV}_ROLE;
USE WAREHOUSE SOUTHERN_HARVEST_{ENV}_WH;
USE DATABASE SOUTHERN_HARVEST_{ENV};
USE SCHEMA WEATHER;

-- 1. Verify three views exist
SHOW VIEWS IN SCHEMA SOUTHERN_HARVEST_{ENV}.WEATHER;
-- Expected: POINT_CLIMATOLOGY_DAY, POINT_FORECAST_DAY, POINT_HISTORY_DAY

-- 2. Verify data access (count rows in each view)
SELECT COUNT(*) AS history_rows 
FROM POINT_HISTORY_DAY;

SELECT COUNT(*) AS forecast_rows 
FROM POINT_FORECAST_DAY;

SELECT COUNT(*) AS climatology_rows 
FROM POINT_CLIMATOLOGY_DAY;
-- Expected: >0 rows for each

-- 3. Verify views reference provider share (not copies)
DESCRIBE VIEW POINT_HISTORY_DAY;
-- Expected: text contains "SOUTHERN_HARVEST_WEATHER.PWS_BI_SAMPLE.POINT_HISTORY_DAY"
```

### Ongoing Monitoring
The provider can rename or drop tables in `PWS_BI_SAMPLE` without warning. The views would fail **at query time**, not at deploy.

**Daily health check:**
```sql
-- Run as environment role
SELECT 
  'POINT_HISTORY_DAY' AS view_name,
  COUNT(*) AS row_count
FROM SOUTHERN_HARVEST_{ENV}.WEATHER.POINT_HISTORY_DAY
UNION ALL
SELECT 
  'POINT_FORECAST_DAY',
  COUNT(*)
FROM SOUTHERN_HARVEST_{ENV}.WEATHER.POINT_FORECAST_DAY
UNION ALL
SELECT 
  'POINT_CLIMATOLOGY_DAY',
  COUNT(*)
FROM SOUTHERN_HARVEST_{ENV}.WEATHER.POINT_CLIMATOLOGY_DAY;
```

If any query fails, check the provider's listing for schema changes.

## Rollback

### Remove Environment Views
Drop the environment schema (keeps the shared database mount):

```sql
USE ROLE SYSADMIN;
DROP SCHEMA IF EXISTS SOUTHERN_HARVEST_{ENV}.WEATHER CASCADE;
```

### Remove Entire Marketplace Integration
If all three environments are coming off the marketplace data:

```sql
USE ROLE ACCOUNTADMIN;

-- Revoke grants
REVOKE IMPORTED PRIVILEGES ON DATABASE SOUTHERN_HARVEST_WEATHER 
  FROM SOUTHERN_HARVEST_PROD_ROLE;
REVOKE IMPORTED PRIVILEGES ON DATABASE SOUTHERN_HARVEST_WEATHER 
  FROM SOUTHERN_HARVEST_TEST_ROLE;
REVOKE IMPORTED PRIVILEGES ON DATABASE SOUTHERN_HARVEST_WEATHER 
  FROM SOUTHERN_HARVEST_DEV_ROLE;
REVOKE IMPORTED PRIVILEGES ON DATABASE SOUTHERN_HARVEST_WEATHER 
  FROM SYSADMIN;

-- Drop shared database
DROP DATABASE IF EXISTS SOUTHERN_HARVEST_WEATHER;
```

## Known Issues & Gotchas

### 1. Sample Listing
The schema name `PWS_BI_SAMPLE` suggests this is a sample listing from the provider. **Open question:** Is this a sample with limited data, or is "SAMPLE" part of the provider's naming convention? Confirm coverage and data refresh schedule with the provider.

### 2. Provider Schema Changes
The provider can change `PWS_BI_SAMPLE` schema (rename/drop tables) without notice. Our pass-through views would break at query time. **Mitigation:** Daily health checks (see above).

### 3. ACCOUNTADMIN Required for PROD Grant
The PROD `IMPORTED PRIVILEGES` grant must be done manually as ACCOUNTADMIN before any merge. The automated workflow runs as SYSADMIN and cannot create this grant. **Fail-fast:** `weather/prod/01_marketplace_grant.sql` checks the grant exists and errors if missing.

### 4. Shared Database Across Environments
DEV, TEST, and PROD all share one mounted database (`SOUTHERN_HARVEST_WEATHER`). Changes to the mount affect all environments simultaneously. **Environment isolation** is maintained via separate `.WEATHER` schemas and role-based grants, not via separate mounts.

### 5. No Data Duplication
Views are `SELECT *` pass-throughs; no data is copied. This keeps data fresh but means:
- Query performance depends on the provider's tables
- No ability to add indexes or materialized views
- Downstream queries pay marketplace data egress costs

## Dev/Test/Prod Differences

| Aspect | DEV | TEST | PROD |
|--------|-----|------|------|
| Deployment role | ACCOUNTADMIN | ACCOUNTADMIN | Phase 1: ACCOUNTADMIN (manual)<br>Phase 2: SYSADMIN (automated) |
| Marketplace mount | Shared `SOUTHERN_HARVEST_WEATHER` | Shared `SOUTHERN_HARVEST_WEATHER` | Shared `SOUTHERN_HARVEST_WEATHER` |
| Schema | `SOUTHERN_HARVEST_DEV.WEATHER` | `SOUTHERN_HARVEST_TEST.WEATHER` | `SOUTHERN_HARVEST_PROD.WEATHER` |
| Views | 3 pass-through views | 3 pass-through views | 3 pass-through views |
| Access role | `SOUTHERN_HARVEST_DEV_ROLE` | `SOUTHERN_HARVEST_TEST_ROLE` | `SOUTHERN_HARVEST_PROD_ROLE` |

## Related Documentation
- **Spec:** `/docs/specs/SLS-18-spec.md`
- **PRs:** #9 (main implementation), #7 (docs), #23 (Act 3 docs)
- **Playbook:** See factory repo for Act 3 playbook (marketplace integration patterns)
