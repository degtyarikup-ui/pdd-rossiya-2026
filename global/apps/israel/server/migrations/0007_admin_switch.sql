-- The original session table and all existing logins remain unchanged.
CREATE TABLE il_admin_switch (
  ticket_hash TEXT PRIMARY KEY,
  source TEXT NOT NULL,
  version TEXT NOT NULL,
  issued INTEGER NOT NULL,
  source_expires INTEGER NOT NULL,
  session_key TEXT UNIQUE REFERENCES il_admin_sessions(key) ON DELETE CASCADE
);
CREATE INDEX il_admin_switch_source ON il_admin_switch(source);
-- Block reuse while logout propagates through the upstream session store.
CREATE TABLE il_admin_revoked (source TEXT PRIMARY KEY, until_ms INTEGER NOT NULL);
