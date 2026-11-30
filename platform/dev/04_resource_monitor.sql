-- SLS-19 / SLS-21: SOUTHERN_HARVEST_MONITOR as the account-level resource monitor
-- Environment: DEV file owns this, but the effect is ACCOUNT-WIDE (single account:
-- DEV, TEST and PROD share it). An account can have only one account monitor.

USE ROLE ACCOUNTADMIN;

-- Create resource monitor for cost control
-- Note: Resource monitors do not support COMMENT property
CREATE RESOURCE MONITOR IF NOT EXISTS SOUTHERN_HARVEST_MONITOR
  WITH
    CREDIT_QUOTA = 1000
    FREQUENCY = MONTHLY
    START_TIMESTAMP = IMMEDIATELY
  TRIGGERS
    ON 80 PERCENT DO NOTIFY
    ON 90 PERCENT DO NOTIFY
    ON 100 PERCENT DO NOTIFY;

-- SLS-21: detach from individual warehouses (SLS-19 assigned it warehouse-level)
ALTER WAREHOUSE IF EXISTS SOUTHERN_HARVEST_DEV_WH  UNSET RESOURCE_MONITOR;
ALTER WAREHOUSE IF EXISTS SOUTHERN_HARVEST_TEST_WH UNSET RESOURCE_MONITOR;
ALTER WAREHOUSE IF EXISTS SOUTHERN_HARVEST_PROD_WH UNSET RESOURCE_MONITOR;

-- SLS-21: account-level monitor, per Act 1 spec (account_resource_monitor_*)
ALTER ACCOUNT SET RESOURCE_MONITOR = SOUTHERN_HARVEST_MONITOR;

-- Verification: level should be ACCOUNT
SHOW RESOURCE MONITORS LIKE 'SOUTHERN_HARVEST_MONITOR';
