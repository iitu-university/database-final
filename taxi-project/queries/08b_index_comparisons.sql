-- Run only on taxi_project_indexes after 08a_index_test_data.sql.
-- VACUUM (ANALYZE) public.orders, public.trips, public.reviews;  -- run separately first
-- For each test, run the two EXPLAIN ANALYZE statements individually to view their results.
-- Run the CREATE INDEX between the plans and DROP INDEX after the second plan.

DO $$
BEGIN
    IF current_database() <> 'taxi_project_indexes' THEN
        RAISE EXCEPTION 'Use the taxi_project_indexes test database';
    END IF;
END
$$;

-- Completed September trips / before
EXPLAIN ANALYZE
SELECT
    t.trip_id,
    c.first_name || ' ' || c.last_name AS customer_name,
    d.first_name || ' ' || d.last_name AS driver_name,
    v.brand || ' ' || v.model AS vehicle,
    os.name AS order_status,
    ta.name AS tariff,
    t.start_time,
    t.end_time,
    t.distance_km,
    t.final_fare
FROM trips t
JOIN orders o
    ON t.order_id = o.order_id
JOIN customers c
    ON o.customer_id = c.customer_id
JOIN drivers d
    ON t.driver_id = d.driver_id
JOIN vehicles v
    ON t.vehicle_id = v.vehicle_id
JOIN order_statuses os
    ON o.status_id = os.status_id
JOIN tariffs ta
    ON o.tariff_id = ta.tariff_id
WHERE o.created_at BETWEEN '2026-09-01' AND '2026-09-30 23:59:59'
  AND ta.name IN ('Economy', 'Comfort')
  AND c.first_name LIKE '%a%'
  AND os.name = 'completed'
ORDER BY t.final_fare DESC;

CREATE INDEX idx_orders_status_tariff_created
ON orders (status_id, tariff_id, created_at)
INCLUDE (order_id, customer_id);

-- Completed September trips / with the index
EXPLAIN ANALYZE
SELECT
    t.trip_id,
    c.first_name || ' ' || c.last_name AS customer_name,
    d.first_name || ' ' || d.last_name AS driver_name,
    v.brand || ' ' || v.model AS vehicle,
    os.name AS order_status,
    ta.name AS tariff,
    t.start_time,
    t.end_time,
    t.distance_km,
    t.final_fare
FROM trips t
JOIN orders o
    ON t.order_id = o.order_id
JOIN customers c
    ON o.customer_id = c.customer_id
JOIN drivers d
    ON t.driver_id = d.driver_id
JOIN vehicles v
    ON t.vehicle_id = v.vehicle_id
JOIN order_statuses os
    ON o.status_id = os.status_id
JOIN tariffs ta
    ON o.tariff_id = ta.tariff_id
WHERE o.created_at BETWEEN '2026-09-01' AND '2026-09-30 23:59:59'
  AND ta.name IN ('Economy', 'Comfort')
  AND c.first_name LIKE '%a%'
  AND os.name = 'completed'
ORDER BY t.final_fare DESC;

DROP INDEX public.idx_orders_status_tariff_created;

-- Trip statistics by tariff / before
EXPLAIN ANALYZE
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

CREATE INDEX idx_orders_created
ON orders (created_at)
INCLUDE (order_id, tariff_id);

-- Trip statistics by tariff / with the index
EXPLAIN ANALYZE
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

DROP INDEX public.idx_orders_created;

-- Running total of fares / before
EXPLAIN ANALYZE
SELECT
    trip_id,
    start_time,
    final_fare,
    SUM(final_fare) OVER (
        ORDER BY start_time
        ROWS BETWEEN UNBOUNDED PRECEDING
        AND CURRENT ROW
    ) AS running_total_fare
FROM trips
ORDER BY start_time;

CREATE INDEX idx_trips_start_time
ON trips (start_time)
INCLUDE (trip_id, final_fare);

-- Running total of fares / with the index
EXPLAIN ANALYZE
SELECT
    trip_id,
    start_time,
    final_fare,
    SUM(final_fare) OVER (
        ORDER BY start_time
        ROWS BETWEEN UNBOUNDED PRECEDING
        AND CURRENT ROW
    ) AS running_total_fare
FROM trips
ORDER BY start_time;

DROP INDEX public.idx_trips_start_time;

-- Dense ranking of reviews / before
EXPLAIN ANALYZE
SELECT
    r.review_id,
    r.trip_id,
    r.rating,
    r.comment,
    DENSE_RANK() OVER (
        ORDER BY r.rating DESC
    ) AS rating_rank
FROM reviews r
ORDER BY rating_rank, r.review_id;

CREATE INDEX idx_reviews_rating_desc
ON reviews (rating DESC);

-- Dense ranking of reviews / with the index
EXPLAIN ANALYZE
SELECT
    r.review_id,
    r.trip_id,
    r.rating,
    r.comment,
    DENSE_RANK() OVER (
        ORDER BY r.rating DESC
    ) AS rating_rank
FROM reviews r
ORDER BY rating_rank, r.review_id;

DROP INDEX public.idx_reviews_rating_desc;

-- Three fare groups / before
EXPLAIN ANALYZE
SELECT
    trip_id,
    distance_km,
    final_fare,
    NTILE(3) OVER (
        ORDER BY final_fare DESC
    ) AS fare_group
FROM trips
ORDER BY final_fare DESC;

CREATE INDEX idx_trips_final_fare_desc
ON trips (final_fare DESC)
INCLUDE (trip_id, distance_km);

-- Three fare groups / with the index
EXPLAIN ANALYZE
SELECT
    trip_id,
    distance_km,
    final_fare,
    NTILE(3) OVER (
        ORDER BY final_fare DESC
    ) AS fare_group
FROM trips
ORDER BY final_fare DESC;

DROP INDEX public.idx_trips_final_fare_desc;
