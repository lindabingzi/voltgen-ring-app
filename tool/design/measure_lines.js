// Measures Chromium's `line-height: normal` for every font size the
// prototype uses, with the reference font. extract_tokens.py turns these into
// explicit heights so Flutter text boxes match the CSS ones.
//
//   node tool/design/measure_lines.js
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');

const root = path.resolve(__dirname, '../..');
const font = path.join(root, 'test/pixel/fonts/NotoSansJP.ttf');
const tokens = JSON.parse(fs.readFileSync(path.join(root, 'design/tokens.json')));
const sizes = [...new Set(Object.values(tokens).flatMap((t) => t.text.map((x) => x.size)))].sort((a, b) => a - b);

(async () => {
  const b = await chromium.launch();
  const p = await b.newPage();
  // A file:// page, so the file:// font is allowed to load (about:blank
  // silently falls back to a system font with other metrics).
  const tmp = path.join(require('os').tmpdir(), 'vg_measure_lines.html');
  fs.writeFileSync(
    tmp,
    `<style>@font-face{font-family:V;src:url('file://${font}');font-weight:100 900}*{font-family:V;margin:0}</style>` +
      sizes.map((s) => `<div style="font-size:${s}px">ルナ7Ag</div>`).join(''),
  );
  await p.goto('file://' + tmp);
  await p.evaluate(() => document.fonts.ready);
  const loaded = await p.evaluate(() => document.fonts.check('16px V'));
  if (!loaded) throw new Error('reference font did not load');
  await p.waitForTimeout(300);
  const h = await p.evaluate(() =>
    Object.fromEntries([...document.querySelectorAll('div')].map((d) => [d.style.fontSize.replace('px', ''), d.getBoundingClientRect().height])),
  );
  fs.writeFileSync(path.join(root, 'design/line_heights.json'), JSON.stringify(h, null, 1) + '\n');
  await b.close();
  console.log(`${sizes.length} sizes`);
})();
