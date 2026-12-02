// Composes Play Store screenshots (1080x1920) from raw captures + slides.json.
// usage: node compose.js <slides.json> <rawDir> <fontsDir> <markSvg> <outDir>
const fs = require('fs');
const path = require('path');
const puppeteer = require('puppeteer-core');

const [specFile, rawDir, fontsDir, markSvg, outDir] = process.argv.slice(2);
const spec = JSON.parse(fs.readFileSync(specFile, 'utf8'));
const fileUrl = p => 'file:///' + path.resolve(p).replace(/\\/g, '/');
const mark = fs.readFileSync(markSvg, 'utf8').replace(/fill="#FFFFFF"/g, 'fill="currentColor"');
const font = (fam, file, style = 'normal', weight = 400) =>
  `@font-face{font-family:'${fam}';src:url('${fileUrl(path.join(fontsDir, file))}');font-style:${style};font-weight:${weight}}`;

const css = `
${font('Serif', 'InstrumentSerif-Regular.ttf')}
${font('Serif', 'InstrumentSerif-Italic.ttf', 'italic')}
${font('Sans', 'Manrope-Regular.ttf', 'normal', 400)}
${font('Sans', 'Manrope-Medium.ttf', 'normal', 500)}
${font('Sans', 'Manrope-SemiBold.ttf', 'normal', 600)}
${font('Sans', 'Manrope-Bold.ttf', 'normal', 700)}
*{margin:0;padding:0;box-sizing:border-box}
html,body{width:1080px;height:1920px;overflow:hidden}
body{position:relative;font-family:'Sans';color:#F3EEE6;-webkit-font-smoothing:antialiased}
.bg{position:absolute;inset:0;background:
  radial-gradient(900px 700px at var(--gx,78%) var(--gy,18%), rgba(217,187,132,.20), transparent 70%),
  radial-gradient(800px 900px at 10% 95%, rgba(156,122,69,.16), transparent 70%),
  linear-gradient(180deg,#121014 0%,#0A0A0C 55%,#0B0A09 100%)}
body.light{color:#16140F}
body.light .bg{background:
  radial-gradient(900px 700px at var(--gx,80%) var(--gy,15%), rgba(217,187,132,.38), transparent 70%),
  radial-gradient(800px 900px at 8% 96%, rgba(156,122,69,.18), transparent 70%),
  linear-gradient(180deg,#F8F4EC 0%,#F3EDE2 100%)}
.wm{position:absolute;width:1300px;height:1300px;right:-430px;top:-330px;color:#D9BB84;opacity:.07}
body.light .wm{color:#9C7A45;opacity:.09}
.wm svg{width:100%;height:100%}
.head{position:absolute;left:90px;right:80px;top:110px}
.lock{display:flex;align-items:center;gap:16px;margin-bottom:44px}
.lock .m{width:34px;height:34px;color:#D9BB84}
body.light .lock .m{color:#9C7A45}
.lock .m svg{width:100%;height:100%;display:block}
.lock span{font:600 24px 'Sans';letter-spacing:8px}
.eyebrow{font:700 23px 'Sans';letter-spacing:6px;text-transform:uppercase;color:#D9BB84;margin-bottom:26px}
body.light .eyebrow{color:#9C7A45}
h1{font:400 122px/0.98 'Serif';letter-spacing:-1.5px}
h1 em{font-style:italic;color:#D9BB84}
body.light h1 em{color:#9C7A45}
.sub{margin-top:30px;font:500 36px/1.4 'Sans';color:rgba(243,238,230,.70);max-width:860px}
body.light .sub{color:#6A645A}
.chips{display:flex;gap:14px;margin-top:34px;flex-wrap:wrap}
.chip{font:600 24px 'Sans';padding:14px 26px;border-radius:999px;border:1.5px solid rgba(217,187,132,.45);color:#EBD9B4;background:rgba(217,187,132,.08)}
body.light .chip{border-color:rgba(156,122,69,.4);color:#7A5E33;background:rgba(156,122,69,.07)}
.phone{position:absolute;left:50%;transform:translateX(-50%) rotate(var(--rot,0deg));transform-origin:50% 0;
  width:var(--pw,690px);border-radius:96px;padding:20px;background:linear-gradient(145deg,#2C2A2E,#0E0D10 40%,#1C1B1F);
  box-shadow:0 0 0 2px #3A383D inset,0 60px 120px rgba(0,0,0,.55),0 20px 40px rgba(0,0,0,.35)}
body.light .phone{box-shadow:0 0 0 2px #3A383D inset,0 60px 120px rgba(60,45,20,.30),0 20px 40px rgba(60,45,20,.18)}
.screen{position:relative;border-radius:78px;overflow:hidden;background:#fff;aspect-ratio:393/852}
.screen img{width:100%;display:block}
.cam{position:absolute;top:26px;left:50%;width:30px;height:30px;margin-left:-15px;border-radius:50%;background:#050505;box-shadow:0 0 0 3px #161616}
.callout{position:absolute;border-radius:28px;overflow:hidden;background:#fff;
  box-shadow:0 40px 80px rgba(0,0,0,.45),0 0 0 1.5px rgba(217,187,132,.55)}
.callout img{display:block;position:absolute}
.tag{position:absolute;font:700 22px 'Sans';letter-spacing:3px;text-transform:uppercase;padding:12px 22px;border-radius:999px;background:#D9BB84;color:#16140F;box-shadow:0 16px 30px rgba(0,0,0,.35)}
`;

function slideHtml(s) {
  const lock = s.lockup ? `<div class="lock"><div class="m">${mark}</div><span>GEMWORLD</span></div>` : '';
  const eyebrow = s.eyebrow ? `<div class="eyebrow">${s.eyebrow}</div>` : '';
  const chips = s.chips ? `<div class="chips">${s.chips.map(c => `<div class="chip">${c}</div>`).join('')}</div>` : '';
  const img = fileUrl(path.join(rawDir, s.shot));
  const ph = s.phone || {};
  const phone = `<div class="phone" style="top:${ph.top ?? 760}px;--pw:${ph.width ?? 690}px;--rot:${ph.rot ?? 0}deg">
    <div class="screen"><img src="${img}"><div class="cam"></div></div></div>`;
  // callout: crop a real region of the capture (in 1179x2556 px) and float it, scaled.
  const callouts = (s.callouts || []).map(c => {
    const shot = fileUrl(path.join(rawDir, c.shot || s.shot));
    const k = c.scale;
    return `<div class="callout" style="left:${c.x}px;top:${c.y}px;width:${c.crop[2] * k}px;height:${c.crop[3] * k}px;transform:rotate(${c.rot || 0}deg)">
      <img src="${shot}" style="width:${1179 * k}px;left:${-c.crop[0] * k}px;top:${-c.crop[1] * k}px"></div>`;
  }).join('');
  const tags = (s.tags || []).map(t => `<div class="tag" style="left:${t.x}px;top:${t.y}px">${t.text}</div>`).join('');
  return `<!doctype html><html><head><meta charset="utf-8"><style>${css}</style></head>
  <body class="${s.theme || ''}" style="--gx:${s.glow?.[0] ?? '78%'};--gy:${s.glow?.[1] ?? '18%'}">
  <div class="bg"></div><div class="wm">${mark}</div>
  <div class="head">${lock}${eyebrow}<h1>${s.title}</h1>${s.sub ? `<div class="sub">${s.sub}</div>` : ''}${chips}</div>
  ${phone}${callouts}${tags}</body></html>`;
}

(async () => {
  fs.mkdirSync(outDir, { recursive: true });
  const browser = await puppeteer.launch({
    executablePath: 'C:/Program Files/Google/Chrome/Application/chrome.exe', headless: 'new',
    args: ['--allow-file-access-from-files'],
  });
  const page = await browser.newPage();
  await page.setViewport({ width: 1080, height: 1920, deviceScaleFactor: 1 });
  const only = process.env.ONLY ? process.env.ONLY.split(',') : null;
  for (const s of spec.slides) {
    if (only && !only.includes(s.id)) continue;
    const htmlPath = path.join(outDir, `_${s.id}.html`);
    fs.writeFileSync(htmlPath, slideHtml(s));
    await page.goto(fileUrl(htmlPath), { waitUntil: 'load' });
    await page.evaluate(() => document.fonts.ready);
    await page.screenshot({ path: path.join(outDir, `${s.id}.png`), omitBackground: false });
    fs.unlinkSync(htmlPath);
    console.log('slide', s.id);
  }
  await browser.close();
})().catch(e => { console.error(e); process.exit(1); });
