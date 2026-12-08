#!/bin/bash
# Copy production's public schema, with only the rows the anon role can read,
# into a local Postgres 17 with PostGIS. See docs/backup.md.
#   PROD_DB_URL     connection string for a login with only anon's rights
#   R4_RO_PASSWORD  password for the local read-only role r4_ro
#   PGHOST, PGPORT, PGUSER  the local server, as a superuser (libpq defaults)
set -euo pipefail
: "${PROD_DB_URL:?set PROD_DB_URL}" "${R4_RO_PASSWORD:?set R4_RO_PASSWORD}"
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
# public only, nothing from auth; rows read as anon with RLS on, so only what the public API serves
pg_dump "$PROD_DB_URL" -Fc --schema-only --schema=public --no-owner --no-privileges -f "$t/schema"
pg_dump "$PROD_DB_URL" -Fc --data-only --schema=public --role=anon --enable-row-security -f "$t/data"
psql -d postgres -qX -v ON_ERROR_STOP=1 -v pw="$R4_RO_PASSWORD" <<'SQL'
select format('create role %I', r) from unnest('{anon,authenticated,service_role,r4_ro}'::text[]) r where r not in (select rolname from pg_roles) \gexec
alter role r4_ro login password :'pw'; alter role r4_ro set default_transaction_read_only = on; grant anon to r4_ro;
drop database if exists r4 with (force); create database r4; \c r4
drop schema public; create schema auth; create schema extensions; create extension postgis schema extensions; create extension moddatetime schema extensions;
create function auth.uid() returns uuid language sql as 'select null::uuid'; create function auth.role() returns text language sql as $$select 'anon'$$;
SQL
pg_restore -l "$t/schema" | grep -v 'FK CONSTRAINT' > "$t/list" # FKs point into auth or at rows RLS hides
pg_restore -d r4 -e -L "$t/list" "$t/schema" && pg_restore -d r4 -e --disable-triggers "$t/data"
psql -d r4 -qX -c 'grant usage on schema public, extensions, auth to r4_ro; grant select on all tables in schema public to r4_ro; analyze'
