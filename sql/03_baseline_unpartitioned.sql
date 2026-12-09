-- ============================================================================
-- Project 10: Austin Bike Trips Analysis & Query Cost Reduction
-- Member: Abdo — Baseline Benchmarking (Before Partitioning)
-- File: sql/03_baseline_unpartitioned.sql
-- ============================================================================
-- Notes:
--   1. Replace `austin_bike_lab` if Salah created the team dataset under a
--      different name (or prefix with `<PROJECT_ID>.` if not using default).
--   2. Run Step 1 once to create the unpartitioned copy of the public table.
--   3. Before running Step 2:
--        In BigQuery Console -> More -> Query settings -> UNCHECK
--        "Use cached results" so the benchmark measures a real table scan.
--   4. Highlight and run ONLY Step 2, then open "Job Information" to record
--      Bytes processed, Bytes billed, and Execution time, and save a
--      screenshot as: assets/baseline_job_metrics.png
--   5. Share the exact Step 2 query with Chouaib for Phase 3 (partitioned run).
-- ============================================================================

-- ----------------------------------------------------------------------------
-- STEP 1: Create a standard (non-partitioned) copy of bikeshare_trips
-- ----------------------------------------------------------------------------
CREATE OR REPLACE TABLE `austin_bike_lab.trips_unpartitioned` AS
SELECT *
FROM `bigquery-public-data.austin_bikeshare.bikeshare_trips`;


-- ----------------------------------------------------------------------------
-- STEP 2: Date-filtered peak hours analytical query (Cache OFF)
-- Filter: Full year 2022 using DATE(start_time) so Chouaib can run the exact
--         same query on `trips_partitioned` (PARTITION BY DATE(start_time))
--         and trigger partition pruning cleanly.
-- ----------------------------------------------------------------------------
WITH hourly_trips AS (
  SELECT
    EXTRACT(HOUR FROM start_time) AS hour_day,
    COUNT(trip_id) AS total_trips,
    ROUND(AVG(duration_minutes), 2) AS avg_duration_min,
    ROUND(APPROX_QUANTILES(duration_minutes, 100)[OFFSET(50)], 2) AS median_duration_mins
  FROM `austin_bike_lab.trips_unpartitioned`
  WHERE DATE(start_time) BETWEEN '2022-01-01' AND '2022-12-31'
  GROUP BY hour_day
)
SELECT
  hour_day,
  FORMAT('%02d:00=>%02d:59', hour_day, hour_day) AS time_range,
  total_trips,
  ROUND(SAFE_DIVIDE(total_trips * 100, SUM(total_trips) OVER()), 2) AS percentage_of_trips,
  avg_duration_min,
  median_duration_mins,
  RANK() OVER (ORDER BY total_trips DESC) AS demand_rank
FROM hourly_trips
ORDER BY hour_day ASC;


-- ============================================================================
-- STEP 3: Recorded Baseline Job Information Metrics (Fill after running Step 2)
-- ============================================================================
-- Table queried      : austin_bike_lab.trips_unpartitioned
-- Query caching      : Disabled ("Use cached results" unchecked)
-- Date filter        : 2022-01-01 to 2022-12-31
-- Bytes processed    : <FILL FROM BIGQUERY JOB INFORMATION>
-- Bytes billed       : <FILL FROM BIGQUERY JOB INFORMATION>
-- Execution time     : <FILL FROM BIGQUERY JOB INFORMATION>
-- Screenshot saved   : assets/baseline_job_metrics.png
-- ============================================================================
