-- Keep paid entitlements independent of referral, promo and manual grants.
CREATE TABLE il_receipt_checks (
  receipt TEXT PRIMARY KEY REFERENCES il_store(receipt) ON DELETE CASCADE,
  account TEXT NOT NULL REFERENCES il_accounts(id) ON DELETE CASCADE,
  proof TEXT NOT NULL,
  mode TEXT NOT NULL CHECK(mode IN ('test','production')),
  checked INTEGER NOT NULL,
  due INTEGER NOT NULL
);
CREATE INDEX il_checks_due ON il_receipt_checks(mode,due);
CREATE INDEX il_checks_account ON il_receipt_checks(account);
CREATE VIEW il_entitlements AS
  SELECT a.id, a.profile, a.created, a.revision,
    max(coalesce(a.premium_until,0),coalesce((
      SELECT max(s.expires) FROM il_receipt_checks c JOIN il_store s USING(receipt)
      WHERE c.account=a.id
    ),0)) AS premium_until
  FROM il_accounts a;
