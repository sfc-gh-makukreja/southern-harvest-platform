# Southern Harvest Platform Documentation

## Overview
Documentation for the Southern Harvest Group Snowflake platform: technical specifications, operational runbooks, and lessons learned.

**For reusable playbooks** (patterns for the next customer engagement), see the [southern-harvest-factory](https://github.com/sfc-gh-makukreja/southern-harvest-factory/tree/main/docs/playbooks) repo.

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

- [SLS-18: Weather Marketplace](specs/SLS-18-spec.md) - Three pass-through views from marketplace listing GZSOZ1LLD8
- [SLS-19: Platform Foundation](specs/SLS-19-spec.md) - Three databases, roles, warehouses, resource monitor
- [SLS-20: Azure Migration](specs/SLS-20-spec.md) - 11 tables, 1 view, 1 procedure, 1 function converted via SnowConvert
- [SLS-21: Resource Monitor Fix](specs/SLS-21-spec.md) - Account-level resource monitor replacement

## Runbooks
How each area is built, promoted, and rolled back:

- [Platform](runbooks/platform.md) - Databases, roles, warehouses, resource monitors (foundation)
- [Migration](runbooks/migration.md) - Azure SQL to Snowflake data migration with scai CLI
- [Weather](runbooks/weather.md) - Marketplace weather data (not yet documented)
- Agent (not yet documented)

## Lessons
See [lessons.md](lessons.md) for cross-ticket lessons learned.

## Index of Acts

| Act | Jira | Area | Status | PR | Documentation |
|-----|------|------|--------|----|--------------| 
| Act 1: Platform Foundation | SLS-19 | platform | Done | #1 | [Spec](specs/SLS-19-spec.md), [Runbook](runbooks/platform.md), [Playbook](https://github.com/sfc-gh-makukreja/southern-harvest-factory/blob/main/docs/playbooks/act-1.md) |
| Act 2: Azure Data Migration | SLS-20 | migration | Done | #6, #13-22 | [Spec](specs/SLS-20-spec.md), [Runbook](runbooks/migration.md), [Playbook](https://github.com/sfc-gh-makukreja/southern-harvest-factory/blob/main/docs/playbooks/act-2.md) |
| Act 3: Marketplace Weather Data | SLS-18 | weather | Done | #9 | [Spec](specs/SLS-18-spec.md), [Playbook](https://github.com/sfc-gh-makukreja/southern-harvest-factory/blob/main/docs/playbooks/act-3.md) |
| Act 4: Cortex Agent | SLS-17 | agent | Not started | - | - |
