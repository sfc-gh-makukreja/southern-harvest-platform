USE DATABASE <%tastybytesdb%>;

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
    TOP 1 !!!RESOLVE EWI!!! /*** SSC-EWI-0040 - THE 'TOP PERCENT' CLAUSE IS NOT SUPPORTED IN SNOWFLAKE ***/!!!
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
    ORDER BY SUM(od.Quantity) DESC NULLS LAST, mi.MenuItemID NULLS FIRST
) AS q
UNION
    SELECT
    *
FROM (
        SELECT
    TOP 1 !!!RESOLVE EWI!!! /*** SSC-EWI-0040 - THE 'TOP PERCENT' CLAUSE IS NOT SUPPORTED IN SNOWFLAKE ***/!!!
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
    ORDER BY SUM(od.Quantity * od.UnitPrice) DESC NULLS LAST, mi.MenuItemID NULLS FIRST
    ) AS r;