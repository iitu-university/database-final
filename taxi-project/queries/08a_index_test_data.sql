-- Create a separate database named taxi_project_indexes in pgAdmin.
-- Run 00_setup.sql in that database, then run this file once.
-- It adds 100,000 generated orders, trips and reviews, including 1,000
-- September orders. Use 08b_index_comparisons.sql to compare plans.

BEGIN;

DO $$
BEGIN
    IF current_database() <> 'taxi_project_indexes' THEN
        RAISE EXCEPTION 'Use the taxi_project_indexes test database';
    END IF;
END
$$;

LOCK TABLE public.orders, public.trips, public.reviews IN SHARE ROW EXCLUSIVE MODE;

DO $$
BEGIN
    IF (SELECT count(*) FROM public.orders) <> 3
        OR (SELECT count(*) FROM public.trips) <> 3
        OR (SELECT count(*) FROM public.reviews) <> 3 THEN
        RAISE EXCEPTION 'Start with a fresh copy of the three sample orders, trips and reviews';
    END IF;
END
$$;

WITH series AS (
    SELECT n, (n - 1001) % 153 AS day_outside_september
    FROM generate_series(1, 100000) AS s(n)
), generated_dates AS (
    SELECT n,
           CASE
               WHEN n <= 1000 THEN DATE '2026-09-01' + (n - 1) % 30
               WHEN day_outside_september < 92 THEN DATE '2026-06-01' + day_outside_september
               ELSE DATE '2026-06-01' + day_outside_september + 30
           END + (n % 86400) * INTERVAL '1 second' AS created_at
    FROM series
), new_orders AS (
    INSERT INTO public.orders
        (customer_id, pickup_address_id, destination_address_id, status_id, tariff_id, created_at)
    SELECT 1 + n % 3, 1 + n % 3, 1 + (n + 1) % 3,
           1 + (n / 9) % 3, 1 + (n / 3) % 3, created_at
    FROM generated_dates
    ORDER BY n
    RETURNING order_id, created_at
), new_trips AS (
    INSERT INTO public.trips
        (order_id, driver_id, vehicle_id, start_time, end_time, distance_km, final_fare)
    SELECT order_id, 1 + order_id % 3, 1 + order_id % 3,
           created_at + INTERVAL '5 minutes', created_at + INTERVAL '25 minutes',
           2 + (order_id % 3000) / 100.0, 700 + (order_id % 5000) / 2.0
    FROM new_orders
    RETURNING trip_id, order_id, end_time
)
INSERT INTO public.reviews (trip_id, rating, comment, created_at)
SELECT trip_id, 1 + order_id % 5, 'Generated benchmark review',
       end_time + INTERVAL '5 minutes'
FROM new_trips;

ANALYZE public.orders;
ANALYZE public.trips;
ANALYZE public.reviews;

COMMIT;

SELECT (SELECT count(*) FROM public.orders) AS orders,
       (SELECT count(*) FROM public.trips) AS trips,
       (SELECT count(*) FROM public.reviews) AS reviews,
       (SELECT count(*) FROM public.orders
        WHERE created_at >= DATE '2026-09-01' AND created_at < DATE '2026-10-01') AS september_orders;
