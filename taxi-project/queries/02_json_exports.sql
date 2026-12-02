-- Run each query in Query Tool to inspect the JSON records.
SELECT row_to_json(c) AS customer_json
FROM public.customers AS c
ORDER BY c.customer_id;

SELECT row_to_json(t) AS trip_json
FROM public.trips AS t
ORDER BY t.trip_id;

/*
Optional server-side export. Replace the absolute server paths below.
FORMAT CSV with ASCII control delimiter and quote characters leaves the JSON
text intact as one document per line. row_to_json escapes those controls.

COPY (
    SELECT row_to_json(c)
    FROM public.customers AS c
    ORDER BY c.customer_id
) TO '/absolute/server/path/customers.json'
WITH (FORMAT CSV, DELIMITER E'\x01', QUOTE E'\x02');

COPY (
    SELECT row_to_json(t)
    FROM public.trips AS t
    ORDER BY t.trip_id
) TO '/absolute/server/path/trips.json'
WITH (FORMAT CSV, DELIMITER E'\x01', QUOTE E'\x02');
*/
