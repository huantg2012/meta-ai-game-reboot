import { execFile } from 'node:child_process';
import { createHash } from 'node:crypto';
import { mkdirSync, readdirSync, readFileSync, statSync } from 'node:fs';
import { createServer } from 'node:http';
import { resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { promisify } from 'node:util';

const root = fileURLToPath(new URL('../', import.meta.url));
const port = Number(process.argv[2] ?? 56432);
const reviewDirectory = resolve(root, 'game/.godot/review');
const rules = 'game/data/round-02.json';
const snapshotFile = resolve(reviewDirectory, 'session.json');
const runNode = promisify(execFile);
const inputs = [
  'design/round-02/build.mjs', 'design/round-02/economy.mjs', 'design/round-02/progression.mjs',
  'design/round-02/simulate.mjs', 'design/round-02/style.css', 'design/round-02/view.mts',
  'design/round-02/verify.mjs', 'tools/export-game-data.mjs', 'tools/verify-game.mjs', 'game/project.godot',
];
const gameSource = /\.(gd|tscn|gdshader|gdshaderinc|tres|json|png|svg|webp|ttf|otf|wav|ogg)$/;
let revision = '';
let phase = 'checking';
let message = '正在核对当前游戏规则和推演…';
let html = '';
let busy = false;
let rulesHash = '';
let gameModified = 0;

mkdirSync(reviewDirectory, { recursive:true });

function sources() {
  const watched = [...inputs];
  for (const directory of ['core', 'data', 'local', 'preview', 'tests', 'ui']) {
    const path = resolve(root, 'game', directory);
    const files = readdirSync(path, { recursive:true, withFileTypes:true });
    watched.push(...files
      .filter(file => file.isFile() && gameSource.test(file.name))
      .map(file => resolve(file.parentPath, file.name).slice(root.length)));
  }
  const signature = createHash('sha256');
  let latest = 0;
  for (const path of watched.sort()) {
    const stat = statSync(resolve(root, path), { bigint:true });
    signature.update(JSON.stringify([path, String(stat.mtimeNs), String(stat.ctimeNs), String(stat.size)]));
    if (path.startsWith('game/') && !path.startsWith('game/tests/')) {
      latest = Math.max(latest, Number(stat.mtimeNs) / 1e9);
    }
  }
  return { revision:signature.digest('hex'), latest };
}

async function refresh() {
  if (busy) return;
  let source;
  try {
    source = sources();
  } catch (error) {
    if (revision || phase !== 'error') console.error(error.message);
    revision = '';
    phase = 'error';
    message = '游戏或评审源文件暂时不可用。';
    return;
  }
  if (source.revision === revision) return;
  busy = true;
  revision = source.revision;
  phase = 'checking';
  message = '检测到源文件变化，正在核对游戏规则和推演…';
  try {
    const options = { cwd:root, maxBuffer:8 * 1024 * 1024, timeout:40000 };
    const result = await runNode(process.execPath, ['--no-warnings', 'design/round-02/build.mjs', '--live', revision], options);
    await runNode(process.execPath, ['design/round-02/verify.mjs'], options);
    const verified = await runNode(process.execPath, ['tools/verify-game.mjs'], options);
    const hash = createHash('sha256').update(readFileSync(resolve(root, rules))).digest('hex');
    if (sources().revision !== revision) {
      revision = '';
      return;
    }
    rulesHash = hash;
    gameModified = source.latest;
    html = result.stdout;
    phase = 'ready';
    message = '';
    console.log(verified.stdout.trim());
  } catch (error) {
    phase = 'error';
    const mismatch = error.stderr?.match(/AssertionError[^\n]*: ([^\n]*与设计源有差异[^\n]*)/)?.[1];
    message = mismatch ?? '游戏与评审推演校验未通过。请查看本地评审服务日志。';
    console.error(error.stderr?.trim() || error.stdout?.trim() || error.message);
  } finally {
    busy = false;
  }
}

function liveSession() {
  try {
    const snapshot = JSON.parse(readFileSync(snapshotFile, 'utf8'));
    const age = Date.now() / 1000 - snapshot.updated;
    if (!Number.isFinite(age) || age < -1 || age > 2.5 || !Number.isInteger(snapshot.pid) || snapshot.pid <= 0) {
      return { session:null, sessionMessage:'等待本工作区的 Godot 游戏启动或连接。' };
    }
    process.kill(snapshot.pid, 0);
    if (snapshot.rules_hash !== rulesHash || snapshot.started < gameModified) {
      return { session:null, sessionMessage:'运行中的游戏早于当前规则或实现。重新启动游戏后可对齐。' };
    }
    return { session:snapshot.session, sessionMessage:'已连接 Godot · 只读 · 每秒内刷新' };
  } catch {
    return { session:null, sessionMessage:'等待本工作区的 Godot 游戏启动或连接。' };
  }
}

const waitingPage = '<!doctype html><html lang="zh-CN"><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">'+
  '<meta http-equiv="refresh" content="2"><title>Model or Die｜游戏评审</title>'+
  '<main style="margin:3rem auto;max-width:42rem;padding:0 1rem;font:16px system-ui"><h1>Model or Die｜游戏评审</h1><p>';
const escapeHtml = value => value.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;');

const server = createServer((request, response) => {
  response.setHeader('Cache-Control', 'no-store');
  response.setHeader('X-Content-Type-Options', 'nosniff');
  if (![`127.0.0.1:${port}`, `localhost:${port}`].includes(request.headers.host)) {
    response.writeHead(403).end();
    return;
  }
  if (request.method !== 'GET') {
    response.writeHead(405, { Allow:'GET' }).end();
    return;
  }
  void refresh();
  if (request.url === '/review-status.json') {
    const session = phase === 'ready' ? liveSession() : { session:null, sessionMessage:'' };
    response.writeHead(200, { 'Content-Type':'application/json; charset=utf-8' });
    response.end(JSON.stringify({ phase, revision, message, ...session }));
  } else if (request.url === '/review.html' || request.url === '/') {
    response.writeHead(phase === 'ready' ? 200 : 503, { 'Content-Type':'text/html; charset=utf-8' });
    response.end(phase === 'ready' ? html : waitingPage + escapeHtml(message) + '</p></main>');
  } else {
    response.writeHead(404).end();
  }
});
server.listen(port, '127.0.0.1', () => {
  console.log(`评审平台: http://127.0.0.1:${port}/review.html`);
  void refresh();
});
setInterval(refresh, 500).unref();
