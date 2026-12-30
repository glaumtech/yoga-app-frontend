// Uses the guide in the real web build (demo data) and downloads the PDF.
//   NODE_PATH=<node_modules> node check_web.cjs <web dir> <output dir>
const fs = require('fs');
const path = require('path');
const { openApp } = require('./app_session.cjs');

const [webDir, outArg] = process.argv.slice(2);
const out = path.resolve(outArg);
fs.mkdirSync(out, { recursive: true });
const results = [];
const check = (name, ok) => { results.push(ok); console.log(ok ? 'PASS' : 'FAIL', name); };
const has = async (app, text) => (await app.nodes()).some((n) => n.text.includes(text));

async function admin() {
  const app = await openApp({ webDir, viewport: { width: 1366, height: 900, deviceScaleFactor: 1 } });
  try {
    const cdp = await app.page.createCDPSession();
    await cdp.send('Browser.setDownloadBehavior', { behavior: 'allow', downloadPath: out, eventsEnabled: true });
    await app.go('/admin/settings?tab=google-drive-guide');
    await app.sleep(2500);
    await app.page.screenshot({ path: `${out}/admin_home_ta.png` });
    await app.tap('English');
    await app.page.screenshot({ path: `${out}/admin_home_en.png` });
    check('Settings tab shows both guides', (await has(app, 'How to Connect Your Google Drive')) && (await has(app, 'Start to Finish')));
    const file = path.join(out, 'Google_Drive_Complete_Setup_Guide.pdf');
    fs.rmSync(file, { force: true });
    await app.tap('Download Complete Setup Guide');
    for (let i = 0; i < 80 && !fs.existsSync(file); i++) await app.sleep(250);
    check('browser downloads the complete PDF', fs.existsSync(file) && fs.statSync(file).size > 2e6);
    check('success message', await app.find('The PDF is ready').then(() => true, () => false));
    await app.sleep(4500);
    await app.tap('View guide', { role: 'button' });
    await app.sleep(1500);
    await app.page.screenshot({ path: `${out}/admin_step.png` });
    check('step page opens', await has(app, 'Step 1 of 13'));
    await app.tap('Next', { exact: true, role: 'button', last: true });
    check('next step', await has(app, 'Step 2 of 13'));
    await app.tap('View full screen');
    await app.sleep(700);
    await app.page.screenshot({ path: `${out}/admin_viewer.png` });
    await app.tap('Close', { exact: true });

    // Opened from a half-filled form, the guide must not lose what was typed.
    await app.go('/admin/competitions/create');
    await app.find('Competition name');
    const field = (await app.nodes()).find((n) => n.text === 'Competition name');
    await app.page.mouse.click(field.x + 60, field.y + 50);
    await app.page.keyboard.type('Unsaved name', { delay: 15 });
    await app.tap('Setup guide');
    check('guide opens from the competition form', await app.find('How to Connect Your Google Drive').then(() => true, () => false));
    await app.tap('Back', { exact: true });
    await app.sleep(800);
    // Flutter exposes a field's text only while it is focused.
    await app.page.mouse.move(600, 450);
    await app.page.mouse.wheel({ deltaY: -3000 });
    await app.sleep(700);
    await app.page.mouse.click(field.x + 60, field.y + 50);
    await app.sleep(500);
    const shown = await app.page.evaluate(() => {
      const values = (root) => [...root.querySelectorAll('*')].flatMap((e) => [e.value, ...(e.shadowRoot ? values(e.shadowRoot) : [])]);
      return values(document).includes('Unsaved name');
    });
    await app.page.screenshot({ path: `${out}/form_after_guide.png` });
    check('typed form text is still there', shown);
    check('no page errors', app.problems.length === 0);
    if (app.problems.length) console.log(app.problems);
  } catch (e) { check(`admin: ${e.message}`, false); await app.page.screenshot({ path: `${out}/admin_failed.png` }); } finally { await app.close(); }
}

async function phone() {
  const app = await openApp({ webDir, role: 'VOLUNTEER', viewport: { width: 360, height: 740, deviceScaleFactor: 2, isMobile: false } });
  try {
    await app.go('/admin/settings?tab=google-drive-guide');
    await app.sleep(2500);
    await app.page.screenshot({ path: `${out}/phone_home_ta.png` });
    check('phone, other role: user guide shown', await has(app, 'உங்கள் Google Drive-ஐ இணைப்பது எப்படி'));
    check('phone, other role: Google Cloud guide hidden', !(await has(app, 'தொடக்கம் முதல் முடிவு வரை')));
    await app.tap('வழிகாட்டியைப் பார்க்கவும்', { role: 'button' });
    await app.sleep(1500);
    await app.page.screenshot({ path: `${out}/phone_step_ta.png` });
    check('phone: step page opens', await has(app, 'படி 1 / 7'));
    await app.page.mouse.move(180, 400);
    await app.page.mouse.wheel({ deltaY: 520 });
    await app.sleep(800);
    await app.page.screenshot({ path: `${out}/phone_step2_ta.png` });
  } catch (e) { check(`phone: ${e.message}`, false); await app.page.screenshot({ path: `${out}/phone_failed.png` }); } finally { await app.close(); }
}

async function noPermission() {
  const app = await openApp({ webDir, permissions: ['MENU_SETTINGS'], viewport: { width: 1366, height: 900, deviceScaleFactor: 1 } });
  try {
    await app.go('/admin/settings?tab=google-drive-guide');
    await app.sleep(1500);
    check('without competition permission the tab is absent', !(await has(app, 'Google Drive Guide')));
  } catch (e) { check(`noPermission: ${e.message}`, false); } finally { await app.close(); }
}

Promise.all([admin(), phone(), noPermission()]).then(() => process.exit(results.every(Boolean) ? 0 : 1));
