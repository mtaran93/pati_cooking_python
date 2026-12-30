# Pati Cooking

Run these commands from the project root with Docker Compose v2 or newer.
Local development uses the project name `pati-cooking`. Production uses
`pati-cooking-production` and a separate PostgreSQL volume.

## First setup for an empty database

In a fresh checkout, create the non-secret settings and generate three random
passwords with OpenSSL. Run this once per environment.

```sh
install -m 600 .env.example .env
sh database/init-secrets.sh
```

Keep `.env` and `.secrets/` out of Git. Keep the directory at mode `0700`.
Compose mounts individual files read-only into containers with different user
IDs. The directory protects their contents on the host. Store an encrypted
backup of the credentials separately. Use separate credentials in production.

PostgreSQL runs `database/init.sql` once when it initializes an empty volume.
The administrator owns the database. The `pati_migrator` role owns migrations
and creates application tables in `public`. The API role can read and write
rows in those tables. It cannot change the schema or Alembic's version table.
The API and Alembic each receive only their own password at
`/run/secrets/db_password`. Use `database.database_url()` in the backend.

## Local development

```sh
docker compose -f docker-compose.local.yml up -d --build
docker compose -f docker-compose.local.yml ps -a
```

The local stack uses its own default Docker network. Open
[React](http://127.0.0.1:5173) or [FastAPI docs](http://127.0.0.1:8000/api/docs).
[Vite forwards API requests](http://127.0.0.1:5173/api/health) to
`http://api:8000`. Host database clients can use `127.0.0.1:5433`.
Containers connect to `postgres:5432`.

Vite and Uvicorn reload when source files change. Docker volumes hold
`node_modules` and `.venv`. After changing the frontend lockfile, refresh
the dependency volume with `docker compose -f docker-compose.local.yml exec frontend npm ci`.

```sh
docker compose -f docker-compose.local.yml exec frontend npm ls --depth=0
docker compose -f docker-compose.local.yml exec api uv pip list
docker compose -f docker-compose.local.yml run --rm migrate alembic revision -m "create recipes"
docker compose -f docker-compose.local.yml run --rm migrate
```

The migration service runs `alembic upgrade head` after PostgreSQL accepts
TCP connections. A successful migration exits with code 0 and lets the API
start. Stop the local stack with `docker compose -f docker-compose.local.yml down`
to keep the data.

## Production

Use a separate checkout with its own settings and secrets. Provision the
external `proxy` network on the production host and attach the HTTPS reverse
proxy. Restrict network membership to trusted services. Route `/api` and
`/api/*` to `pati-cooking-api:8000` without stripping the prefix. Route all
other requests to `pati-cooking-frontend:8080`.

```sh
docker compose -f docker-compose.yml up -d --build
docker compose -f docker-compose.yml ps -a
```

Review pinned image digests regularly and rebuild after updating them.
Before upgrades, save a database backup and verify that it restores in an
isolated database. For example, on the production host run the following.

```sh
umask 077
mkdir -p backups
docker compose -f docker-compose.yml exec -T postgres \
  sh -c 'pg_dump -U "$POSTGRES_USER" -d "$POSTGRES_DB" -Fc' \
  > "backups/pati-$(date -u +%Y%m%dT%H%M%SZ).dump"
```

Arrange recurring off-host backups and protect them separately from the server.

## Existing databases

Keep the original Compose project name to reuse an existing volume. Back up
the database first. For an older installation with one administrator account,
keep the original database name, move the old username to `DB_ADMIN_USERNAME`
and its password to `.secrets/db_admin`. Remove `DB_PASSWORD` from `.env`.
Choose a new `DB_USERNAME` and independent app and migrator passwords.
For an existing database with no application tables and no split roles yet,
run the following once using the appropriate Compose file.

```sh
docker compose -f docker-compose.local.yml up -d --wait postgres
docker compose -f docker-compose.local.yml exec -T postgres \
  sh -c 'psql -X -U "$POSTGRES_USER" -d "$POSTGRES_DB" -f /docker-entrypoint-initdb.d/01-roles.sql'
```

For databases with existing objects, review ownership and grants separately.
Default privileges apply only to future objects created by the migration role.
Changing a secret file alone does not rotate a stored PostgreSQL password.
