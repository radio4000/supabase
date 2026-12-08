# Backup & Restore

## Backup

Run `./scripts/backup-production-database.sh` to create backups.

This creates timestamped files in `./backups/`:
- `_roles.sql` - database roles
- `_schema.sql` - database structure (tables, views, functions, RLS)
- `_data.sql` - all data (includes both `public.*` and `auth.*` tables)

## Restore

To restore to a new Supabase project:

1. Create a new project and get the connection string from the Connect button
2. Enable any extensions/webhooks used in the old project
3. Run:

```bash
psql \
  --single-transaction \
  --variable ON_ERROR_STOP=1 \
  --file backups/backup_TIMESTAMP_roles.sql \
  --file backups/backup_TIMESTAMP_schema.sql \
  --command 'SET session_replication_role = replica' \
  --file backups/backup_TIMESTAMP_data.sql \
  --dbname "CONNECTION_STRING"
```

Note: If you created custom roles with passwords, you'll need to manually set their passwords in the new project.

Note: If you get permission errors about `supabase_admin`, comment out those lines in the schema file.

See the official Supabase docs for more details:
https://supabase.com/docs/guides/platform/migrating-within-supabase/backup-restore#restore-backup-using-cli

## Local read-only copy

On r4box, `scripts/local-copy.sh` replaces a local Postgres 17 + PostGIS (unpacked under `~/.local/share/r4-local-db`, no root) with production's `public` schema and the rows the anon key can read; nothing from `auth`. It reads production's URL from `~/.config/r4-local-db/prod.url` (chmod 600), for a login that can only read what anon reads (`create role r4_dump login password '…' in role anon; alter role r4_dump set default_transaction_read_only = on;`) and writes `pgro.url` beside it for the read-only `r4_ro` role: `PGRO_URL_FILE=~/.config/r4-local-db/pgro.url PGRO_ALLOW_LOCAL_PLAINTEXT=1 pgro`.
