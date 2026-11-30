# Migration Runbook

## Overview
Azure SQL to Snowflake data migration: 11 tables (185 rows) from TastyBytesDB migrated using scai CLI with direct mode. Schema and code objects deployed via GitHub Actions, data loaded via manual workflow runs.

## Objects

### Schemas
Each environment database contains three migration schemas:
- `TastyBytes` - Business data tables (Country, City, Customer, FoodTruck, Menu, MenuItem, EmployeeShift, Inventory, OrderHeader, OrderDetail)
- `dbo` - Default schema for converted code objects (fn_FormatCustomerName, vw_TopSellingItems, sp_UpdateInventory)
- `etl_results` - ETL logging table (etl_logs)

### Tables (11 per environment)
- `TastyBytes.Country` - 8 rows
- `TastyBytes.City` - 12 rows
- `TastyBytes.Customer` - 15 rows
- `TastyBytes.FoodTruck` - 12 rows
- `TastyBytes.Menu` - 12 rows
- `TastyBytes.MenuItem` - 26 rows
- `TastyBytes.EmployeeShift` - 20 rows
- `TastyBytes.Inventory` - 16 rows
- `TastyBytes.OrderHeader` - 25 rows
- `TastyBytes.OrderDetail` - 39 rows
- `etl_results.etl_logs` - 0 rows (logging table)

**Total:** 185 rows

### Code Objects (3 per environment)
- `dbo.fn_FormatCustomerName` - UDF for customer name formatting
- `dbo.vw_TopSellingItems` - View with TOP 1 PERCENT converted to QUALIFY
- `dbo.sp_UpdateInventory` - Procedure for inventory updates

### Metadata Databases
- `SOUTHERN_HARVEST_SCAI` - DEV/TEST scai metadata database (shared)
- `SOUTHERN_HARVEST_SCAI_PROD` - PROD scai metadata database (separate for isolation)

## Dev/Test/Prod Differences

| Aspect | DEV | TEST | PROD |
|--------|-----|------|------|
| Database | SOUTHERN_HARVEST_DEV | SOUTHERN_HARVEST_TEST | SOUTHERN_HARVEST_PROD |
| Metadata DB | SOUTHERN_HARVEST_SCAI | SOUTHERN_HARVEST_SCAI | SOUTHERN_HARVEST_SCAI_PROD |
| Schema deployment | Auto on PR merge | Auto on PR merge | Auto on PR merge (SYSADMIN) |
| Data load trigger | Manual workflow | Manual workflow | Manual workflow + Field Engineer approval |
| SQL files | `migration/dev/*.sql` | `migration/test/*.sql` | `migration/prod/*.sql` |
| Data workflow | `.github/workflows/migrate-azure-dev.yml` | N/A | `.github/workflows/migrate-azure-prod.yml` |

## Promotion Path

### Schema Promotion
1. **DEV:** No workflow. Deployed by the crew as SOUTHERN_HARVEST_CREW, via the migration plugin (`scai code deploy`) or by running `migration/dev/01_schemas.sql`, `02_tables.sql`, `03_code.sql` in order
2. **TEST:** No workflow. The crew runs `migration/test/*.sql` in order as SOUTHERN_HARVEST_CREW
3. **PROD:** Merging to main triggers `deploy-prod.yml` (runs as SYSADMIN) → deploys `migration/prod/*.sql`

Schema deployment creates tables with 0 rows - data loads separately.

### Data Promotion
1. **DEV:** Manual trigger of `migrate-azure-dev.yml` → scai loads data from Azure SQL → validates row counts
2. **TEST:** Loaded by the crew with `scai data migrate start --direct` against SOUTHERN_HARVEST_TEST (no workflow in Act 2)
3. **PROD:** Manual trigger of `migrate-azure-prod.yml` → requires typing "PROD" to confirm → scai loads data → validates row counts → Field Engineer verifies

## Verification Checks

### Schema Verification (All Environments)
```sql
-- Check schemas exist
SHOW SCHEMAS IN DATABASE SOUTHERN_HARVEST_DEV;  -- or TEST/PROD
-- Expected: TastyBytes, dbo, etl_results (plus INFORMATION_SCHEMA, PUBLIC)

-- Check all tables exist
SHOW TABLES IN SCHEMA SOUTHERN_HARVEST_DEV.TastyBytes;
-- Expected: 10 tables (Country through OrderDetail)

SHOW TABLES IN SCHEMA SOUTHERN_HARVEST_DEV.etl_results;
-- Expected: 1 table (etl_logs)

-- Check code objects
SHOW FUNCTIONS IN SCHEMA SOUTHERN_HARVEST_DEV.dbo;
SHOW VIEWS IN SCHEMA SOUTHERN_HARVEST_DEV.dbo;
SHOW PROCEDURES IN SCHEMA SOUTHERN_HARVEST_DEV.dbo;
-- Expected: 1 function, 1 view, 1 procedure
```

### Data Verification (After Load)
```sql
-- Run validation script (checks all 11 tables)
-- See migration/prod/04_validate_row_counts.sql

SELECT 'Country' AS table_name, COUNT(*) AS row_count FROM SOUTHERN_HARVEST_PROD.TastyBytes.Country
UNION ALL
SELECT 'City', COUNT(*) FROM SOUTHERN_HARVEST_PROD.TastyBytes.City
UNION ALL
SELECT 'Customer', COUNT(*) FROM SOUTHERN_HARVEST_PROD.TastyBytes.Customer
-- ... (continues for all 11 tables)
```

Expected output: 11 rows showing exact counts (Country=8, City=12, Customer=15, etc., etl_logs=0).

**GitHub Actions Validation:**
The migrate workflow automatically runs `04_validate_row_counts.sql` and fails if counts don't match. Look for "11/11 validation checks passed" in workflow output.

## Rollback

### Schema Rollback
To rollback schema changes, revert the `migration/*/` SQL files and re-run the deploy workflows. 

**Warning:** `CREATE OR REPLACE TABLE` will drop all data in those tables. For production, consider:
1. Take a snapshot before rollback: `CREATE TABLE <table>_backup CLONE <table>;`
2. Revert SQL files in git
3. Re-run `deploy-prod.yml` workflow
4. Verify empty tables
5. If data needs restoring, run `migrate-azure-prod.yml` again

### Data Rollback
To reload data (after bad data load or to refresh from source):
1. Manual trigger of `migrate-azure-{dev,prod}.yml` workflow
2. Full-replace sync strategy automatically deletes existing rows and reloads
3. Workflow validates row counts automatically

**No manual table truncation needed** - scai's full-replace sync handles it.

## GitHub Actions Workflows

### Schema Deployment: `deploy-prod.yml`
- **Trigger:** Push to main, or manual dispatch with an area choice
- **Connection:** Uses Snowflake CLI with connection secrets
- **Role:** SYSADMIN on COMPUTE_WH
- **Files run:** `migration/prod/*.sql` in numbered order (01_schemas.sql → 02_tables.sql → 03_code.sql)
- **Result:** Schema and empty tables created in SOUTHERN_HARVEST_PROD
- **DEV/TEST:** There is no deploy workflow; the crew applies `migration/{dev,test}/*.sql` as SOUTHERN_HARVEST_CREW

### Data Load: `migrate-azure-{dev,prod}.yml`
- **Trigger:** Manual only. PROD requires typing `PROD` in the `confirm` input; DEV has an optional `reconvert` input
- **Role:** DEV runs as SOUTHERN_HARVEST_CREW on SOUTHERN_HARVEST_DEV_WH; PROD runs as SYSADMIN on COMPUTE_WH
- **Tools:** scai CLI, Snowflake CLI
- **Key steps:**
  1. Install scai from official source
  2. Configure SNOWFLAKE_HOME for config sharing
  3. Create metadata database
  4. Run `scai data migrate-schema`
  5. Generate load config with database bindings
  6. Load data with `scai data migrate start --direct`
  7. Validate row counts
- **Result:** 185 rows loaded, validated against Azure source

## Known Gotchas

### scai CLI Requirements
- **Official installer required:** Use `https://snowconvert.snowflake.com/storage/linux/prod/cli/install.sh` (other URLs fail)
- **SNOWFLAKE_HOME must be set:** Both snow CLI and scai CLI must share same config directory (`/home/runner/.snowflake` in GitHub Actions)
- **Terms acceptance:** Set `SCAI_ACCEPT_TERMS=true` for non-interactive CI
- **Default connection:** Explicitly write `default_connection_name = "ci"` to config.toml even after `--default` flag
- **Metadata database:** Must exist before first `scai data migrate start` - create it and run `scai data migrate-schema` first

### Workflow Configuration
- **Database bindings:** Map the `tastybytesdb` token (`${tastybytesdb}` on the source, `<%tastybytesdb%>` on Snowflake) to a target database in generate-config
- **No `-c` on generate-config:** It uses the default connection, which is why SNOWFLAKE_HOME and `default_connection_name` matter. A `project.local.yml` workaround (PR #20) was removed in PR #22; it isn't needed
- **Sync strategy:** Full-replace prevents row duplication on reruns
- **Direct mode:** SQL Server sources use in-process direct mode (no orchestrator needed)

### Azure SQL Source
- **Firewall rules:** GitHub-hosted runners reached the Azure SQL server in run 46396307613. If the firewall changes, the connection test step fails before PROD is touched
- **Cold start:** The first login can time out ("post-login phase") while the Azure database wakes up; re-running the workflow passes (DEV run 46510304422)
- **Connection secrets:** Stored in GitHub repo secrets, not hardcoded
- **Connection test:** Workflow tests connection before data load to fail fast

### PROD Deployment
- **Two-step process:** Schema deployment happens on PR merge, data load happens separately via manual workflow
- **Role:** Both PROD workflows (`deploy-prod.yml`, `migrate-azure-prod.yml`) run as SYSADMIN to match PROD object ownership
- **Confirmation required:** Manual workflow requires typing "PROD" to prevent accidental runs
- **Field Engineer sign-off:** Required before marking migration complete in Jira

### Data Validation
- **Exact count matching:** Validation checks for exact row counts, not pattern matching "11" anywhere in output
- **All tables validated:** Workflow output shows "11/11 validation checks passed" - all tables must match source counts
- **Metadata separation:** DEV/TEST share `SOUTHERN_HARVEST_SCAI`, PROD uses `SOUTHERN_HARVEST_SCAI_PROD` for isolation
