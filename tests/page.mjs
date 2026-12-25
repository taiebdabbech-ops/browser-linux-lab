// Opens the page in Chrome: first visit, typing, the mission, saving, coming back, starting fresh.
// CHROME=/path/to/chrome if it is not in the usual place.
import { chromium } from 'playwright-core';
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';

const root = path.join(import.meta.dirname, '../dist');
const types = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.wasm': 'application/wasm' };
const server = http.createServer((q, r) => {
  const file = path.join(root, path.normalize(decodeURIComponent(new URL(q.url, 'http://x').pathname)).replace(/\/$/, '/index.html'));
  if (!file.startsWith(root) || !fs.existsSync(file)) return r.writeHead(404).end();
  r.writeHead(200, { 'content-type': types[path.extname(file)] ?? 'application/octet-stream' }); fs.createReadStream(file).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise(ok => server.on('listening', ok));

const browser = await chromium.launch({ ...(process.env.CHROME ? { executablePath: process.env.CHROME } : { channel: 'chrome' }), args: ['--no-sandbox'] });
const page = await browser.newPage({ viewport: { width: 1280, height: 760 } }), errors = [];
page.on('pageerror', e => errors.push(String(e)));
const screen = () => page.evaluate(() => [...document.querySelectorAll('.xterm-rows>div')].map(d => d.textContent.trimEnd()).join('\n'));
const ready = async label => { const t = Date.now(); await page.waitForSelector('#load', { state: 'detached', timeout: 180000 }); console.log(`ok   ${label} (${((Date.now() - t) / 1000).toFixed(1)} s)`); await page.waitForTimeout(1500); };
const type = async (command, expected) => {
  await page.keyboard.type(command); await page.keyboard.press('Enter');
  for (const end = Date.now() + 60000; !expected.test(await screen());) { if (Date.now() > end) throw Error(`no ${expected} after ${command}\n${await screen()}`); await page.waitForTimeout(150); }
  console.log('ok   ' + command);
};
const check = async expected => {
  await page.click('#act'); await page.waitForFunction(t => document.getElementById('verdict').textContent.includes(t), expected, { timeout: 160000 });
  console.log('ok   mission: ' + expected);
};
try {
  await page.goto(`http://127.0.0.1:${server.address().port}/`); await ready('first visit');
  await type('sudo id', /uid=0\(root\)/); await type('curl http://server', /It works/);
  await page.click('#more'); await page.click('#panel li button >> nth=1'); await page.keyboard.press('Enter');
  await page.waitForFunction(() => document.querySelector('.xterm-rows').textContent.includes('all invented')); console.log('ok   command from the list');
  await page.click('#goal'); await page.click('#act');
  await type('clear; until journalctl -u ssh | grep -oE "from 10[.0-9]+" | tail -1 > who; grep 10 who; do sleep 1; done', /^from 10\.10\.0\.1\d\d$/m);
  await check('attacker still gets in');
  await type('clear; sudo iptables -A INPUT -s $(cut -c6- who) -j DROP; rm who; echo blo""cked', /^blocked$/m); await check('Mission complete');
  // The check attacks a copy. In the visitor's own machine, no normal visitor (10.10.0.20) ever connected.
  await type('clear; journalctl -u ssh | grep -c "10.10.0.20 "; echo cou""nted', /^0\ncounted$/m); await page.click('#goal');
  await type('clear; echo kept > mine; ls', /mine\s+practice/); await page.click('#save');
  await page.waitForFunction(() => document.getElementById('note').textContent.startsWith('Saved in'), null, { timeout: 120000 }); console.log('ok   saved');
  await page.reload(); await ready('second visit, from the save'); await type('clear; cat mine', /^kept$/m);
  await page.click('#goal'); await page.waitForFunction(() => document.getElementById('act').textContent === 'Check my answer'); await check('Mission complete'); await page.click('#goal');
  await page.click('#fresh'); await page.click('#fresh'); await page.waitForSelector('#load'); await ready('start fresh'); await type('clear; ls mine', /No such file/);
  if (errors.length) throw Error(errors.join('\n'));
  if (process.env.SHOT) await page.screenshot({ path: process.env.SHOT });
} finally { await browser.close(); server.close(); }
