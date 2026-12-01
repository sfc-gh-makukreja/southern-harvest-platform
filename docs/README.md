# Southern Harvest Platform Documentation

## Overview
Documentation for the Southern Harvest Group Snowflake platform: technical specifications, operational runbooks, and lessons learned.

## Documentation Structure

This folder contains Southern Harvest-specific documentation:

1. **specs/** - Technical blueprints written **before** implementation
   - Exact file paths, full DDL, and runnable acceptance checks for each ticket
   - The ground truth for "what we designed"

2. **runbooks/** - Operational documentation written **after** implementation  
   - How each area is built, promoted, and rolled back
   - Checks, gotchas, dev/test/prod differences

3. **lessons.md** - Lessons learned across all tickets

## Specifications

Technical blueprints for each ticket (written before implementation):

- [SLS-17: Cortex Agent](specs/SLS-17-spec.md) - TastyBytes CFO agent, versioned publish, eval (written after implementation)
- [SLS-18: Weather Marketplace](specs/SLS-18-spec.md) - Three pass-through views from marketplace listing GZSOZ1LLD8
- [SLS-19: Platform Foundation](specs/SLS-19-spec.md) - Three databases, roles, warehouses, resource monitor
- [SLS-20: Azure Migration](specs/SLS-20-spec.md) - 11 tables, 1 view, 1 procedure, 1 function converted via SnowConvert
- [SLS-21: Resource Monitor Fix](specs/SLS-21-spec.md) - Account-level resource monitor replacement
- [SLS-22: Dashboard Artifacts](specs/SLS-22-spec.md) - Multi-tile Snowsight Dashboard with four analytics tiles (Orders, Margins, Shipments, Weather)

## Runbooks
How each area is built, promoted, and rolled back:

- [Platform](runbooks/platform.md) - Databases, roles, warehouses, resource monitors (foundation)
- [Migration](runbooks/migration.md) - Azure SQL to Snowflake data migration with scai CLI
- [Marketplace](runbooks/marketplace.md) - Weather data from Snowflake Marketplace
- [Agent](runbooks/agent.md) - Cortex AI agents and Snowsight Dashboard artifacts

## Lessons
See [lessons.md](lessons.md) for cross-ticket lessons learned.

## Index of Acts

| Act | Jira | Area | Status | PR | Documentation |
|-----|------|------|--------|----|--------------| 
| Act 1: Platform Foundation | SLS-19 | platform | Done | #1 | [Spec](specs/SLS-19-spec.md), [Runbook](runbooks/platform.md) |
| Act 2: Azure Data Migration | SLS-20 | migration | Done | #6, #13-22 | [Spec](specs/SLS-20-spec.md), [Runbook](runbooks/migration.md) |
| Act 3: Marketplace Weather Data | SLS-18 | weather | Done | #9 | [Spec](specs/SLS-18-spec.md), [Runbook](runbooks/weather.md) |
| Act 4: Cortex Agent | SLS-17 | agent | Done | - | [Runbook](runbooks/agent.md) |
| Act 5: Dashboard Artifacts | SLS-22 | agent | Done | #34 | [Spec](specs/SLS-22-spec.md), [Runbook](runbooks/agent.md) |
