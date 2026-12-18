// For the existing Russian production service only. Never print binding data.
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { resolve } from 'node:path';

export function checkRelease({ head, main, dirty, active, tag, contains }) {
  if (dirty || !/^[a-f0-9]{40}$/.test(head) || main !== head)
    throw Error('Публикуйте из чистой копии текущего origin/main.');
  if (active.length !== 1 || active[0].percentage !== 100)
    throw Error('Уже идёт переключение трафика. Сверьте активные версии.');
  const sha = /^ru-([a-f0-9]{8,40})$/.exec(tag)?.[1];
  if (!sha || !contains(sha))
    throw Error('Действующая сборка не подтверждена в истории main. Сравните её исходники до выпуска.');
  return 'ru-' + head.slice(0, 12);
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const args = process.argv.slice(2);
  if (args.length !== 1 || !['--check', '--deploy'].includes(args[0])) throw Error('Use --check or --deploy');
  const dir = fileURLToPath(new URL('.', import.meta.url));
  const root = resolve(dir, '../../../..');
  const git = (...argv) => execFileSync('git', argv, { cwd: root, encoding: 'utf8' }).trim();
  const wr = process.env.WRANGLER_BIN ? [process.env.WRANGLER_BIN] : ['npx', '--yes', 'wrangler@4'];
  const query = (...argv) => JSON.parse(execFileSync(wr[0], [...wr.slice(1), ...argv, '--json'], {
    cwd: dir, encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'],
  }));
  const active = query('deployments', 'status').versions.filter(v => v.percentage > 0);
  const live = active.length === 1 && query('versions', 'view', active[0].version_id);
  const tag = checkRelease({
    head: git('rev-parse', 'HEAD'),
    main: git('ls-remote', '--exit-code', 'origin', 'refs/heads/main').split(/\s/)[0],
    dirty: git('status', '--porcelain', '--untracked-files=all', '--', 'apps/russia/server/install-notifier'),
    active, tag: live?.annotations?.['workers/tag'],
    contains: sha => {
      try { git('merge-base', '--is-ancestor', sha, 'HEAD'); return true; }
      catch { return false; }
    },
  });
  console.log('Версия сервера найдена в истории main. Следующая метка', tag);
  if (args[0] === '--deploy') {
    execFileSync(wr[0], [...wr.slice(1), 'deploy', '--keep-vars', '--tag', tag], { cwd: dir, stdio: 'inherit' });
  }
}
