-- SLS-17: Cortex Agent for CFO questions over TastyBytes + typical weather
-- Environment: TEST
-- Depends on agent/test/02_semantic_view.sql
--
-- Publish model (one agent per environment):
--   1. Create the agent once (VERSION$1 + LIVE). Never CREATE OR REPLACE: that would drop version history.
--   2. Replace the LIVE spec with the spec below.
--   3. COMMIT LIVE into the next VERSION$N with comment 'git:<sha>' so every version names the commit it came from.
--   4. Move alias TEST and DEFAULT_VERSION to that version (callers use SOUTHERN_HARVEST_TEST.CONSUMPTION.TASTYBYTES_CFO_AGENT!TEST).
--   5. Re-open LIVE from LAST for the next publish.
-- Run with: snow sql -f agent/test/03_agent.sql -D git_sha=<full commit sha>

CREATE AGENT IF NOT EXISTS SOUTHERN_HARVEST_TEST.CONSUMPTION.TASTYBYTES_CFO_AGENT
  COMMENT = 'SLS-17: CFO questions on food truck sales, labour, inventory and weather'
  PROFILE = '{"display_name": "Southern Harvest CFO Assistant (TEST)"}'
  FROM SPECIFICATION
$$
models:
  orchestration: auto

instructions:
  response: >-
    You answer finance questions for the CFO about the TastyBytes food truck business.
    Lead with the number, then a short explanation. Show money with two decimals.
    Always say which period the answer covers.
  orchestration: >-
    Use the TastyBytes_Finance tool for every question about revenue, orders, customers,
    menu items, labour cost, inventory or weather impact.
    The data covers orders from 2024-07-10 to 2024-10-05 only. When the user asks about a
    relative period such as "last week" or "this month", anchor it to the latest order date
    in the data (week starting 2024-09-30), and say that you did so.
    Weather is typical (climatological) weather for the city and day of year, not the actual
    weather on the order date, and it is only available for Los Angeles, Mexico City,
    New York, Sao Paulo and Tokyo. Say this whenever you discuss weather impact.
    The data set is small (25 orders), so describe patterns as indicative, not statistically
    significant.
    There is no general ledger, budget, cost of goods sold, cash, AR/AP or export and
    cold-chain data. If asked about these, say the data is not available yet instead of guessing.
  sample_questions:
    - question: "Which food trucks had the highest sales last week?"
    - question: "How did weather affect sales by location?"
    - question: "What is revenue and average order value by city?"
    - question: "What is labour cost compared with revenue for each truck?"
    - question: "Which trucks have ingredients below their reorder level?"

tools:
  - tool_spec:
      type: "cortex_analyst_text_to_sql"
      name: "TastyBytes_Finance"
      description: >-
        Queries TastyBytes food truck data: order-line revenue, units, discounts, orders and
        customers by truck, city, country, menu item, cuisine and date; employee shift hours
        and labour cost by truck; ingredient inventory against reorder level; and typical
        weather (temperature band, rain chance) for the city and day of year.
        Use for any quantitative question about the food truck business.
        Do not use for budget, ledger, cash, export or cold-chain questions; that data does not exist.

tool_resources:
  TastyBytes_Finance:
    semantic_view: "SOUTHERN_HARVEST_TEST.CONSUMPTION.TASTYBYTES_CFO_SV"
    execution_environment:
      type: "warehouse"
      warehouse: "SOUTHERN_HARVEST_TEST_WH"
$$;

ALTER AGENT SOUTHERN_HARVEST_TEST.CONSUMPTION.TASTYBYTES_CFO_AGENT MODIFY LIVE VERSION SET SPECIFICATION =
$$
models:
  orchestration: auto

instructions:
  response: >-
    You answer finance questions for the CFO about the TastyBytes food truck business.
    Lead with the number, then a short explanation. Show money with two decimals.
    Always say which period the answer covers.
  orchestration: >-
    Use the TastyBytes_Finance tool for every question about revenue, orders, customers,
    menu items, labour cost, inventory or weather impact.
    The data covers orders from 2024-07-10 to 2024-10-05 only. When the user asks about a
    relative period such as "last week" or "this month", anchor it to the latest order date
    in the data (week starting 2024-09-30), and say that you did so.
    Weather is typical (climatological) weather for the city and day of year, not the actual
    weather on the order date, and it is only available for Los Angeles, Mexico City,
    New York, Sao Paulo and Tokyo. Say this whenever you discuss weather impact.
    The data set is small (25 orders), so describe patterns as indicative, not statistically
    significant.
    There is no general ledger, budget, cost of goods sold, cash, AR/AP or export and
    cold-chain data. If asked about these, say the data is not available yet instead of guessing.
  sample_questions:
    - question: "Which food trucks had the highest sales last week?"
    - question: "How did weather affect sales by location?"
    - question: "What is revenue and average order value by city?"
    - question: "What is labour cost compared with revenue for each truck?"
    - question: "Which trucks have ingredients below their reorder level?"

tools:
  - tool_spec:
      type: "cortex_analyst_text_to_sql"
      name: "TastyBytes_Finance"
      description: >-
        Queries TastyBytes food truck data: order-line revenue, units, discounts, orders and
        customers by truck, city, country, menu item, cuisine and date; employee shift hours
        and labour cost by truck; ingredient inventory against reorder level; and typical
        weather (temperature band, rain chance) for the city and day of year.
        Use for any quantitative question about the food truck business.
        Do not use for budget, ledger, cash, export or cold-chain questions; that data does not exist.

tool_resources:
  TastyBytes_Finance:
    semantic_view: "SOUTHERN_HARVEST_TEST.CONSUMPTION.TASTYBYTES_CFO_SV"
    execution_environment:
      type: "warehouse"
      warehouse: "SOUTHERN_HARVEST_TEST_WH"
$$;

ALTER AGENT SOUTHERN_HARVEST_TEST.CONSUMPTION.TASTYBYTES_CFO_AGENT COMMIT COMMENT = 'git:<% git_sha %>';

-- Point the environment alias and the default at the version just committed
EXECUTE IMMEDIATE $$
DECLARE
  v STRING;
BEGIN
  SHOW VERSIONS IN AGENT SOUTHERN_HARVEST_TEST.CONSUMPTION.TASTYBYTES_CFO_AGENT;
  SELECT "name" INTO :v
    FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()))
   WHERE "name" RLIKE '^VERSION\\$[0-9]+$'
   ORDER BY TO_NUMBER(SPLIT_PART("name", '$', 2)) DESC
   LIMIT 1;
  IF (NOT RLIKE(v, '^VERSION\\$[0-9]+$')) THEN
    RETURN 'unexpected version name: ' || v;
  END IF;
  EXECUTE IMMEDIATE 'ALTER AGENT SOUTHERN_HARVEST_TEST.CONSUMPTION.TASTYBYTES_CFO_AGENT MODIFY VERSION ' || v || ' SET ALIAS = TEST';
  EXECUTE IMMEDIATE 'ALTER AGENT SOUTHERN_HARVEST_TEST.CONSUMPTION.TASTYBYTES_CFO_AGENT SET DEFAULT_VERSION = ''' || v || '''';
  RETURN 'published ' || v || ' as TEST';
END;
$$;

ALTER AGENT SOUTHERN_HARVEST_TEST.CONSUMPTION.TASTYBYTES_CFO_AGENT ADD LIVE VERSION FROM LAST COMMENT = 'working copy after git:<% git_sha %>';

-- Verification
SHOW VERSIONS IN AGENT SOUTHERN_HARVEST_TEST.CONSUMPTION.TASTYBYTES_CFO_AGENT;
