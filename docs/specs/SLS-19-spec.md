# SLS-19: Act 1 Platform Foundation

## Status
✅ **COMPLETED** (Merged 2026-11-29)

## Overview
Established the foundational Snowflake platform infrastructure for Southern Harvest using Blueprint Manager to generate a three-tier environment (DEV, TEST, PROD) with databases, roles, warehouses, and resource monitoring.

## Requirements
- Create three isolated environments (DEV, TEST, PROD) in a single Snowflake account
- Establish three-schema pattern (RAW, CURATED, CONSUMPTION) per environment
- Implement role-based access control (RBAC) with environment-specific roles
- Configure cost controls via resource monitoring
- Set up automated deployment via GitHub Actions

## Implementation

### File Structure
```
platform/
├── dev/
│   ├── 01_database.sql
│   ├── 02_roles.sql
│   ├── 03_warehouse.sql
│   └── 04_resource_monitor.sql
├── test/
│   ├── 01_database.sql
│   ├── 02_roles.sql
│   ├── 03_warehouse.sql
│   └── 04_resource_monitor.sql
└── prod/
    ├── 01_database.sql
    ├── 02_roles.sql
    ├── 03_warehouse.sql
    └── 04_resource_monitor.sql
```

### Database Objects Created

#### Per Environment (DEV/TEST/PROD)

**Database:**
- `SOUTHERN_HARVEST_{ENV}` with three schemas:
  - `RAW` - raw data landing zone
  - `CURATED` - transformed data
  - `CONSUMPTION` - consumption-ready data products

**Role:**
- `SOUTHERN_HARVEST_{ENV}_ROLE`
  - Granted to SYSADMIN
  - Has USAGE on database and all schemas
  - Has CREATE TABLE/VIEW privileges on all schemas

**Warehouse:**
- `SOUTHERN_HARVEST_{ENV}_WH`
  - Size: XSMALL
  - Auto-suspend: 300 seconds (5 minutes)
  - Auto-resume: TRUE
  - Single cluster (MIN=1, MAX=1)
  - Initially suspended for cost optimization

**Resource Monitor (see SLS-21):**
- `SOUTHERN_HARVEST_MONITOR` (account-level, shared by all environments)
  - Credit quota: 1000/month
  - Triggers: 80%, 90%, 100% → NOTIFY

### Deployment Automation

**GitHub Actions Workflow:** `.github/workflows/deploy-prod.yml`
- Triggered on: push to `main` with changes in `*/prod/*.sql`
- Uses: Snowflake CLI with connection `mkukreja`
- Role: `SYSADMIN` for database/warehouse/schema operations
- Steps per area: deploy `.sql` files in numeric order

### Acceptance Criteria

**DEV Environment:**
```sql
USE ROLE SOUTHERN_HARVEST_DEV_ROLE;
SHOW DATABASES LIKE 'SOUTHERN_HARVEST_DEV';
SHOW SCHEMAS IN DATABASE SOUTHERN_HARVEST_DEV;
SHOW WAREHOUSES LIKE 'SOUTHERN_HARVEST_DEV_WH';
-- Expected: 3 schemas (RAW, CURATED, CONSUMPTION), 1 warehouse
```

**TEST Environment:**
```sql
USE ROLE SOUTHERN_HARVEST_TEST_ROLE;
SHOW DATABASES LIKE 'SOUTHERN_HARVEST_TEST';
SHOW SCHEMAS IN DATABASE SOUTHERN_HARVEST_TEST;
SHOW WAREHOUSES LIKE 'SOUTHERN_HARVEST_TEST_WH';
-- Expected: 3 schemas (RAW, CURATED, CONSUMPTION), 1 warehouse
```

**PROD Environment:**
```sql
USE ROLE SOUTHERN_HARVEST_PROD_ROLE;
SHOW DATABASES LIKE 'SOUTHERN_HARVEST_PROD';
SHOW SCHEMAS IN DATABASE SOUTHERN_HARVEST_PROD;
SHOW WAREHOUSES LIKE 'SOUTHERN_HARVEST_PROD_WH';
-- Expected: 3 schemas (RAW, CURATED, CONSUMPTION), 1 warehouse
```

**Resource Monitor:**
```sql
USE ROLE ACCOUNTADMIN;
SHOW RESOURCE MONITORS LIKE 'SOUTHERN_HARVEST_MONITOR';
-- Expected: level = ACCOUNT, credit_quota = 1000, frequency = MONTHLY
```

## Assumptions & Decisions
1. **Single account architecture**: DEV/TEST/PROD share one Snowflake account, isolated by database
2. **XSMALL warehouses**: Sized for demo/activation workload; production sizing deferred
3. **5-minute auto-suspend**: Balances responsiveness with cost optimization
4. **Account-level monitoring**: Single shared resource monitor (1000 credits/month) across all environments
5. **SYSADMIN deployment**: CI/CD runs as SYSADMIN, granting to environment roles afterward
6. **Blueprint Manager**: Used to generate answer.yaml and render SQL, documented in `platform/dev/answer.yaml`

## Related PRs
- #1: Platform foundation (databases, roles, warehouses, resource monitor)
- #3: GitHub Actions deployment workflow
- #4: Fix Snowflake CLI command syntax
- #10: Resource monitor account-level fix (see SLS-21)

## Related Tickets
- SLS-21: Follow-up to make resource monitor account-level
- SLS-16: Parent epic (90-day activation plan)

## Documentation
- `/docs/playbooks/act-1.md`: Act 1 playbook
- `/docs/playbooks/act1-requirements.md`: Detailed Act 1 requirements
- `/docs/runbooks/platform.md`: Platform runbook
- `/platform/dev/southern_harvest/output/documentation/`: Blueprint Manager generated docs
