-- Run each SELECT separately in Query Tool. Save the Data Output as CSV.
-- Optional server-side COPY statements are at the end of this file.

-- Completed September trips for Economy and Comfort.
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

-- September trip counts, fares and average distance by tariff.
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

/*
Server-side COPY requires file export privileges and a writable absolute path
on the PostgreSQL server. Replace the paths before running either statement.

COPY (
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
    ORDER BY t.final_fare DESC
)
TO '/absolute/server/path/taxi_trips.csv'
WITH (
    FORMAT CSV,
    HEADER TRUE
);

COPY (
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
    ORDER BY average_fare DESC
)
TO '/absolute/server/path/taxi_tariff_statistics.csv'
WITH (
    FORMAT CSV,
    HEADER TRUE
);
*/
