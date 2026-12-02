-- Run after Parts 5 and 6. Run statements individually to view each result.

-- Server version and connection
SELECT version() AS postgresql_version;
SELECT current_user AS current_user;
SELECT current_database() AS database_name;

-- Project role properties
SELECT
    rolname AS role_name,
    rolcanlogin AS login,
    rolinherit AS inherit,
    rolsuper AS superuser,
    rolcreatedb AS create_db,
    rolcreaterole AS create_role,
    rolreplication AS replication,
    rolbypassrls AS bypass_rls,
    rolconnlimit AS conn_limit
FROM pg_catalog.pg_roles
WHERE rolname IN (
    'taxi_drivers', 'taxi_dispatchers',
    'taxi_driver_1', 'taxi_driver_2',
    'taxi_dispatcher_1', 'taxi_dispatcher_2'
)
ORDER BY rolcanlogin, rolname;

-- Role memberships
SELECT
    member.rolname AS member_role,
    group_role.rolname AS group_role,
    membership.admin_option,
    pg_has_role(member.oid, group_role.oid, 'USAGE') AS inherits_privileges
FROM pg_catalog.pg_auth_members AS membership
JOIN pg_catalog.pg_roles AS member ON member.oid = membership.member
JOIN pg_catalog.pg_roles AS group_role ON group_role.oid = membership.roleid
WHERE group_role.rolname IN ('taxi_drivers', 'taxi_dispatchers')
ORDER BY group_role.rolname, member.rolname;

-- Effective database and schema access
SELECT
    r.rolname AS role_name,
    has_database_privilege(r.oid, current_database(), 'CONNECT') AS
        db_connect,
    has_database_privilege(r.oid, current_database(), 'TEMP') AS db_temp,
    has_schema_privilege(r.oid, 'public', 'USAGE') AS schema_usage,
    has_schema_privilege(r.oid, 'public', 'CREATE') AS schema_create
FROM pg_catalog.pg_roles AS r
WHERE r.rolname IN (
    'taxi_drivers', 'taxi_dispatchers',
    'taxi_driver_1', 'taxi_driver_2',
    'taxi_dispatcher_1', 'taxi_dispatcher_2'
)
ORDER BY r.rolcanlogin, r.rolname;

-- Table grants
WITH table_grants AS (
    SELECT c.relname AS table_name, r.rolname AS role_name,
           string_agg(a.privilege_type, ', ' ORDER BY a.privilege_type) AS
               privileges
    FROM pg_catalog.pg_class AS c
    JOIN pg_catalog.pg_namespace AS n ON n.oid = c.relnamespace
    CROSS JOIN LATERAL aclexplode(c.relacl) AS a
    JOIN pg_catalog.pg_roles AS r ON r.oid = a.grantee
    WHERE n.nspname = 'public'
      AND c.relkind IN ('r', 'p', 'f')
      AND r.rolname IN ('taxi_drivers', 'taxi_dispatchers')
    GROUP BY c.relname, r.rolname
)
SELECT
    table_name,
    max(privileges) FILTER (WHERE role_name = 'taxi_drivers') AS drivers,
    max(privileges) FILTER (WHERE role_name = 'taxi_dispatchers') AS
        dispatchers
FROM table_grants
GROUP BY table_name
ORDER BY table_name;

-- Sequence privileges
SELECT
    c.relname AS sequence_name,
    has_sequence_privilege('taxi_drivers', c.oid, 'USAGE') AS drivers_usage,
    has_sequence_privilege('taxi_dispatchers', c.oid, 'USAGE') AS
        dispatchers_usage
FROM pg_catalog.pg_class AS c
JOIN pg_catalog.pg_namespace AS n ON n.oid = c.relnamespace
WHERE n.nspname = 'public' AND c.relkind = 'S'
ORDER BY c.relname;

-- Project tables
SELECT n.nspname AS table_schema, c.relname AS table_name
FROM pg_catalog.pg_class AS c
JOIN pg_catalog.pg_namespace AS n ON n.oid = c.relnamespace
WHERE c.relkind IN ('r', 'p', 'f')
  AND n.nspname <> 'information_schema'
  AND n.nspname !~ '^pg_'
ORDER BY n.nspname, c.relname;

-- Required columns
SELECT c.relname AS table_name,
       count(*) AS not_null_count,
       string_agg(quote_ident(a.attname), ', ' ORDER BY a.attnum) AS
           not_null_columns
FROM pg_catalog.pg_attribute AS a
JOIN pg_catalog.pg_class AS c ON c.oid = a.attrelid
JOIN pg_catalog.pg_namespace AS n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relkind IN ('r', 'p', 'f')
  AND a.attnum > 0
  AND NOT a.attisdropped
  AND a.attnotnull
GROUP BY c.relname
ORDER BY c.relname;

-- Table constraints
SELECT c.relname AS table_name,
       con.conname AS constraint_name,
       pg_get_constraintdef(con.oid, true) AS definition
FROM pg_catalog.pg_constraint AS con
JOIN pg_catalog.pg_class AS c ON c.oid = con.conrelid
JOIN pg_catalog.pg_namespace AS n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relkind IN ('r', 'p', 'f')
  AND con.contype <> 'n'
ORDER BY c.relname, con.contype, con.conname;
