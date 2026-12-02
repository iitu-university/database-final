-- Select and run each query separately to see its result.

-- Average fare across all trips
SELECT
    trip_id,
    distance_km,
    final_fare,
    ROUND(
        AVG(final_fare) OVER (),
        2
    ) AS average_fare
FROM trips
ORDER BY trip_id;

-- Count orders by status
SELECT
    o.order_id,
    os.name AS order_status,
    t.final_fare,
    COUNT(*) OVER (
        PARTITION BY os.name
    ) AS orders_with_same_status
FROM orders o
JOIN order_statuses os
    ON o.status_id = os.status_id
JOIN trips t
    ON t.order_id = o.order_id
ORDER BY o.order_id;

-- Average fare by order status
SELECT
    t.trip_id,
    os.name AS order_status,
    t.final_fare,
    ROUND(
        AVG(t.final_fare) OVER (
            PARTITION BY os.name
        ),
        2
    ) AS status_average_fare
FROM trips t
JOIN orders o
    ON t.order_id = o.order_id
JOIN order_statuses os
    ON o.status_id = os.status_id
ORDER BY os.name, t.trip_id;

-- Running total of fares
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

-- Number trips by fare
SELECT
    trip_id,
    distance_km,
    final_fare,
    ROW_NUMBER() OVER (
        ORDER BY final_fare DESC
    ) AS fare_row_number
FROM trips
ORDER BY fare_row_number;

-- Rank trips by fare
SELECT
    trip_id,
    distance_km,
    final_fare,
    RANK() OVER (
        ORDER BY final_fare DESC
    ) AS fare_rank
FROM trips
ORDER BY fare_rank;

-- Dense ranking of reviews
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

-- Three fare groups
SELECT
    trip_id,
    distance_km,
    final_fare,
    NTILE(3) OVER (
        ORDER BY final_fare DESC
    ) AS fare_group
FROM trips
ORDER BY final_fare DESC;
