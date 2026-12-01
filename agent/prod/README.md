# agent/prod

SLS-17: Cortex Agent for CFO questions over TastyBytes food truck data and typical weather.

Run in order as the environment role (SOUTHERN_HARVEST_<ENV>_ROLE):

1. `01_analytics_views.sql` - CONSUMPTION views: DIM_TRUCK, TASTYBYTES_ANALYTICS (order-line sales + typical weather), TRUCK_SHIFTS, TRUCK_INVENTORY
2. `02_semantic_view.sql` - semantic view SOUTHERN_HARVEST_PROD.CONSUMPTION.TASTYBYTES_CFO_SV
3. `03_agent.sql` - publishes TASTYBYTES_CFO_AGENT: commits LIVE as VERSION$N with comment git:<sha>, moves the env alias and DEFAULT to it. Run with `-D git_sha=<sha>`.

## Limits

- Orders span 2024-07-10 to 2024-10-05 (25 orders). Relative periods are anchored to the latest order date.
- Weather is climatology (typical weather for city + day of year). The Marketplace sample has no actual weather for 2024, and covers only Los Angeles, Mexico City, New York, Sao Paulo and Tokyo of the truck cities.
- No ledger, budget, COGS, cash, AR/AP or export/cold-chain data. The original cold-chain question is out of scope until SAP data exists.

## Try it

```sql
SELECT SNOWFLAKE.CORTEX.DATA_AGENT_RUN('SOUTHERN_HARVEST_PROD.CONSUMPTION.TASTYBYTES_CFO_AGENT',
  '{"messages":[{"role":"user","content":[{"type":"text","text":"Which food trucks had the highest sales last week?"}]}]}');
```
