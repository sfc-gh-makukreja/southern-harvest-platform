-- SLS-20: SnowConvert 2.54.2 output for Azure SQL TastyBytesDB, target SOUTHERN_HARVEST_TEST
-- Generated from migration/scai/snowflake (token <%tastybytesdb%> bound to SOUTHERN_HARVEST_TEST). Do not hand-edit; reconvert and regenerate.
USE ROLE SOUTHERN_HARVEST_CREW;

-- source: tastybytes/function/fn_formatcustomername.sql
USE DATABASE SOUTHERN_HARVEST_TEST;

-- ============================================================================
-- USER-DEFINED FUNCTIONS
-- ============================================================================
CREATE OR REPLACE FUNCTION TastyBytes.fn_FormatCustomerName (P_CUSTOMERID INT)
RETURNS NVARCHAR(402)
LANGUAGE SQL
COMMENT = '{ "origin": "sf_sc", "name": "snowconvert", "version": {  "major": 2,  "minor": 54,  "patch": "2" }, "attributes": {  "component": "transact",  "convertedOn": "11/29/2026",  "domain": "no-domain-provided",  "migrationid": "GymiAb6z0n2++apupTTSfA==" }}'
AS
$$
    WITH CTE1 AS
    (

        SELECT
            CAST(UPPER(RTRIM(LTRIM(NVL(LastName, '')))) ||
            ', ' || RTRIM(LTRIM(NVL(FirstName, '')))
            AS NVARCHAR(402)) AS FULLNAME
        FROM
            TastyBytes.Customer
        WHERE
            CustomerID = P_CUSTOMERID
    )
    SELECT
        (

            SELECT
                CAST(UPPER(RTRIM(LTRIM(NVL(LastName, '')))) ||
                ', ' || RTRIM(LTRIM(NVL(FirstName, '')))
                AS NVARCHAR(402)) AS FULLNAME
            FROM
                TastyBytes.Customer
            WHERE
                CustomerID = P_CUSTOMERID
        )
$$;

-- source: tastybytes/view/vw_topsellingitems.sql
USE DATABASE SOUTHERN_HARVEST_TEST;

-- ============================================================================
-- VIEWS
-- ============================================================================
CREATE OR REPLACE VIEW TastyBytes.vw_TopSellingItems
COMMENT = '{ "origin": "sf_sc", "name": "snowconvert", "version": {  "major": 2,  "minor": 54,  "patch": "2" }, "attributes": {  "component": "transact",  "convertedOn": "11/29/2026",  "domain": "no-domain-provided",  "migrationid": "GymiAb6z0n2++apupTTSfA==" }}'
AS
SELECT
    *
FROM (
    SELECT
    
        mi.MenuItemID,
        COLLATE(mi.ItemName, 'en-ci-as-rtrim') AS ItemName,
        SUM(od.Quantity)                AS TotalQuantitySold,
        SUM(od.Quantity * od.UnitPrice) AS TotalRevenue,
        'By Quantity'                   AS RankingBasis
    FROM
        TastyBytes.OrderDetail od
    INNER JOIN
            TastyBytes.OrderHeader oh
            ON od.OrderID = oh.OrderID
    INNER JOIN
            TastyBytes.MenuItem mi
            ON od.MenuItemID = mi.MenuItemID
    WHERE
        COLLATE(oh.OrderStatus, 'en-ci-as-rtrim') = 'Completed'
    GROUP BY
        mi.MenuItemID,
        COLLATE(mi.ItemName, 'en-ci-as-rtrim')
    -- SSC-EWI-0040 resolved: TOP 1 PERCENT -> QUALIFY keeps ceil(1 pct of rows)
    QUALIFY ROW_NUMBER() OVER (ORDER BY SUM(od.Quantity) DESC NULLS LAST, mi.MenuItemID NULLS FIRST) <= CEIL(COUNT(*) OVER () * 0.01)
) AS q
UNION
    SELECT
    *
FROM (
        SELECT
    
        mi.MenuItemID,
        COLLATE(mi.ItemName, 'en-ci-as-rtrim') AS ItemName,
        SUM(od.Quantity)                AS TotalQuantitySold,
        SUM(od.Quantity * od.UnitPrice) AS TotalRevenue,
            'By Revenue'                    AS RankingBasis
    FROM
        TastyBytes.OrderDetail od
        INNER JOIN
            TastyBytes.OrderHeader oh
            ON od.OrderID = oh.OrderID
        INNER JOIN
            TastyBytes.MenuItem mi
            ON od.MenuItemID = mi.MenuItemID
    WHERE
        COLLATE(oh.OrderStatus, 'en-ci-as-rtrim') = 'Completed'
        GROUP BY
        mi.MenuItemID,
        COLLATE(mi.ItemName, 'en-ci-as-rtrim')
    -- SSC-EWI-0040 resolved: TOP 1 PERCENT -> QUALIFY keeps ceil(1 pct of rows)
    QUALIFY ROW_NUMBER() OVER (ORDER BY SUM(od.Quantity * od.UnitPrice) DESC NULLS LAST, mi.MenuItemID NULLS FIRST) <= CEIL(COUNT(*) OVER () * 0.01)
    ) AS r;

-- source: tastybytes/procedure/sp_updateinventory.sql
USE DATABASE SOUTHERN_HARVEST_TEST;

-- ============================================================================
-- STORED PROCEDURES
-- ============================================================================
CREATE OR REPLACE PROCEDURE TastyBytes.sp_UpdateInventory (TRUCKID INT DEFAULT NULL, STOCKCOUNT DECIMAL(10, 2) DEFAULT 0, OVERRIDE BOOLEAN DEFAULT 1)
RETURNS VARCHAR
LANGUAGE SQL
COMMENT = '{ "origin": "sf_sc", "name": "snowconvert", "version": {  "major": 2,  "minor": 54,  "patch": "2" }, "attributes": {  "component": "transact",  "convertedOn": "11/29/2026",  "domain": "no-domain-provided",  "migrationid": "GymiAb6z0n2++apupTTSfA==" }}'
EXECUTE AS OWNER
--** SSC-FDM-TS0209 - A PROCEDURE WITH NO EXECUTE AS CLAUSE RUNS WITH THE OWNER'S RIGHTS. SQL SERVER RUNS THAT PROCEDURE WITH THE CALLER'S RIGHTS. **
AS
$$
    BEGIN
--        --** SSC-FDM-TS0029 - SET NOCOUNT STATEMENT IS COMMENTED OUT, WHICH IS NOT APPLICABLE IN SNOWFLAKE. **
--        SET NOCOUNT ON;
        IF (:TRUCKID IS NULL) THEN
            RETURN 0;
        END IF;
        IF (:OVERRIDE = 1) THEN
            UPDATE SOUTHERN_HARVEST_TEST.TastyBytes.Inventory
            SET
                QuantityOnHand = :STOCKCOUNT
            WHERE
                TruckID = :TRUCKID;
        ELSE
            UPDATE SOUTHERN_HARVEST_TEST.TastyBytes.Inventory
            SET
                QuantityOnHand = QuantityOnHand + :STOCKCOUNT
            WHERE
                TruckID = :TRUCKID;
        END IF;
    END;
$$;
