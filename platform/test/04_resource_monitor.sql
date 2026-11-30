-- SLS-19 / SLS-21: Resource monitor for TEST
-- Environment: TEST
-- SOUTHERN_HARVEST_MONITOR is the account-level monitor (set in dev/04_resource_monitor.sql),
-- so it already covers SOUTHERN_HARVEST_TEST_WH. No per-warehouse assignment here.

USE ROLE ACCOUNTADMIN;

-- Verification: level should be ACCOUNT
SHOW RESOURCE MONITORS LIKE 'SOUTHERN_HARVEST_MONITOR';
