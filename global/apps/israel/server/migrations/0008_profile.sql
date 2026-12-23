-- Profile photos must never be returned in account listings or copied into learning snapshots.
CREATE TABLE il_profiles (
  account TEXT PRIMARY KEY REFERENCES il_accounts(id) ON DELETE CASCADE,
  revision INTEGER NOT NULL CHECK(revision >= 1),
  nickname TEXT,
  use_default INTEGER NOT NULL CHECK(use_default IN (0,1)),
  avatar_id TEXT UNIQUE,
  photo TEXT,
  CHECK ((avatar_id IS NULL) = (photo IS NULL)),
  CHECK (use_default = 0 OR avatar_id IS NULL)
);
