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

`scripts/local-copy.sh` fills a local Postgres 17 (with PostGIS) with production's `public` schema and only the rows the anon key can read; nothing from `auth`. Connect to production with a login that has anon's rights and no more, created once in the SQL editor: `create role r4_dump login password '…' in role anon; alter role r4_dump set default_transaction_read_only = on;`. Then run `PROD_DB_URL=… R4_RO_PASSWORD=… scripts/local-copy.sh` (session pooler URL, user `r4_dump.<project-ref>`) and query the `r4` database as `r4_ro`, which is read-only and sees what anon sees.
