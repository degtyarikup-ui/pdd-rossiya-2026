import {digest,hex,json,requireThat} from './http.js';

export async function referral(db,id) {
  await db.prepare('INSERT OR IGNORE INTO il_referrals(owner,code) VALUES(?,?)')
    .bind(id,hex(crypto.getRandomValues(new Uint8Array(6))).toUpperCase()).run();
  const result = await db.prepare(`
    SELECT code,(SELECT count(*) FROM il_invites WHERE inviter=owner) AS invitedCount,
    (SELECT code FROM il_invites WHERE friend=owner) AS referralCodeUsed
    FROM il_referrals WHERE owner=?`).bind(id).first();
  return json({ok:true,...result,rewardDays:2*result.invitedCount,hasUsedReferral:!!result.referralCodeUsed,
    friendBonusDays:2,inviterBonusDays:2});
}

export async function claim(db,id,code) {
  requireThat(typeof code==='string' && /^[A-Z0-9]{3,32}$/.test(code),400,'invalid_code');
  const now = Date.now();
  const hash = await digest('il-claim:'+id);
  // No retry or simultaneous request may extend either grant twice.
  const [insert,receipt] = await db.batch([
    db.prepare(`INSERT OR IGNORE INTO il_invites(friend,inviter,code,created)
      SELECT f.id,i.id,r.code,? FROM il_accounts f, il_accounts i JOIN il_referrals r ON i.id=r.owner
      WHERE f.id=? AND r.code=? AND i.created<f.created AND f.created>=?
      AND lower(json_extract(f.profile,'$.email')) != lower(json_extract(i.profile,'$.email'))
      AND NOT EXISTS(SELECT 1 FROM il_claimed WHERE subject_hash=?)`)
      .bind(now,id,code,now-7*86400000,hash),
    db.prepare(`SELECT a.premium_until,invite.code AS used,r.owner AS inviter
      FROM il_accounts a LEFT JOIN il_invites invite ON a.id=invite.friend
      LEFT JOIN il_referrals r ON r.code=? WHERE a.id=?`).bind(code,id),
    db.prepare('INSERT OR IGNORE INTO il_claimed SELECT ? FROM il_invites WHERE friend=?').bind(hash,id),
  ]);
  const row = receipt.results[0];
  requireThat(row,401);
  requireThat(!row.used || row.used===code,400,'already_claimed');
  requireThat(row.used || row.inviter,404,'code_not_found');
  requireThat(row.inviter!==id,400,'cannot_refer_self');
  requireThat(row.used,400,'referral_ineligible');
  return json({ok:true,kind:'referral',daysAdded:2,alreadyApplied:!insert.meta.changes,
    premiumSource:'referral',isPremium:row.premium_until>now,premiumExpiresAt:new Date(row.premium_until).toISOString()});
}
