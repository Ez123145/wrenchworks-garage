// node shoot.js t1,t2,... outdir   OR   node shoot.js range:start:end outdir  (30 fps)
const { chromium } = require('/opt/npm-tools/node_modules/playwright'); const fs = require('fs');
(async () => {
  const b = await chromium.launch({ executablePath: '/usr/bin/google-chrome', args: ['--no-sandbox', '--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
  const p = await b.newPage({ viewport: { width: 720, height: 1280 } }); const errs = []; p.on('pageerror', e => errs.push(e.message));
  await p.goto('file:///tmp/ep1/ep1.html'); await p.waitForFunction(() => window.ready);
  let ts = process.argv[2]; const out = process.argv[3]; fs.mkdirSync(out, { recursive: true });
  let list; if (ts.startsWith('range:')) { const [, a, z] = ts.split(':').map(Number); list = []; for (let f = Math.round(a * 30); f < Math.round(z * 30); f++) list.push(f / 30); } else list = ts.split(',').map(Number);
  const t0 = Date.now();
  for (const t of list) { const d = await p.evaluate(t => window.frame(t), t); fs.writeFileSync(`${out}/t${String(Math.round(t * 30)).padStart(5, '0')}.jpg`, Buffer.from(d.split(',')[1], 'base64')); }
  console.log('frames', list.length, 'sec/frame', ((Date.now() - t0) / list.length / 1000).toFixed(2), 'ERR', errs.slice(0, 3)); await b.close();
})();
