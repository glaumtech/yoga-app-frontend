// Takes the guide's app screenshots from the real web build with demo data.
//   flutter build web --release -t lib/main.dart -o <web dir>
//   NODE_PATH=<node_modules> node tool/google_drive_guide/capture_app.cjs <web dir> <output dir>
const { openApp, demo, account, assignment } = require('./app_session.cjs');

const [webDir, out] = process.argv.slice(2);

(async () => {
  const app = await openApp({ webDir, viewport: { width: 1440, height: 1080, deviceScaleFactor: 2 } });
  const { page, drive, find, tap, go, sleep } = app;

  /** marks: [label text or box, side] numbered from 1; clip: page box. */
  const shot = async (name, marks, clip) => {
    await page.mouse.move(2, 1070);
    await sleep(700);
    const boxes = [];
    for (const [target, options = {}] of marks) {
      const n = typeof target === 'string' ? await find(target, options) : target;
      boxes.push({ ...n, w: options.hug ?? n.w + (options.grow || 0), side: options.side || 'left', pad: options.pad ?? 6 });
    }
    await page.evaluate((list) => {
      const layer = document.createElement('div');
      layer.id = 'guide-marks';
      layer.style.cssText = 'position:fixed;inset:0;z-index:2147483647;pointer-events:none';
      list.forEach((b, i) => {
        const x = b.x - b.pad, y = b.y - b.pad, w = b.w + 2 * b.pad, h = b.h + 2 * b.pad;
        const left = b.side === 'right' ? x + w - 13 : x - 13;
        const top = b.side === 'below' ? y + h - 13 : y - 13;
        layer.insertAdjacentHTML('beforeend',
          `<div style="position:absolute;left:${x}px;top:${y}px;width:${w}px;height:${h}px;box-sizing:border-box;border:3px solid #E8590C;border-radius:10px"></div>` +
          `<div style="position:absolute;left:${left}px;top:${top}px;width:26px;height:26px;border-radius:50%;background:#E8590C;color:#fff;font:700 15px/26px Arial;text-align:center;box-shadow:0 0 0 2px #fff">${i + 1}</div>`);
      });
      document.body.appendChild(layer);
    }, boxes);
    await page.screenshot({ path: `${out}/${name}.jpg`, type: 'jpeg', quality: 86, clip });
    await page.evaluate(() => document.getElementById('guide-marks').remove());
    console.log('saved', name);
  };

  /** The Drive card inside the form, from its title to the guide link. */
  const driveCard = async () => {
    const title = await find('Google Drive for video uploads');
    const end = await find('Setup guide');
    const width = page.viewport().width > 1500 ? 440 : 350;
    return { x: title.x - 26, y: title.y - 14, width, height: end.y + end.h - title.y + 22 };
  };
  /** The open dialog: Flutter centres it, so measure from its title and last button. */
  const dialogBox = async (title, lastButton) => {
    const all = await app.nodes();
    const close = all.find((n) => n.text === 'Close' && n.role === 'button');
    const end = await find(lastButton, { role: 'button', last: true });
    if (!close) throw new Error(`No open dialog for ${title}`);
    const right = close.x + close.w + 14, left = page.viewport().width - right;
    return { x: left, y: close.y - 14, width: right - left, height: end.y + end.h + 24 - close.y + 14 };
  };

  /** The last two parts of the setup dialog; the whole dialog is too tall to read. */
  const setupFields = async () => {
    const box = await dialogBox('Set up Google sign-in', 'Connect Google Drive');
    const top = (await find('Create the OAuth client')).y - 16;
    return { x: box.x + 5, y: top, width: box.width - 10, height: box.y + box.height - top - 5 };
  };

  /** A status chip, including its icon. */
  const chip = async (text) => {
    const n = await find(text, { exact: true });
    return { x: n.x - 28, y: n.y - 3, w: n.w + 38, h: n.h + 6 };
  };

  const editForm = async () => {
    await go('/admin/competitions/create');
    await tap('List', { exact: true });
    await tap('Edit', { exact: true });
    await find('Google Drive for video uploads');
    await sleep(800);
  };

  try {
    // First visit: nothing connected, no Google client saved yet.
    drive.status.oauthClientConfigured = false;
    await editForm();
    await shot('01_competition_form', [['COMPETITIONS', { role: 'button', pad: -4, side: 'right' }],
      [await driveCard().then((c) => ({ x: c.x + 12, y: c.y + 6, w: c.width - 34, h: c.height - 50 }))]],
      { x: 0, y: 0, width: 1440, height: 1080 });
    // A wider window from here on: the Drive card then shows full addresses.
    await page.setViewport({ width: 1760, height: 1080, deviceScaleFactor: 2 });
    await editForm();
    await shot('02_connect_button', [['Google Drive is not connected', { side: 'right' }], ['Connect Google Drive', { pad: 4 }]], await driveCard());

    await tap('Connect Google Drive');
    await find('Paste the details');
    const fields = (await app.nodes()).filter((n) => n.role === 'input');
    await shot('03_first_time_setup', [[fields[0], { pad: 2 }], [fields[1], { pad: 2 }], ['Connect Google Drive', { pad: 4 }]],
      await setupFields());

    // Google client saved: ready for Google's window, then all four steps.
    drive.status.oauthClientConfigured = true;
    await editForm();
    await tap('Connect Google Drive');
    await shot('04_continue_with_google', [['Continue with Google', { pad: 4, role: 'button' }]], await dialogBox('Connect Google Drive', 'Continue with Google'));
    await tap('Continue with Google', { role: 'button' });
    const first = await find('Connecting Google Account');
    const last = await find('Connected to this competition');
    await shot('07_connection_progress', [[{ x: first.x - 32, y: first.y, w: 420, h: last.y + last.h - first.y }], ['Done', { exact: true, pad: 4 }]],
      await dialogBox('Google Drive', 'Done'));

    // Connected competition.
    Object.assign(drive.status, { scenario: 'ASSIGNED', assignment: assignment(), connections: [
      account({ assignedToThisCompetition: true }), account({ id: 2, accountEmail: 'yoga.archive@example.com', competitionCount: 0 })] });
    await editForm();
    await shot('08_connected', [[await chip('Connected'), { pad: 3 }], [demo.email, { side: 'right', pad: 3, hug: 218 }], [demo.folder, { pad: 2, side: 'right', grow: 18 }]], await driveCard());
    await tap('Manage', { exact: true });
    await shot('10_manage_accounts', [[demo.email, { side: 'left' }], ['Connect Another', { pad: 4 }], ['Use Existing', { pad: 4 }]],
      await dialogBox('Google Drive', 'Use Existing'));

    drive.status.assignment = assignment({ connectionStatus: 'REAUTH_REQUIRED' });
    await editForm();
    await shot('11_reconnect_needed', [[await chip('Reconnect needed'), { pad: 3 }], ['Reconnect', { exact: true, pad: 4 }]], await driveCard());
  } catch (e) {
    console.error(e.message, (await app.nodes()).map((n) => `\n${n.role} | ${n.text.slice(0, 60)}`).join(''));
    process.exitCode = 1;
    await page.screenshot({ path: `${process.env.TEMP_OUT || out}/_failed.png` });
  }
  if (process.exitCode) console.log(app.calls.slice(-8).join('\n'));
  console.log('page errors:', app.problems);
  await app.close();
})();
