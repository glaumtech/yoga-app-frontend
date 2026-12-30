// Opens the built web app in headless Chrome with demo data only: every API
// call is answered here, so no backend, database or Google account is touched.
// Used by capture_app.cjs (guide screenshots) and check_web.cjs.
const fs = require('fs');
const path = require('path');
const { pathToFileURL } = require('url');

const API = 'http://localhost:8080';
// The address shown on screen. Every request to it is answered from the local
// build, and the name is unresolvable in this browser, so the live site is never contacted.
const ORIGIN = 'https://yogacompetition.in';
const TYPES = { '.html': 'text/html', '.js': 'text/javascript', '.json': 'application/json', '.wasm': 'application/wasm',
  '.png': 'image/png', '.jpg': 'image/jpeg', '.ttf': 'font/ttf', '.otf': 'font/otf' };

const PERMISSIONS = ['MENU_COMPETITIONS', 'MENU_USERS', 'MENU_PARTICIPANTS', 'MENU_REPORTS', 'MENU_SETTINGS',
  'CREATE', 'EDIT', 'READ', 'DELETE'];

const demo = {
  email: 'yoga.videos@example.com',
  folder: 'State Yogasana Championship 2026 (ID 12)',
  client: '123456789012-example.apps.googleusercontent.com',
};

const account = (extra = {}) => ({
  id: 1, accountEmail: demo.email, displayName: 'Demo Yoga Association', status: 'ACTIVE',
  rootFolderUrl: 'https://drive.google.com/drive/folders/example', lastVerifiedAt: '2026-01-15T10:30:00Z',
  competitionCount: 1, ...extra,
});

const assignment = (extra = {}) => ({
  connectionId: 1, accountEmail: demo.email, displayName: 'Demo Yoga Association', folderId: 'example',
  folderName: demo.folder, folderUrl: 'https://drive.google.com/drive/folders/example',
  connectionStatus: 'ACTIVE', lastVerifiedAt: '2026-01-15T10:30:00Z', active: true, ...extra,
});

const competition = {
  id: 12, competitionName: 'State Yogasana Championship 2026', description: 'Open to all schools in the state.',
  address: 'City Indoor Stadium, Chennai', eventStartDate: '2026-03-14', eventEndDate: '2026-03-15',
  eventStartTime: '09:00', eventEndTime: '17:00',
};

/** Drive API state the pages see; change `drive.status` between captures. */
function driveState() {
  return { status: { platformReady: true, oauthClientConfigured: true, scope: 'https://www.googleapis.com/auth/drive.file',
    clientId: demo.client, rootFolderName: 'Yoga competition videos', competitionFolderName: demo.folder,
    scenario: 'NO_CONNECTIONS', connections: [] } };
}

function answer(drive, method, url) {
  const p = url.pathname;
  if (p.startsWith('/api/google-drive')) {
    if (p.endsWith('/status')) return drive.status;
    if (p.endsWith('/oauth/session')) {
      return { state: 'demo-state', clientId: demo.client, scope: drive.status.scope, expiresInSeconds: 600 };
    }
    if (p.endsWith('/oauth-client')) return { ...drive.status, oauthClientConfigured: true };
    if (p.endsWith('/oauth/exchange')) return { connection: account() };
    if (p.endsWith('/verify')) return account();
    if (p.endsWith('/folder')) return { folderId: 'example', folderName: demo.folder };
    if (p.endsWith('/assignment')) return assignment();
  }
  if (p === '/competition/list') {
    return { competitions: [competition], pagination: { page: 0, limit: 20, total: 1, totalPages: 1 } };
  }
  if (/^\/competition\/12$/.test(p)) return competition;
  return undefined;
}

async function openApp({ webDir, role = 'ORG_ADMIN', permissions = PERMISSIONS, viewport, answers = () => undefined }) {
  const file = (name) => {
    const full = path.resolve(webDir, `.${decodeURIComponent(name)}`);
    return full.startsWith(path.resolve(webDir)) && fs.existsSync(full) && !fs.statSync(full).isDirectory()
      ? full : path.join(webDir, 'index.html');
  };

  const { default: puppeteer } = await import(
    pathToFileURL(path.join(process.env.NODE_PATH, 'puppeteer-core/lib/puppeteer/puppeteer-core.js')).href);
  const browser = await puppeteer.launch({
    executablePath: process.env.CHROME || 'C:/Program Files/Google/Chrome/Application/chrome.exe',
    headless: true, args: ['--no-first-run', '--host-resolver-rules=MAP yogacompetition.in ~NOTFOUND', '--force-color-profile=srgb'],
  });
  const page = await browser.newPage();
  await page.setViewport(viewport || { width: 1280, height: 820, deviceScaleFactor: 1.5 });
  await page.setBypassServiceWorker(true);
  const drive = driveState();
  const calls = [];
  const problems = [];
  page.on('pageerror', (e) => problems.push(String(e.message).split('\n')[0]));
  page.on('console', (m) => { if (process.env.VERBOSE) console.log('  [page]', m.text().slice(0, 300)); });

  await page.evaluateOnNewDocument((store) => {
    if (!localStorage.getItem('GetStorage')) localStorage.setItem('GetStorage', store);
    // Stand-in for Google's sign-in window: approves at once.
    window.google = { accounts: { oauth2: { initCodeClient: (o) => ({
      requestCode: () => setTimeout(() => o.callback({ code: 'demo-code', state: o.state, scope: o.scope }), 50),
    }) } } };
  }, JSON.stringify({
    token_key: 'demo-token', permission_keys: permissions,
    user_data: JSON.stringify({ id: '7', name: 'Demo Admin', email: 'admin@example.com', branchId: 1, userTypeName: role, type: role }),
  }));

  await page.setRequestInterception(true);
  page.on('request', (req) => {
    const url = new URL(req.url());
    if (url.origin === ORIGIN) {
      const name = file(url.pathname);
      return req.respond({ status: 200, contentType: TYPES[path.extname(name)] || 'application/octet-stream', body: fs.readFileSync(name) });
    }
    if (url.origin !== API) return req.continue();
    const cors = { 'Access-Control-Allow-Origin': '*', 'Access-Control-Allow-Headers': '*', 'Access-Control-Allow-Methods': '*' };
    if (req.method() === 'OPTIONS') return req.respond({ status: 204, headers: cors });
    let data = answers(req.method(), url);
    if (data === undefined) data = answer(drive, req.method(), url);
    calls.push(`${req.method()} ${url.pathname}${url.search}${data === undefined ? '  (default)' : ''}`);
    return req.respond({ status: 200, headers: cors, contentType: 'application/json',
      body: JSON.stringify({ success: true, message: 'OK', statusCode: 200, data: data === undefined ? [] : data }) });
  });

  const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

  /** Flutter paints on a canvas; its accessibility tree gives text and positions. */
  const nodes = () => page.evaluate(() => {
    const out = [];
    const walk = (root) => root.querySelectorAll('*').forEach((el) => {
      if (el.shadowRoot) walk(el.shadowRoot);
      if (!el.tagName.toLowerCase().startsWith('flt-semantics') && !['INPUT', 'TEXTAREA'].includes(el.tagName)) return;
      const own = [...el.childNodes].filter((n) => n.nodeType === 3 || n.nodeName === 'SPAN').map((n) => n.textContent).join('');
      const text = (el.getAttribute('aria-label') || own || '').trim();
      const r = el.getBoundingClientRect();
      if (text && r.width > 0) out.push({ text, role: el.getAttribute('role') || el.tagName.toLowerCase(), x: r.x, y: r.y, w: r.width, h: r.height });
    });
    walk(document);
    return out;
  });

  const find = async (text, { timeout = 6000, exact = false, last = false, role } = {}) => {
    const end = Date.now() + timeout;
    for (;;) {
      const hits = (await nodes()).filter((n) => (!role || n.role === role) && (exact ? n.text === text : n.text.includes(text)));
      // The smallest match is the label itself, not a container around it.
      hits.sort((a, b) => a.w * a.h - b.w * b.h);
      if (hits.length) return last ? hits[hits.length - 1] : hits[0];
      if (Date.now() > end) throw new Error(`"${text}" is not on the page`);
      await sleep(150);
    }
  };

  const tap = async (text, options) => {
    let n = await find(text, options);
    // Bring controls below the fold into view, as a person would.
    for (let i = 0; i < 12 && n.y + n.h > page.viewport().height - 90 && n.y > page.viewport().height / 2; i++) {
      await page.mouse.move(page.viewport().width * .6, page.viewport().height / 2);
      await page.mouse.wheel({ deltaY: 200 });
      await sleep(250);
      const again = await find(text, options);
      if (Math.abs(again.y - n.y) < 1) break;
      n = again;
    }
    await page.mouse.click(n.x + n.w / 2, n.y + n.h / 2);
    await sleep(500);
  };

  const enableSemantics = async () => {
    await page.waitForSelector('flt-semantics-placeholder', { timeout: 60000 });
    await page.evaluate(() => document.querySelector('flt-semantics-placeholder').click());
    await sleep(600);
  };

  const go = async (route) => {
    await page.goto(`${ORIGIN}/#${route}`, { waitUntil: 'load' });
    await page.reload({ waitUntil: 'load' });
    await enableSemantics();
  };

  const close = async () => { await browser.close(); };
  return { page, drive, calls, problems, nodes, find, tap, go, sleep, close };
}

module.exports = { openApp, demo, account, assignment, competition };
