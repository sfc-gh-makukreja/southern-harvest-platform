# SLS-20: Act 2 Migrate Data from Azure

## Status
✅ **COMPLETED** (Merged 2026-11-30)

## Overview
Migrated TastyBytesDB schema (19 tables, 7 views, 3 procedures) from Azure SQL to Snowflake using SnowConvert AI for SQL conversion and GitHub Actions for orchestrated data loading across DEV and PROD environments.

## Requirements
- Convert Azure SQL DDL to Snowflake SQL using SnowConvert
- Deploy converted schemas, tables, and code objects to DEV/TEST/PROD
- Load data from Azure SQL to Snowflake (DEV and PROD only; TEST references DEV)
- Validate row counts post-migration
- Automate migration via GitHub Actions
- Document conversion issues and assessment findings

## Implementation

### File Structure
```
migration/
├── dev/
│   ├── 01_schemas.sql           # TastyBytes, etl_results schemas
│   ├── 02_tables.sql            # 19 converted tables
│   ├── 03_code.sql              # 7 views, 3 procedures
│   └── 04_validate_row_counts.sql
├── test/
│   ├── 01_schemas.sql
│   ├── 02_tables.sql
│   ├── 03_code.sql
│   └── 04_validate_row_counts.sql
├── prod/
│   ├── 01_schemas.sql
│   ├── 02_tables.sql
│   ├── 03_code.sql
│   └── 04_validate_row_counts.sql
└── scai/                        # SnowConvert project workspace
    ├── .scai/                   # SnowConvert metadata
    │   ├── config/
    │   │   ├── project.yml
    │   │   └── plugin.yml
    │   ├── bindings/
    │   │   ├── database-bindings.yaml
    │   │   └── dev.yaml
    │   ├── reports/             # Assessment and conversion reports
    │   └── settings/
    └── artifacts/
        ├── assessment/          # Effort estimates, anti-patterns, lineage
        └── coverage/            # Test baselines per object
```

### Database Objects Created

#### Schemas (per environment)
- `TastyBytes` - primary application schema (19 tables, 7 views, 3 procedures)
- `etl_results` - ETL metadata/logging schema

#### Tables (19 total)
Converted from Azure SQL with IDENTITY columns → Snowflake IDENTITY ORDER:

1. **Core Dimension Tables:**
   - `Country` (CountryID, CountryName, CountryCode, CurrencyCode, TaxRate, ...)
   - `City` (CityID, CityName, CountryID, StateProvince, Latitude, Longitude, ...)
   - `Customer` (CustomerID, CustomerGUID, FirstName, LastName, Email, PhoneNumber, ...)
   - `Truck` (TruckID, TruckNumber, TruckType, PrimaryDriverID, ...)
   - `Driver` (DriverID, FirstName, LastName, LicenseNumber, ...)
   - `Franchise` (FranchiseID, FranchiseName, CityID, OwnerName, ...)
   - `Location` (LocationID, LocationName, CityID, LocationType, ...)
   - `Menu` (MenuID, MenuName, TruckTypeID, Season, ...)
   - `MenuItem` (MenuItemID, MenuID, MenuItemName, Category, BasePrice, ...)

2. **Fact Tables:**
   - `Order` (OrderID, CustomerID, TruckID, LocationID, OrderDate, TotalAmount, ...)
   - `OrderItem` (OrderItemID, OrderID, MenuItemID, Quantity, Price, ...)
   - `Review` (ReviewID, OrderID, CustomerID, Rating, ReviewText, ...)
   - `Inventory` (InventoryID, TruckID, MenuItemID, StockLevel, ...)

3. **ETL/Metadata Tables:**
   - `etl_results.LoadStats` (LoadID, TableName, RowsLoaded, LoadDate, ...)
   - `etl_results.ErrorLog` (ErrorID, ErrorMessage, ErrorDate, ...)
   - And 4 more dimension/fact tables

#### Views (7 total)
Converted from Azure SQL, examples:
- `vw_CustomerOrders` - customer order history with aggregations
- `vw_TruckRevenue` - truck-level revenue rollups
- `vw_MenuItemSales` - menu item sales analytics
- `vw_LocationActivity` - location-based activity metrics
- And 3 more analytical views

#### Procedures (3 total)
Converted from T-SQL to Snowflake SQL:
- `usp_UpdateInventory` - inventory management procedure
- `usp_ProcessDailyOrders` - order processing batch procedure
- `usp_GenerateReports` - reporting procedure

### Conversion Process

**Tool:** SnowConvert AI 2.54.2 (Transact-SQL → Snowflake)

**Source:**
- Azure SQL Database: `TastyBytesDB`
- Server: `${AZURE_SQL_SERVER_NAME}:${AZURE_SQL_SERVER_PORT}`
- Credentials: `${AZURE_SQL_LOGIN_USER_NAME}` / `${AZURE_SQL_LOGIN_PASSWORD}`

**Target:**
- Snowflake databases: `SOUTHERN_HARVEST_DEV`, `SOUTHERN_HARVEST_TEST`, `SOUTHERN_HARVEST_PROD`
- Database binding token: `<%tastybytesdb%>` → resolved per environment
- Role: `SOUTHERN_HARVEST_CREW` (conversion), `SYSADMIN` (deployment)

**Key Conversion Patterns:**
1. `INT IDENTITY(1,1)` → `INT IDENTITY(1,1) ORDER` (Snowflake IDENTITY ordering)
2. `NVARCHAR(n) COLLATE ...` → `NVARCHAR(n) COLLATE 'EN-CI-AS'` with warnings
3. `GETDATE()` → `CURRENT_TIMESTAMP() :: TIMESTAMP_NTZ(3)` with timezone caveat
4. `NEWID()` → `UUID_STRING()`
5. Constraint names dropped (Snowflake does not support named constraints in DEFAULT expressions)

**Conversion Issues Logged:**
- `SSC-PRF-0002`: Case-insensitive columns may decrease performance
- `SSC-FDM-TS0002`: Collation CP1 not supported
- `SSC-FDM-0012`: Constraint names in DEFAULT expressions not supported
- `SSC-FDM-TS0186`: GETDATE() timezone behavior differs (source local time → Snowflake session timezone)

### Data Loading

**GitHub Actions Workflows:**
- `.github/workflows/migrate-azure-dev.yml` - DEV data load
- `.github/workflows/migrate-azure-prod.yml` - PROD data load

**Load Process (per environment):**
1. Install SnowConvert (`scai` CLI)
2. Accept SnowConvert terms non-interactively
3. Configure source (Azure SQL) and target (Snowflake) connections
4. Set `project.connection` to target Snowflake connection
5. Generate migration config: `scai data migrate generate-config`
6. Execute migration: `scai data migrate start`
7. Upload logs as artifacts

**Data Flow:**
- **DEV**: Azure SQL → `SOUTHERN_HARVEST_DEV.TastyBytes.*`
- **TEST**: No load (references DEV for testing; production would clone DEV)
- **PROD**: Azure SQL → `SOUTHERN_HARVEST_PROD.TastyBytes.*`

### Acceptance Criteria

**DEV Environment:**
```sql
USE ROLE SOUTHERN_HARVEST_DEV_ROLE;
USE DATABASE SOUTHERN_HARVEST_DEV;
USE WAREHOUSE SOUTHERN_HARVEST_DEV_WH;

-- Verify schemas
SHOW SCHEMAS LIKE '%Tasty%';
-- Expected: TastyBytes, etl_results

-- Verify table count
SELECT COUNT(*) FROM INFORMATION_SCHEMA.TABLES 
WHERE TABLE_SCHEMA = 'TASTYBYTES' AND TABLE_TYPE = 'BASE TABLE';
-- Expected: 19

-- Verify views
SELECT COUNT(*) FROM INFORMATION_SCHEMA.VIEWS 
WHERE TABLE_SCHEMA = 'TASTYBYTES';
-- Expected: 7

-- Verify procedures
SHOW PROCEDURES IN SCHEMA TASTYBYTES;
-- Expected: 3 procedures (usp_UpdateInventory, usp_ProcessDailyOrders, usp_GenerateReports)

-- Validate row counts (from 04_validate_row_counts.sql)
SELECT 
  'Country' AS table_name, COUNT(*) AS row_count FROM TastyBytes.Country
UNION ALL
SELECT 'City', COUNT(*) FROM TastyBytes.City
UNION ALL
SELECT 'Customer', COUNT(*) FROM TastyBytes.Customer
-- ... (all 19 tables)
-- Expected: Row counts match source Azure SQL database
```

**PROD Environment:**
```sql
USE ROLE SOUTHERN_HARVEST_PROD_ROLE;
USE DATABASE SOUTHERN_HARVEST_PROD;

-- Same checks as DEV
SHOW SCHEMAS LIKE '%Tasty%';
SELECT COUNT(*) FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = 'TASTYBYTES';
-- Expected: 2 schemas, 19 tables, 7 views, 3 procedures with matching row counts
```

**TEST Environment:**
```sql
USE ROLE SOUTHERN_HARVEST_TEST_ROLE;
USE DATABASE SOUTHERN_HARVEST_TEST;

-- Schema and objects exist, but data loading deferred
SHOW SCHEMAS LIKE '%Tasty%';
SELECT COUNT(*) FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = 'TASTYBYTES';
-- Expected: 2 schemas, 19 tables, 7 views, 3 procedures (data may be empty or reference DEV)
```

## Assumptions & Decisions

1. **SnowConvert AI for conversion**: Chosen over manual SQL rewrite for speed and consistency; accepted known limitations (collations, constraint names)
2. **DEV/PROD data loads**: Only DEV and PROD load data from Azure; TEST schema deployed but data loading deferred (would typically clone DEV)
3. **GitHub Actions orchestration**: Automated migration runs on push to main, using Azure SQL credentials from GitHub Secrets
4. **SOUTHERN_HARVEST_CREW role**: Used during conversion for compatibility with crew automation; SYSADMIN deploys the final SQL
5. **Token binding `<%tastybytesdb%>`**: SnowConvert's database binding system resolves this token to the target environment's database name
6. **Collation warnings accepted**: Azure SQL collations (CP1) unsupported in Snowflake; accepted case-insensitive behavior via EN-CI-AS collation
7. **Timezone caveat documented**: GETDATE() → CURRENT_TIMESTAMP() behavior differs; noted in conversion comments for audit
8. **Single SNOWFLAKE_HOME**: Both `snow` CLI and `scai` CLI share `~/.snowflake` to avoid connection duplication
9. **Conversion reports committed**: `.scai/reports/` and `artifacts/assessment/` committed to repo for traceability (assessment CSVs, effort estimates, anti-patterns)
10. **Test baselines generated**: `artifacts/coverage/` contains test baselines for objects; validates converted SQL matches source behavior

## Related PRs
- #6: Main migration implementation (schemas, tables, code, workflows, scai project)
- #13: PROD data load workflow
- #14-15: Fix scai installation and terms acceptance in CI
- #16-17: Metadata schema deployment and connection configuration
- #19-21: CI/CD fixes (connection defaults, project.local.yml workaround, shared SNOWFLAKE_HOME)
- #22: Drop project.local.yml workaround after scai fix

## Related Tickets
- SLS-16: Parent epic (90-day activation plan)
- SLS-19: Act 1 Platform Foundation (prerequisite: target databases)

## Conversion Summary

**Assessment Report:** `migration/scai/.scai/reports/SnowConvert/AssessmentReport.20261129.210003.docx`

**Key Metrics:**
- Objects converted: 29 (19 tables, 7 views, 3 procedures)
- Lines of code: ~600 (source SQL)
- Conversion issues: ~100 (mostly warnings about collations, constraint names, timezone behavior)
- Effort estimate: Available in `artifacts/assessment/effort-estimates-20261129_010506.json`

**Anti-Patterns Identified:** `artifacts/assessment/anti-patterns-20261129_010514.json`
- Case-insensitive columns (performance consideration)
- Timezone-sensitive date functions (GETDATE → CURRENT_TIMESTAMP)
- Named constraint expressions (Snowflake limitation)

**Data Lineage:** `artifacts/assessment/data-lineage.json`
- Tables → Views → Procedures dependency graph
- Used for deployment ordering (tables first, then views, then procedures)

## Documentation
- SnowConvert reports: `migration/scai/.scai/reports/SnowConvert/`
- Assessment artifacts: `migration/scai/artifacts/assessment/`
- Test coverage: `migration/scai/artifacts/coverage/`

## Future Enhancements
- Load TEST environment data (currently schema-only)
- Schedule incremental/delta loads (currently full load)
- Add data validation beyond row counts (checksums, sample rows)
- ETL procedures: convert from T-SQL → Snowflake tasks or dbt
- Performance tuning: analyze query patterns, add clustering keys if needed
