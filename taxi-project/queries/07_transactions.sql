-- Taxi Service Database / Part 7
-- The update is rolled back. Run the file together to leave the sample unchanged.
-- To inspect intermediate Data Output, run each block in the same Query Tool tab.

-- Before the transaction.
SELECT
    t.trip_id,
    t.start_time,
    t.end_time,
    os.name AS order_status,
    p.status AS payment_status,
    r.created_at AS review_time
FROM trips t
JOIN orders o ON o.order_id = t.order_id
JOIN order_statuses os ON os.status_id = o.status_id
LEFT JOIN payments p ON p.trip_id = t.trip_id
LEFT JOIN reviews r ON r.trip_id = t.trip_id
WHERE t.trip_id = 3;

BEGIN;

DO $$
DECLARE
    v_order_id INTEGER;
    v_start_time TIMESTAMP;
    v_completion_time TIMESTAMP;
BEGIN
    SELECT t.order_id, t.start_time, r.created_at
    INTO STRICT v_order_id, v_start_time, v_completion_time
    FROM trips t
    JOIN orders o ON o.order_id = t.order_id
    JOIN order_statuses os ON os.status_id = o.status_id
    JOIN reviews r ON r.trip_id = t.trip_id
    WHERE t.trip_id = 3
      AND t.end_time IS NULL
      AND os.name = 'in_progress'
    FOR UPDATE OF t, o;

    IF v_completion_time < v_start_time THEN
        RAISE EXCEPTION 'Completion time cannot precede trip start';
    END IF;

    UPDATE trips
    SET end_time = v_completion_time
    WHERE trip_id = 3;

    UPDATE orders
    SET status_id = (
        SELECT status_id
        FROM order_statuses
        WHERE name = 'completed'
    )
    WHERE order_id = v_order_id;
END $$;

-- Inside the transaction. Trip 3 ends at 09:25 and its order is completed.
SELECT
    t.trip_id,
    t.start_time,
    t.end_time,
    os.name AS order_status,
    p.status AS payment_status,
    r.created_at AS review_time
FROM trips t
JOIN orders o ON o.order_id = t.order_id
JOIN order_statuses os ON os.status_id = o.status_id
LEFT JOIN payments p ON p.trip_id = t.trip_id
LEFT JOIN reviews r ON r.trip_id = t.trip_id
WHERE t.trip_id = 3;

ROLLBACK;

-- After rollback. Trip 3 has no end time and its order is in_progress.
SELECT
    t.trip_id,
    t.start_time,
    t.end_time,
    os.name AS order_status,
    p.status AS payment_status,
    r.created_at AS review_time
FROM trips t
JOIN orders o ON o.order_id = t.order_id
JOIN order_statuses os ON os.status_id = o.status_id
LEFT JOIN payments p ON p.trip_id = t.trip_id
LEFT JOIN reviews r ON r.trip_id = t.trip_id
WHERE t.trip_id = 3;
