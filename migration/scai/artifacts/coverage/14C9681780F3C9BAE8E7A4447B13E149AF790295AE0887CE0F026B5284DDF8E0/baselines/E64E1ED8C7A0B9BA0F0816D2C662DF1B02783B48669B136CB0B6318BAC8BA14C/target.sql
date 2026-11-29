USE DATABASE <%tastybytesdb%>;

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