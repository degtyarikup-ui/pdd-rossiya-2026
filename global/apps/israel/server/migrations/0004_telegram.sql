-- The transactional outbox only contains routing data. No tokens or user text.
CREATE TABLE il_tg_queue (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  kind TEXT NOT NULL, ref TEXT, created INTEGER NOT NULL,
  attempts INTEGER NOT NULL DEFAULT 0, due INTEGER NOT NULL DEFAULT 0,
  delivered INTEGER, repeats INTEGER NOT NULL DEFAULT 1, bucket TEXT UNIQUE
);
CREATE INDEX il_tg_pending ON il_tg_queue(due, id) WHERE delivered IS NULL;
CREATE INDEX il_tg_created ON il_tg_queue(created);
CREATE TABLE il_tg_lock (id INTEGER PRIMARY KEY, lease TEXT, until_ms INTEGER NOT NULL);
INSERT INTO il_tg_lock VALUES(1,NULL,0);
CREATE TABLE il_tg_threads (
  client TEXT PRIMARY KEY, topic INTEGER UNIQUE NOT NULL, chat INTEGER NOT NULL,
  closed INTEGER NOT NULL DEFAULT 0
);

CREATE TRIGGER il_tg_report AFTER INSERT ON il_reports BEGIN
  INSERT INTO il_tg_queue(kind,ref,created) VALUES('report',NEW.id,NEW.created);
END;
CREATE TRIGGER il_tg_support AFTER INSERT ON il_messages BEGIN
  INSERT INTO il_tg_queue(kind,ref,created) VALUES('support',NEW.id,NEW.ts);
END;
CREATE TRIGGER il_tg_forget AFTER DELETE ON il_messages BEGIN
  DELETE FROM il_tg_threads WHERE client=OLD.client AND NOT EXISTS (SELECT 1 FROM il_messages WHERE client=OLD.client);
END;
CREATE TRIGGER il_tg_store AFTER INSERT ON il_store BEGIN
  INSERT INTO il_tg_queue(kind,ref,created) VALUES('purchase',NEW.store||'/'||NEW.product,NEW.created);
END;
CREATE TRIGGER il_tg_renew AFTER UPDATE OF expires ON il_store WHEN NEW.expires>OLD.expires BEGIN
  INSERT INTO il_tg_queue(kind,ref,created) VALUES('renew',NEW.store||'/'||NEW.product,unixepoch()*1000);
END;
CREATE TRIGGER il_tg_grant AFTER INSERT ON il_grants BEGIN
  INSERT INTO il_tg_queue(kind,ref,created) VALUES('grant',NEW.days,NEW.created);
END;
CREATE TRIGGER il_tg_promo AFTER INSERT ON il_redemptions BEGIN
  INSERT INTO il_tg_queue(kind,ref,created) SELECT 'promo',days,NEW.created FROM il_promos WHERE code=NEW.code;
END;
CREATE TRIGGER il_tg_referral AFTER INSERT ON il_invites BEGIN
  INSERT INTO il_tg_queue(kind,created) VALUES('referral',NEW.created);
END;
CREATE TRIGGER il_tg_content AFTER INSERT ON il_work WHEN NEW.section='publications' BEGIN
  INSERT INTO il_tg_queue(kind,ref,created) VALUES('content',NEW.state,NEW.updated);
END;
CREATE TRIGGER il_tg_state AFTER UPDATE OF state ON il_work WHEN NEW.section='publications' AND NEW.state<>OLD.state BEGIN
  INSERT INTO il_tg_queue(kind,ref,created) VALUES('content',NEW.state,NEW.updated);
END;
CREATE TRIGGER il_tg_notice AFTER INSERT ON il_broadcasts BEGIN
  INSERT INTO il_tg_queue(kind,created) VALUES('notice',NEW.start_ms);
END;
CREATE TRIGGER il_tg_push AFTER UPDATE OF sent ON il_broadcasts WHEN NEW.sent>0 AND coalesce(OLD.sent,0)<=0 BEGIN
  INSERT INTO il_tg_queue(kind,created) VALUES('push',NEW.sent);
END;

-- Count each accepted diagnostic once, including retries from the mobile client.
CREATE TRIGGER il_tg_diagnostic AFTER INSERT ON il_events WHEN NEW.type='diagnostics' BEGIN
  INSERT INTO il_tg_queue(kind,ref,created,bucket)
    SELECT 'error',code,NEW.created,'err/'||(NEW.created/600000)||'/'||code
    FROM (SELECT json_array(
      json_extract(NEW.data,'$.category'),json_extract(NEW.data,'$.operation'),
      json_extract(NEW.data,'$.code'),json_extract(NEW.data,'$.provider'),
      json_extract(NEW.data,'$.appVersion'),json_extract(NEW.data,'$.platform')
    ) AS code) WHERE true
    ON CONFLICT(bucket) DO UPDATE SET repeats=repeats+1;
END;

-- Shared Cloudflare invoices must not be attributed to a single country.
CREATE TABLE il_expenses (
  id TEXT PRIMARY KEY, title TEXT NOT NULL, minor INTEGER NOT NULL CHECK(minor>0),
  currency TEXT NOT NULL CHECK(currency IN ('ILS','USD','EUR')), created INTEGER NOT NULL
);
CREATE TRIGGER il_tg_expense AFTER INSERT ON il_expenses BEGIN
  INSERT INTO il_tg_queue(kind,ref,created) VALUES('expense',NEW.id,NEW.created);
END;
