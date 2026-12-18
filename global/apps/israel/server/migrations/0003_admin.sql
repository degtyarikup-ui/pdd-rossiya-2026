CREATE TABLE il_admin_sessions (key TEXT PRIMARY KEY, version TEXT NOT NULL, created INTEGER NOT NULL, seen INTEGER NOT NULL);
CREATE TABLE il_config (name TEXT PRIMARY KEY, data TEXT NOT NULL CHECK(json_valid(data)), updated INTEGER NOT NULL);
CREATE TABLE il_work (id TEXT PRIMARY KEY, section TEXT NOT NULL, title TEXT NOT NULL, detail TEXT NOT NULL, state TEXT NOT NULL, updated INTEGER NOT NULL, visits INTEGER DEFAULT 0);
CREATE INDEX il_work_by_section ON il_work(section,updated);
CREATE TABLE il_ai (day TEXT NOT NULL, subject TEXT NOT NULL, calls INTEGER NOT NULL, PRIMARY KEY(day,subject));
CREATE TABLE il_promos (code TEXT PRIMARY KEY, days INTEGER NOT NULL, quota INTEGER NOT NULL, enabled INTEGER NOT NULL DEFAULT 1, created INTEGER NOT NULL);
CREATE TABLE il_redemptions (code TEXT NOT NULL REFERENCES il_promos(code), subject TEXT NOT NULL, account TEXT REFERENCES il_accounts(id) ON DELETE SET NULL, created INTEGER NOT NULL, PRIMARY KEY(code,subject));
CREATE TRIGGER il_promo_bonus AFTER INSERT ON il_redemptions BEGIN
  UPDATE il_accounts SET premium_until=max(coalesce(premium_until,0),new.created)+(SELECT days FROM il_promos WHERE code=new.code)*86400000 WHERE id=new.account;
END;
CREATE TRIGGER il_no_ref_collision BEFORE INSERT ON il_referrals WHEN EXISTS(SELECT 1 FROM il_promos WHERE code=new.code) BEGIN SELECT RAISE(ABORT,'reserved'); END;
CREATE TABLE il_grants (id TEXT PRIMARY KEY, account TEXT REFERENCES il_accounts(id) ON DELETE SET NULL, days INTEGER NOT NULL, created INTEGER NOT NULL);
CREATE TRIGGER il_manual_bonus AFTER INSERT ON il_grants BEGIN
  UPDATE il_accounts SET premium_until=max(coalesce(premium_until,0),new.created)+new.days*86400000 WHERE id=new.account;
END;
ALTER TABLE il_reports ADD COLUMN done INTEGER DEFAULT 0;
ALTER TABLE il_broadcasts ADD COLUMN sent INTEGER;
ALTER TABLE il_accounts ADD COLUMN platform TEXT;
CREATE INDEX il_messages_recent ON il_messages(ts);
CREATE INDEX il_installs_created ON il_installs(created);
CREATE INDEX il_accounts_created ON il_accounts(created);
CREATE INDEX il_events_scope ON il_events(type,created);
CREATE INDEX il_broadcasts_end ON il_broadcasts(end_ms);
CREATE TABLE il_store (receipt TEXT PRIMARY KEY, subject TEXT NOT NULL, store TEXT NOT NULL, product TEXT NOT NULL, expires INTEGER NOT NULL, created INTEGER NOT NULL);
CREATE INDEX il_store_subject ON il_store(subject,expires);
