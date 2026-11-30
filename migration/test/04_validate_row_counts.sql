-- SLS-20: row-count check for SOUTHERN_HARVEST_TEST after the Azure data load.
-- Expected counts are the Azure SQL TastyBytesDB source counts verified in DEV on 2026-11-30.
USE ROLE SOUTHERN_HARVEST_CREW;
SELECT t.table_schema, t.table_name, t.row_count, e.expected,
       IFF(t.row_count = e.expected, 'PASS', 'FAIL') AS result
FROM SOUTHERN_HARVEST_TEST.INFORMATION_SCHEMA.TABLES t
JOIN (SELECT column1 AS table_schema, column2 AS table_name, column3 AS expected FROM VALUES
  ('ETL_RESULTS','ETL_LOGS',0), ('TASTYBYTES','CITY',12), ('TASTYBYTES','COUNTRY',8),
  ('TASTYBYTES','CUSTOMER',15), ('TASTYBYTES','EMPLOYEESHIFT',20), ('TASTYBYTES','FOODTRUCK',12),
  ('TASTYBYTES','INVENTORY',16), ('TASTYBYTES','MENU',12), ('TASTYBYTES','MENUITEM',26),
  ('TASTYBYTES','ORDERDETAIL',39), ('TASTYBYTES','ORDERHEADER',25)) e
  ON t.table_schema = e.table_schema AND t.table_name = e.table_name
ORDER BY 1, 2;
