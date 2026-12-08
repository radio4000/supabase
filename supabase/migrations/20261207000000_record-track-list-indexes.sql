-- Indexes for newest-first track lists (r4 track list). Production has the two
-- created_at ones already (recorded under their names, a no-op there); the
-- updated_at one is new.
create index if not exists "tracks_created_at_idx" on "public"."tracks" ("created_at");
create index if not exists "channel_track_created_at_idx" on "public"."channel_track" ("created_at");
create index if not exists "tracks_updated_at_idx" on "public"."tracks" ("updated_at");
