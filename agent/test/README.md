# agent/test

SLS-17: Cortex Agent for CFO questions over TastyBytes food truck data and typical weather.

Run in order as the environment role (SOUTHERN_HARVEST_<ENV>_ROLE):

1. `01_analytics_views.sql` - CONSUMPTION views: DIM_TRUCK, TASTYBYTES_ANALYTICS (order-line sales + typical weather), TRUCK_SHIFTS, TRUCK_INVENTORY
2. `02_semantic_view.sql` - semantic view SOUTHERN_HARVEST_TEST.CONSUMPTION.TASTYBYTES_CFO_SV
3. `03_agent.sql` - publishes TASTYBYTES_CFO_AGENT: commits LIVE as VERSION$N with comment git:<sha>, moves the env alias and DEFAULT to it. Run with `-D git_sha=<sha>`.

4. `04_eval_dataset.sql` - eval table TASTYBYTES_CFO_EVAL (10 questions + expected answers), registered once as dataset TASTYBYTES_CFO_EVAL_DS
5. `05_eval.sql` - uploads `eval/tastybytes_cfo_eval.resolved.yaml` and starts run `TASTYBYTES_CFO_TEST_<sha12>` against alias TEST (answer_correctness + logical_consistency). Run with `-D git_sha=<sha>`.

Run all files from the repo root with `-D git_sha=<sha>`. Each publish creates a new VERSION$N commented `git:<sha>`; alias TEST and DEFAULT follow it.

## Read eval scores

```sql
SELECT record_attributes:"snow.ai.observability.run.name"::string AS run_name,
       record_attributes:"ai.observability.eval.metric_name"::string AS metric,
       ROUND(AVG(record_attributes:"ai.observability.eval_root.score"::float), 3) AS avg_score
FROM TABLE(SNOWFLAKE.LOCAL.GET_AI_OBSERVABILITY_EVENTS('SOUTHERN_HARVEST_TEST','CONSUMPTION','TASTYBYTES_CFO_AGENT','CORTEX AGENT'))
WHERE record_attributes:"ai.observability.span_type"::string = 'eval_root'
GROUP BY 1, 2 ORDER BY 1, 2;
```

## Limits

- Orders span 2024-07-10 to 2024-10-05 (25 orders). Relative periods are anchored to the latest order date.
- Weather is climatology (typical weather for city + day of year). The Marketplace sample has no actual weather for 2024, and covers only Los Angeles, Mexico City, New York, Sao Paulo and Tokyo of the truck cities.
- No ledger, budget, COGS, cash, AR/AP or export/cold-chain data. The original cold-chain question is out of scope until SAP data exists.

## Try it

```sql
SELECT SNOWFLAKE.CORTEX.DATA_AGENT_RUN('SOUTHERN_HARVEST_TEST.CONSUMPTION.TASTYBYTES_CFO_AGENT!TEST',
  '{"messages":[{"role":"user","content":[{"type":"text","text":"Which food trucks had the highest sales last week?"}]}]}');
```

## SLS-22 dashboard (steps 6-8)

6. `06_dashboard_views.sql` creates `DASHBOARD_FACT` (order-line grain; PROXY margin and on-time).
7. `07_dashboard_semantic_view.sql` creates `TASTYBYTES_DASHBOARD_SV`.
8. `08_dashboard.dash` is the DEV dashboard (rendered in Workspaces) with the database name swapped to this env. Not rendered here; open it in Workspaces and check each tile before publishing.

### Publish (manual, a person does this)
1. Upload `08_dashboard.dash` to a Snowsight Workspace and open it.
2. Click **Run all** and check every tile returns rows.
3. Select **Publish artifact**, add the `SOUTHERN_HARVEST_FINANCE_VIEWER` role (`Can view`), then **Create**.
4. Send the link; it opens in CoWork. Attach a CoWork screenshot to the PR.

Grants a person must run: `SOUTHERN_HARVEST_FINANCE_VIEWER` is created by `platform/test/02_roles.sql` with `USAGE` on the database, CONSUMPTION and `SOUTHERN_HARVEST_TEST_WH` (`platform/test/03_warehouse.sql`); `09_viewer_grants.sql` adds the `SELECT` grants. A person must grant the role to users. It needs `USAGE` on `SOUTHERN_HARVEST_TEST` and `SOUTHERN_HARVEST_TEST.CONSUMPTION`, a warehouse `USAGE`, and `SELECT` on `SOUTHERN_HARVEST_TEST.CONSUMPTION.TASTYBYTES_DASHBOARD_SV` and `DASHBOARD_FACT` (and the underlying views/tables); the sharer needs `MANAGE ACCESS ON DASHBOARD ARTIFACTS`.

Caveat: BASEPRICE equals the line price in the sample data, so proxy margin is about 0 (DEV total -3.00 on 517.12 revenue). All 22 completed orders have a 0-minute completion time, so on-time = shipped rate.
