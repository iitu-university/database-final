-- Run as a PostgreSQL administrator (for example, postgres).
-- Roles are shared within the cluster. Run this once, then apply 06_privileges.sql
-- in the project database and in any copy where you want the same access.
-- Use pgAdmin's Login/Group Roles -> Properties to set local passwords
-- if you want to connect directly as the four demo users.

BEGIN;

CREATE ROLE taxi_drivers NOLOGIN INHERIT;
CREATE ROLE taxi_dispatchers NOLOGIN INHERIT;

CREATE ROLE taxi_driver_1 LOGIN INHERIT CONNECTION LIMIT 3;
CREATE ROLE taxi_driver_2 LOGIN INHERIT CONNECTION LIMIT 3;
CREATE ROLE taxi_dispatcher_1 LOGIN INHERIT CONNECTION LIMIT 5;
CREATE ROLE taxi_dispatcher_2 LOGIN INHERIT CONNECTION LIMIT 5;

GRANT taxi_drivers TO taxi_driver_1, taxi_driver_2;
GRANT taxi_dispatchers TO taxi_dispatcher_1, taxi_dispatcher_2;

COMMIT;
