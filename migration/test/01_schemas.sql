-- SLS-20: SnowConvert 2.54.2 output for Azure SQL TastyBytesDB, target SOUTHERN_HARVEST_TEST
-- Generated from migration/scai/snowflake (token <%tastybytesdb%> bound to SOUTHERN_HARVEST_TEST). Do not hand-edit; reconvert and regenerate.
USE ROLE SOUTHERN_HARVEST_CREW;

-- source: schema/tastybytes.sql
USE DATABASE SOUTHERN_HARVEST_TEST;

CREATE SCHEMA IF NOT EXISTS TastyBytes
COMMENT = '{ "origin": "sf_sc", "name": "snowconvert", "version": {  "major": 2,  "minor": 54,  "patch": "2" }, "attributes": {  "component": "transact",  "convertedOn": "11/29/2026",  "domain": "no-domain-provided",  "migrationid": "GymiAb6z0n2++apupTTSfA==" }}'
;

-- source: schema/etl_results.sql
USE DATABASE SOUTHERN_HARVEST_TEST;

CREATE SCHEMA IF NOT EXISTS etl_results
COMMENT = '{ "origin": "sf_sc", "name": "snowconvert", "version": {  "major": 2,  "minor": 54,  "patch": "2" }, "attributes": {  "component": "transact",  "convertedOn": "11/29/2026",  "domain": "no-domain-provided",  "migrationid": "GymiAb6z0n2++apupTTSfA==" }}'
;
