import { CompactEncrypt, compactDecrypt } from 'jose';
import { billingMode } from './config.js';

// A test purchase must never write a receipt, grant or sales event in
// production. Only the device holding this login can present the sealed proof.
function key(env) {
  return Uint8Array.from(env.IL_RECEIPT_KEY.match(/../g), v => parseInt(v,16));
}

export function sealReviewPass(env, user, state) {
  const payload = JSON.stringify({...state, session:user.hash});
  const typ = state.store === 'googleplay' ? 'il-play-sandbox' : 'il-apple-sandbox';
  return new CompactEncrypt(new TextEncoder().encode(payload))
    .setProtectedHeader({alg:'dir',enc:'A256GCM',typ})
    .encrypt(key(env));
}

export async function openReviewPass(request, env, user) {
  const play = request.headers.has('x-il-play-sandbox');
  const store = play ? 'googleplay' : 'appstore';
  const typ = play ? 'il-play-sandbox' : 'il-apple-sandbox';
  const token = request.headers.get('x-' + typ);
  if (!token || token.length > (play ? 6400 : 1024) || !user ||
      !(play ? env.IL_PLAY : env.IL_APPSTORE) || billingMode(env, store) !== 'production') return null;
  try {
    const {plaintext,protectedHeader} = await compactDecrypt(token, key(env), {
      keyManagementAlgorithms:['dir'], contentEncryptionAlgorithms:['A256GCM'],
    });
    if (protectedHeader.typ !== typ) return null;
    const state = JSON.parse(new TextDecoder().decode(plaintext));
    // Allow status to recheck a recent renewal, but never extend access locally.
    if (state.session === user.hash && state.expires + 86400000 > Date.now()) return {...state, store, token};
  } catch { /* An invalid or old pass cannot affect a real subscription. */ }
  return null;
}
