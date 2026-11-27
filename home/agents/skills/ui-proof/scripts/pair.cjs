// node pair.cjs OUT "label" BEFORE AFTER x0 y0 x1 y1 [width]: stacks the same crop
// (source pixels) of two screenshots, labelled Before and After, for docs.
const { chromium } = require('./browser.cjs');
const fs = require('fs'), path = require('path');
const [out, label, a, b, ...box] = process.argv.slice(2);
const [x0, y0, x1, y1, width = x1 - x0] = box.map(Number);
const k = width / (x1 - x0), w = Math.round((x1 - x0) * k), h = Math.round((y1 - y0) * k);
const uri = (p) => 'data:image/png;base64,' + fs.readFileSync(p).toString('base64');
const box2 = process.env.BOX2 ? process.env.BOX2.split(',').map(Number) : [x0, y0, x1, y1];
const names = (process.env.LABELS || 'Before,After').split(',');
const panel = (name, p, bx = [x0, y0]) => `<div class=t>${name} · ${label}</div><div class=c style="width:${w}px;height:${h}px;background-image:url(${uri(p)});background-position:${-bx[0] * k}px ${-bx[1] * k}px;background-size:auto"></div>`;
(async () => {
  const sizes = await (async () => { const { PNG } = require('pngjs'); const s = PNG.sync.read(fs.readFileSync(a)); return [s.width, s.height]; })();
  const html = `<html><body style="margin:0;background:#0c0d10;font:600 15px -apple-system,system-ui,sans-serif;color:#dce0e6"><div id=w style="display:inline-block;padding:14px">
    ${panel(names[0], a).replace('background-size:auto', `background-size:${sizes[0] * k}px ${sizes[1] * k}px`)}<div style="height:14px"></div>${panel(names[1], b, box2).replace('background-size:auto', `background-size:${sizes[0] * k}px ${sizes[1] * k}px`)}</div>
    <style>.t{margin:0 0 8px}.c{border:1px solid #2a2e36;border-radius:6px}</style></body></html>`;
  const browser = await require('./browser.cjs').launch();
  const page = await browser.newPage({ viewport: { width: w + 60, height: h * 2 + 140 } });
  await page.setContent(html); await page.locator('#w').screenshot({ path: out }); await browser.close();
  console.log(out, w, 'x', h * 2);
})();
