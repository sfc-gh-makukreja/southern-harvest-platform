-- SLS-19: Create SOUTHERN_HARVEST_PROD_WH warehouse with auto-suspend
-- Environment: PROD

USE ROLE SYSADMIN;

-- Create warehouse with auto-suspend for cost optimization
CREATE WAREHOUSE IF NOT EXISTS SOUTHERN_HARVEST_PROD_WH
  WITH
    WAREHOUSE_SIZE = 'SMALL'  -- Slightly larger for production
    AUTO_SUSPEND = 300  -- 5 minutes
    AUTO_RESUME = TRUE
    MIN_CLUSTER_COUNT = 1
    MAX_CLUSTER_COUNT = 2  -- Allow up to 2 clusters for production scaling
    SCALING_POLICY = 'STANDARD'
    INITIALLY_SUSPENDED = TRUE
  COMMENT = 'Southern Harvest PROD warehouse with auto-suspend';

-- Grant usage to PROD role
GRANT USAGE ON WAREHOUSE SOUTHERN_HARVEST_PROD_WH TO ROLE SOUTHERN_HARVEST_PROD_ROLE;
GRANT OPERATE ON WAREHOUSE SOUTHERN_HARVEST_PROD_WH TO ROLE SOUTHERN_HARVEST_PROD_ROLE;

-- SLS-22: viewer role needs a warehouse to run dashboard queries
GRANT USAGE ON WAREHOUSE SOUTHERN_HARVEST_PROD_WH TO ROLE SOUTHERN_HARVEST_FINANCE_VIEWER;

-- Verification
SHOW WAREHOUSES LIKE 'SOUTHERN_HARVEST_PROD_WH';
