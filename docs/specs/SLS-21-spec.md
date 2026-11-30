# SLS-21: Make SOUTHERN_HARVEST_MONITOR Account-Level

## Status
✅ **COMPLETED** (Merged 2026-11-30)

## Overview
Corrected resource monitor configuration from warehouse-level (SLS-19 initial implementation) to account-level monitoring, aligning with Blueprint Manager Act 1 requirements and Snowflake best practices for multi-environment cost control.

## Requirements
- Change `SOUTHERN_HARVEST_MONITOR` from warehouse-level to account-level
- Unset monitor from individual warehouses (DEV_WH, TEST_WH, PROD_WH)
- Maintain existing trigger thresholds (80%, 90%, 100% → NOTIFY)
- Keep quota (1000 credits/month) and frequency (MONTHLY) unchanged

## Problem Statement

**Original implementation (SLS-19):**
```sql
-- Incorrect: assigned monitor to individual warehouses
ALTER WAREHOUSE SOUTHERN_HARVEST_DEV_WH 
  SET RESOURCE_MONITOR = SOUTHERN_HARVEST_MONITOR;
```

This created three issues:
1. Each warehouse had its own monitor, fragmenting visibility
2. Quota applied per-warehouse instead of account-wide
3. Did not follow Blueprint Manager's `account_resource_monitor_*` specification

**Correct implementation (SLS-21):**
```sql
-- Correct: account-level monitoring for all warehouses
ALTER ACCOUNT SET RESOURCE_MONITOR = SOUTHERN_HARVEST_MONITOR;
```

## Implementation

### Files Modified
```
platform/
├── dev/04_resource_monitor.sql   (modified)
├── test/04_resource_monitor.sql  (modified)
└── prod/04_resource_monitor.sql  (modified)
```

### Changes Per Environment

**Before (SLS-19):**
```sql
-- Created monitor at database/warehouse scope
CREATE RESOURCE MONITOR IF NOT EXISTS SOUTHERN_HARVEST_{ENV}_MONITOR
  WITH CREDIT_QUOTA = 1000 ...;
ALTER WAREHOUSE SOUTHERN_HARVEST_{ENV}_WH 
  SET RESOURCE_MONITOR = SOUTHERN_HARVEST_{ENV}_MONITOR;
```

**After (SLS-21):**
```sql
USE ROLE ACCOUNTADMIN;

-- Create single account-level monitor (DEV file owns it, shared by all envs)
CREATE RESOURCE MONITOR IF NOT EXISTS SOUTHERN_HARVEST_MONITOR
  WITH
    CREDIT_QUOTA = 1000
    FREQUENCY = MONTHLY
    START_TIMESTAMP = IMMEDIATELY
  TRIGGERS
    ON 80 PERCENT DO NOTIFY
    ON 90 PERCENT DO NOTIFY
    ON 100 PERCENT DO NOTIFY;

-- Detach from individual warehouses (SLS-19 assigned warehouse-level)
ALTER WAREHOUSE IF EXISTS SOUTHERN_HARVEST_DEV_WH  UNSET RESOURCE_MONITOR;
ALTER WAREHOUSE IF EXISTS SOUTHERN_HARVEST_TEST_WH UNSET RESOURCE_MONITOR;
ALTER WAREHOUSE IF EXISTS SOUTHERN_HARVEST_PROD_WH UNSET RESOURCE_MONITOR;

-- Set as account-level monitor
ALTER ACCOUNT SET RESOURCE_MONITOR = SOUTHERN_HARVEST_MONITOR;
```

### Ownership

**Single monitor, managed from DEV file:**
- `platform/dev/04_resource_monitor.sql` creates and assigns the monitor
- `platform/test/04_resource_monitor.sql` and `platform/prod/04_resource_monitor.sql` both run the same detach+assign commands
- All three files are idempotent (IF NOT EXISTS, IF EXISTS, ALTER ACCOUNT is upsert-like)

**Why DEV owns it:**
- An account can have only one account-level resource monitor
- DEV deploys first in the typical workflow
- TEST and PROD deployments reapply the same configuration (safe, idempotent)

## Acceptance Criteria

**Resource Monitor Level:**
```sql
USE ROLE ACCOUNTADMIN;
SHOW RESOURCE MONITORS LIKE 'SOUTHERN_HARVEST_MONITOR';
-- Expected result:
-- name: SOUTHERN_HARVEST_MONITOR
-- level: ACCOUNT (not WAREHOUSE)
-- credit_quota: 1000
-- frequency: MONTHLY
-- suspend_at: NULL (we only notify, not suspend)
```

**Warehouse Detachment:**
```sql
SHOW WAREHOUSES LIKE 'SOUTHERN_HARVEST_%';
-- Expected: resource_monitor column is NULL for all three warehouses
-- (DEV_WH, TEST_WH, PROD_WH)
```

**Account Assignment:**
```sql
SHOW PARAMETERS LIKE 'RESOURCE_MONITOR' IN ACCOUNT;
-- Expected: value = SOUTHERN_HARVEST_MONITOR
```

## Assumptions & Decisions

1. **Account-level only**: Snowflake allows one account-level resource monitor; this is sufficient for a demo/activation account with three environments
2. **DEV file ownership**: By convention, `platform/dev/04_resource_monitor.sql` owns the CREATE; TEST and PROD files replicate the assignment for deployment idempotency
3. **ACCOUNTADMIN required**: Resource monitor operations require ACCOUNTADMIN; deployment workflow uses SYSADMIN for most steps, escalating to ACCOUNTADMIN only for this file
4. **No suspension**: Triggers only NOTIFY (not SUSPEND or SUSPEND_IMMEDIATE) to avoid disrupting the demo; production would typically add suspension at 100%
5. **1000 credits/month**: Sized for activation/demo consumption; production would adjust based on workload

## Related PRs
- #10: Account-level resource monitor fix

## Related Tickets
- SLS-19: Act 1 Platform Foundation (original monitor implementation)
- SLS-16: Parent epic (90-day activation plan)

## Documentation
- Comment block in `platform/*/04_resource_monitor.sql` explains account-wide effect
- `/docs/playbooks/act-1.md`: Updated to reflect account-level monitoring
- `/docs/runbooks/platform.md`: Updated cost-control section

## Lessons Learned
1. Blueprint Manager's `account_resource_monitor_*` prefix was the signal that this should be account-level
2. The initial SLS-19 implementation followed a per-warehouse pattern seen in other examples; the Blueprint spec supersedes generic patterns
3. Resource monitor "level" is not visible in CREATE syntax; only SHOW RESOURCE MONITORS reveals it
