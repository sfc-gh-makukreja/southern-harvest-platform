# SLS-17: Act 4 Cortex Agent for CFO Questions

## Status
Done. Merged in PR #31 (`b472d6d`), deployed to PROD by GitHub Actions. This spec was written after implementation from the merged files, `state.json` decisions, `verification.json` and `field.json`; the original brief is out of date and is used only for scope.

## Overview
A Cortex Agent, `TASTYBYTES_CFO_AGENT`, answers CFO questions over TastyBytes food truck sales, labour, inventory and typical weather. It is built on the data that exists in the platform. No synthetic data was created.

## Scope
**In:** analytics views, one semantic view with verified queries, one agent per environment with git-stamped versions and an alias, an eval dataset and an eval that runs after each publish. Same files in DEV, TEST and PROD.

**Out (deferred):**
- The original question, "Which export orders are at risk of missing cold-chain windows, and what is the margin exposure?" It needs export, shipment, cold-chain and cost data, which only SAP data (Act 3 as originally intended) would bring. SLS-18 delivered Marketplace weather, not SAP.
- Synthetic data (user directive).
- Budget, ledger, COGS, cash, AR/AP questions: no such data exists.

## File Structure
```
agent/
  dev|test|prod/
    01_analytics_views.sql   # CONSUMPTION views
    02_semantic_view.sql     # TASTYBYTES_CFO_SV (generated from deployed DDL)
    03_agent.sql             # publish: commit git:<sha>, alias, default version
    04_eval_dataset.sql      # eval table + one-time dataset registration
    05_eval.sql              # start eval run against the env alias
    eval/tastybytes_cfo_eval.resolved.yaml
    README.md
  cortex_project/
    TASTYBYTES_CFO_SV.sv.yaml           # semantic view source
    tastybytes_cfo_eval.dataset.yaml
    tastybytes_cfo_eval.eval.yaml
.github/workflows/deploy-prod.yml        # runs agent/prod/*.sql in order, passes -D git_sha
```
Run order matters: views, then semantic view, then agent, then eval.

## Database Objects (per environment, schema `SOUTHERN_HARVEST_<ENV>.CONSUMPTION`)
| Object | Type | Notes |
|---|---|---|
| `DIM_TRUCK` | view | truck with city, country, currency |
| `TASTYBYTES_ANALYTICS` | view | one row per order line: order, truck, city, menu item, quantity, `LINE_TOTAL`, typical weather columns, `HAS_WEATHER` |
| `TRUCK_SHIFTS` | view | shifts with `LABOUR_COST` = hours x rate |
| `TRUCK_INVENTORY` | view | stock on hand against reorder level, `BELOW_REORDER_LEVEL` |
| `TASTYBYTES_CFO_SV` | semantic view | tables SALES, SHIFTS, INVENTORY, TRUCKS; metrics `TOTAL_REVENUE`, `ORDER_COUNT`, `AVG_ORDER_VALUE`, `CUSTOMER_COUNT`, `UNITS_SOLD`, `TOTAL_DISCOUNT`, `TOTAL_LABOUR_COST`, `TOTAL_LABOUR_HOURS`, `ITEMS_BELOW_REORDER`, `AVG_TYPICAL_TEMP`; 10 verified queries `vqr_01` to `vqr_10` |
| `TASTYBYTES_CFO_AGENT` | agent | one Cortex Analyst tool `TastyBytes_Finance` over the semantic view, warehouse `SOUTHERN_HARVEST_<ENV>_WH` |
| `TASTYBYTES_CFO_EVAL` | table | 10 questions with expected answers |
| `TASTYBYTES_CFO_EVAL_DS` | dataset | registered once from the table |
| `AGENT_EVAL_STAGE` | stage | holds the resolved eval config |

Source data is read from `SOUTHERN_HARVEST_<ENV>.TASTYBYTES` and `SOUTHERN_HARVEST_<ENV>.WEATHER` (SLS-20, SLS-18). Revenue is the sum of `ORDERDETAIL.LINETOTAL` and excludes tips.

## Publish Model
Run `03_agent.sql` with `-D git_sha=<sha>`:
1. `CREATE AGENT IF NOT EXISTS` (never `CREATE OR REPLACE`, which would drop version history).
2. Replace the LIVE spec with the spec in the file.
3. `COMMIT` LIVE as the next `VERSION$N` with comment `git:<sha>`.
4. Point alias `DEV`, `TEST` or `PROD` and the default version at it.
5. Reopen LIVE for the next publish.

Callers use `TASTYBYTES_CFO_AGENT!<ENV>`. The agent YAML is embedded in `03_agent.sql` because CI only runs `agent/<env>/*.sql`.

## Eval
`05_eval.sql` starts run `TASTYBYTES_CFO_<ENV>_<first 12 of sha>` against the alias: answer_correctness and logical_consistency, metric version auto. The run does not gate the deploy. The 10 questions cover top trucks, weather impact, revenue and AOV by city, total revenue, monthly revenue, top menu items, inventory, labour cost, and two that must be refused (budget variance, cold-chain).

## Prerequisites (human grants; not in `platform/` scripts)
For `SOUTHERN_HARVEST_DEV_ROLE` and `SOUTHERN_HARVEST_TEST_ROLE`: CREATE SEMANTIC VIEW, CREATE AGENT, CREATE DATASET, CREATE STAGE, CREATE FILE FORMAT, CREATE TASK on `CONSUMPTION`; EXECUTE TASK on the account; USAGE on `TASTYBYTES` and SELECT on its tables; `SNOWFLAKE.CORTEX_USER`; IMPORTED PRIVILEGES on `SOUTHERN_HARVEST_WEATHER`. SYSADMIN (PROD CI) needed EXECUTE TASK. `SOUTHERN_HARVEST_PROD_ROLE` needs post-deploy grants on the SYSADMIN-owned PROD objects; these are lost on the next `CREATE OR REPLACE` deploy.

## Acceptance Criteria and Results
| Check | Env | Result |
|---|---|---|
| `SELECT COUNT(*) FROM ...CONSUMPTION.TASTYBYTES_ANALYTICS` > 0 | DEV, TEST, PROD | 39 in each |
| apply files twice as the environment role | DEV, TEST | no errors (`973aead`) |
| publish: alias on a version commented `git:<sha>`, set as default | DEV, TEST, PROD | `VERSION$6` DEV, `VERSION$5` TEST (`973aead`); `VERSION$2` PROD (`b472d6d29781`) |
| "Which food trucks had the highest sales last week?" uses a verified query | DEV, TEST, PROD | The Acai Bowl 12.99, Le Crepe Mobile 9.99; `verified_query_used` true |
| "How did weather affect sales by location?" | DEV | hot days 25.82 per order, mild 17.15, caveated (checked at `14e412c`, carried forward) |
| eval scores | DEV, PROD | DEV answer correctness 0.967, logical consistency 0.901 to 0.934; PROD 1.0 on both for all 10 questions (Coder's report, not re-read) |

TEST eval scores were not read. PROD checks were SELECT only as `SOUTHERN_HARVEST_PROD_ROLE`; consumption not yet measured.

## Assumptions and Decisions
- Weather joins `POINT_CLIMATOLOGY_DAY` on city name and day of year. Marketplace history covers 2025-11 to 2026-11, orders are 2024-07 to 2024-10, so a date join returns nothing. The agent labels weather as typical.
- Weather exists for 5 of 10 truck cities (Los Angeles, Mexico City, New York, Sao Paulo, Tokyo): 24 of 39 order lines.
- "Last week" is anchored to the latest order date (week of 2024-09-30) via the agent instructions. Data runs 2024-07-10 to 2024-10-05, 25 orders, so results are indicative only.
- Metric `LABOUR_COST` was renamed `TOTAL_LABOUR_COST`: a metric named like a view column fails with a cyclic reference.
- Deploy files run as the environment role with no `USE ROLE` switch and no `GRANT`; the agent tool uses `SOUTHERN_HARVEST_<ENV>_WH`.
- Verified query `vqr_01` uses `DATEADD(DAY, 7, ...)` in a CTE. The first version used `+ 7`, passed validation, and was never used by the agent.
- Semantic view verified queries were validated through the backend function and added to the YAML by hand because agent-studio `sv-edit add_vqr` failed (`unverified` whether fixed).

## Related
- PR #31 (build), PR #32 (docs). Runbook: [agent](../runbooks/agent.md).
- Depends on SLS-20 (TastyBytes tables) and SLS-18 (weather views).
- Open: PROD role grants in `platform/` scripts; SAP data for the cold-chain question (no tickets yet).
