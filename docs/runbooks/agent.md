# Agent Runbook: TastyBytes CFO Cortex Agent

## Overview
Cortex Agent `TASTYBYTES_CFO_AGENT` answers CFO questions over TastyBytes sales, labour, inventory and typical weather. SLS-17 (Act 4), PR #31, merge commit `b472d6d`.

## What Exists (per environment: DEV, TEST, PROD)
All in `SOUTHERN_HARVEST_<ENV>.CONSUMPTION`:
- **Views (`01_analytics_views.sql`):** `TASTYBYTES_ANALYTICS` (one row per order line, with truck, city, menu item and weather), `DIM_TRUCK`, `TRUCK_SHIFTS` (labour cost per shift), `TRUCK_INVENTORY` (stock against reorder level).
- **Semantic view (`02_semantic_view.sql`):** `TASTYBYTES_CFO_SV`: revenue, order count, average order value, customers, labour cost and hours, ingredients below reorder level. Carries 10 verified queries (VQR_01 to VQR_10). It is generated from the deployed DDL; the YAML source is in `agent/cortex_project/`.
- **Agent (`03_agent.sql`):** `TASTYBYTES_CFO_AGENT`, one Cortex Analyst tool over the semantic view, using warehouse `SOUTHERN_HARVEST_<ENV>_WH`.
- **Eval (`04_eval_dataset.sql`, `05_eval.sql`):** table `TASTYBYTES_CFO_EVAL` (10 questions with expected answers, 2 of them should be refused: budget variance and cold-chain), dataset `TASTYBYTES_CFO_EVAL_DS`, stage `AGENT_EVAL_STAGE`.

## Deploy
- **DEV/TEST:** run files 01 to 05 in order from the repo root as `SOUTHERN_HARVEST_<ENV>_ROLE` (put `USE ROLE` at the top of the apply file; `snow sql --role` is not reliable on this host), with `-D git_sha=<sha>` for 03 and 05.
- **PROD:** `deploy-prod.yml` runs `agent/prod/*.sql` in sorted order as SYSADMIN on merge and passes `-D git_sha=${{ github.sha }}`.

## Publish model
Aliases point at versions inside one agent; they cannot move an agent between environments.
1. `CREATE AGENT IF NOT EXISTS`. Never `CREATE OR REPLACE`: it wipes version history.
2. Replace the LIVE spec from git.
3. `COMMIT` as the next `VERSION$N` with comment `git:<sha>`.
4. Move alias `DEV`/`TEST`/`PROD` and the default version to it.
5. Reopen LIVE for the next publish.

Callers use `TASTYBYTES_CFO_AGENT!<ENV>`. `SHOW VERSIONS IN AGENT` tells you which commit each environment runs. Each re-publish of the same sha adds another version.

## Eval
`05_eval.sql` starts run `TASTYBYTES_CFO_<ENV>_<first 12 of sha>` against the alias after each publish: answer_correctness and logical_consistency, metric version auto. It does not block the deploy, so a low score does not stop a release. Read scores with the query in `agent/<env>/README.md`.

Results: DEV 0.967 answer correctness and 0.901 to 0.934 logical consistency; PROD run `TASTYBYTES_CFO_PROD_b472d6d29781` scored 1.0 on both for all 10 questions (per Coder; Field Engineer did not re-read it).

## Privileges the env roles needed (granted by a human, not in `platform/` scripts)
- CREATE SEMANTIC VIEW, CREATE AGENT, CREATE DATASET, CREATE STAGE, CREATE FILE FORMAT, CREATE TASK on `CONSUMPTION` (DEV, TEST).
- EXECUTE TASK on the account (DEV, TEST roles, and SYSADMIN for the PROD eval).
- USAGE on `TASTYBYTES` schema and SELECT on its tables; `SNOWFLAKE.CORTEX_USER`; IMPORTED PRIVILEGES on `SOUTHERN_HARVEST_WEATHER`.
- **PROD:** objects are owned by SYSADMIN, so `SOUTHERN_HARVEST_PROD_ROLE` needs post-deploy grants (SELECT on views and semantic view, USAGE and MONITOR on the agent, TASTYBYTES read, CORTEX_USER). The views use `CREATE OR REPLACE`, so these grants are dropped on the next deploy until `platform/` scripts carry them. Open item, no ticket yet.

## Gotchas
- **Weather is typical, not actual.** Marketplace history covers 2025-11 to 2026-11 but orders are 2024-07 to 2024-10, so the join uses `POINT_CLIMATOLOGY_DAY` on city and day of year. Only 5 of 10 truck cities have weather (Los Angeles, Mexico City, New York, Sao Paulo, Tokyo): 24 of 39 order lines. The agent says so.
- **"Last week" is anchored to the data** (week of 2024-09-30), not today.
- **Verified queries can pass validation and still fail at run time.** `DATE_TRUNC(...) + 7` validated but the agent never used it; `DATEADD(DAY, 7, ...)` in a CTE works. Check the trace for `verified_query_used: true`.
- **Metric name clash:** a metric named like a view column (`LABOUR_COST`) fails with a cyclic reference; use `total_labour_cost`.
- **agent-studio `sv-edit add_vqr` failed** here ("SVA_TOOL response did not include a 'result' field"). Queries were validated through the backend function and added to the YAML by hand. `unverified` whether it is fixed.
- **Agent YAML lives inside `03_agent.sql`**, because CI only runs `agent/<env>/*.sql`.
- **No finance data.** No ledger, budget, COGS, cash or AR/AP, and no export or cold-chain data; the original SLS-17 question is deferred until SAP data exists. 25 orders only, so answers are indicative.

## Checks that proved it (DEV and TEST, at `973aead`, as env roles)
- Apply twice with no error; `TASTYBYTES_ANALYTICS` returns 39 rows in both.
- Top trucks last week: The Acai Bowl 12.99, Le Crepe Mobile 9.99, via a verified query.
- Weather impact: hot days 25.82 per order against mild 17.15, caveated (checked at `14e412c`, carried forward).
- PROD (Field Engineer, SELECT only): 39 rows, `VERSION$2` with alias `PROD` and `git:b472d6d29781`, same top-trucks answer. Consumption not measured yet.

## Leftovers
- DEV `CONSUMPTION` has `EVAL_CONFIG_STAGE` and `YAML_FILE_FORMAT` owned by ACCOUNTADMIN from the first `eval-deploy`; the pipeline does not use them.
