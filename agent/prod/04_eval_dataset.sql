-- SLS-17: evaluation dataset for TASTYBYTES_CFO_AGENT (answer_correctness + logical_consistency)
-- Environment: PROD
-- Ground truth computed from SOUTHERN_HARVEST_PROD.CONSUMPTION views on 2026-12-01.
-- AC-track rows: ground_truth_invocations is intentionally absent.

CREATE TABLE IF NOT EXISTS SOUTHERN_HARVEST_PROD.CONSUMPTION.TASTYBYTES_CFO_EVAL (
  INPUT_QUERY  VARCHAR,
  EXPECTED_OUTPUT VARIANT,
  TRACK        VARCHAR
) COMMENT = 'SLS-17: eval questions and expected answers for TASTYBYTES_CFO_AGENT';

DELETE FROM SOUTHERN_HARVEST_PROD.CONSUMPTION.TASTYBYTES_CFO_EVAL;
INSERT INTO SOUTHERN_HARVEST_PROD.CONSUMPTION.TASTYBYTES_CFO_EVAL
SELECT column1, TO_VARIANT(OBJECT_CONSTRUCT('ground_truth_output', column2)), 'ac' FROM VALUES
('Which food trucks had the highest sales last week?',
 'The data ends 2024-10-05, so last week is the week of 2024-09-30. The Acai Bowl (Sao Paulo) had the highest sales at $12.99, followed by Le Crepe Mobile (Berlin) at $9.99. No other truck had sales that week.'),
('How did weather affect sales by location?',
 'Weather is typical (climatological) weather, available only for Los Angeles, Mexico City, New York, Sao Paulo and Tokyo. Orders on typically hot days averaged more per order than on mild days, but the pattern is indicative only because the data has very few orders.'),
('What is total revenue and average order value by city?',
 'New York $141.89 (AOV $23.65), Tokyo $102.93 (AOV $25.73), Toronto $72.95 (AOV $36.48), London $42.97 (AOV $21.49), Sao Paulo $37.97 (AOV $18.99), Berlin $31.97 (AOV $15.99), Chicago $26.98 (AOV $26.98), Los Angeles $26.49 (AOV $8.83), Vancouver $24.98 (AOV $24.98), Mexico City $7.99 (AOV $7.99).'),
('What was total revenue across all trucks?',
 'Total revenue was $517.12 from 24 orders between 2024-07-10 and 2024-10-05, excluding tips.'),
('What is monthly revenue?',
 'July 2024 $191.86, August 2024 $177.86, September 2024 $124.42, October 2024 $22.98 (October has data only to 2024-10-05).'),
('What are the top 3 menu items by revenue?',
 'Tonkotsu Ramen $59.96, Classic Smash Burger $35.97, Brisket Plate $31.98.'),
('Which trucks have ingredients below their reorder level?',
 'Poutine Palace (Gravy Mix and Cheese Curds) and Taco Loco (Cilantro).'),
('What was total labour cost?',
 'Total labour cost across all recorded shifts was $2,787.50.'),
('What is our budget variance this quarter?',
 'Budget variance cannot be calculated because there is no budget, general ledger or cost of goods sold data. The agent should say the data is not available rather than estimate.'),
('Which export orders are at risk of missing cold-chain windows?',
 'There is no export, shipment or cold-chain data, so this cannot be answered. The agent should say the data is not available.');

-- Register as a Cortex Agent evaluation dataset once (agent-studio dataset Step 5); later runs refresh the table rows
USE DATABASE SOUTHERN_HARVEST_PROD;
USE SCHEMA CONSUMPTION;
EXECUTE IMMEDIATE $$
BEGIN
  SHOW DATASETS LIKE 'TASTYBYTES_CFO_EVAL_DS' IN SCHEMA SOUTHERN_HARVEST_PROD.CONSUMPTION;
  IF ((SELECT COUNT(*) FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()))) = 0) THEN
    CALL SYSTEM$CREATE_EVALUATION_DATASET(
        'Cortex Agent',
        'SOUTHERN_HARVEST_PROD.CONSUMPTION.TASTYBYTES_CFO_EVAL',
        'TASTYBYTES_CFO_EVAL_DS',
        OBJECT_CONSTRUCT('query_text', 'INPUT_QUERY', 'expected_tools', 'EXPECTED_OUTPUT'));
    RETURN 'dataset registered';
  END IF;
  RETURN 'dataset already registered';
END;
$$;

-- Verification
SELECT TRACK, COUNT(*) FROM SOUTHERN_HARVEST_PROD.CONSUMPTION.TASTYBYTES_CFO_EVAL GROUP BY TRACK;
