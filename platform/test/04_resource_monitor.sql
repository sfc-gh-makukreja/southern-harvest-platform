-- SLS-19: Apply resource monitor to TEST warehouse
-- Environment: TEST

USE ROLE ACCOUNTADMIN;

-- Apply monitor to TEST warehouse (monitor created in dev/04_resource_monitor.sql)
ALTER WAREHOUSE SOUTHERN_HARVEST_TEST_WH SET RESOURCE_MONITOR = SOUTHERN_HARVEST_MONITOR;

-- Verification
SHOW RESOURCE MONITORS LIKE 'SOUTHERN_HARVEST_MONITOR';
