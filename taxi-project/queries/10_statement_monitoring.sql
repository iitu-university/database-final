-- In postgresql.conf, append pg_stat_statements to shared_preload_libraries,
-- preserving any existing entries. Set compute_query_id = on and
-- pg_stat_statements.track = top, then restart PostgreSQL.
-- Run as an administrator in taxi_project. Run the workload three times in
-- the same Query Tool session, then run the metrics section.
-- Counts accumulate across runs. Record the baseline if the query ran before.

-- Active configuration.
SELECT name, setting
FROM pg_catalog.pg_settings
WHERE name IN (
    'shared_preload_libraries', 'compute_query_id',
    'pg_stat_statements.track', 'pg_stat_statements.track_planning'
)
ORDER BY name;

-- Install in this database and display the extension version.
CREATE EXTENSION IF NOT EXISTS pg_stat_statements WITH SCHEMA public;

SELECT current_database() AS database_name,
       current_user AS user_name,
       e.extname AS extension_name,
       e.extversion AS extension_version,
       n.nspname AS extension_schema
FROM pg_catalog.pg_extension e
JOIN pg_catalog.pg_namespace n ON n.oid = e.extnamespace
WHERE e.extname = 'pg_stat_statements';

-- Workload. Run this SELECT three times.
SELECT
    ta.name AS tariff,
    COUNT(t.trip_id) AS number_of_trips,
    ROUND(AVG(t.final_fare), 2) AS average_fare,
    MIN(t.final_fare) AS minimum_fare,
    MAX(t.final_fare) AS maximum_fare,
    ROUND(AVG(t.distance_km), 2) AS average_distance_km
FROM trips t
JOIN orders o
    ON t.order_id = o.order_id
JOIN tariffs ta
    ON o.tariff_id = ta.tariff_id
WHERE o.created_at BETWEEN '2026-09-01' AND '2026-09-30 23:59:59'
  AND ta.name IN ('Economy', 'Comfort', 'Business')
GROUP BY ta.name
ORDER BY average_fare DESC;

-- Recorded metrics and normalized SQL for the workload.
WITH measured AS (
    SELECT
        d.datname AS database_name,
        r.rolname AS user_name,
        s.toplevel,
        s.queryid,
        s.calls,
        s.rows,
        ROUND(s.total_exec_time::numeric, 6) AS total_exec_ms,
        ROUND(s.mean_exec_time::numeric, 6) AS mean_exec_ms,
        ROUND(s.min_exec_time::numeric, 6) AS min_exec_ms,
        ROUND(s.max_exec_time::numeric, 6) AS max_exec_ms,
        s.shared_blks_hit,
        s.shared_blks_read,
        s.query AS normalized_query
    FROM public.pg_stat_statements s
    JOIN pg_catalog.pg_database d ON d.oid = s.dbid
    JOIN pg_catalog.pg_roles r ON r.oid = s.userid
    WHERE d.datname = current_database()
      AND r.rolname = current_user
      AND s.toplevel
      AND s.query ~* 'SELECT[[:space:]]+ta[.]name[[:space:]]+AS[[:space:]]+tariff,'
      AND strpos(s.query, 'COUNT(t.trip_id) AS number_of_trips,') > 0
      AND strpos(s.query, 'AS average_distance_km') > 0
      AND strpos(s.query, 'FROM trips t') > 0
      AND strpos(s.query, 'JOIN orders o') > 0
      AND strpos(s.query, 'JOIN tariffs ta') > 0
      AND s.calls > 0
)
SELECT measured.queryid, entry.key AS metric, entry.value
FROM measured
CROSS JOIN LATERAL
  jsonb_each_text(to_jsonb(measured) - 'queryid') AS entry
ORDER BY measured.queryid, entry.key;
