USE DATABASE <%tastybytesdb%>;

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
            UPDATE <%tastybytesdb%>.TastyBytes.Inventory
            SET
                QuantityOnHand = :STOCKCOUNT
            WHERE
                TruckID = :TRUCKID;
        ELSE
            UPDATE <%tastybytesdb%>.TastyBytes.Inventory
            SET
                QuantityOnHand = QuantityOnHand + :STOCKCOUNT
            WHERE
                TruckID = :TRUCKID;
        END IF;
    END;
$$;