\set ON_ERROR_STOP on
\getenv app_user DB_USERNAME

BEGIN;
CREATE ROLE :"app_user" LOGIN;
CREATE ROLE pati_migrator LOGIN;

-- Keep the passwords out of SQL sent by the client and out of psql output.
SELECT set_config('pati.app_user', :'app_user', true);
DO $$
BEGIN
    EXECUTE format('ALTER ROLE %I PASSWORD %L', current_setting('pati.app_user'),
        rtrim(pg_read_file('/run/secrets/db_app'), E'\r\n'));
    EXECUTE format('ALTER ROLE pati_migrator PASSWORD %L',
        rtrim(pg_read_file('/run/secrets/db_migrator'), E'\r\n'));
END $$;

REVOKE ALL ON DATABASE :"DBNAME" FROM PUBLIC;
GRANT CONNECT ON DATABASE :"DBNAME" TO :"app_user", pati_migrator;
REVOKE CREATE ON SCHEMA public FROM PUBLIC;
GRANT USAGE, CREATE ON SCHEMA public TO pati_migrator;
GRANT USAGE ON SCHEMA public TO :"app_user";

-- Keep Alembic's version table outside the application's writable schema.
CREATE SCHEMA migration AUTHORIZATION pati_migrator;
ALTER DEFAULT PRIVILEGES FOR ROLE pati_migrator IN SCHEMA public
    GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO :"app_user";
ALTER DEFAULT PRIVILEGES FOR ROLE pati_migrator IN SCHEMA public
    GRANT USAGE ON SEQUENCES TO :"app_user";
COMMIT;
