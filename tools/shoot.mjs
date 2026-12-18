// 用本机 Chrome（无头模式）重新生成 preview/shots 下的预览截图
// 用法：node tools/shoot.mjs [输出目录]
import { spawn } from 'node:child_process';
import { writeFileSync, mkdirSync, existsSync, rmSync } from 'node:fs';
import { setTimeout as sleep } from 'node:timers/promises';
import path from 'node:path';
import os from 'node:os';

const CHROME = process.env.CHROME_PATH || 'C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe';
const root = path.resolve(import.meta.dirname, '..');
const outDir = process.argv[2] || path.join(root, 'preview', 'shots');
const base = 'file:///' + path.join(root, 'preview', 'index.html').replace(/\\/g, '/');
const port = 9400 + Math.floor(Math.random() * 300);
const profile = path.join(os.tmpdir(), 'fuguang-shoot-' + Date.now());

const cases = [
  ['home', 'screen=home'],
  ['quick', 'screen=quick'],
  ['manage', 'screen=manage'],
  ['more', 'screen=more'],
  ['settings', 'screen=settings'],
  ['tabs', 'screen=tabs&bg=page'],
  ['omnibox-empty', 'screen=omnibox'],
  ['omnibox', 'screen=omnibox&q=bilibili'],
  ['page', 'screen=page&fanhint=0'],
  ['fan-open', 'screen=page&fan=open&fanhint=0&fanhot=%E5%BE%AE%E5%8D%9A'],
  ['fan-hold', 'screen=page&fan=hold&fanhint=0'],
  ['fan-hint', 'screen=page&fanhint=1'],
  ['fan-open-left', 'screen=page&fan=open&fanhint=0&fanhot=all&hand=left&theme=dark'],
  ['menu', 'screen=menu'],
  ['history', 'screen=history'],
  ['error', 'screen=error'],
  ['home-dark', 'screen=home&theme=dark'],
  ['settings-dark', 'screen=settings&theme=dark'],
  ['page-dark', 'screen=page&theme=dark&fanhint=0']
];

if (!existsSync(outDir)) mkdirSync(outDir, { recursive: true });

const chrome = spawn(CHROME, [
  '--headless=new',
  `--remote-debugging-port=${port}`,
  `--user-data-dir=${profile}`,
  '--no-first-run', '--no-default-browser-check', '--hide-scrollbars',
  '--allow-file-access-from-files', '--window-size=900,1100',
  'about:blank'
], { stdio: 'ignore' });

async function getJson(url) {
  const res = await fetch(url);
  return res.json();
}

async function main() {
  let version = null;
  for (let i = 0; i < 60; i++) {
    try {
      version = await getJson(`http://127.0.0.1:${port}/json/version`);
      break;
    } catch (e) {
      await sleep(200);
    }
  }
  if (!version) throw new Error('Chrome DevTools not reachable');

  const ws = new WebSocket(version.webSocketDebuggerUrl);
  await new Promise((resolve, reject) => {
    ws.onopen = resolve;
    ws.onerror = reject;
  });
  let seq = 0;
  const pending = new Map();
  ws.onmessage = (ev) => {
    const msg = JSON.parse(ev.data);
    if (msg.id && pending.has(msg.id)) {
      const p = pending.get(msg.id);
      pending.delete(msg.id);
      if (msg.error) p.reject(new Error(JSON.stringify(msg.error)));
      else p.resolve(msg.result);
    }
  };
  const send = (method, params = {}, sessionId) => new Promise((resolve, reject) => {
    const id = ++seq;
    pending.set(id, { resolve, reject });
    ws.send(JSON.stringify({ id, method, params, sessionId }));
  });

  const { targetInfos } = await send('Target.getTargets');
  let target = targetInfos.find(t => t.type === 'page');
  if (!target) target = await send('Target.createTarget', { url: 'about:blank' });
  const { sessionId } = await send('Target.attachToTarget', { targetId: target.targetId, flatten: true });
  await send('Page.enable', {}, sessionId);
  await send('Emulation.setDeviceMetricsOverride', {
    width: 390, height: 844, deviceScaleFactor: 2, mobile: true
  }, sessionId);

  for (const [name, query] of cases) {
    await send('Page.navigate', { url: `${base}?${query}` }, sessionId);
    await sleep(1400);
    const shot = await send('Page.captureScreenshot', { format: 'png', fromSurface: true }, sessionId);
    const file = path.join(outDir, `${name}.png`);
    writeFileSync(file, Buffer.from(shot.data, 'base64'));
    console.log('saved', file);
  }
  ws.close();
}

const watchdog = setTimeout(() => {
  console.error('SHOOT TIMEOUT');
  process.exit(2);
}, 90000);

try {
  await main();
} catch (e) {
  console.error('SHOOT FAILED', e);
  process.exitCode = 1;
} finally {
  clearTimeout(watchdog);
  chrome.kill();
  await sleep(400);
  try {
    rmSync(profile, { recursive: true, force: true });
  } catch (e) {
    // ignore
  }
}
