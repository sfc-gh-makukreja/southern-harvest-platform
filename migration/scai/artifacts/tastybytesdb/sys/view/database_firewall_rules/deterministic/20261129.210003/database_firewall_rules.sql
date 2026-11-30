USE DATABASE <%tastybytesdb%>;

--** SSC-FDM-0007 - MISSING DEPENDENT OBJECT "TastyBytesDB.sys.database_firewall_rules_table" **
CREATE OR REPLACE VIEW sys.database_firewall_rules
COMMENT = '{ "origin": "sf_sc", "name": "snowconvert", "version": {  "major": 2,  "minor": 54,  "patch": "2" }, "attributes": {  "component": "transact",  "convertedOn": "11/29/2026",  "domain": "no-domain-provided",  "migrationid": "GymiAb6z0n2++apupTTSfA==" }}'
AS
SELECT
id,
name,
start_ip_address,
end_ip_address,
create_date,
modify_date
FROM
sys.database_firewall_rules_table;