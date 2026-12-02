-- pgAdmin backup and recovery workflow.
-- 1. Right-click taxi_project -> Backup. Select Custom format and a local
--    archive filename (taxi_project.backup). Set compression to 6.
--    Exclude Comments and enable Use Column INSERTS.
-- 2. Create a new, empty database named taxi_project_pgadmin_restore.
--    In its Restore dialog choose the same archive, enable Single transaction
--    and Exit on error, then check that the restore process finished.
--    If restoring to a different cluster, run 05_roles.sql there first when
--    the archive contains ACL grants to the taxi roles.
-- 3. Run this file in both databases. The final row should show the same
--    14 table names and the same three trips, including trip 3's null end_time.

SELECT current_database() AS database_name,
       current_setting('server_version') AS server_version,
       current_user AS role_name;

SELECT table_schema, table_name
FROM information_schema.tables
WHERE table_schema = 'public' AND table_type = 'BASE TABLE'
ORDER BY table_name;

SELECT COUNT(*) OVER () AS trip_count,
       trip_id, order_id, driver_id, vehicle_id,
       start_time, end_time, distance_km, final_fare
FROM public.trips
ORDER BY trip_id;

SELECT
    (SELECT count(*)
     FROM information_schema.tables
     WHERE table_schema = 'public' AND table_type = 'BASE TABLE') AS public_tables,
    (SELECT array_agg(table_name::text ORDER BY table_name)
     FROM information_schema.tables
     WHERE table_schema = 'public' AND table_type = 'BASE TABLE') AS table_names,
    COUNT(*) AS trip_count,
    jsonb_agg(to_jsonb(t) ORDER BY t.trip_id) AS trip_rows
FROM public.trips AS t;
