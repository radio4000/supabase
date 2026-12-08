-- Production has these two indexes, but no migration made them. Recorded under
-- their production names, so applying this there changes nothing. They let
-- "newest tracks first" reads (r4 track list) stop after the limit.
create index if not exists "tracks_created_at_idx" on "public"."tracks" ("created_at");
create index if not exists "channel_track_created_at_idx" on "public"."channel_track" ("created_at");
create index if not exists "tracks_updated_at_idx" on "public"."tracks" ("updated_at");
