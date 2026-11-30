# Southern Harvest Platform Documentation

## Overview
Documentation for the Southern Harvest Group Snowflake platform: runbooks for each technical area, playbooks for each act (story), and lessons learned.

## Runbooks
How each area is built, promoted, and rolled back:

- [Platform](runbooks/platform.md) - Databases, roles, warehouses, resource monitors (foundation)
- [Migration](runbooks/migration.md) - Azure SQL to Snowflake data migration with scai CLI
- [Weather](runbooks/weather.md) - Marketplace weather data (not yet documented)
- Agent (not yet documented)

## Playbooks
The Southern Harvest story per act:

- [Act 1: Platform Foundation](playbooks/act-1.md) - Three-environment setup with Blueprint Manager (SLS-19)
  - [Act 1 Requirements](playbooks/act1-requirements.md) - Requirements specification that produced the answer.yaml
- [Act 2: Azure Data Migration](playbooks/act-2.md) - Migrate 11 tables from Azure SQL to Snowflake (SLS-20)
- [Act 3: Marketplace Weather Data](playbooks/act-3.md) - Global weather data from Snowflake Marketplace (SLS-18)
- Act 4: Cortex Agent for Cold-Chain Risk (not yet documented - SLS-17)

## Lessons
See [lessons.md](lessons.md) for cross-ticket lessons learned.

## Index of Acts

| Act | Jira | Area | Status | PR | Documentation |
|-----|------|------|--------|----|--------------| 
| Act 1: Platform Foundation | SLS-19 | platform | Done | #1 | [Playbook](playbooks/act-1.md), [Runbook](runbooks/platform.md) |
| Act 2: Azure Data Migration | SLS-20 | migration | Done | #6, #13-22 | [Playbook](playbooks/act-2.md), [Runbook](runbooks/migration.md) |
| Act 3: Marketplace Weather Data | SLS-18 | weather | Done | #9 | [Playbook](playbooks/act-3.md) |
| Act 4: Cortex Agent | SLS-17 | agent | Not started | - | - |
