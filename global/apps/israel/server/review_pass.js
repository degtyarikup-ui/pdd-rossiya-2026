import { CompactEncrypt, compactDecrypt } from 'jose';

// An App Review purchase must never write a receipt, grant or sales event in
// production. Only the device holding this login can present the sealed proof.
function key(env) {
  return Uint8Array.from(env.IL_RECEIPT_KEY.match(/../g), v => parseInt(v,16));
}

export function sealReviewPass(env, user, state) {
  const payload = JSON.stringify({...state, session:user.hash});
  return new CompactEncrypt(new TextEncoder().encode(payload))
    .setProtectedHeader({alg:'dir',enc:'A256GCM',typ:'il-apple-sandbox'})
    .encrypt(key(env));
}

export async function openReviewPass(request, env, user) {
  const token = request.headers.get('x-il-apple-sandbox');
  if (!token || token.length > 1024 || !user || !env.IL_APPSTORE ||
      (env.IL_APPSTORE_MODE ?? env.IL_BILLING_MODE) !== 'production') return null;
  try {
    const {plaintext,protectedHeader} = await compactDecrypt(token, key(env), {
      keyManagementAlgorithms:['dir'], contentEncryptionAlgorithms:['A256GCM'],
    });
    if (protectedHeader.typ !== 'il-apple-sandbox') return null;
    const state = JSON.parse(new TextDecoder().decode(plaintext));
    // Allow status to recheck a recent renewal, but never extend access locally.
    if (state.session === user.hash && state.expires + 86400000 > Date.now()) return state;
  } catch { /* An invalid or old pass cannot affect a real subscription. */ }
  return null;
}
