-- ============================================================
-- RENDERED JOURNEY: Platform Foundation Setup
-- Generated: 2026-11-29 07:02:07
-- Blueprint: platform-foundation-setup
-- Language: sql
-- ============================================================


-- ============================================================================
-- TASK 1: Platform Foundation
-- Summary: Define your account strategy, configure account identifiers, set up centralized management, create shared infrastructure, and organize your platform with domains, environments, FinOps tags, and naming conventions.
-- Personas: Platform Administrator, Cloud/Infrastructure Team
-- Role Requirements: ORGADMIN or ACCOUNTADMIN privileges, Enterprise Edition or higher for Organization Account features
-- External Requirements: Snowflake account (trial or provisioned), Organization information (org name from account URL)
-- ============================================================================


-- ------------------------------------------------------------
-- Step 1.1: Determine Account Strategy
-- ------------------------------------------------------------

ALTER SESSION SET QUERY_TAG = '{"src":"blueprints","bp":"blueprint_4d563df2","step":"determine-account-strategy"}';

-- ============================================================================
-- ACCOUNT STRATEGY VERIFICATION
-- ============================================================================
-- This script provides queries to verify and document the account strategy
-- No configuration changes are made in this step
-- ============================================================================

-- ============================================================================
-- VERIFY CURRENT ACCOUNT INFORMATION
-- ============================================================================

-- Get current account details
SELECT 
  CURRENT_ACCOUNT() AS current_account,
  CURRENT_ACCOUNT_NAME() AS account_name,
  CURRENT_ORGANIZATION_NAME() AS organization_name,
  CURRENT_REGION() AS region;

-- Check if organization is enabled
SHOW ORGANIZATION ACCOUNTS;

-- Get account edition and other details
SELECT 
  SYSTEM$GET_SNOWFLAKE_PLATFORM_INFO() AS platform_info;

-- ============================================================================
-- DOCUMENT ACCOUNT STRATEGY DECISION
-- ============================================================================
-- The following information will be recorded in the Infrastructure Database

/*
Strategy Selected: Single Account

Key Characteristics:
- Primary Isolation: Logical (Database/Schema)
- Cost Tracking: Requires Tagging
- SDLC Data Sharing: Zero Copy Cloning
- Complexity: Low
*/

-- ------------------------------------------------------------
-- End of step: clear QUERY_TAG.
-- ------------------------------------------------------------
ALTER SESSION UNSET QUERY_TAG;


-- ------------------------------------------------------------
-- Step 1.2: Configure Organization Name for Connectivity
-- ------------------------------------------------------------

ALTER SESSION SET QUERY_TAG = '{"src":"blueprints","bp":"blueprint_4d563df2","step":"configure-organization-name-for-connectivity"}';

-- ============================================================================
-- ORGANIZATION NAME VERIFICATION
-- ============================================================================
-- This script verifies the organization name and account identifier structure
-- No configuration changes are made in this step
-- ============================================================================

-- ============================================================================
-- VERIFY CURRENT ORGANIZATION AND ACCOUNT
-- ============================================================================

-- Get current organization name
SELECT CURRENT_ORGANIZATION_NAME() AS organization_name;

-- Get current account name
SELECT CURRENT_ACCOUNT_NAME() AS account_name;

-- Get full account identifier
SELECT 
  CURRENT_ORGANIZATION_NAME() || '-' || CURRENT_ACCOUNT_NAME() AS account_identifier;

-- ============================================================================
-- VERIFY ORGANIZATION STRUCTURE
-- ============================================================================

-- List all accounts in the organization (requires ORGADMIN)
-- Run this if you have ORGADMIN privileges
-- SHOW ORGANIZATION ACCOUNTS;

-- ============================================================================
-- DOCUMENT ORGANIZATION CONFIGURATION
-- ============================================================================
-- The following information will be recorded in the Infrastructure Database

/*
Organization Configuration:
- Organization Name: SOUTHERN_HARVEST
- Account Name Prefix: None
- Account Identifier Pattern: SOUTHERN_HARVEST-<account_name>
*/

-- ============================================================================
-- CONNECTION STRING EXAMPLES
-- ============================================================================

/*
Web UI URL:
https://southern_harvest-<account_name>.snowflakecomputing.com

SnowSQL Connection:
snowsql -a SOUTHERN_HARVEST-<account_name>

Python Connector:
account = "southern_harvest-<account_name>"
*/

-- ------------------------------------------------------------
-- End of step: clear QUERY_TAG.
-- ------------------------------------------------------------
ALTER SESSION UNSET QUERY_TAG;


-- ------------------------------------------------------------
-- Step 1.3: Enable Organization Account
-- ------------------------------------------------------------

ALTER SESSION SET QUERY_TAG = '{"src":"blueprints","bp":"blueprint_4d563df2","step":"enable-organization-account"}';

-- ============================================================================
-- ORGANIZATION ACCOUNT DECISION
-- ============================================================================
-- This script documents the Organization Account decision and verifies
-- prerequisites. Actual account creation is performed in the next step
-- (Create Organization Account) if enabled.
-- ============================================================================
-- ============================================================================
-- DECISION: ORGANIZATION ACCOUNT NOT ENABLED
-- ============================================================================
-- You have chosen not to create an Organization Account at this time.
-- ============================================================================

/*
Decision: Organization Account will NOT be created.

Implications:
- Single-account deployment without centralized management features
- Organization-level features are not available
- Can be enabled later if you select or upgrade to Snowflake edition Enterprise or higher

Note: For multi-account strategies, an Organization Account is REQUIRED.
If you plan to expand to multiple accounts in the future, consider 
enabling the Organization Account for seamless expansion.
*/

-- Verify current account configuration for standalone operation
-- Note: Account edition is visible in Snowsight under Admin > Accounts,
-- or via SHOW ORGANIZATION ACCOUNTS (requires ORGADMIN role).
SELECT 
  CURRENT_ACCOUNT() AS current_account,
  CURRENT_ACCOUNT_NAME() AS account_name,
  CURRENT_ORGANIZATION_NAME() AS organization_name;

-- ------------------------------------------------------------
-- End of step: clear QUERY_TAG.
-- ------------------------------------------------------------
ALTER SESSION UNSET QUERY_TAG;


-- ------------------------------------------------------------
-- SKIPPED Step 1.4: Create Organization Account
-- Null/empty answers: org_account_name
-- Provide values for the above variables to render this step.
-- ------------------------------------------------------------


-- ------------------------------------------------------------
-- Step 1.5: Create Infrastructure Database
-- ------------------------------------------------------------

ALTER SESSION SET QUERY_TAG = '{"src":"blueprints","bp":"blueprint_4d563df2","step":"create-infrastructure-database"}';

-- ============================================================================
-- CREATE INFRASTRUCTURE DATABASE
-- ============================================================================
-- This script creates the central Infrastructure Database for platform
-- metadata, governance objects, and administrative resources
-- ============================================================================

USE ROLE SYSADMIN;

-- ============================================================================
-- STEP 1: CREATE INFRASTRUCTURE DATABASE
-- ============================================================================

CREATE DATABASE IF NOT EXISTS PLATFORM
  COMMENT = 'Infrastructure database for platform-wide metadata and governance objects';

-- ============================================================================
-- STEP 2: CREATE GOVERNANCE SCHEMA WITH MANAGED ACCESS
-- ============================================================================
-- Managed Access ensures only the schema owner can grant privileges
-- This schema will store tags, network rules, and governance policies

USE DATABASE PLATFORM;

CREATE SCHEMA IF NOT EXISTS GOVERNANCE
  WITH MANAGED ACCESS
  COMMENT = 'Schema for governance policies, tags, and security objects';

-- ============================================================================
-- STEP 3: SET UP ACCESS CONTROL
-- ============================================================================

-- Grant USAGE on database to SYSADMIN and SECURITYADMIN
GRANT USAGE ON DATABASE PLATFORM TO ROLE SYSADMIN;
GRANT USAGE ON DATABASE PLATFORM TO ROLE SECURITYADMIN;

-- Grant USAGE on schema
GRANT USAGE ON SCHEMA PLATFORM.GOVERNANCE TO ROLE SYSADMIN;
GRANT USAGE ON SCHEMA PLATFORM.GOVERNANCE TO ROLE SECURITYADMIN;

-- Grant CREATE TAG privilege to allow tag creation in later steps
GRANT CREATE TAG ON SCHEMA PLATFORM.GOVERNANCE TO ROLE SYSADMIN;

-- ============================================================================
-- VERIFICATION
-- ============================================================================

-- Verify database exists
SHOW DATABASES LIKE 'PLATFORM';

-- Verify schema with Managed Access
SHOW SCHEMAS IN DATABASE PLATFORM;
DESC SCHEMA PLATFORM.GOVERNANCE;

/*
============================================================================
NEXT STEPS
============================================================================
The Governance schema is now ready to store platform-wide objects.

In subsequent steps, you will create:
- Tags (DOMAIN, ENVIRONMENT, DATAPRODUCT, etc.) for cost allocation and to standardize account and/or data object naming conventions
- Network rules for IP allowlisting
- Governance views and procedures

============================================================================
*/

-- ------------------------------------------------------------
-- End of step: clear QUERY_TAG.
-- ------------------------------------------------------------
ALTER SESSION UNSET QUERY_TAG;


-- ------------------------------------------------------------
-- Step 1.6: Define Domains, Environments, and Object Naming Conventions
-- ------------------------------------------------------------

ALTER SESSION SET QUERY_TAG = '{"src":"blueprints","bp":"blueprint_4d563df2","step":"define-domains-environments-and-object-naming-conventions"}';

-- ============================================================================
-- DEFINE DOMAINS, ENVIRONMENTS & NAMING CONVENTIONS
-- ============================================================================
-- This script creates FinOps tags and documents naming conventions
-- Execute in your Organization Account (if created) or primary account
-- ============================================================================

USE ROLE ACCOUNTADMIN;
USE DATABASE PLATFORM;
USE SCHEMA GOVERNANCE;

-- ============================================================================
-- STEP 1: CREATE DOMAIN AND ENVIRONMENT TAGS
-- ============================================================================
-- These tags have restricted ALLOWED_VALUES based on your selections

-- DOMAIN tag - identifies business unit ownership
CREATE TAG IF NOT EXISTS domain
  ALLOWED_VALUES
    'SOUTHERN_HARVEST'

  COMMENT = 'Business domain/unit for cost allocation and governance';

-- ENVIRONMENT tag - identifies SDLC stage
CREATE TAG IF NOT EXISTS environment
  ALLOWED_VALUES
    'DEV',
    'TEST',
    'PROD'

  COMMENT = 'Environment/SDLC stage for cost allocation and governance';

-- ============================================================================
-- STEP 2: CREATE ADDITIONAL FINOPS TAGS
-- ============================================================================
-- We create these tags now (even though values aren't defined yet) because:
-- 1. They ensure immediate availability when data products are created
-- 2. They centralize all FinOps tags in the same Governance schema
-- 3. They align with naming convention components for consistent reporting
--
-- Unlike DOMAIN and ENVIRONMENT, these tags accept ANY value, allowing
-- flexibility when defining data products in subsequent workflows.
-- ============================================================================

-- DATAPRODUCT tag - identifies the specific data product
-- Values defined per data product (e.g., ANALYTICS, REPORTING, EDW)
CREATE TAG IF NOT EXISTS dataproduct
  COMMENT = 'Data product identifier for cost allocation';

-- WORKLOAD tag - classifies warehouse workload types
-- Recommended values: INGEST, TRANSFORM, BI, ADHOC, ML, ADMIN
CREATE TAG IF NOT EXISTS workload
  COMMENT = 'Workload type for warehouse cost allocation';

-- ZONE tag - classifies database data zones
-- Recommended values: RAW, CURATED, CONSUMPTION, WORKSPACE, ARCHIVE
CREATE TAG IF NOT EXISTS zone
  COMMENT = 'Data zone for database classification';

-- DATA_CLASSIFICATION tag - indicates data sensitivity level
-- Recommended values: PUBLIC, INTERNAL, CONFIDENTIAL, RESTRICTED
CREATE TAG IF NOT EXISTS data_classification
  COMMENT = 'Data classification level for governance';

-- ============================================================================
-- STEP 3: CREATE NAMING CONVENTION REFERENCE VIEW
-- ============================================================================

CREATE OR REPLACE VIEW naming_convention_reference AS
SELECT
  '<domain>_<env>_<dataproduct>' AS component_order,
  'Single Account' AS account_strategy,
  -- Component inclusion based on account strategy
  TRUE AS include_domain_in_objects,
  TRUE AS include_environment_in_objects,
  -- Naming patterns
  '<DOMAIN>_<ENV>_<DATAPRODUCT>[_<ZONE>]' AS database_pattern,
  '<DOMAIN>_<ENV>_<DATAPRODUCT>_<WORKLOAD>' AS warehouse_pattern,
  '<DOMAIN>_<ENV>_<DATAPRODUCT>_<FUNCTION>' AS role_pattern
;

-- ============================================================================
-- VERIFICATION
-- ============================================================================

-- Verify all tags were created
SHOW TAGS IN SCHEMA PLATFORM.GOVERNANCE;

-- View DOMAIN tag allowed values
SHOW TAGS LIKE 'domain' IN SCHEMA PLATFORM.GOVERNANCE;

-- View ENVIRONMENT tag allowed values
SHOW TAGS LIKE 'environment' IN SCHEMA PLATFORM.GOVERNANCE;

-- View naming convention reference
SELECT * FROM naming_convention_reference;

/*
============================================================================
CONFIGURATION SUMMARY
============================================================================
Account Strategy: Single Account
Component Order: <domain>_<env>_<dataproduct>

Domains Configured:
- SOUTHERN_HARVEST

Environments Configured:
- DEV
- TEST
- PROD

Tags Created:
- DOMAIN (with allowed values) - for cost allocation by business unit
- ENVIRONMENT (with allowed values) - for cost allocation by SDLC stage
- DATAPRODUCT (any value) - for cost allocation by data product
- WORKLOAD (any value) - for warehouse classification
- ZONE (any value) - for database zone classification
- DATA_CLASSIFICATION (any value) - for data sensitivity governance

Note: Additional tags (DATAPRODUCT, WORKLOAD, ZONE, DATA_CLASSIFICATION) are created
now to ensure immediate availability when data products are configured in later
workflows. These tags align with naming convention components for consistent
FinOps reporting across your platform.
Usage: Both domains and environments will appear in database object names.
============================================================================
*/

-- ------------------------------------------------------------
-- End of step: clear QUERY_TAG.
-- ------------------------------------------------------------
ALTER SESSION UNSET QUERY_TAG;


-- ------------------------------------------------------------
-- SKIPPED Step 1.7: Configure Infrastructure Database Replication
-- Null/empty answers: infrastructure_replication_group
-- Provide values for the above variables to render this step.
-- ------------------------------------------------------------


-- ============================================================================
-- TASK 2: Platform Security & Identity
-- Summary: Configure user provisioning via SCIM or manual management, provision platform administrators, configure single sign-on, create emergency access, implement network security, define authentication policies, and enable multi-factor authentication.
-- Personas: Security Administrator, Identity Team, Platform Administrator
-- Role Requirements: ACCOUNTADMIN privileges, Logged into Organization Account (if created) or primary account
-- External Requirements: Task 1 (Platform Foundation) completed, Identity Provider Access (Okta, Azure AD, etc.), Network Information (corporate IP ranges, VPN endpoints, cloud service IPs), Administrator Details (names and email addresses)
-- ============================================================================


-- ------------------------------------------------------------
-- Step 2.1: Select Identity Management Approach
-- ------------------------------------------------------------

ALTER SESSION SET QUERY_TAG = '{"src":"blueprints","bp":"blueprint_4d563df2","step":"select-identity-management-approach"}';

-- ============================================================================
-- IDENTITY MANAGEMENT APPROACH - SELECTION ONLY
-- ============================================================================
-- User Provisioning: None - Manual User Management
-- SAML/SSO: No - Configure SAML later
-- ============================================================================

-- This step captures your identity management choices.
-- No SQL is generated here - configuration follows in subsequent steps.

/*
SUMMARY:
- User Provisioning Method: None - Manual User Management
- SAML/SSO Configuration: No - Configure SAML later
Next: Create Account Administrators to manually create admin users.
*/

-- ------------------------------------------------------------
-- End of step: clear QUERY_TAG.
-- ------------------------------------------------------------
ALTER SESSION UNSET QUERY_TAG;


-- ------------------------------------------------------------
-- SKIPPED Step 2.2: Configure SCIM Integration
-- Null/empty answers: scim_integration_name
-- Provide values for the above variables to render this step.
-- ------------------------------------------------------------


-- ------------------------------------------------------------
-- Step 2.3: Provision Account Administrators
-- ------------------------------------------------------------

ALTER SESSION SET QUERY_TAG = '{"src":"blueprints","bp":"blueprint_4d563df2","step":"provision-account-administrators"}';

-- ============================================================================
-- PROVISION ACCOUNT ADMINISTRATORS
-- ============================================================================
-- This script grants administrative roles to SCIM-provisioned users
-- IMPORTANT: Run this AFTER users have been provisioned via SCIM
-- ============================================================================

USE ROLE ACCOUNTADMIN;

-- ============================================================================
-- STEP 1: VERIFY USERS EXIST (from SCIM provisioning)
-- ============================================================================
-- Before granting roles, verify the users have been provisioned via SCIM
-- If users don't exist, they need to be assigned to Snowflake in your IdP first

-- ============================================================================
-- STEP 2: GRANT ADMINISTRATIVE ROLES
-- ============================================================================

-- ============================================================================
-- STEP 3: GRANT ROLE HIERARCHY (for ACCOUNTADMIN users)
-- ============================================================================
-- ACCOUNTADMIN users should also have SECURITYADMIN and SYSADMIN
-- to enable proper role usage for day-to-day tasks

-- ============================================================================
-- STEP 4: SET DEFAULT ROLES
-- ============================================================================
-- Set appropriate default roles for each administrator
-- Users should use the least-privileged role needed for their work

-- ============================================================================
-- VERIFICATION
-- ============================================================================

-- Verify admin role grants
SELECT 
  grantee_name,
  role,
  granted_by,
  created_on
FROM snowflake.account_usage.grants_to_users
WHERE role IN ('ACCOUNTADMIN', 'SECURITYADMIN', 'SYSADMIN', 'USERADMIN')
  AND deleted_on IS NULL
ORDER BY role, grantee_name;

-- ============================================================================
-- POST-PROVISIONING NOTES
-- ============================================================================

/*
Administrators Configured:

Next Steps:
1. Verify users can log in via SSO (Step 2.3)
2. Configure break-glass emergency access (Step 2.4)
3. Set up network policies (Step 2.5)
4. Enable MFA for all administrators (Step 2.7)
*/

-- ------------------------------------------------------------
-- End of step: clear QUERY_TAG.
-- ------------------------------------------------------------
ALTER SESSION UNSET QUERY_TAG;


-- ------------------------------------------------------------
-- Step 2.4: Create Organization Account Administrators
-- ------------------------------------------------------------

ALTER SESSION SET QUERY_TAG = '{"src":"blueprints","bp":"blueprint_4d563df2","step":"create-organization-account-administrators"}';

-- ============================================================================
-- CREATE ACCOUNT ADMINISTRATORS
-- ============================================================================
-- This script creates administrator users directly in Snowflake
-- (Manual user management - SCIM not configured)
-- ============================================================================

USE ROLE ACCOUNTADMIN;

-- ============================================================================
-- STEP 1: CREATE ADMINISTRATOR USERS
-- ============================================================================
-- All users are created with MUST_CHANGE_PASSWORD = TRUE for security
-- Initial password should be communicated securely to each user



-- Create user: Manish Kukreja (ACCOUNTADMIN)
-- ⚠️  IMPORTANT: Replace <REPLACE_WITH_SECURE_PASSWORD> with a strong, unique password before executing.
--    Password requirements: min 14 chars, 1+ uppercase, 1+ lowercase, 1+ digit, 1+ special character.
--    Do NOT use a shared or reused password. Use a password manager to generate and store it.
CREATE USER IF NOT EXISTS MKUKREJA
  PASSWORD = '<REPLACE_WITH_SECURE_PASSWORD>'
  LOGIN_NAME = 'MKUKREJA'
  DISPLAY_NAME = 'Manish Kukreja'
  FIRST_NAME = 'Manish'
  LAST_NAME = 'Kukreja'
  EMAIL = 'manish.kukreja@snowflake.com'
  MUST_CHANGE_PASSWORD = TRUE
  DEFAULT_ROLE = 'SYSADMIN'
  COMMENT = 'Administrator created during platform setup';

-- ============================================================================
-- STEP 2: GRANT ADMINISTRATIVE ROLES
-- ============================================================================
GRANT ROLE ACCOUNTADMIN TO USER MKUKREJA;

-- ============================================================================
-- STEP 3: GRANT ROLE HIERARCHY (for ACCOUNTADMIN users)
-- ============================================================================
-- ACCOUNTADMIN users should also have SECURITYADMIN and SYSADMIN
-- to enable proper role usage for day-to-day tasks
GRANT ROLE SECURITYADMIN TO USER MKUKREJA;
GRANT ROLE SYSADMIN TO USER MKUKREJA;

-- ============================================================================
-- VERIFICATION
-- ============================================================================

-- List all created users
SHOW USERS;

-- Verify admin role grants
SELECT 
  grantee_name,
  role,
  granted_by,
  created_on
FROM snowflake.account_usage.grants_to_users
WHERE role IN ('ACCOUNTADMIN', 'SECURITYADMIN', 'SYSADMIN', 'USERADMIN')
  AND deleted_on IS NULL
ORDER BY role, grantee_name;

-- ============================================================================
-- POST-CREATION STEPS
-- ============================================================================

/*
After running this script:

1. COMMUNICATE INITIAL PASSWORDS SECURELY
   - Use a secure password sharing tool or in-person communication
   - Do NOT send passwords via email or unencrypted channels
   
2. VERIFY USER ACCESS
   - Have each user log in and change their password
   - Confirm they can access Snowflake with their assigned role

3. ENABLE MFA (Enable Multi-Factor Authentication step)
   - All administrative users should enroll in MFA
   - This adds a critical layer of security

4. DOCUMENT ACCESS
   - Record who has administrative access and when it was granted
   - Establish a process for periodic access reviews

Users Created:
- MKUKREJA (Manish Kukreja) - ACCOUNTADMIN
*/

-- ------------------------------------------------------------
-- End of step: clear QUERY_TAG.
-- ------------------------------------------------------------
ALTER SESSION UNSET QUERY_TAG;


-- ------------------------------------------------------------
-- SKIPPED Step 2.5: Configure SAML/SSO
-- Null/empty answers: saml_integration_name
-- Provide values for the above variables to render this step.
-- ------------------------------------------------------------


-- ------------------------------------------------------------
-- Step 2.6: Create Break-Glass Emergency Access
-- ------------------------------------------------------------

ALTER SESSION SET QUERY_TAG = '{"src":"blueprints","bp":"blueprint_4d563df2","step":"create-break-glass-emergency-access"}';

-- ============================================================================
-- BREAK-GLASS EMERGENCY ACCESS SETUP
-- ============================================================================
-- This script creates break-glass emergency access account(s)
-- Use these accounts ONLY when SSO/SAML is unavailable
-- ============================================================================

USE ROLE ACCOUNTADMIN;

-- ============================================================================
-- STEP 1: CREATE AUTHENTICATION POLICY FOR BREAK-GLASS
-- ============================================================================
-- This policy requires MFA but only allows OTP (one-time passcodes)
-- OTPs can be pre-generated and stored securely for emergency use
-- Restricted to web UI only for security

CREATE OR REPLACE AUTHENTICATION POLICY breakglass_auth_policy
  AUTHENTICATION_METHODS = (PASSWORD)
  MFA_ENROLLMENT = 'REQUIRED'
  MFA_POLICY = (ALLOWED_METHODS = ('OTP'))
  CLIENT_TYPES = (SNOWFLAKE_UI)
  SECURITY_INTEGRATIONS = ()
  COMMENT = 'Authentication policy for break-glass emergency access - password + OTP, UI only';

-- ============================================================================
-- STEP 2: CREATE BREAK-GLASS ACCOUNTS
-- ============================================================================



-- -----------------------------------------------------------------------------
-- Break-Glass Account: BREAKGLASS_ADMIN
-- -----------------------------------------------------------------------------

-- Create network rule for BREAKGLASS_ADMIN
CREATE OR REPLACE NETWORK RULE breakglass_admin_network_rule
  TYPE = IPV4
  MODE = INGRESS
  VALUE_LIST = ('0.0.0.0/0')
  COMMENT = 'Network rule for break-glass account BREAKGLASS_ADMIN';

-- Create network policy for BREAKGLASS_ADMIN
CREATE OR REPLACE NETWORK POLICY breakglass_admin_network_policy
  ALLOWED_NETWORK_RULE_LIST = (breakglass_admin_network_rule)
  COMMENT = 'Network policy for break-glass account BREAKGLASS_ADMIN';

-- Create break-glass user
-- ⚠️  IMPORTANT: Replace <REPLACE_WITH_SECURE_PASSWORD> with a strong, unique password before executing.
--    Password requirements: min 14 chars, 1+ uppercase, 1+ lowercase, 1+ digit, 1+ special character.
--    Do NOT use a shared or reused password. Use a password manager to generate and store it.
CREATE USER IF NOT EXISTS BREAKGLASS_ADMIN
  PASSWORD = '<REPLACE_WITH_SECURE_PASSWORD>'
  EMAIL = 'breakglass@southernharvest.com'
  MUST_CHANGE_PASSWORD = TRUE
  DEFAULT_ROLE = 'ACCOUNTADMIN'
  DEFAULT_WAREHOUSE = NULL
  COMMENT = 'Break-glass emergency access account - use OTP workflow';

-- Grant ACCOUNTADMIN role for full recovery capabilities
GRANT ROLE ACCOUNTADMIN TO USER BREAKGLASS_ADMIN;

-- Apply the break-glass authentication policy
ALTER USER BREAKGLASS_ADMIN 
  SET AUTHENTICATION POLICY breakglass_auth_policy;
-- Apply the network policy to restrict access by IP
ALTER USER BREAKGLASS_ADMIN 
  SET NETWORK POLICY breakglass_admin_network_policy;

-- ============================================================================
-- STEP 3: GENERATE ONE-TIME PASSCODES (OTPs) FOR BREAK-GLASS ACCESS
-- ============================================================================
-- ⚠️  IMPORTANT: The output of these commands contains the OTPs!
--    Capture and store them securely - they cannot be retrieved later.
--    See the "Capturing OTPs" section above for details.
-- ============================================================================
-- Generate 10 OTPs for BREAKGLASS_ADMIN
--ALTER USER BREAKGLASS_ADMIN ADD MFA METHOD OTP COUNT = 10;

-- ============================================================================
-- VERIFICATION
-- ============================================================================

-- Verify users were created
SHOW USERS LIKE 'BREAKGLASS_ADMIN';

-- Verify authentication policy
SHOW AUTHENTICATION POLICIES LIKE 'breakglass_auth_policy';

-- Verify network policies
SHOW NETWORK POLICIES;

-- ------------------------------------------------------------
-- End of step: clear QUERY_TAG.
-- ------------------------------------------------------------
ALTER SESSION UNSET QUERY_TAG;


-- ------------------------------------------------------------
-- SKIPPED Step 2.7: Configure Network Rules and Policies
-- Missing answers: type error: expected object with '.cidr_blocks' attribute
-- Provide values for the above variables to render this step.
-- ------------------------------------------------------------


-- ------------------------------------------------------------
-- Step 2.8: Configure Authentication Policies
-- ------------------------------------------------------------

ALTER SESSION SET QUERY_TAG = '{"src":"blueprints","bp":"blueprint_4d563df2","step":"configure-authentication-policies"}';


-- ============================================================================
-- AUTHENTICATION POLICIES CONFIGURATION
-- ============================================================================
-- This script configures authentication policies for different user types
-- ============================================================================

USE ROLE ACCOUNTADMIN;
USE DATABASE PLATFORM;
USE SCHEMA GOVERNANCE;

-- Authentication policies are created in the platform governance schema.

-- ============================================================================
-- STEP 1: CREATE HUMAN USER AUTHENTICATION POLICY
-- ============================================================================
CREATE OR REPLACE AUTHENTICATION POLICY PLATFORM.GOVERNANCE.HUMAN_USER_AUTH_POLICY
  AUTHENTICATION_METHODS = (PASSWORD)
  MFA_ENROLLMENT = 'REQUIRED'
  MFA_POLICY = (ALLOWED_METHODS = ('TOTP'))
  CLIENT_TYPES = (SNOWFLAKE_UI, DRIVERS, SNOWSQL)
  SECURITY_INTEGRATIONS = ()
  COMMENT = 'Human user policy - Password with MFA';

-- ============================================================================
-- STEP 2: CREATE SERVICE ACCOUNT AUTHENTICATION POLICY
-- ============================================================================
CREATE OR REPLACE AUTHENTICATION POLICY PLATFORM.GOVERNANCE.SERVICE_ACCOUNT_AUTH_POLICY
  AUTHENTICATION_METHODS = (KEYPAIR)
  CLIENT_TYPES = (DRIVERS)
  SECURITY_INTEGRATIONS = ()
  COMMENT = 'Service account policy - Key Pair, no UI access';

-- ============================================================================
-- STEP 3: APPLY AUTHENTICATION POLICIES
-- ============================================================================
-- Apply human user policy at account level
ALTER ACCOUNT SET AUTHENTICATION POLICY PLATFORM.GOVERNANCE.HUMAN_USER_AUTH_POLICY;

-- Note: Break-glass user already has breakglass_auth_policy applied (from Create Break-Glass Emergency Access step)

-- ============================================================================
-- STEP 4: DOCUMENT POLICY ASSIGNMENTS
-- ============================================================================

-- For service accounts created in Data Product Configuration:
-- ALTER USER <service_account> SET AUTHENTICATION POLICY PLATFORM.GOVERNANCE.SERVICE_ACCOUNT_AUTH_POLICY;

-- ============================================================================
-- VERIFICATION
-- ============================================================================

-- List all authentication policies
SHOW AUTHENTICATION POLICIES IN SCHEMA PLATFORM.GOVERNANCE;

-- Describe each policy
DESC AUTHENTICATION POLICY PLATFORM.GOVERNANCE.HUMAN_USER_AUTH_POLICY;
DESC AUTHENTICATION POLICY PLATFORM.GOVERNANCE.SERVICE_ACCOUNT_AUTH_POLICY;

-- The break-glass policy is created by the Break-Glass step and may live in a different schema.
SHOW AUTHENTICATION POLICIES LIKE 'BREAKGLASS_AUTH_POLICY' IN ACCOUNT;

-- Check account-level authentication policy
SHOW PARAMETERS LIKE 'AUTHENTICATION_POLICY' IN ACCOUNT;

-- List users and their authentication policies
SELECT 
  name,
  login_name,
  email,
  authentication_policy,
  has_mfa
FROM snowflake.account_usage.users
WHERE deleted_on IS NULL
ORDER BY name;


-- ------------------------------------------------------------
-- End of step: clear QUERY_TAG.
-- ------------------------------------------------------------
ALTER SESSION UNSET QUERY_TAG;


-- ------------------------------------------------------------
-- Step 2.9: Enable Multi-Factor Authentication
-- ------------------------------------------------------------

ALTER SESSION SET QUERY_TAG = '{"src":"blueprints","bp":"blueprint_4d563df2","step":"enable-multi-factor-authentication"}';

-- ============================================================================
-- MFA VERIFICATION AND MONITORING
-- ============================================================================
-- This script provides queries to monitor MFA enrollment status
-- No configuration changes are made - MFA enforcement is via authentication policies
-- ============================================================================

USE ROLE ACCOUNTADMIN;

-- ============================================================================
-- CHECK CURRENT MFA SETTINGS
-- ============================================================================

-- View account-level MFA parameters
SHOW PARAMETERS LIKE '%MFA%' IN ACCOUNT;

-- ============================================================================
-- CHECK MFA ENROLLMENT STATUS - ADMIN USERS
-- ============================================================================

-- Check if administrative users have MFA enrolled
SELECT 
  name,
  login_name,
  email,
  has_mfa,
  ext_authn_uid,
  created_on,
  last_success_login
FROM snowflake.account_usage.users
WHERE deleted_on IS NULL
  AND name IN (
    'MKUKREJA'
  )
ORDER BY has_mfa DESC, name;

-- ============================================================================
-- CHECK MFA ENROLLMENT STATUS - ALL USERS
-- ============================================================================

-- Summary of MFA enrollment across all users
SELECT 
  CASE WHEN has_mfa THEN 'MFA Enrolled' ELSE 'MFA Not Enrolled' END as mfa_status,
  COUNT(*) as user_count
FROM snowflake.account_usage.users
WHERE deleted_on IS NULL
GROUP BY has_mfa;

-- Detailed list of users without MFA
SELECT 
  name,
  login_name,
  email,
  created_on,
  last_success_login
FROM snowflake.account_usage.users
WHERE deleted_on IS NULL
  AND has_mfa = FALSE
  AND name NOT LIKE '%SERVICE%'
  AND name NOT LIKE '%SVC%'
  AND name != 'BREAKGLASS_ADMIN'
ORDER BY last_success_login DESC;

-- ============================================================================
-- MFA AUDIT QUERIES
-- ============================================================================

-- Recent MFA enrollment events
SELECT 
  event_timestamp,
  user_name,
  event_type,
  is_success
FROM snowflake.account_usage.login_history
WHERE event_type LIKE '%MFA%'
  AND event_timestamp > DATEADD(day, -30, CURRENT_TIMESTAMP())
ORDER BY event_timestamp DESC
LIMIT 100;

-- Failed login attempts (potential MFA issues)
SELECT 
  event_timestamp,
  user_name,
  client_ip,
  reported_client_type,
  error_code,
  error_message
FROM snowflake.account_usage.login_history
WHERE is_success = FALSE
  AND event_timestamp > DATEADD(day, -7, CURRENT_TIMESTAMP())
ORDER BY event_timestamp DESC;

-- ============================================================================
-- REMINDER: MFA GRACE PERIOD
-- ============================================================================
-- 
-- Timeline: 14 Days - Allow two weeks for enrollment
-- 
-- If using "Immediately":
--   - Users must enroll on next login
--   - Have support available for issues
--
-- If using grace period:
--   - Users can log in without MFA during grace period
--   - They will see enrollment prompts
--   - After grace period, MFA is required
--
-- To manually disable a user's access until they enroll:
-- ALTER USER <username> SET DISABLED = TRUE;
-- 
-- To re-enable after enrollment:
-- ALTER USER <username> SET DISABLED = FALSE;
-- ============================================================================

-- ------------------------------------------------------------
-- End of step: clear QUERY_TAG.
-- ------------------------------------------------------------
ALTER SESSION UNSET QUERY_TAG;


-- ============================================================================
-- TASK 3: Platform Cost Management
-- Summary: Set up Snowflake's native budget feature for automated spending alerts, configure account-level resource monitors with hard limits, extend the tagging framework with cost center and ownership tracking, and create cost reporting views.
-- Personas: FinOps Team, Finance Team, Platform Administrator
-- Role Requirements: ACCOUNTADMIN role access
-- External Requirements: Task 1 (Platform Foundation) completed, Task 2 (Security & Identity Configuration) completed, Estimated monthly credit budget from finance team, List of cost centers for chargeback (if applicable)
-- ============================================================================


-- ------------------------------------------------------------
-- Step 3.1: Enable Spending Budgets
-- ------------------------------------------------------------

ALTER SESSION SET QUERY_TAG = '{"src":"blueprints","bp":"blueprint_4d563df2","step":"enable-spending-budgets"}';

-- ============================================================================
-- ENABLE SPENDING BUDGETS - DECISION DOCUMENTATION
-- ============================================================================
-- This step captures a foundational decision about budget usage.
-- Implementation SQL follows in the Configure Spending Budgets step based on specific configuration inputs.
-- ============================================================================

USE ROLE ACCOUNTADMIN;

-- ============================================================================
-- CURRENT ACCOUNT SPENDING OVERVIEW
-- ============================================================================
-- Review current spending to inform budget decisions

-- Current month credit usage
SELECT 
  DATE_TRUNC('month', start_time) AS month,
  SUM(credits_used) AS total_credits
FROM snowflake.account_usage.metering_history
WHERE start_time >= DATE_TRUNC('month', CURRENT_DATE())
GROUP BY DATE_TRUNC('month', start_time);

-- Credit usage by service type (last 30 days)
SELECT 
  service_type,
  SUM(credits_used) AS credits_used,
  ROUND(SUM(credits_used) / (SELECT SUM(credits_used) FROM snowflake.account_usage.metering_history WHERE start_time >= DATEADD(day, -30, CURRENT_DATE())) * 100, 2) AS percentage
FROM snowflake.account_usage.metering_history
WHERE start_time >= DATEADD(day, -30, CURRENT_DATE())
GROUP BY service_type
ORDER BY credits_used DESC;

-- ============================================================================
-- DECISION DOCUMENTATION
-- ============================================================================

/*
Budget Decision: True

Budgets not enabled. Cost monitoring options:
- Use Resource Monitors for hard credit limits (Enable Resource Monitors step)
- Manual monitoring via Account Usage views
- Third-party FinOps tools
*/

-- ------------------------------------------------------------
-- End of step: clear QUERY_TAG.
-- ------------------------------------------------------------
ALTER SESSION UNSET QUERY_TAG;


-- ------------------------------------------------------------
-- Step 3.2: Configure Spending Budgets
-- ------------------------------------------------------------

ALTER SESSION SET QUERY_TAG = '{"src":"blueprints","bp":"blueprint_4d563df2","step":"configure-spending-budgets"}';

-- ============================================================================
-- SNOWFLAKE NATIVE BUDGET CONFIGURATION
-- ============================================================================
-- Monthly Budget: 1000 credits
-- Notification Threshold: 80%
-- Notification Method: Email
-- Refresh Interval: 6.5 hours (default)
-- ============================================================================

USE ROLE ACCOUNTADMIN;

-- ============================================================================
-- STEP 1: ACTIVATE ACCOUNT BUDGET
-- ============================================================================

CALL SNOWFLAKE.LOCAL.ACCOUNT_ROOT_BUDGET!ACTIVATE();

-- ============================================================================
-- STEP 2: CONFIGURE BUDGET SETTINGS
-- ============================================================================

-- Set the monthly spending limit
CALL SNOWFLAKE.LOCAL.ACCOUNT_ROOT_BUDGET!SET_SPENDING_LIMIT(1000);

-- Set the notification threshold (alerts when projected spending > 80%)
CALL SNOWFLAKE.LOCAL.ACCOUNT_ROOT_BUDGET!SET_NOTIFICATION_THRESHOLD(80);

-- ============================================================================
-- STEP 3: ADD EMAIL NOTIFICATION RECIPIENTS
-- ============================================================================

CALL SNOWFLAKE.LOCAL.ACCOUNT_ROOT_BUDGET!SET_EMAIL_NOTIFICATIONS('manish.kukreja@snowflake.com');

-- ============================================================================
-- STEP 4: BUDGET REFRESH INTERVAL (DEFAULT)
-- ============================================================================
-- Using default 6.5-hour refresh interval - no action needed

-- ============================================================================
-- VERIFICATION
-- ============================================================================

-- Verify budget is active and check settings
CALL SNOWFLAKE.LOCAL.ACCOUNT_ROOT_BUDGET!GET_SPENDING_LIMIT();
CALL SNOWFLAKE.LOCAL.ACCOUNT_ROOT_BUDGET!GET_REFRESH_TIER();

-- Check current spending against budget
SELECT 
  DATE_TRUNC('month', CURRENT_DATE()) AS budget_month,
  1000 AS budget_limit,
  80 AS threshold_percent,
  ROUND(1000 * 80 / 100, 0) AS alert_trigger_credits,
  SUM(credits_used) AS credits_used_to_date,
  ROUND(SUM(credits_used) / 1000 * 100, 2) AS percentage_used
FROM snowflake.account_usage.metering_history
WHERE start_time >= DATE_TRUNC('month', CURRENT_DATE());

-- ============================================================================
-- OPTIONAL: UPGRADE TO WEBHOOK NOTIFICATIONS (FUTURE)
-- ============================================================================
-- If you want to receive alerts in Slack/Teams instead of email, run:
--
-- 1. Create a notification integration:
-- CREATE OR REPLACE NOTIFICATION INTEGRATION budget_slack_integration
--   TYPE = WEBHOOK
--   ENABLED = TRUE
--   WEBHOOK_URL = '<YOUR_SLACK_WEBHOOK_URL>'
--   WEBHOOK_BODY_TEMPLATE = '{"text": "Snowflake Budget Alert: <SNOWFLAKE_WEBHOOK_MESSAGE>"}'
--   COMMENT = 'Slack webhook for budget notifications';
--
-- 2. Add the integration to your budget:
-- CALL SNOWFLAKE.LOCAL.ACCOUNT_ROOT_BUDGET!ADD_NOTIFICATION_INTEGRATION('budget_slack_integration');
--
-- See: https://docs.snowflake.com/en/user-guide/budgets/notifications


-- ------------------------------------------------------------
-- End of step: clear QUERY_TAG.
-- ------------------------------------------------------------
ALTER SESSION UNSET QUERY_TAG;


-- ------------------------------------------------------------
-- Step 3.3: Enable Resource Monitors
-- ------------------------------------------------------------

ALTER SESSION SET QUERY_TAG = '{"src":"blueprints","bp":"blueprint_4d563df2","step":"enable-resource-monitors"}';

-- ============================================================================
-- ENABLE RESOURCE MONITORS - DECISION DOCUMENTATION
-- ============================================================================

USE ROLE ACCOUNTADMIN;

-- ============================================================================
-- CURRENT RESOURCE MONITOR STATUS
-- ============================================================================

SHOW RESOURCE MONITORS;
SHOW PARAMETERS LIKE 'RESOURCE_MONITOR' IN ACCOUNT;

-- ============================================================================
-- CREDIT USAGE ANALYSIS
-- ============================================================================

-- Daily credit usage for last 30 days
SELECT 
  DATE_TRUNC('day', start_time) AS usage_date,
  SUM(credits_used) AS daily_credits
FROM snowflake.account_usage.metering_history
WHERE start_time >= DATEADD(day, -30, CURRENT_DATE())
GROUP BY DATE_TRUNC('day', start_time)
ORDER BY usage_date DESC;

-- Peak usage analysis
SELECT 
  MAX(daily_credits) AS peak_daily_credits,
  AVG(daily_credits) AS avg_daily_credits,
  MAX(daily_credits) * 30 AS projected_monthly_peak
FROM (
  SELECT 
    DATE_TRUNC('day', start_time) AS usage_date,
    SUM(credits_used) AS daily_credits
  FROM snowflake.account_usage.metering_history
  WHERE start_time >= DATEADD(day, -30, CURRENT_DATE())
  GROUP BY DATE_TRUNC('day', start_time)
);

-- ============================================================================
-- DECISION DOCUMENTATION
-- ============================================================================

/*
Resource Monitor Decision: True

Resource monitors not enabled. Cost protection relies on:
- Budgets for alerting (Enable/Configure Spending Budgets steps)
- Manual monitoring via Account Usage views
*/

-- ------------------------------------------------------------
-- End of step: clear QUERY_TAG.
-- ------------------------------------------------------------
ALTER SESSION UNSET QUERY_TAG;


-- ------------------------------------------------------------
-- Step 3.4: Configure Resource Monitors
-- ------------------------------------------------------------

ALTER SESSION SET QUERY_TAG = '{"src":"blueprints","bp":"blueprint_4d563df2","step":"configure-resource-monitors"}';

-- ============================================================================
-- ACCOUNT RESOURCE MONITOR CONFIGURATION
-- ============================================================================
-- Credit Limit: 1000 credits
-- Action: Notify Only
-- Reset Frequency: MONTHLY
-- ============================================================================

USE ROLE ACCOUNTADMIN;

-- ============================================================================
-- STEP 1: CREATE ACCOUNT-LEVEL RESOURCE MONITOR
-- ============================================================================

CREATE OR REPLACE RESOURCE MONITOR account_resource_monitor
  WITH CREDIT_QUOTA = 1000
  FREQUENCY = MONTHLY
  START_TIMESTAMP = IMMEDIATELY
  TRIGGERS
    ON 75 PERCENT DO NOTIFY
    ON 90 PERCENT DO NOTIFY
    ON 100 PERCENT DO NOTIFY;

-- ============================================================================
-- STEP 2: APPLY RESOURCE MONITOR TO ACCOUNT
-- ============================================================================

ALTER ACCOUNT SET RESOURCE_MONITOR = account_resource_monitor;

-- ============================================================================
-- VERIFICATION
-- ============================================================================

SHOW RESOURCE MONITORS LIKE 'account_resource_monitor';
SHOW PARAMETERS LIKE 'RESOURCE_MONITOR' IN ACCOUNT;

-- To view detailed credit usage, query the Account Usage view:
-- SELECT * FROM SNOWFLAKE.ACCOUNT_USAGE.RESOURCE_MONITORS
--   WHERE name = 'ACCOUNT_RESOURCE_MONITOR';

-- ------------------------------------------------------------
-- End of step: clear QUERY_TAG.
-- ------------------------------------------------------------
ALTER SESSION UNSET QUERY_TAG;


-- ------------------------------------------------------------
-- Step 3.5: Enable Cost Allocation Tags
-- ------------------------------------------------------------

ALTER SESSION SET QUERY_TAG = '{"src":"blueprints","bp":"blueprint_4d563df2","step":"enable-cost-allocation-tags"}';

-- ============================================================================
-- ENABLE COST ALLOCATION TAGS - DECISION DOCUMENTATION
-- ============================================================================

USE ROLE ACCOUNTADMIN;
USE DATABASE PLATFORM;
USE SCHEMA GOVERNANCE;

-- ============================================================================
-- REVIEW EXISTING TAGS (from Task 1)
-- ============================================================================

SHOW TAGS IN SCHEMA PLATFORM.GOVERNANCE;

-- ============================================================================
-- DECISION DOCUMENTATION
-- ============================================================================

/*
Cost Allocation Tags Decision: False

Using only the core tags from Task 1:
- domain, environment, dataproduct, workload, zone, data_classification
*/

-- ------------------------------------------------------------
-- End of step: clear QUERY_TAG.
-- ------------------------------------------------------------
ALTER SESSION UNSET QUERY_TAG;


-- ------------------------------------------------------------
-- Step 3.6: Configure Cost Allocation Tags
-- ------------------------------------------------------------

ALTER SESSION SET QUERY_TAG = '{"src":"blueprints","bp":"blueprint_4d563df2","step":"configure-cost-allocation-tags"}';

-- ============================================================================
-- COST ALLOCATION TAGS CONFIGURATION
-- ============================================================================
-- Additional Tags: 
-- Enforcement: False
-- ============================================================================

USE ROLE ACCOUNTADMIN;
USE DATABASE PLATFORM;
USE SCHEMA GOVERNANCE;

-- ============================================================================
-- STEP 1: CREATE ADDITIONAL COST ALLOCATION TAGS
-- ============================================================================

-- ============================================================================
-- STEP 2: CREATE COST REPORTING VIEWS
-- ============================================================================

-- View: Credit usage by domain
CREATE OR REPLACE VIEW cost_by_domain AS
SELECT 
  tr.tag_value AS domain,
  DATE_TRUNC('day', wm.start_time) AS usage_date,
  SUM(wm.credits_used) AS total_credits
FROM snowflake.account_usage.warehouse_metering_history wm
JOIN snowflake.account_usage.tag_references tr
  ON wm.warehouse_name = tr.object_name
  AND tr.domain = 'WAREHOUSE'
  AND tr.tag_name = 'DOMAIN'
  AND tr.object_deleted IS NULL
WHERE wm.start_time >= DATEADD(day, -30, CURRENT_TIMESTAMP())
GROUP BY tr.tag_value, DATE_TRUNC('day', wm.start_time)
ORDER BY usage_date DESC, total_credits DESC;

-- View: Credit usage by environment
CREATE OR REPLACE VIEW cost_by_environment AS
SELECT 
  tr.tag_value AS environment,
  DATE_TRUNC('day', wm.start_time) AS usage_date,
  SUM(wm.credits_used) AS total_credits
FROM snowflake.account_usage.warehouse_metering_history wm
JOIN snowflake.account_usage.tag_references tr
  ON wm.warehouse_name = tr.object_name
  AND tr.domain = 'WAREHOUSE'
  AND tr.tag_name = 'ENVIRONMENT'
  AND tr.object_deleted IS NULL
WHERE wm.start_time >= DATEADD(day, -30, CURRENT_TIMESTAMP())
GROUP BY tr.tag_value, DATE_TRUNC('day', wm.start_time)
ORDER BY usage_date DESC, total_credits DESC;

-- View: Untagged warehouses
-- Uses WAREHOUSE_METERING_HISTORY because the account-usage warehouses inventory is not documented;
-- only warehouses with credit usage in the last 30 days are listed. Joins tags on warehouse ID,
-- excludes the CLOUD_SERVICES_ONLY pseudo warehouse, and reports each warehouse's latest name.
-- Warehouses dropped within the window may still appear until they age out.
CREATE OR REPLACE VIEW untagged_warehouses AS
SELECT
  MAX_BY(wm.warehouse_name, wm.start_time) AS warehouse_name,
  MAX(wm.end_time) AS last_metered_at,
  SUM(wm.credits_used) AS credits_last_30_days
FROM snowflake.account_usage.warehouse_metering_history wm
LEFT JOIN (
  SELECT DISTINCT object_id
  FROM snowflake.account_usage.tag_references
  WHERE tag_name = 'DOMAIN' AND domain = 'WAREHOUSE' AND object_deleted IS NULL
) d ON wm.warehouse_id = d.object_id
WHERE wm.start_time >= DATEADD(day, -30, CURRENT_TIMESTAMP())
  AND wm.warehouse_name <> 'CLOUD_SERVICES_ONLY'
  AND d.object_id IS NULL
GROUP BY wm.warehouse_id
ORDER BY credits_last_30_days DESC;

-- Grant access to cost views
GRANT SELECT ON VIEW cost_by_domain TO ROLE SYSADMIN;
GRANT SELECT ON VIEW cost_by_environment TO ROLE SYSADMIN;
GRANT SELECT ON VIEW untagged_warehouses TO ROLE SYSADMIN;

-- ============================================================================
-- STEP 3: TAG THE INFRASTRUCTURE DATABASE
-- ============================================================================

-- ============================================================================
-- VERIFICATION
-- ============================================================================

SHOW TAGS IN SCHEMA PLATFORM.GOVERNANCE;

SELECT * FROM cost_by_domain LIMIT 10;
SELECT * FROM cost_by_environment LIMIT 10;
SELECT * FROM untagged_warehouses;

-- ============================================================================
-- PLATFORM FOUNDATION SETUP COMPLETE
-- ============================================================================
/*
Task 3: Cost Management Summary

Spending Budgets:
- Status: Not enabled

Resource Monitors:
- Status: Not enabled

Cost Allocation Tags:
- Core tags: domain, environment, dataproduct, workload, zone, data_classification
- Additional tags: 

NEXT STEPS:
1. Apply tags to existing warehouses and databases
2. Set up regular cost review meetings
3. Proceed to Data Product Configuration workflow
*/


-- ------------------------------------------------------------
-- End of step: clear QUERY_TAG.
-- ------------------------------------------------------------
ALTER SESSION UNSET QUERY_TAG;


-- ============================================================================
-- TASK 4: Platform Observability
-- Summary: Configure account-level telemetry parameters to enable logging, metrics, and tracing for stored procedures, UDFs, and handler code in the Organization Account.
-- Personas: Platform Administrator, SRE / Observability Team
-- Role Requirements: ACCOUNTADMIN role access
-- External Requirements: Task 1 (Platform Foundation) completed, Task 2 (Security & Identity Configuration) completed
-- ============================================================================


-- ------------------------------------------------------------
-- SKIPPED Step 4.1: Configure Telemetry Parameters
-- Missing answers: account_log_level
-- Provide values for the above variables to render this step.
-- ------------------------------------------------------------
