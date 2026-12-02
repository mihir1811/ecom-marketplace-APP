// Serves a Flutter web build and captures routes at Pixel-class phone size.
// usage: node capture.js <webDir> <outDir> route1 route2 ...   (route "name=/path")
const http = require('http');
const fs = require('fs');
const path = require('path');
const puppeteer = require('puppeteer-core');

const [webDir, outDir, ...routes] = process.argv.slice(2);
const types = { '.html': 'text/html', '.js': 'application/javascript', '.mjs': 'application/javascript', '.wasm': 'application/wasm', '.json': 'application/json', '.png': 'image/png', '.jpg': 'image/jpeg', '.svg': 'image/svg+xml', '.ttf': 'font/ttf', '.otf': 'font/otf', '.css': 'text/css', '.glb': 'model/gltf-binary', '.bin': 'application/octet-stream', '.frag': 'application/octet-stream' };
const server = http.createServer((req, res) => {
  let p = decodeURIComponent(req.url.split('?')[0]);
  let f = path.join(webDir, p);
  if (!fs.existsSync(f) || fs.statSync(f).isDirectory()) f = path.join(webDir, 'index.html');
  res.writeHead(200, { 'Content-Type': types[path.extname(f)] || 'application/octet-stream' });
  fs.createReadStream(f).pipe(res);
});

(async () => {
  await new Promise(r => server.listen(8765, '127.0.0.1', r));
  fs.mkdirSync(outDir, { recursive: true });
  const browser = await puppeteer.launch({
    executablePath: 'C:/Program Files/Google/Chrome/Application/chrome.exe',
    headless: 'new',
    args: ['--use-angle=d3d11', '--enable-gpu', '--ignore-gpu-blocklist', '--lang=en-IN'],
  });
  const page = await browser.newPage();
  await page.emulate({
    viewport: { width: 393, height: 852, deviceScaleFactor: 3, isMobile: true, hasTouch: true },
    userAgent: 'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36',
  });
  await page.emulateMediaFeatures([{ name: 'prefers-color-scheme', value: process.env.DARK ? 'dark' : 'light' }]);
  page.on('pageerror', e => console.log('pageerror', String(e).slice(0, 200)));
  const wait = ms => new Promise(r => setTimeout(r, ms));
  let first = true;
  for (const r of routes) {
    const [name, rest] = r.split('=');
    const [route, ...steps] = rest.split('|');
    const url = `http://127.0.0.1:8765/#${route}`;
    if (first) { await page.goto(url, { waitUntil: 'networkidle2', timeout: 120000 }); first = false; await wait(9000); }
    else { await page.evaluate(u => { location.hash = u; }, route); await wait(+process.env.WAIT || 7000); }
    for (const st of steps) {
      const [k, v] = [st[0], st.slice(1)];
      if (k === '@') { const [x, y] = v.split(',').map(Number); await page.mouse.click(x, y); await wait(4000); }
      if (k === '~') { await page.mouse.move(196, 500); await page.mouse.wheel({ deltaY: +v }); await wait(2500); }
      if (k === 'w') await wait(+v);
      if (k === 't') { const [x, y] = v.split(',').map(Number); await page.touchscreen.tap(x, y); await wait(5000); }
    }
    await page.screenshot({ path: path.join(outDir, `${name}.png`) });
    console.log('shot', name);
  }
  await browser.close();
  server.close();
})().catch(e => { console.error(e); process.exit(1); });
