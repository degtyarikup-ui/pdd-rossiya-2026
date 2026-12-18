CREATE TABLE il_installs (
  device TEXT PRIMARY KEY, kind TEXT NOT NULL, platform TEXT, version TEXT, locale TEXT,
  created INTEGER NOT NULL
);
CREATE TABLE il_events (
  device TEXT NOT NULL, type TEXT NOT NULL, event_id TEXT NOT NULL,
  data TEXT NOT NULL, created INTEGER NOT NULL,
  PRIMARY KEY (device, type, event_id)
);
CREATE INDEX il_events_time ON il_events(created);
CREATE TABLE il_reports (
  id TEXT PRIMARY KEY, question TEXT NOT NULL, category TEXT, message TEXT NOT NULL,
  language TEXT, version TEXT, created INTEGER NOT NULL
);
CREATE TABLE il_messages (
  id TEXT PRIMARY KEY, client TEXT NOT NULL, sender TEXT NOT NULL CHECK(sender IN ('user','support')),
  text TEXT NOT NULL, language TEXT, mime TEXT, ts INTEGER NOT NULL,
  kind TEXT
);
CREATE INDEX il_chat ON il_messages(client,ts);
CREATE TABLE il_broadcasts (
  id TEXT PRIMARY KEY, language TEXT NOT NULL, payload TEXT NOT NULL CHECK(json_valid(payload)),
  start_ms INTEGER NOT NULL, end_ms INTEGER NOT NULL
);
CREATE TABLE il_releases (
  platform TEXT PRIMARY KEY, payload TEXT NOT NULL CHECK(json_valid(payload))
);
CREATE TABLE il_accounts (
  id TEXT PRIMARY KEY, profile TEXT NOT NULL, created INTEGER NOT NULL,
  premium_until INTEGER, revision INTEGER NOT NULL DEFAULT 0, snapshot BLOB
);
CREATE TABLE il_sessions (
  digest TEXT PRIMARY KEY, account TEXT NOT NULL REFERENCES il_accounts(id) ON DELETE CASCADE,
  expires INTEGER NOT NULL
);
CREATE INDEX il_sessions_account ON il_sessions(account);
CREATE INDEX il_sessions_expiry ON il_sessions(expires);
CREATE TABLE il_images (
  message TEXT NOT NULL REFERENCES il_messages(id) ON DELETE CASCADE,
  part INTEGER NOT NULL, bytes BLOB NOT NULL, PRIMARY KEY (message, part)
);
