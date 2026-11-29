-- SLS-19: Apply resource monitor to PROD warehouse
-- Environment: PROD

USE ROLE ACCOUNTADMIN;

-- Apply monitor to PROD warehouse (monitor created in dev/04_resource_monitor.sql)
ALTER WAREHOUSE SOUTHERN_HARVEST_PROD_WH SET RESOURCE_MONITOR = SOUTHERN_HARVEST_MONITOR;

-- Verification
SHOW RESOURCE MONITORS LIKE 'SOUTHERN_HARVEST_MONITOR';
