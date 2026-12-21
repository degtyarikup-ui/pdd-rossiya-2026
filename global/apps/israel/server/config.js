import { digest, requireThat, json } from './http.js';

export function billingMode(env, store) {
  const override = store === 'appstore' ? env.IL_APPSTORE_MODE : env.IL_PLAY_MODE;
  const mode = override ?? env.IL_BILLING_MODE;
  return ['test', 'production'].includes(mode) ? mode : 'off';
}

export const defaults = {
  ai: { enabled: true, guest: 3, premium: 50, cap: 120 },
  paywall: {
    revision: 0,
    standard: { enabled: true, label: '', action: 'plans' },
    lava: { enabled: false, label: '', action: 'plans' },
  },
  offers: {
    plans: [
      { productId: 'online.pdddrive.israel.sub.month', months: 1 },
      { productId: 'online.pdddrive.israel.sub.6months', months: 6 },
    ],
    // Older free clients expect these two maps when reading catalog v1.
    storeTrials: { appstore: false, googleplay: false },
    nativeQuarter: { appstore: 'legacy', googleplay: 'legacy' },
  },
  notices: { popupEnabled: true, streakEnabled: true, pushEnabled: false },
};
export async function setting(db, name) {
  const row = await db.prepare('SELECT data FROM il_config WHERE name=?').bind(name).first();
  return row ? JSON.parse(row.data) : defaults[name];
}
export async function save(db, name, data) {
  await db
    .prepare('INSERT OR REPLACE INTO il_config VALUES(?,?,?)')
    .bind(name, JSON.stringify(data), Date.now())
    .run();
}
export async function promotion(db, id, code) {
  if (typeof code !== 'string' || !/^[A-Z0-9]{3,32}$/.test(code)) return null;
  const promo = await db.prepare('SELECT * FROM il_promos WHERE code=?').bind(code).first();
  if (!promo) return null;
  const key = await digest('il-promo:' + id);
  const [insert, receipt] = await db.batch([
    db
      .prepare(
        'INSERT OR IGNORE INTO il_redemptions(code,subject,account,created) SELECT code,?,?,? FROM il_promos p WHERE code=? AND enabled=1 AND quota>(SELECT COUNT(*) FROM il_redemptions WHERE code=p.code)',
      )
      .bind(key, id, Date.now(), code),
    db
      .prepare(
        'SELECT premium_until FROM il_redemptions JOIN il_accounts ON account=id WHERE code=? AND subject=? AND id=?',
      )
      .bind(code, key, id),
  ]);
  const row = receipt.results[0];
  requireThat(row, 400, promo.enabled ? 'promo_exhausted' : 'promo_inactive');
  return json({
    ok: true,
    kind: 'promotion',
    daysAdded: promo.days,
    alreadyApplied: !insert.meta.changes,
    isPremium: row.premium_until > Date.now(),
    premiumExpiresAt: new Date(row.premium_until).toISOString(),
    premiumSource: 'admin_grant',
  });
}
