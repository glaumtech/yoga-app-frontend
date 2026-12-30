// Draws the guide's illustrations (original schematic drawings, not Google screenshots).
//   npm i puppeteer-core && NODE_PATH=<node_modules> node illustrations.cjs <output dir> [name filter]
const fs = require('fs');
const path = require('path');
const load = () => import(require('url').pathToFileURL(path.join(process.env.NODE_PATH, 'puppeteer-core/lib/puppeteer/puppeteer-core.js')).href);

const CHROME = process.env.CHROME || 'C:/Program Files/Google/Chrome/Application/chrome.exe';
const out = process.argv[2];
const filter = process.argv[3] || '';

const css = `
*{box-sizing:border-box;margin:0}body{font:15px/1.45 'Segoe UI',Arial,sans-serif;color:#1f2933;background:#fff}
#c{width:960px;background:#eef2f1;padding:22px 22px 0}
.win{background:#fff;border:1px solid #d5dcda;border-radius:12px;overflow:hidden}
.top{display:flex;align-items:center;gap:14px;padding:11px 18px;border-bottom:1px solid #e3e8e6;font-size:16px;font-weight:600}
.sel{border:1px solid #b8c2bf;border-radius:7px;padding:5px 12px;font-size:14px;font-weight:500}
.srch{flex:1;border:1px solid #dde3e1;border-radius:7px;padding:6px 12px;color:#75817d;font-weight:400;font-size:14px}
.row{display:flex}.side{width:214px;border-right:1px solid #e3e8e6;padding:14px 10px;flex:none}
.side b{display:block;padding:4px 10px 10px;font-size:15px}.side div{padding:8px 12px;border-radius:7px;font-size:14.5px;color:#46524e}
.side .on{background:#dcebfb;color:#0b4f94;font-weight:600}
.main{flex:1;padding:20px 26px 24px;min-width:0}h1{font-size:21px;font-weight:600;margin-bottom:12px}
.f{margin:0 0 13px}.f label{display:block;font-size:13px;color:#56635f;margin-bottom:4px;font-weight:600}
.in{border:1px solid #b8c2bf;border-radius:7px;padding:8px 12px;background:#fff;font-size:14.5px;min-height:38px}
.btn{display:inline-block;background:#1a66c2;color:#fff;border-radius:7px;padding:8px 18px;font-weight:600;font-size:14.5px}
.btn.o{background:#fff;color:#1a66c2;border:1px solid #1a66c2}
.card{border:1px solid #dde3e1;border-radius:10px;padding:14px 18px;margin-bottom:12px;background:#fff}
.mut{color:#64716d;font-size:13.5px}.ok{color:#14713c;font-weight:600}.bad{color:#a62121;font-weight:600}
.chip{display:inline-block;border-radius:20px;padding:3px 12px;font-size:13px;font-weight:600}
.g{background:#dcf5e5;color:#14713c}.y{background:#fdf0cf;color:#82520a}.r{background:#fde3e3;color:#a62121}
.hl{position:relative;outline:3px solid #e8590c;outline-offset:4px;border-radius:7px}
.hl::before{content:attr(data-n);position:absolute;right:-17px;top:-17px;width:28px;height:28px;border-radius:50%;background:#e8590c;color:#fff;font:700 15px/28px 'Segoe UI',Arial;text-align:center;box-shadow:0 0 0 3px #fff;z-index:5}
.foot{text-align:center;font-size:13px;color:#55625e;padding:11px 0 12px}
.rad{display:flex;gap:10px;align-items:flex-start;margin:0 0 12px}.dot{width:17px;height:17px;border-radius:50%;border:2px solid #75817d;flex:none;margin-top:3px}
.dot.on{border:5px solid #1a66c2}.box{width:18px;height:18px;border:2px solid #75817d;border-radius:4px;flex:none;margin-top:2px;text-align:center;font:700 13px/14px Arial;color:#fff}
.box.on{background:#1a66c2;border-color:#1a66c2}.grid{display:grid;gap:16px}code{font:14px Consolas,monospace}
.center{width:470px;margin:0 auto;padding:26px 32px}.av{width:36px;height:36px;border-radius:50%;background:#cfe0dc;color:#24544a;font-weight:700;text-align:center;line-height:36px;flex:none}
.arrow{font-size:26px;color:#5b6965;text-align:center;align-self:center}`;

const top = (p = 'Yoga App Project') => `<div class=top>Google Cloud <span class=sel>${p} &#9662;</span><span class=srch>Search</span></div>`;
const auth = (on, main) => `<div class=win>${top()}<div class=row><div class=side><b>Google Auth Platform</b>${
  ['Overview', 'Branding', 'Audience', 'Clients', 'Data Access', 'Verification Center'].map(m => `<div class="${m === on ? 'on' : ''}">${m}</div>`).join('')
}</div><div class=main>${main}</div></div></div>`;
const f = (l, v, a = '') => `<div class="f ${a ? 'hl' : ''}" ${a ? `data-n=${a}` : ''}><label>${l}</label><div class=in>${v}</div></div>`;
const org = (n, c) => `<div class="card grid" style="grid-template-columns:190px 40px 230px 40px 1fr;align-items:center;margin:0 0 16px;padding:20px">
<div><b style="font-size:17px">Organization ${n}</b><div class=mut>Admin connects once</div></div><div class=arrow>&#10140;</div>
<div><span class="chip g">Connected</span><div style="margin-top:6px;font-weight:600">videos@${c}.example</div><div class=mut>Google account ${n}</div></div><div class=arrow>&#10140;</div>
<div><b>Google Drive ${n}</b><div class=mut style="font-size:14px">&#128193; Yoga competition videos<br>&nbsp;&nbsp;&nbsp;&#128193; ${n === 'A' ? 'State Meet - COMP001' : 'City Cup - COMP014'}<br>&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&#127910; MP4 videos</div></div></div>`;

const pics = {
  'organization_connection/05_choose_account': `<div class="win center"><div class=mut>Sign in with Google</div><h1 style="margin:14px 0 4px">Choose an account</h1><div class=mut style="margin-bottom:18px">to continue to <b>yogacompetition.in</b></div>
<div class="hl" data-n=1 style="padding:10px;display:flex;gap:12px"><span class=av>Y</span><div><b>Example Yoga Association</b><div class=mut>videos@yoga-a.example</div></div></div>
<div style="padding:22px 10px 14px;display:flex;gap:12px"><span class=av>P</span><div><b>Personal account</b><div class=mut>personal@mail.example</div></div></div>
<div class="hl" data-n=2 style="padding:12px 10px;font-weight:600">Use another account</div></div>`,
  'organization_connection/06_grant_permission': `<div class="win center" style="width:520px"><div class=mut>Sign in with Google</div><div class=hl data-n=1 style="margin:16px 0 20px;padding:4px 6px"><h1 style="margin:0">yogacompetition.in wants access to your Google Account</h1></div>
<div style="display:flex;gap:10px;margin-bottom:18px;align-items:center"><span class=av>Y</span>videos@yoga-a.example</div>
<div class="hl" data-n=2 style="padding:12px 14px"><b>See, edit, create and delete only the specific Google Drive files you use with this app</b><div class=mut style="margin-top:4px">Permission: drive.file</div></div>
<div style="display:flex;justify-content:flex-end;gap:16px;margin-top:28px"><span class="btn o">Cancel</span><span class="btn hl" data-n=3>Continue</span></div></div>`,
  'organization_connection/09_connection_overview': `<div style="font-size:19px;font-weight:600;margin-bottom:14px">One application, separate Google Drives</div>${org('A', 'yoga-a')}${org('B', 'yoga-b')}`,
  'google_cloud_project/01_project_selector': `<div class=win><div class=top>Google Cloud <span class="sel hl" data-n=1>Yoga App Project &#9662;</span><span class=srch>Search</span></div><div class=main style="background:#f6f8f7;padding:26px 60px 30px"><div class=card style="padding:22px 28px;margin:0">
<div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:18px"><h1 style="margin:0">Select a project</h1><span class="btn o hl" data-n=3>New project</span></div><div class="in mut" style="margin-bottom:18px">Search projects and folders</div>
<div class="row mut" style="padding:0 12px 6px;font-weight:600"><span style="flex:1">Name</span><span style="width:220px">ID</span></div>
<div class="row hl" data-n=2 style="padding:12px;background:#eaf3fd"><b style="flex:1">Yoga App Project</b><span style="width:220px">yoga-app-example</span></div><div class=row style="padding:16px 12px 4px"><span style="flex:1">Another project</span><span style="width:220px">another-example</span></div></div></div></div>`,
  'google_cloud_project/00_roadmap': `<div style="font-size:19px;font-weight:600;margin-bottom:14px">From nothing to a working connection</div><div class=grid style="grid-template-columns:1fr 1fr 1fr;gap:16px">${[
    ['1', 'Google account', 'Google Drive comes with it', '1'], ['2', 'Google Cloud project', 'One project for this app', '2-3'], ['3', 'Google Drive API', 'Turn it on in the project', '4'],
    ['4', 'Google sign-in settings', 'Branding, Audience, Data Access', '5-8'], ['5', 'OAuth client', 'Create it and save it in the app', '9-10'], ['6', 'Connect and test', 'Allow access and upload a video', '11-13']].map(([n, a, b, c]) => `<div class=win style="padding:18px 20px"><div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:12px"><span class=av>${n}</span><span class="chip g">Step ${c}</span></div><b style="font-size:17px">${a}</b><div class=mut style="margin-top:3px">${b}</div></div>`).join('')}</div>`,
  'google_cloud_project/03_create_account': `<div class=grid style="grid-template-columns:1fr 1fr;gap:26px"><div class=win style="padding:24px 26px"><div class=mut>First page</div><h1 style="margin:10px 0 18px">Sign in</h1>${f('Email or phone', '&nbsp;')}<div style="margin-top:26px"><span class="btn o hl" data-n=1>Create account</span></div></div>
<div class=win style="padding:24px 26px"><div class=mut>Next pages</div><h1 style="margin:10px 0 18px">Create a Google Account</h1>${f('Username', 'videos.yoga-a.example', 2)}<div style="height:10px"></div>${f('Password', '&bull;&bull;&bull;&bull;&bull;&bull;&bull;&bull;&bull;&bull;&bull;&bull;', 3)}<div style="text-align:right;margin-top:24px"><span class="btn hl" data-n=4>Next</span></div></div></div>`,
  'google_cloud_project/02_new_project': `<div class=win><div class=top>Google Cloud <span class="sel hl" data-n=4>Yoga App Project &#9662;</span><span class=srch>Search</span></div><div class=main style="padding:24px 60px 30px"><h1>New Project</h1>${f('Project name', 'Yoga App Project', 1)}<div class=mut style="margin:12px 0 20px">Project ID: yoga-app-example. It cannot be changed later. <span style="color:#1a66c2;font-weight:600">Edit</span></div>${f('Location', 'No organization', 2)}<div style="margin-top:26px"><span class="btn hl" data-n=3>Create</span> &nbsp; <span class="btn o">Cancel</span></div></div></div>`,
  'drive_api/01_api_library': `<div class=win>${top()}<div class=row><div class=side><b>APIs &amp; Services</b><div>Enabled APIs &amp; services</div><div class="on hl" data-n=1>Library</div><div>Credentials</div></div><div class=main><h1>API Library</h1><div class="in hl" data-n=2 style="margin:4px 0 26px">Google Drive API</div>
<div class="card hl" data-n=3><b style="font-size:17px">Google Drive API</b><div class=mut>Google &middot; Create and manage files in Google Drive</div></div><div class=card style="margin-top:20px"><b>Drive Activity API</b><div class=mut>A different API: do not choose this one</div></div></div></div></div>`,
  'drive_api/02_enable_api': `<div class=grid style="grid-template-columns:1fr 1fr"><div class=win style="padding:22px"><div class=mut>Before</div><h1 style="margin:8px 0 4px">Google Drive API</h1><div class=mut>Product: Google Drive API</div><div style="margin-top:26px"><span class="btn hl" data-n=1>Enable</span></div></div>
<div class=win style="padding:22px"><div class=mut>After</div><h1 style="margin:8px 0 4px">Google Drive API</h1><div class=mut>Product: Google Drive API</div><div style="margin-top:22px;display:flex;gap:26px;align-items:center"><span class="btn o">Manage</span><span class="ok hl" data-n=2 style="padding:4px 10px">&#10004; API enabled</span></div></div></div>`,
  'branding/01_get_started': `<div class=win>${top()}<div class=row><div class="side hl" data-n=2 style="margin:8px"><b>Google Auth Platform</b><div class=on>Overview</div><div>Branding</div><div>Audience</div><div>Clients</div><div>Data Access</div><div>Verification Center</div></div><div class=main style="text-align:center;padding-top:70px"><h1>Google Auth platform not configured yet</h1><p class=mut style="margin:0 0 28px">Set up your app's identity and manage how it signs in with Google.</p><span class="btn hl" data-n=1>Get started</span></div></div></div>`,
  'branding/02_setup_wizard': `<div class=grid style="grid-template-columns:1fr 1fr;gap:26px">
<div class="card hl" data-n=1 style="margin:0"><b>1. App Information</b><div style="height:10px"></div>${f('App name', 'Example Yoga Videos')}${f('User support email', 'support@yoga-a.example')}</div>
<div class="card hl" data-n=2 style="margin:0"><b>2. Audience</b><div style="height:14px"></div><div class=rad><span class=dot></span><div><b>Internal</b><div class=mut>Only one Google Workspace organization</div></div></div><div class=rad><span class="dot on"></span><div><b>External</b><div class=mut>Any Google account. Choose this one.</div></div></div></div>
<div class="card hl" data-n=3 style="margin:0"><b>3. Contact Information</b><div style="height:10px"></div>${f('Email address', 'admin@yoga-a.example')}</div>
<div class="card hl" data-n=4 style="margin:0"><b>4. Finish</b><div class=rad style="margin:12px 0 14px"><span class="box on">&#10003;</span>I agree to the Google API Services: User Data Policy</div><span class="btn o">Continue</span> &nbsp; <span class=btn>Create</span></div></div>`,
  'branding/03_branding_fields': auth('Branding', `<h1>Branding</h1><div class=hl data-n=1 style="padding:6px 8px;margin-bottom:20px"><div class=grid style="grid-template-columns:1fr 1fr">${f('App name', 'Example Yoga Videos')}${f('User support email', 'support@yoga-a.example')}</div></div>
<div class=f><label>App logo (optional)</label><div class="in mut">Leave empty at first</div></div>
<div class=hl data-n=2 style="padding:6px 8px;margin:18px 0 20px">${f('Application home page', 'https://yogacompetition.in')}${f('Application privacy policy link', 'https://yogacompetition.in/#/legal/privacy')}${f('Application terms of service link', 'https://yogacompetition.in/#/legal/terms')}</div>
<div class=grid style="grid-template-columns:1fr 1fr;gap:30px">${f('Authorized domains', 'yogacompetition.in', 3)}${f('Developer contact information', 'admin@yoga-a.example', 4)}</div><span class=btn style="margin-top:8px">Save</span>`),
  'audience/01_audience': auth('Audience', `<h1>Audience</h1><div class=card><b>Publishing status</b><div style="margin:10px 0 12px"><span class="chip y">Testing</span></div><span class="btn hl" data-n=2>Publish app</span></div>
<div class="card hl" data-n=1 style="margin:22px 0"><b>User type</b><div style="margin-top:6px;font-size:16px">External</div></div><div class="card hl" data-n=3 style="margin:0"><b>Test users</b><div class=mut style="margin:4px 0 10px">Only needed while the status is Testing (up to 100 users)</div><span class="btn o">+ Add users</span></div>`),
  'audience/02_testing_vs_production': `<div class=grid style="grid-template-columns:1fr 1fr;gap:22px"><div class=win style="padding:24px"><span class="chip y">Testing</span><h1 style="margin:14px 0 10px">For a short trial only</h1><p>Only the test users you add can connect.</p><div style="display:flex;gap:5px;margin:22px 0 10px">${[1, 2, 3, 4, 5, 6, 7].map(d => `<span class="chip g" style="border-radius:6px;padding:8px 0;width:44px;text-align:center">${d}</span>`).join('')}<span class="chip r" style="border-radius:6px;padding:8px 12px">8</span></div><p class=bad>After 7 days: Reconnect needed</p></div>
<div class=win style="padding:24px"><span class="chip g">In production</span><h1 style="margin:14px 0 10px">For real use</h1><p>Any Google account can connect.</p><div style="margin:22px 0 10px"><span class="chip g" style="border-radius:6px;padding:8px 0;width:100%;text-align:center">No 7-day limit</span></div><p class=ok>The connection stays active</p></div></div>`,
  'data_access/01_data_access': `<div class=win>${top()}<div class=row><div class=side><b>Google Auth Platform</b><div>Branding</div><div>Audience</div><div>Clients</div><div class=on>Data Access</div></div><div class=main><h1>Data Access</h1><span class="btn o hl" data-n=1>Add or remove scopes</span>
<div class=card style="margin-top:24px;padding:18px 22px"><b>Update selected scopes</b><div class="row mut" style="margin:12px 0 8px;font-weight:600"><span style="width:44px"></span><span style="flex:1">Scope</span></div><div class="row hl" data-n=2 style="padding:10px 6px;background:#eaf3fd"><span style="width:38px"><span class="box on" style="display:block">&#10003;</span></span><div><code>https://www.googleapis.com/auth/drive.file</code><div class=mut>Only the files used with this app. Non-sensitive.</div></div></div>
<div class=row style="padding:18px 6px 10px"><span style="width:38px"><span class=box style="display:block"></span></span><div><code>https://www.googleapis.com/auth/drive</code><div class=mut><span class=bad>Do not select.</span> Full access to the Drive. Restricted.</div></div></div><div style="text-align:right;margin-top:8px"><span class="btn hl" data-n=3>Update</span></div></div></div></div></div>`,
  'oauth_client/01_clients': auth('Clients', `<div style="display:flex;gap:34px;align-items:center;margin-bottom:22px"><h1 style="margin:0">OAuth 2.0 Client IDs</h1><span class="btn hl" data-n=2>+ Create client</span></div><div class="row mut" style="font-weight:600;padding:8px 12px;border-bottom:1px solid #e3e8e6"><span style="flex:1">Name</span><span style="width:170px">Type</span><span style="width:150px">Client ID</span></div><div class=mut style="padding:46px;text-align:center">No OAuth clients to display</div>`)
    .replace('<div class="on">Clients', '<div class="on hl" data-n=1>Clients'),
  'oauth_client/02_create_client': auth('Clients', `<h1>Create OAuth client ID</h1><div style="margin-bottom:20px">${f('Application type', 'Web application &#9662;', 1)}</div><div style="margin-bottom:20px">${f('Name', 'Yoga app web', 2)}</div>
<div class=hl data-n=3 style="padding:10px;margin-bottom:22px"><b>Authorized JavaScript origins</b><div class=mut style="margin-bottom:8px">The websites that open Google sign-in</div><div class=in style="margin-bottom:8px">https://yogacompetition.in</div><div class=in style="margin-bottom:10px">https://d1fl9gr1w0091l.cloudfront.net</div><span class="btn o">+ Add URI</span></div>
<div class=hl data-n=4 style="padding:10px;margin-bottom:24px"><b>Authorized redirect URIs</b><div class=mut>Leave empty: this app has no callback URL</div></div><span class="btn hl" data-n=5>Create</span>`),
  'oauth_client/03_client_created': `<div class="win" style="width:680px;margin:0 auto;padding:26px 32px"><h1>OAuth client created</h1><div style="margin-bottom:22px">${f('Client ID', '<code>123456789012-example.apps.googleusercontent.com</code>', 1)}</div><div style="margin-bottom:18px">${f('Client secret', '<code>EXAMPLE-SECRET-DO-NOT-USE</code>', 2)}</div>
<div class="card y" style="background:#fdf0cf;border-color:#f1d58e">Copy the secret now. Later, only its last four characters are shown.</div><div style="display:flex;justify-content:space-between;margin-top:22px"><span class="btn o hl" data-n=3>Download JSON</span><span class=btn>OK</span></div></div>`,
  'verification/01_ready_check': `<div class=win style="padding:22px 26px"><h1>Ready for real use?</h1>${[
    ['Google Drive API', 'APIs &amp; Services', 'Enabled'], ['App name and emails', 'Google Auth Platform > Branding', 'Saved'], ['User type', 'Google Auth Platform > Audience', 'External'],
    ['Publishing status', 'Google Auth Platform > Audience', 'In production'], ['Scope', 'Google Auth Platform > Data Access', 'drive.file only'], ['OAuth client', 'Google Auth Platform > Clients', 'Web application + origins'],
    ['Google requests', 'Google Auth Platform > Verification Center', 'Nothing open']].map(([a, b, c]) => `<div class=row style="padding:11px 4px;border-top:1px solid #e3e8e6;align-items:center"><span class=ok style="width:34px;font-size:18px">&#10004;</span><b style="width:210px">${a}</b><span class=mut style="flex:1">${b}</span><span class="chip g">${c}</span></div>`).join('')}</div>`,
  'verification/02_two_organizations': `<div class=grid style="grid-template-columns:1fr 1fr;gap:22px">${['A', 'B'].map(n => `<div class=win style="padding:22px"><h1>Organization ${n}</h1><p style="margin-bottom:12px"><span class="chip g">Connected</span> &nbsp;videos@yoga-${n.toLowerCase()}.example</p>${['Shows only account ' + n, 'Test MP4 is in Drive ' + n, 'Video plays and downloads', 'Photo upload still works'].map(t => `<div style="padding:7px 0"><span class=ok>&#10004;</span> &nbsp;${t}</div>`).join('')}</div>`).join('')}</div><div class=card style="margin:18px 0 0;text-align:center">The two connections never mix: each organization sees and uses only its own account.</div>`,
  'troubleshooting/01_common_errors': `<div class=grid>${[
    ['Error 400: origin_mismatch', 'The app\'s web address is not registered', 'Clients > Authorized JavaScript origins'],
    ['Access blocked / Error 403: access_denied', 'The app is in Testing and the account is not a test user', 'Audience > Publish app'],
    ['Google Drive API is not enabled', 'The API is off in this project', 'APIs &amp; Services > Library'],
    ['Reconnect needed every 7 days', 'The app is still in Testing', 'Audience > Publish app']].map(([a, b, c]) => `<div class=win style="display:grid;grid-template-columns:1fr 40px 330px;padding:15px 20px;align-items:center"><div><div class=bad style="font-size:16px">${a}</div><div class=mut>${b}</div></div><div class=arrow>&#10140;</div><div><div class=mut>Fix it here</div><b>${c}</b></div></div>`).join('')}</div>`,
};

(async () => {
  const puppeteer = (await load()).default;
  const browser = await puppeteer.launch({ executablePath: CHROME, headless: true });
  await Promise.all(Object.entries(pics).filter(([n]) => n.includes(filter)).map(async ([name, html]) => {
    const page = await browser.newPage();
    await page.setViewport({ width: 960, height: 600, deviceScaleFactor: 1.5 });
    await page.setContent(`<style>${css}</style><div id=c>${html}<div class=foot>Example illustration. Not a real Google screen; the layout may differ.</div></div>`);
    const file = path.join(out, `${name}.jpg`);
    fs.mkdirSync(path.dirname(file), { recursive: true });
    await (await page.$('#c')).screenshot({ path: file, type: 'jpeg', quality: 88 });
    await page.close();
  }));
  await browser.close();
  console.log('drawn');
})();
