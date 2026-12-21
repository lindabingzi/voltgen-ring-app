// Renders every app screen of the frozen design baseline to a reference PNG.
//
//   node tool/design/render_refs.js            # all screens
//   node tool/design/render_refs.js Today Kiroku
//
// Rules applied on top of the prototype (mochi, 2026-12-20: follow the
// design exactly, only the device is called リング):
//   - every font is replaced by test/pixel/fonts/NotoSansJP.ttf, the same
//     file the Flutter pixel tests load, so text can be compared;
//   - animations jump to their end state;
//   - the word 指輪 is replaced by リング.
//
// design/baseline/screens/support.js is the prototype canvas runtime
// (artifact-type/dc-runtime.js of the same canvas version). Without it the
// screens built from templates render as raw {{ }} text.
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');
const { appScreens } = require('./screens');

const root = path.resolve(__dirname, '../..');
const baseline = path.join(root, 'design/baseline');
const outDir = path.join(root, 'design/reference');
const font = path.join(root, 'test/pixel/fonts/NotoSansJP.ttf');

const css = `
@font-face { font-family: 'VGRef'; src: url('file://${font}'); font-weight: 100 900; }
*, *::before, *::after { font-family: 'VGRef' !important;
  animation-delay: -60s !important; animation-duration: 0s !important;
  transition: none !important; caret-color: transparent !important; }
`;

function renameDevice() {
  const walk = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
  for (let n = walk.nextNode(); n; n = walk.nextNode()) {
    if (n.nodeValue.includes('指輪')) n.nodeValue = n.nodeValue.replaceAll('指輪', 'リング');
  }
  for (const el of document.querySelectorAll('[aria-label],[placeholder],[title]')) {
    for (const a of ['aria-label', 'placeholder', 'title']) {
      const v = el.getAttribute(a);
      if (v && v.includes('指輪')) el.setAttribute(a, v.replaceAll('指輪', 'リング'));
    }
  }
}

(async () => {
  const only = process.argv.slice(2);
  const screens = appScreens(baseline).filter((s) => !only.length || only.includes(s.name));
  fs.mkdirSync(outDir, { recursive: true });
  const browser = await chromium.launch();
  for (const s of screens) {
    const page = await browser.newPage({ viewport: { width: s.w, height: s.h }, deviceScaleFactor: 1 });
    try {
      await page.goto('file://' + path.join(baseline, 'screens', s.file), { waitUntil: 'networkidle', timeout: 20000 });
    } catch (_) { /* video posters etc. may keep the network busy */ }
    await page.addStyleTag({ content: css });
    await page.evaluate(renameDevice);
    await page.evaluate(() => document.fonts.ready);
    await page.waitForTimeout(200);
    await page.screenshot({ path: path.join(outDir, s.name + '.png') });
    await page.close();
  }
  await browser.close();
  fs.writeFileSync(path.join(outDir, 'index.json'), JSON.stringify(screens, null, 1) + '\n');
  console.log(`rendered ${screens.length} screens`);
})();
