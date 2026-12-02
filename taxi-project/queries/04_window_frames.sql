-- Select and run each query separately in pgAdmin.

-- Cumulative fare using a row-based frame.
SELECT trip_id, start_time, distance_km, final_fare,
       SUM(final_fare) OVER (
           ORDER BY start_time
           ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
       ) AS cumulative_fare_rows
FROM public.trips
ORDER BY start_time;

-- Moving average across the current and previous trips.
SELECT trip_id, start_time, distance_km, final_fare,
       ROUND(AVG(final_fare) OVER (
           ORDER BY start_time
           ROWS BETWEEN 1 PRECEDING AND CURRENT ROW
       ), 2) AS moving_average_fare
FROM public.trips
ORDER BY start_time;

-- Cumulative fare using a value-based frame.
SELECT trip_id, start_time, distance_km, final_fare,
       SUM(final_fare) OVER (
           ORDER BY start_time
           RANGE BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
       ) AS cumulative_fare_range
FROM public.trips
ORDER BY start_time;

-- Compare each fare with the previous one.
SELECT trip_id, start_time, distance_km, final_fare,
       LAG(final_fare) OVER trip_order AS previous_fare,
       final_fare - LAG(final_fare) OVER trip_order AS difference_from_previous_trip
FROM public.trips
WINDOW trip_order AS (ORDER BY start_time)
ORDER BY start_time;

-- Compare each fare with the next one.
SELECT trip_id, start_time, distance_km, final_fare,
       LEAD(final_fare) OVER trip_order AS next_fare,
       LEAD(final_fare) OVER trip_order - final_fare AS difference_to_next_trip
FROM public.trips
WINDOW trip_order AS (ORDER BY start_time)
ORDER BY start_time;

-- First and last fare within each driver's trip history.
SELECT d.driver_id, d.first_name || ' ' || d.last_name AS driver_name,
       t.trip_id, t.start_time, t.final_fare,
       FIRST_VALUE(t.final_fare) OVER driver_history AS first_trip_fare,
       LAST_VALUE(t.final_fare) OVER driver_history AS last_trip_fare
FROM public.drivers AS d
JOIN public.trips AS t ON t.driver_id = d.driver_id
WINDOW driver_history AS (
    PARTITION BY d.driver_id
    ORDER BY t.start_time
    ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
)
ORDER BY d.driver_id, t.start_time;

-- Fare of the third trip in the ordered dataset.
SELECT trip_id, start_time, distance_km, final_fare,
       NTH_VALUE(final_fare, 3) OVER (
           ORDER BY start_time
           ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
       ) AS third_trip_fare
FROM public.trips
ORDER BY start_time;
