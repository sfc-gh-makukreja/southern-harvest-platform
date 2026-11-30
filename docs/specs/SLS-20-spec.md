# SLS-20: Act 2 Migrate Data from Azure

## Status
✅ **COMPLETED** (Merged 2026-11-30)

## Overview
Migrated TastyBytesDB schema (11 tables, 1 view, 1 procedure, 1 function) from Azure SQL to Snowflake using SnowConvert AI for SQL conversion and GitHub Actions for orchestrated data loading across DEV and PROD environments.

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
│   ├── 02_tables.sql            # 11 converted tables
│   ├── 03_code.sql              # 1 view, 1 procedure, 1 function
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
- `TastyBytes` - primary application schema (10 tables, 1 view, 1 procedure, 1 function)
- `etl_results` - ETL metadata/logging schema (1 table)

#### Tables (11 total)
Converted from Azure SQL with IDENTITY columns → Snowflake IDENTITY ORDER:

**TastyBytes Schema (10 tables):**
   - `Country` (CountryID, CountryName, CountryCode, CurrencyCode, TaxRate, DisplayName, IsActive, CreatedAt, ModifiedAt)
   - `City` (CityID, CityName, CountryID, StateProvince, Latitude, Longitude, PopulationSize, CreatedAt)
   - `Customer` (CustomerID, CustomerGUID, FirstName, LastName, Email, PhoneNumber, PreferredCityID, LoyaltyPoints, MemberSince, IsActive, CreatedAt, ModifiedAt)
   - `FoodTruck` (TruckID, TruckGUID, TruckName, LicensePlate, CityID, TruckConfig, YearPurchased, MaxCapacity, IsOperational, CreatedAt, ModifiedAt)
   - `Menu` (MenuID, MenuName, TruckID, CuisineType, MenuDescription, BasePriceTier, IsSeasonalMenu, EffectiveFrom, EffectiveTo, CreatedAt)
   - `MenuItem` (MenuItemID, MenuID, ItemName, ItemDescription, BasePrice, CalorieCount, IsVegetarian, IsGlutenFree, IsSpicy, PriceWithTax, RowVer, CreatedAt)
   - `EmployeeShift` (ShiftID, EmployeeName, TruckID, ShiftDate, StartTime, EndTime, HoursWorked, Role, HourlyRate, CreatedAt)
   - `Inventory` (InventoryID, TruckID, IngredientName, QuantityOnHand, UnitOfMeasure, ReorderLevel, SupplierNotes)
   - `OrderHeader` (OrderID, CustomerID, TruckID, OrderDate, CompletedAt, OrderStatus, TotalAmount, TipAmount, PaymentMethod, OrderNotes, CreatedAt, ModifiedAt)
   - `OrderDetail` (OrderID, LineNumber, MenuItemID, Quantity, UnitPrice, Discount, LineTotal, SpecialRequests)

**etl_results Schema (1 table):**
   - `etl_logs` (LogID, name, execution_date)

#### Views (1 total)
Converted from Azure SQL:
- `TastyBytes.vw_TopSellingItems` - Analyzes top-selling menu items ranked by both quantity sold and revenue, using QUALIFY and ROW_NUMBER() to identify the top 1% of items in each category from completed orders

#### Procedures (1 total)
Converted from T-SQL to Snowflake SQL:
- `TastyBytes.sp_UpdateInventory` - Inventory management procedure that updates QuantityOnHand for a specific truck, either by setting it to a fixed value (OVERRIDE=1) or incrementing it (OVERRIDE=0)

#### Functions (1 total)
Converted from T-SQL to Snowflake SQL:
- `TastyBytes.fn_FormatCustomerName` - Formats customer name as "LASTNAME, FirstName" given a CustomerID parameter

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

-- Verify TastyBytes schema objects
SELECT COUNT(*) FROM INFORMATION_SCHEMA.TABLES 
WHERE TABLE_SCHEMA = 'TASTYBYTES' AND TABLE_TYPE = 'BASE TABLE';
-- Expected: 10 tables

SELECT COUNT(*) FROM INFORMATION_SCHEMA.VIEWS 
WHERE TABLE_SCHEMA = 'TASTYBYTES';
-- Expected: 1 view (vw_TopSellingItems)

SHOW PROCEDURES IN SCHEMA TASTYBYTES;
-- Expected: 1 procedure (sp_UpdateInventory)

SHOW FUNCTIONS IN SCHEMA TASTYBYTES;
-- Expected: 1 function (fn_FormatCustomerName)

-- Verify etl_results schema objects
SELECT COUNT(*) FROM INFORMATION_SCHEMA.TABLES 
WHERE TABLE_SCHEMA = 'ETL_RESULTS' AND TABLE_TYPE = 'BASE TABLE';
-- Expected: 1 table (etl_logs)

-- Validate row counts (from 04_validate_row_counts.sql)
SELECT 
  'Country' AS table_name, COUNT(*) AS row_count FROM TastyBytes.Country
UNION ALL
SELECT 'City', COUNT(*) FROM TastyBytes.City
UNION ALL
SELECT 'Customer', COUNT(*) FROM TastyBytes.Customer
UNION ALL
SELECT 'FoodTruck', COUNT(*) FROM TastyBytes.FoodTruck
UNION ALL
SELECT 'Menu', COUNT(*) FROM TastyBytes.Menu
UNION ALL
SELECT 'MenuItem', COUNT(*) FROM TastyBytes.MenuItem
UNION ALL
SELECT 'EmployeeShift', COUNT(*) FROM TastyBytes.EmployeeShift
UNION ALL
SELECT 'Inventory', COUNT(*) FROM TastyBytes.Inventory
UNION ALL
SELECT 'OrderHeader', COUNT(*) FROM TastyBytes.OrderHeader
UNION ALL
SELECT 'OrderDetail', COUNT(*) FROM TastyBytes.OrderDetail
UNION ALL
SELECT 'etl_logs', COUNT(*) FROM etl_results.etl_logs;
-- Expected: Row counts match source Azure SQL database
```

**PROD Environment:**
```sql
USE ROLE SOUTHERN_HARVEST_PROD_ROLE;
USE DATABASE SOUTHERN_HARVEST_PROD;

-- Same checks as DEV
SHOW SCHEMAS LIKE '%Tasty%';
-- Expected: 2 schemas (TastyBytes, etl_results), 11 tables (10 TastyBytes + 1 etl_results), 1 view, 1 procedure, 1 function with matching row counts
```

**TEST Environment:**
```sql
USE ROLE SOUTHERN_HARVEST_TEST_ROLE;
USE DATABASE SOUTHERN_HARVEST_TEST;

-- Schema and objects exist, but data loading deferred
SHOW SCHEMAS LIKE '%Tasty%';
-- Expected: 2 schemas (TastyBytes, etl_results), 11 tables (10 TastyBytes + 1 etl_results), 1 view, 1 procedure, 1 function (data may be empty or reference DEV)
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
- Objects converted: 13 (11 tables, 1 view, 1 procedure, 1 function)
- Lines of code: ~350 (source SQL)
- Conversion issues: ~80 (mostly warnings about collations, constraint names, timezone behavior, ROWVERSION data type)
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
