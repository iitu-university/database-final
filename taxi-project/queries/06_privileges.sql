-- Run as the project database owner or an administrator after 00_setup.sql
-- and 05_roles.sql. The roles need to exist on this PostgreSQL cluster.
-- The policy applies to the public schema of the connected project database.

BEGIN;

DO $$
BEGIN
    IF to_regclass('public.trips') IS NULL OR to_regclass('public.orders') IS NULL THEN
        RAISE EXCEPTION 'Open Query Tool in the taxi database created with 00_setup.sql';
    END IF;

    EXECUTE format(
        'GRANT CONNECT ON DATABASE %I TO taxi_drivers, taxi_dispatchers',
        current_database()
    );
END
$$;

REVOKE ALL ON SCHEMA public FROM PUBLIC;
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM PUBLIC;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM PUBLIC;

GRANT USAGE ON SCHEMA public TO taxi_drivers, taxi_dispatchers;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO taxi_drivers, taxi_dispatchers;

GRANT INSERT, UPDATE, DELETE ON public.trips TO taxi_drivers;
GRANT INSERT, UPDATE, DELETE ON
    public.customers, public.drivers, public.vehicles, public.driver_vehicle,
    public.addresses, public.order_statuses, public.tariffs, public.promocodes,
    public.orders, public.trips, public.payments
TO taxi_dispatchers;

GRANT USAGE ON SEQUENCE public.trips_trip_id_seq TO taxi_drivers;
GRANT USAGE ON SEQUENCE
    public.customers_customer_id_seq, public.drivers_driver_id_seq,
    public.vehicles_vehicle_id_seq, public.addresses_address_id_seq,
    public.order_statuses_status_id_seq, public.tariffs_tariff_id_seq,
    public.promocodes_promocode_id_seq, public.orders_order_id_seq,
    public.trips_trip_id_seq, public.payments_payment_id_seq
TO taxi_dispatchers;

COMMIT;

-- Expected: true, true, false, true.
SELECT has_table_privilege('taxi_driver_1', 'public.trips', 'UPDATE') AS driver_can_update_trips,
       has_table_privilege('taxi_driver_1', 'public.payments', 'SELECT') AS driver_can_read_payments,
       has_table_privilege('taxi_driver_1', 'public.payments', 'UPDATE') AS driver_can_update_payments,
       has_table_privilege('taxi_dispatcher_1', 'public.payments', 'UPDATE') AS dispatcher_can_update_payments;

/*
Optional pgAdmin test. Run the SELECT, then run the UPDATE separately in a Query
Tool tab connected as taxi_driver_1. PostgreSQL should return SQLSTATE 42501.

SELECT payment_id, amount FROM public.payments ORDER BY payment_id;
UPDATE public.payments SET amount = amount + 1 WHERE payment_id = 1;
*/
