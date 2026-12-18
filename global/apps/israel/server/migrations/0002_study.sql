ALTER TABLE il_accounts ADD COLUMN league INTEGER NOT NULL DEFAULT 1;
ALTER TABLE il_accounts ADD COLUMN award TEXT;
CREATE TABLE il_scores (
  period TEXT NOT NULL, account TEXT NOT NULL REFERENCES il_accounts(id) ON DELETE CASCADE,
  league INTEGER NOT NULL, points INTEGER NOT NULL, PRIMARY KEY(period,account)
);
CREATE INDEX il_standings ON il_scores(period,league,points DESC);
CREATE INDEX il_score_history ON il_scores(account,period);
-- Only the successful revision update can award points.
CREATE TRIGGER il_credit AFTER UPDATE OF award ON il_accounts
WHEN json_extract(new.award,'$.points') > 0 BEGIN
  INSERT INTO il_scores(period,account,league,points)
  VALUES(json_extract(new.award,'$.week'),new.id,new.league,json_extract(new.award,'$.points')),
        (json_extract(new.award,'$.season'),new.id,0,json_extract(new.award,'$.points'))
  ON CONFLICT(period,account) DO UPDATE SET points=points+excluded.points;
END;
CREATE TABLE il_referrals (
  code TEXT NOT NULL UNIQUE, owner TEXT PRIMARY KEY REFERENCES il_accounts(id) ON DELETE CASCADE
);
CREATE TABLE il_invites (
  friend TEXT PRIMARY KEY REFERENCES il_accounts(id) ON DELETE CASCADE,
  inviter TEXT REFERENCES il_accounts(id) ON DELETE SET NULL, code TEXT NOT NULL, created INTEGER NOT NULL
);
CREATE INDEX il_inviter ON il_invites(inviter);
CREATE TRIGGER il_reward AFTER INSERT ON il_invites BEGIN
  UPDATE il_accounts SET premium_until=max(coalesce(premium_until,0),new.created)+172800000
    WHERE id IN (new.friend,new.inviter);
END;
ALTER TABLE il_accounts ADD COLUMN last_week TEXT;
ALTER TABLE il_accounts ADD COLUMN pending TEXT;
CREATE TABLE il_claimed (
  subject_hash TEXT PRIMARY KEY
);
