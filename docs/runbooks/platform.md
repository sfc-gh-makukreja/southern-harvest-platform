# Platform Runbook

## Overview
Southern Harvest platform foundation: three-environment setup (DEV/TEST/PROD) with databases, roles, warehouses, and resource monitoring.

## Objects

### Databases
- `SOUTHERN_HARVEST_DEV` - DEV environment database
- `SOUTHERN_HARVEST_TEST` - TEST environment database
- `SOUTHERN_HARVEST_PROD` - PROD environment database

Each database contains:
- `RAW` schema - Raw data landing zone
- `CURATED` schema - Curated and transformed data
- `CONSUMPTION` schema - Consumption-ready data products
- `INFORMATION_SCHEMA`, `PUBLIC` - Standard Snowflake schemas

### Roles
- `SOUTHERN_HARVEST_DEV_ROLE` - DEV environment access (owner: SECURITYADMIN)
- `SOUTHERN_HARVEST_TEST_ROLE` - TEST environment access (owner: SECURITYADMIN)
- `SOUTHERN_HARVEST_PROD_ROLE` - PROD environment access (owner: SECURITYADMIN)

Grants per role:
- USAGE on database and all schemas
- CREATE TABLE on all schemas
- CREATE VIEW on CURATED and CONSUMPTION schemas
- Granted to SYSADMIN for administrative access

### Warehouses
- `SOUTHERN_HARVEST_DEV_WH` - DEV warehouse (owner: SYSADMIN)
  - Size: XSMALL
  - Auto-suspend: 300 seconds (5 minutes)
  - Auto-resume: TRUE
  - Min/max clusters: 1
  - Initially suspended: TRUE
  
- `SOUTHERN_HARVEST_TEST_WH` - TEST warehouse (owner: SYSADMIN)
  - Size: XSMALL
  - Auto-suspend: 300 seconds (5 minutes)
  - Auto-resume: TRUE
  - Min/max clusters: 1
  - Initially suspended: TRUE
  
- `SOUTHERN_HARVEST_PROD_WH` - PROD warehouse (owner: SYSADMIN)
  - Size: XSMALL
  - Auto-suspend: 300 seconds (5 minutes)
  - Auto-resume: TRUE
  - Min clusters: 1, max clusters: 2 (allows scale-out for PROD workloads)
  - Initially suspended: TRUE

Each role has USAGE and OPERATE grants on its warehouse.

### Resource Monitor
- `SOUTHERN_HARVEST_MONITOR` (owner: ACCOUNTADMIN)
  - Credit quota: 1000 credits
  - Frequency: MONTHLY
  - Notify triggers: 80%, 90%, 100%
  - Applied to all three warehouses

## Dev/Test/Prod Differences

| Aspect | DEV | TEST | PROD |
|--------|-----|------|------|
| Database | SOUTHERN_HARVEST_DEV | SOUTHERN_HARVEST_TEST | SOUTHERN_HARVEST_PROD |
| Role | SOUTHERN_HARVEST_DEV_ROLE | SOUTHERN_HARVEST_TEST_ROLE | SOUTHERN_HARVEST_PROD_ROLE |
| Warehouse | SOUTHERN_HARVEST_DEV_WH | SOUTHERN_HARVEST_TEST_WH | SOUTHERN_HARVEST_PROD_WH |
| Warehouse max clusters | 1 | 1 | 2 |
| Resource monitor | Shared SOUTHERN_HARVEST_MONITOR across all three |
| SQL file location | `platform/dev/*.sql` | `platform/test/*.sql` | `platform/prod/*.sql` |

## Promotion Path
1. Apply to DEV: Run `platform/dev/*.sql` with appropriate roles (SYSADMIN for database/warehouse, SECURITYADMIN for roles, ACCOUNTADMIN for resource monitor)
2. Verify DEV: Check database, schemas, role, warehouse, resource monitor exist
3. Apply to TEST: Run `platform/test/*.sql`
4. Verify TEST: Same checks as DEV
5. Human approves PR merge
6. Deployer applies to PROD: Run `platform/prod/*.sql`
7. Field Engineer verifies PROD

## Verification Checks

### DEV Environment
```sql
USE ROLE SOUTHERN_HARVEST_DEV_ROLE;
SHOW DATABASES LIKE 'SOUTHERN_HARVEST_DEV';
SHOW SCHEMAS IN DATABASE SOUTHERN_HARVEST_DEV;
```

```sql
SHOW ROLES LIKE 'SOUTHERN_HARVEST_DEV_ROLE';
SHOW WAREHOUSES LIKE 'SOUTHERN_HARVEST_DEV_WH';
SHOW RESOURCE MONITORS LIKE 'SOUTHERN_HARVEST_MONITOR';
```

Expected: Database with RAW/CURATED/CONSUMPTION schemas, role granted to SYSADMIN, warehouse XSMALL with 300s auto-suspend, resource monitor with 1000 credit quota.

### TEST Environment
```sql
USE ROLE SOUTHERN_HARVEST_TEST_ROLE;
SHOW DATABASES LIKE 'SOUTHERN_HARVEST_TEST';
SHOW SCHEMAS IN DATABASE SOUTHERN_HARVEST_TEST;
```

```sql
SHOW ROLES LIKE 'SOUTHERN_HARVEST_TEST_ROLE';
SHOW WAREHOUSES LIKE 'SOUTHERN_HARVEST_TEST_WH';
```

Expected: Same structure as DEV.

### PROD Environment
Same queries as DEV/TEST, using `SOUTHERN_HARVEST_PROD_ROLE` and `SOUTHERN_HARVEST_PROD_WH`.

## Rollback
To rollback, re-apply the SQL from the previous commit in the `platform/*/` directories. 

**Data consideration:** Rolling back database creation will drop all data. For other objects (roles, warehouses, resource monitors), rollback is typically not needed - they can be modified in place or left as-is if no longer used.

## Known Gotchas
- **Resource monitor requires ACCOUNTADMIN:** Creating/modifying `SOUTHERN_HARVEST_MONITOR` requires ACCOUNTADMIN role (SOUTHERN_HARVEST_CREW cannot do it). If crew reports blocked on resource monitor operations, a human needs to run that SQL.
- **Idempotency confirmed:** All SQL uses `IF NOT EXISTS` and can be re-applied safely.
- **Warehouse sizing:** All environments use XSMALL. PROD allows up to 2 clusters for scale-out. Adjust sizing based on actual workload after initial deployment.
- **Auto-suspend timing:** 5 minutes balances cost (suspends quickly) and performance (doesn't suspend during active work). Adjust if needed based on usage patterns.
