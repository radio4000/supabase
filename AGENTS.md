Schema and migrations for Radio4000's Supabase project (`r4`). The README and `docs/` cover setup and how to write a migration.

## What is in production

An agent's shell has no database access: no service key and no management token, so `supabase db query` and the like fail. Answer schema questions from the files, and say the live catalog was not checked.

- `supabase/migrations/*.sql` on `main`, applied in filename order, is the intended schema. Later files drop and recreate what earlier ones made, so take the newest definition: `grep -n -i 'policy' supabase/migrations/*.sql`. A migration merged in the last days may not be applied yet.
- `backups/*_schema.sql` are dated dumps of production, good for cross-checking.

Never run anything that writes to the linked project (`supabase db push`, `supabase db reset --linked`).
