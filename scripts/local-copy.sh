#!/bin/bash
# Refresh the local read-only copy of production's public schema (docs/backup.md).
set -euo pipefail
d=~/.local/share/r4-local-db c=~/.config/r4-local-db t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
export PATH=$d/pg/usr/lib/postgresql/17/bin:$PATH LD_LIBRARY_PATH=$d/pg/usr/lib/x86_64-linux-gnu:$d/pg/lib/x86_64-linux-gnu
pg_ctl -D $d/data status >/dev/null || pg_ctl -D $d/data -l $d/server.log -w start
[ -s $c/pgro.url ] || (umask 077; echo "postgresql://r4_ro:$(openssl rand -hex 16)@127.0.0.1:54329/r4" > $c/pgro.url)
# public only, no auth; rows read as anon with RLS on, so only what the public API serves
pg_dump "$(cat $c/prod.url)" -Fc --schema-only --schema=public --no-owner --no-privileges -f $t/schema
pg_dump "$(cat $c/prod.url)" -Fc --data-only --schema=public --role=anon --enable-row-security -f $t/data
psql "host=$d/run port=54329 user=postgres dbname=postgres" -qX -v ON_ERROR_STOP=1 -v pw="$(sed -E 's/.*:(.*)@.*/\1/' $c/pgro.url)" <<'SQL'
select format('create role %I', r) from unnest('{anon,authenticated,service_role,r4_ro}'::text[]) r where r not in (select rolname from pg_roles) \gexec
alter role r4_ro login password :'pw'; alter role r4_ro set default_transaction_read_only = on; grant anon to r4_ro;
drop database if exists r4 with (force); create database r4; \c r4
drop schema public; create schema auth; create schema extensions; create extension postgis schema extensions; create extension moddatetime schema extensions;
create function auth.uid() returns uuid language sql as 'select null::uuid'; create function auth.role() returns text language sql as $$select 'anon'$$;
SQL
pg_restore -l $t/schema | grep -v 'FK CONSTRAINT' > $t/list # FKs point into auth or at rows RLS hides
pg_restore -h $d/run -p 54329 -U postgres -d r4 -e -L $t/list $t/schema && pg_restore -h $d/run -p 54329 -U postgres -d r4 -e --disable-triggers $t/data
psql "host=$d/run port=54329 user=postgres dbname=r4" -qX -c 'grant usage on schema public, extensions, auth to r4_ro; grant select on all tables in schema public to r4_ro; analyze'
