# SLS-18: Act 3 Weather Data from Marketplace

## Status
✅ **COMPLETED** (Merged 2026-11-30)

## Overview
Integrated weather data from Snowflake Marketplace into Southern Harvest platform to support weather-sensitive operational analytics (export scheduling, cold-chain monitoring, harvest planning).

## Requirements
- Mount Global Weather & Climate Data marketplace listing (GZSOZ1LLD8) from The Weather Network For Business
- Expose weather data in each environment (DEV, TEST, PROD) via pass-through views
- Grant access to environment-specific roles
- Maintain zero data duplication (views reference provider share directly)

## Implementation

### File Structure
```
weather/
├── dev/
│   ├── 01_marketplace_grant.sql
│   └── 02_weather_views.sql
├── test/
│   ├── 01_marketplace_grant.sql
│   └── 02_weather_views.sql
└── prod/
    ├── 01_marketplace_grant.sql
    └── 02_weather_views.sql
```

### Database Objects Created

#### Shared Across All Environments

**Marketplace Database:**
- `SOUTHERN_HARVEST_WEATHER` (mounted from listing `GZSOZ1LLD8`)
  - Type: Shared database (provider: The Weather Network For Business)
  - Schema: `PWS_BI_SAMPLE`
  - Tables (read-only, provider-managed):
    - `POINT_HISTORY_DAY` - historical daily weather by location
    - `POINT_FORECAST_DAY` - forecast daily weather by location
    - `POINT_CLIMATOLOGY_DAY` - climatology daily weather by location

**Grants:**
- `IMPORTED PRIVILEGES ON DATABASE SOUTHERN_HARVEST_WEATHER` granted to:
  - `SOUTHERN_HARVEST_DEV_ROLE`
  - `SOUTHERN_HARVEST_TEST_ROLE`
  - `SOUTHERN_HARVEST_PROD_ROLE`
  - `SYSADMIN`

#### Per Environment (DEV/TEST/PROD)

**Schema:**
- `SOUTHERN_HARVEST_{ENV}.WEATHER`
  - Comment: "Marketplace weather data (listing GZSOZ1LLD8) - pass-through views"

**Views (pass-through, no transformation):**
```sql
CREATE OR REPLACE VIEW SOUTHERN_HARVEST_{ENV}.WEATHER.POINT_HISTORY_DAY AS
  SELECT * FROM SOUTHERN_HARVEST_WEATHER.PWS_BI_SAMPLE.POINT_HISTORY_DAY;

CREATE OR REPLACE VIEW SOUTHERN_HARVEST_{ENV}.WEATHER.POINT_FORECAST_DAY AS
  SELECT * FROM SOUTHERN_HARVEST_WEATHER.PWS_BI_SAMPLE.POINT_FORECAST_DAY;

CREATE OR REPLACE VIEW SOUTHERN_HARVEST_{ENV}.WEATHER.POINT_CLIMATOLOGY_DAY AS
  SELECT * FROM SOUTHERN_HARVEST_WEATHER.PWS_BI_SAMPLE.POINT_CLIMATOLOGY_DAY;
```

**Grants:**
- `USAGE ON SCHEMA SOUTHERN_HARVEST_{ENV}.WEATHER` to `SOUTHERN_HARVEST_{ENV}_ROLE`
- `SELECT ON ALL VIEWS IN SCHEMA SOUTHERN_HARVEST_{ENV}.WEATHER` to `SOUTHERN_HARVEST_{ENV}_ROLE`

### Prerequisites

**One-time ACCOUNTADMIN action** (manual, before first deployment):
```sql
USE ROLE ACCOUNTADMIN;
CALL SYSTEM$ACCEPT_LEGAL_TERMS('DATA_EXCHANGE_LISTING', 'GZSOZ1LLD8');
```

This accepts the marketplace listing terms. Each environment's `01_marketplace_grant.sql` file is idempotent after this prerequisite.

### Acceptance Criteria

**DEV Environment:**
```sql
USE ROLE SOUTHERN_HARVEST_DEV_ROLE;
USE WAREHOUSE SOUTHERN_HARVEST_DEV_WH;
USE DATABASE SOUTHERN_HARVEST_DEV;
USE SCHEMA WEATHER;

-- Verify views exist
SHOW VIEWS IN SCHEMA SOUTHERN_HARVEST_DEV.WEATHER;
-- Expected: 3 views (POINT_HISTORY_DAY, POINT_FORECAST_DAY, POINT_CLIMATOLOGY_DAY)

-- Verify data access (sample query)
SELECT COUNT(*) AS history_rows 
FROM SOUTHERN_HARVEST_DEV.WEATHER.POINT_HISTORY_DAY;
-- Expected: >0 rows

-- Verify no data duplication (view references provider share)
DESCRIBE VIEW SOUTHERN_HARVEST_DEV.WEATHER.POINT_HISTORY_DAY;
-- Expected: text contains SOUTHERN_HARVEST_WEATHER.PWS_BI_SAMPLE.POINT_HISTORY_DAY
```

**TEST Environment:**
```sql
USE ROLE SOUTHERN_HARVEST_TEST_ROLE;
USE DATABASE SOUTHERN_HARVEST_TEST;
SHOW VIEWS IN SCHEMA WEATHER;
SELECT COUNT(*) FROM SOUTHERN_HARVEST_TEST.WEATHER.POINT_HISTORY_DAY;
-- Expected: 3 views, >0 rows
```

**PROD Environment:**
```sql
USE ROLE SOUTHERN_HARVEST_PROD_ROLE;
USE DATABASE SOUTHERN_HARVEST_PROD;
SHOW VIEWS IN SCHEMA WEATHER;
SELECT COUNT(*) FROM SOUTHERN_HARVEST_PROD.WEATHER.POINT_HISTORY_DAY;
-- Expected: 3 views, >0 rows
```

## Assumptions & Decisions

1. **Listing GZSOZ1LLD8**: Selected "Global Weather & Climate Data by The Weather Network For Business" for ANZ export operations coverage
2. **Pass-through views**: No transformation layer; views directly reference provider share to avoid data duplication and maintain real-time freshness
3. **Shared database**: One mounted database (`SOUTHERN_HARVEST_WEATHER`) shared by all environments via IMPORTED PRIVILEGES
4. **Environment isolation**: Each environment has its own `.WEATHER` schema with views, granting access only to its environment role
5. **Manual prerequisite**: Legal terms acceptance requires ACCOUNTADMIN and must be done once before automated deployment
6. **Three views only**: Initially exposing POINT_HISTORY_DAY, POINT_FORECAST_DAY, POINT_CLIMATOLOGY_DAY; additional tables available in listing if needed later

## Related PRs
- #9: Weather marketplace integration (main implementation)
- #7: Documentation update (replaced SAP reference with Marketplace)
- #23: Act 3 playbook

## Related Tickets
- SLS-16: Parent epic (90-day activation plan)
- SLS-19: Act 1 (prerequisite: platform foundation)

## Documentation
- `/docs/playbooks/act-3.md`: Act 3 playbook for Marketplace integration
- `/docs/README.md`: Updated Act 3 reference

## Future Enhancements
- Additional weather views if needed (listing has more tables available)
- Geospatial joins with export order locations
- Weather-based alerts (cold-chain risk, harvest delays)
