# Southern Harvest Platform Documentation

## Overview
Documentation for the Southern Harvest Group Snowflake platform: technical specifications, operational runbooks, story playbooks, and lessons learned.

## Documentation Structure

This folder contains three types of documentation:

1. **specs/** - Technical blueprints written **before** implementation
   - Exact file paths, full DDL, and runnable acceptance checks for each ticket
   - The ground truth for "what we designed"
   - Used by Coder to build, Reviewer to verify, Verifier to test, and Librarian to document deviations

2. **runbooks/** - Operational documentation written **after** implementation  
   - How each area is built, promoted, and rolled back
   - Checks, gotchas, dev/test/prod differences
   - What to watch for when deploying and troubleshooting

3. **playbooks/** - Story documentation per act
   - What was asked, what was built, the result
   - Patterns and approaches to reuse for the next customer
   - Act-level perspective across multiple tickets

## Specifications

Technical blueprints for each ticket (written before implementation):

- [SLS-18: Weather Marketplace](specs/SLS-18-spec.md) - Three pass-through views from marketplace listing GZSOZ1LLD8
- [SLS-19: Platform Foundation](specs/SLS-19-spec.md) - Three databases, roles, warehouses, resource monitor
- [SLS-20: Azure Migration](specs/SLS-20-spec.md) - 19 tables, 7 views, 3 procedures converted via SnowConvert
- [SLS-21: Resource Monitor Fix](specs/SLS-21-spec.md) - Account-level resource monitor replacement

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
| Act 1: Platform Foundation | SLS-19 | platform | Done | #1 | [Spec](specs/SLS-19-spec.md), [Playbook](playbooks/act-1.md), [Runbook](runbooks/platform.md) |
| Act 2: Azure Data Migration | SLS-20 | migration | Done | #6, #13-22 | [Spec](specs/SLS-20-spec.md), [Playbook](playbooks/act-2.md), [Runbook](runbooks/migration.md) |
| Act 3: Marketplace Weather Data | SLS-18 | weather | Done | #9 | [Spec](specs/SLS-18-spec.md), [Playbook](playbooks/act-3.md) |
| Act 4: Cortex Agent | SLS-17 | agent | Not started | - | - |
