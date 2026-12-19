import { WorkerEntrypoint } from 'cloudflare:workers';
import { issueSwitch, revokeSwitch } from './admin_switch.js';
export { default } from './worker.js';

// Named binding only. The public fetch handler cannot call either method.
export class IsraelAdmin extends WorkerEntrypoint {
  issue(source, expires) { return issueSwitch(this.env, source, expires); }
  revoke(source) { return revokeSwitch(this.env, source); }
}
