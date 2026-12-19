// 用本机 Chrome/Chromium（无头模式）重新生成 preview/shots 下的预览截图
// 用法：node tools/shoot.mjs [输出目录]
// 可用 CHROME_PATH 指定浏览器可执行文件路径；未设置时自动检测常见安装路径。
import { spawn, spawnSync } from 'node:child_process';
import { writeFileSync, mkdirSync, existsSync, rmSync } from 'node:fs';
import { setTimeout as sleep } from 'node:timers/promises';
import path from 'node:path';
import os from 'node:os';

const root = path.resolve(import.meta.dirname, '..');
const outDir = process.argv[2] || path.join(root, 'preview', 'shots');
const base = 'file:///' + path.join(root, 'preview', 'index.html').replace(/\\/g, '/');
const port = 9400 + Math.floor(Math.random() * 300);
const profile = path.join(os.tmpdir(), 'lito-shoot-' + process.pid + '-' + Date.now());

// 第三个字段是可选的就绪选择器：等待该元素出现后再截图（例如首次提示的延迟显示）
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
  ['fan-hint', 'screen=page&fanhint=1', '.fan-hint.show'],
  ['fan-open-left', 'screen=page&fan=open&fanhint=0&fanhot=all&hand=left&theme=dark'],
  ['menu', 'screen=menu'],
  ['history', 'screen=history'],
  ['error', 'screen=error'],
  ['home-dark', 'screen=home&theme=dark'],
  ['settings-dark', 'screen=settings&theme=dark'],
  ['page-dark', 'screen=page&theme=dark&fanhint=0']
];

function chromeCandidates() {
  if (process.platform === 'win32') {
    const local = process.env.LOCALAPPDATA || path.join(os.homedir(), 'AppData', 'Local');
    return [
      'C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe',
      'C:\\Program Files (x86)\\Google\\Chrome\\Application\\chrome.exe',
      path.join(local, 'Google', 'Chrome', 'Application', 'chrome.exe')
    ];
  }
  if (process.platform === 'darwin') {
    return [
      '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
      '/Applications/Chromium.app/Contents/MacOS/Chromium',
      path.join(os.homedir(), 'Applications/Google Chrome.app/Contents/MacOS/Google Chrome')
    ];
  }
  return [
    '/usr/bin/google-chrome',
    '/usr/bin/google-chrome-stable',
    '/usr/bin/chromium',
    '/usr/bin/chromium-browser',
    '/snap/bin/chromium'
  ];
}

function resolveChrome() {
  const configured = (process.env.CHROME_PATH || '').trim();
  if (configured.length > 0) {
    if (existsSync(configured)) {
      return configured;
    }
    throw new Error('CHROME_PATH does not exist: ' + configured);
  }
  const candidates = chromeCandidates();
  const found = candidates.find((candidate) => existsSync(candidate));
  if (found) {
    return found;
  }
  throw new Error(
    'Chrome/Chromium not found. Set CHROME_PATH to the browser executable.\nChecked:\n' +
    candidates.map((candidate) => '  - ' + candidate).join('\n')
  );
}

let chrome = null;
let ws = null;
let cleanupPromise = null;
let shuttingDown = false;

async function getJson(url) {
  const res = await fetch(url);
  return res.json();
}

function createCdp(socket) {
  let seq = 0;
  const pending = new Map();
  const waiters = new Map();

  socket.onmessage = (ev) => {
    const msg = JSON.parse(ev.data);
    if (msg.id && pending.has(msg.id)) {
      const p = pending.get(msg.id);
      pending.delete(msg.id);
      if (msg.error) {
        p.reject(new Error('CDP error: ' + JSON.stringify(msg.error)));
      } else {
        p.resolve(msg.result);
      }
      return;
    }
    if (msg.method && waiters.has(msg.method)) {
      const list = waiters.get(msg.method);
      waiters.delete(msg.method);
      for (const waiter of list) {
        waiter(msg.params);
      }
    }
  };

  socket.onclose = () => {
    for (const p of pending.values()) {
      p.reject(new Error('DevTools connection closed'));
    }
    pending.clear();
    for (const list of waiters.values()) {
      for (const waiter of list) {
        waiter(undefined);
      }
    }
    waiters.clear();
  };

  const send = (method, params = {}, sessionId) => new Promise((resolve, reject) => {
    const id = ++seq;
    pending.set(id, { resolve, reject });
    try {
      socket.send(JSON.stringify({ id, method, params, sessionId }));
    } catch (e) {
      pending.delete(id);
      reject(e instanceof Error ? e : new Error(String(e)));
    }
  });

  const waitForEvent = (method, timeoutMs) => new Promise((resolve, reject) => {
    const timer = setTimeout(() => {
      const list = (waiters.get(method) || []).filter((item) => item !== done);
      if (list.length > 0) {
        waiters.set(method, list);
      } else {
        waiters.delete(method);
      }
      reject(new Error('Timed out waiting for ' + method));
    }, timeoutMs);
    const done = (params) => {
      clearTimeout(timer);
      if (params === undefined) {
        reject(new Error('DevTools connection closed while waiting for ' + method));
      } else {
        resolve(params);
      }
    };
    const list = waiters.get(method) || [];
    list.push(done);
    waiters.set(method, list);
  });

  return { send, waitForEvent };
}

async function waitForReady(send, sessionId, selector) {
  const selectorCheck = selector
    ? 'const deadline = performance.now() + 2500;\n' +
      'while (!document.querySelector(' + JSON.stringify(selector) + ')) {\n' +
      '  if (performance.now() > deadline) return { ok: false, reason: "selector not found: " + ' +
      JSON.stringify(selector) + ' };\n' +
      '  await new Promise((resolve) => setTimeout(resolve, 25));\n' +
      '}\n'
    : '';
  const expression = '(async () => {\n' +
    '  if (document.readyState !== "complete") {\n' +
    '    await new Promise((resolve) => window.addEventListener("load", resolve, { once: true }));\n' +
    '  }\n' +
    '  if (document.fonts && document.fonts.ready) {\n' +
    '    await document.fonts.ready;\n' +
    '  }\n' +
    '  await Promise.all(Array.from(document.images).map((img) => {\n' +
    '    if (img.complete) return Promise.resolve();\n' +
    '    return new Promise((resolve) => {\n' +
    '      const done = () => resolve();\n' +
    '      img.addEventListener("load", done, { once: true });\n' +
    '      img.addEventListener("error", done, { once: true });\n' +
    '      setTimeout(done, 2000);\n' +
    '    });\n' +
    '  }));\n' +
    '  await new Promise((resolve) => requestAnimationFrame(() => requestAnimationFrame(resolve)));\n' +
    selectorCheck +
    '  return { ok: true };\n' +
    '})()';
  const res = await send('Runtime.evaluate', {
    expression,
    awaitPromise: true,
    returnByValue: true
  }, sessionId);
  if (res.exceptionDetails) {
    throw new Error('Page readiness check failed: ' + (res.exceptionDetails.text || 'unknown error'));
  }
  const value = res.result ? res.result.value : undefined;
  if (!value || !value.ok) {
    const reason = value && value.reason ? value.reason : 'unknown reason';
    throw new Error('Page not ready: ' + reason);
  }
}

async function stopChrome() {
  if (!chrome || chrome.exitCode !== null) {
    return;
  }
  if (process.platform === 'win32' && chrome.pid) {
    spawnSync('taskkill', ['/pid', String(chrome.pid), '/T', '/F'], { stdio: 'ignore' });
  } else {
    const exited = new Promise((resolve) => chrome.once('exit', resolve));
    try {
      chrome.kill('SIGTERM');
    } catch (e) {
      // ignore
    }
    await Promise.race([exited, sleep(1500)]);
    if (chrome.exitCode === null) {
      try {
        chrome.kill('SIGKILL');
      } catch (e) {
        // ignore
      }
    }
  }
  await sleep(150);
}

function cleanup() {
  if (cleanupPromise) {
    return cleanupPromise;
  }
  cleanupPromise = (async () => {
    if (ws) {
      try {
        ws.close();
      } catch (e) {
        // ignore
      }
      ws = null;
    }
    await stopChrome();
    try {
      rmSync(profile, { recursive: true, force: true, maxRetries: 5, retryDelay: 200 });
    } catch (e) {
      // best effort cleanup
    }
  })();
  return cleanupPromise;
}

async function shutdown(code, message) {
  if (shuttingDown) {
    return;
  }
  shuttingDown = true;
  if (message) {
    console.error(message);
  }
  await cleanup();
  process.exit(code);
}

async function main() {
  const chromePath = resolveChrome();
  mkdirSync(outDir, { recursive: true });
  console.log('using chrome:', chromePath);

  chrome = spawn(chromePath, [
    '--headless=new',
    `--remote-debugging-port=${port}`,
    `--user-data-dir=${profile}`,
    '--no-first-run',
    '--no-default-browser-check',
    '--hide-scrollbars',
    '--allow-file-access-from-files',
    '--disable-dev-shm-usage',
    '--force-color-profile=srgb',
    '--window-size=900,1100',
    'about:blank'
  ], { stdio: 'ignore' });
  chrome.on('error', (err) => {
    console.error('Chrome spawn error:', err instanceof Error ? err.message : String(err));
  });

  let version = null;
  const deadline = Date.now() + 20000;
  while (Date.now() < deadline) {
    if (chrome.exitCode !== null) {
      throw new Error('Chrome exited early with code ' + chrome.exitCode);
    }
    try {
      const info = await getJson(`http://127.0.0.1:${port}/json/version`);
      if (info && info.webSocketDebuggerUrl) {
        version = info;
        break;
      }
    } catch (e) {
      // DevTools endpoint not ready yet
    }
    await sleep(200);
  }
  if (!version) {
    throw new Error('Chrome DevTools not reachable on port ' + port);
  }

  ws = new WebSocket(version.webSocketDebuggerUrl);
  await new Promise((resolve, reject) => {
    ws.onopen = resolve;
    ws.onerror = () => reject(new Error('Failed to connect to Chrome DevTools'));
  });
  const { send, waitForEvent } = createCdp(ws);

  const { targetInfos } = await send('Target.getTargets');
  let target = targetInfos.find((t) => t.type === 'page');
  if (!target) {
    target = await send('Target.createTarget', { url: 'about:blank' });
  }
  const { sessionId } = await send('Target.attachToTarget', { targetId: target.targetId, flatten: true });
  await send('Page.enable', {}, sessionId);
  await send('Runtime.enable', {}, sessionId);
  // 关闭过渡/动画时长，避免截图恰好落在过渡中间导致偶发差异
  await send('Emulation.setEmulatedMedia', {
    features: [{ name: 'prefers-reduced-motion', value: 'reduce' }]
  }, sessionId);
  await send('Emulation.setDeviceMetricsOverride', {
    width: 390,
    height: 844,
    deviceScaleFactor: 2,
    mobile: true
  }, sessionId);

  for (const [name, query, readySelector] of cases) {
    const loaded = waitForEvent('Page.loadEventFired', 15000);
    const nav = await send('Page.navigate', { url: `${base}?${query}` }, sessionId);
    if (nav && nav.errorText) {
      loaded.catch(() => {});
      throw new Error(`Failed to open ${name}: ${nav.errorText}`);
    }
    await loaded;
    await waitForReady(send, sessionId, readySelector);
    const shot = await send('Page.captureScreenshot', { format: 'png', fromSurface: true }, sessionId);
    const file = path.join(outDir, `${name}.png`);
    writeFileSync(file, Buffer.from(shot.data, 'base64'));
    console.log('saved', file);
  }
}

const onSigint = () => {
  void shutdown(130, 'SHOOT INTERRUPTED (SIGINT)');
};
const onSigterm = () => {
  void shutdown(143, 'SHOOT INTERRUPTED (SIGTERM)');
};
const onSighup = () => {
  void shutdown(129, 'SHOOT INTERRUPTED (SIGHUP)');
};
process.once('SIGINT', onSigint);
process.once('SIGTERM', onSigterm);
process.once('SIGHUP', onSighup);

const watchdog = setTimeout(() => {
  void shutdown(2, 'SHOOT TIMEOUT');
}, 90000);

try {
  await main();
  await cleanup();
} catch (e) {
  console.error('SHOOT FAILED', e);
  await cleanup();
  process.exitCode = 1;
} finally {
  clearTimeout(watchdog);
  process.removeListener('SIGINT', onSigint);
  process.removeListener('SIGTERM', onSigterm);
  process.removeListener('SIGHUP', onSighup);
}
