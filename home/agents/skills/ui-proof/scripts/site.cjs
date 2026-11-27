// node site.cjs <dist dir> <out dir> [widths=320,360,768,1366] [pages=comma list|auto]
// Rendered-page checks for any static build: generic layout checks plus the
// rules some projects write down (RULES=calm: one primary button per view, no
// exclamation marks in controls, no hype words, no box in a box, nothing said twice). Read-only.
const { chromium } = require('./browser.cjs');
const { PNG } = require('pngjs');
const fs = require('fs'), path = require('path');
const [dist, out, widthArg, pageArg] = process.argv.slice(2);
const widths = (widthArg || '320,360,768,1366').split(',').map(Number);
const RULES = process.env.RULES || '';
const SCHEME = process.env.SCHEME || 'dark';
fs.mkdirSync(out, { recursive: true });

function autoPages() {
  const found = [];
  const walk = (d) => { for (const n of fs.readdirSync(d)) { const p = path.join(d, n); if (fs.statSync(p).isDirectory()) walk(p); else if (n === 'index.html') found.push('/' + path.relative(dist, d).split(path.sep).join('/') + (d === dist ? '' : '/')); } };
  walk(dist);
  const pages = found.map((p) => p.replace('//', '/')).sort();
  const puzzles = pages.filter((p) => /^\/puzzles\/./.test(p));
  return [...pages.filter((p) => !/^\/puzzles\/./.test(p)), ...puzzles.slice(0, 2)];
}
const pages = pageArg && pageArg !== 'auto' ? pageArg.split(',') : autoPages();

const decode = (buf) => PNG.sync.read(buf);

// Everything measured inside the page. Returns plain data.
function measure({ rules, phone }) {
  const vis = (el) => { const r = el.getBoundingClientRect(); const cs = getComputedStyle(el); return r.width > 0 && r.height > 0 && cs.visibility !== 'hidden' && cs.display !== 'none' && +cs.opacity > 0.05; };
  const label = (el) => { const id = el.id ? '#' + el.id : ''; const cls = typeof el.className === 'string' && el.className.trim() ? '.' + el.className.trim().split(/\s+/).slice(0, 2).join('.') : ''; return el.tagName.toLowerCase() + id + cls; };
  const text = (el) => (el.innerText || el.textContent || '').replace(/\s+/g, ' ').trim().slice(0, 60);
  const res = {};
  // 1. Sideways page scroll, and what sticks out.
  res.hscroll = Math.max(0, document.documentElement.scrollWidth - innerWidth);
  if (res.hscroll) res.hscrollBy = [...document.querySelectorAll('body *')].filter((e) => vis(e) && e.getBoundingClientRect().right > innerWidth + 1 && !e.closest('[data-scroll], .scroller'))
    .map((e) => [label(e), Math.round(e.getBoundingClientRect().right - innerWidth)]).sort((a, b) => b[1] - a[1]).slice(0, 4);
  // 2. Text cut short by its own box.
  const owners = new Set();
  const tw = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT, { acceptNode: (n) => n.textContent.trim() && !n.parentElement.closest('svg, script, style, noscript, [hidden], [aria-hidden=true]') ? 1 : 3 });
  const lines = [];
  for (let n; (n = tw.nextNode());) {
    const el = n.parentElement; if (!vis(el)) continue; owners.add(el);
    const range = document.createRange(); range.selectNodeContents(n);
    for (const r of range.getClientRects()) if (r.width > 2 && r.height > 4) lines.push({ x: r.left, y: r.top + scrollY, w: r.width, h: r.height, el });
  }
  res.cut = [];
  for (const el of owners) {
    let box = el; for (let i = 0; i < 3 && box; i++, box = box.parentElement) {
      const cs = getComputedStyle(box);
      if (cs.overflowX !== 'visible' && box.scrollWidth > box.clientWidth + 1 && box.clientWidth > 0) { res.cut.push([label(box), text(box), cs.textOverflow === 'ellipsis' ? 'ellipsis' : 'clipped']); break; }
    }
  }
  // 3. Contrast of text against its nearest solid background.
  const rgb = (c) => { const m = c.match(/[\d.]+/g); return m ? m.map(Number) : [0, 0, 0, 0]; };
  const lum = ([r, g, b]) => { const f = (v) => { v /= 255; return v <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4; }; return 0.2126 * f(r) + 0.7152 * f(g) + 0.0722 * f(b); };
  const bgOf = (el) => { const stack = []; for (let e = el; e; e = e.parentElement) { const c = rgb(getComputedStyle(e).backgroundColor); if ((c[3] ?? 1) > 0) { stack.push(c); if ((c[3] ?? 1) >= 1) break; } } let base = [...(stack.pop() || rgb(getComputedStyle(document.documentElement).backgroundColor))]; while (stack.length) { const c = stack.pop(), a = c[3] ?? 1; base = [0, 1, 2].map((i) => c[i] * a + base[i] * (1 - a)); } return base; };
  const seenContrast = new Map();
  for (const el of owners) {
    const cs = getComputedStyle(el); const fg = rgb(cs.color); const bg = bgOf(el); const a = fg[3] ?? 1;
    const fgm = [0, 1, 2].map((i) => fg[i] * a + bg[i] * (1 - a));
    const L1 = lum(fgm), L2 = lum(bg); const ratio = (Math.max(L1, L2) + 0.05) / (Math.min(L1, L2) + 0.05);
    const size = parseFloat(cs.fontSize), bold = +cs.fontWeight >= 700; const large = size >= 24 || (bold && size >= 18.66);
    const need = large ? 3 : 4.5;
    if (ratio < need && !el.closest('[disabled], [aria-disabled=true]')) { const k = cs.color + '|' + bg.join(); if (!seenContrast.has(k)) seenContrast.set(k, [label(el), text(el), +ratio.toFixed(2), need]); }
  }
  res.contrast = [...seenContrast.values()];
  // 4. Tap targets under 24px on phones (inline links in running text are exempt).
  res.smallTargets = phone ? [...document.querySelectorAll('a, button, input, select, textarea, summary, [role=button], [role=tab], [role=radio], [role=checkbox]')].filter((e) => {
    if (!vis(e) || e.type === 'hidden') return false; const r = e.getBoundingClientRect();
    if (e.tagName === 'A' && getComputedStyle(e).display === 'inline' && [...e.parentElement.childNodes].some((n) => n !== e && n.nodeType === 3 && n.textContent.trim())) return false;
    if (e.matches('input[type=radio], input[type=checkbox]') && e.closest('label')) return false;
    return r.width < 24 || r.height < 24;
  }).map((e) => { const r = e.getBoundingClientRect(); return [label(e), text(e) || e.getAttribute('aria-label') || '', Math.round(r.width) + 'x' + Math.round(r.height)]; }) : [];
  // 5. Fonts actually used, and whether each loaded.
  const fams = new Map(); for (const el of owners) { const f = getComputedStyle(el).fontFamily.split(',')[0].replace(/["']/g, '').trim(); fams.set(f, (fams.get(f) || 0) + 1); }
  res.fonts = [...fams].map(([f, n]) => [f, n, document.fonts.check(`16px "${f}"`)]);
  // 6. Density of the first screen: how many separate things ask for attention.
  {
    const inFirst = (e) => { const r = e.getBoundingClientRect(); return r.bottom > 0 && r.top < innerHeight && r.right > 0 && r.left < innerWidth; };
    const firstOwners = [...owners].filter(inFirst);
    const styles = new Set(firstOwners.map((e) => { const cs = getComputedStyle(e); return [Math.round(parseFloat(cs.fontSize)), cs.fontWeight, cs.fontFamily.split(',')[0], cs.textTransform, cs.letterSpacing].join('/'); }));
    const controls = [...document.querySelectorAll('a, button, input, select, textarea, summary, [role=button], [role=tab], [role=radio]')].filter((e) => vis(e) && inFirst(e));
    const surfaces = [...document.querySelectorAll('body *')].filter((e) => { if (!vis(e) || !inFirst(e)) return false; const cs = getComputedStyle(e); const r = e.getBoundingClientRect(); if (r.width < 40 || r.height < 24) return false; const b = ['Top', 'Right', 'Bottom', 'Left'].filter((s) => parseFloat(cs['border' + s + 'Width']) > 0 && cs['border' + s + 'Style'] !== 'none' && (rgb(cs['border' + s + 'Color'])[3] ?? 1) > 0).length; return b >= 3 || ((rgb(cs.backgroundColor)[3] ?? 1) > 0 && cs.backgroundColor !== getComputedStyle(e.parentElement).backgroundColor); });
    const big = firstOwners.filter((e) => parseFloat(getComputedStyle(e).fontSize) >= 26);
    const words = firstOwners.reduce((n, e) => n + [...e.childNodes].filter((c) => c.nodeType === 3).map((c) => c.textContent.trim().split(/\s+/).filter(Boolean).length).reduce((a, b) => a + b, 0), 0);
    res.density = { textStyles: styles.size, controls: controls.length, surfaces: surfaces.length, focalPoints: big.length, words };
  }
  // 7. The project's written rules.
  if (rules === 'calm') {
    const inView = (e) => { const r = e.getBoundingClientRect(); return r.bottom > 0 && r.top < innerHeight; };
    const primaries = [...document.querySelectorAll('[data-variant="primary"]')].filter(vis);
    res.primaryButtons = { page: primaries.length, firstView: primaries.filter(inView).length, labels: primaries.map(text) };
    res.exclamations = [...document.querySelectorAll('button, a, h1, h2, h3, h4, label, legend, [role=tab], nav, .eyebrow')].filter((e) => vis(e) && !e.closest('code, kbd, .mono, figure, [data-sample], [class*="fig"], [class*="headline"]') && /!/.test(e.innerText || '')).map((e) => [label(e), text(e)]);
    const body = document.body.innerText;
    res.bannedWords = [...new Set((body.match(/\b(unlock\w*|empower\w*|journey\w*|revolutioni\w*)\b/gi) || []).map((w) => w.toLowerCase()))];
    const control = 'button, input, select, textarea, a, label, summary, [role=radio], [role=tab], [role=button], [role=checkbox], [contenteditable]';
    const framed = (e) => { if (!vis(e) || e.matches(control) || e.closest(control)) return false; const cs = getComputedStyle(e); const r = e.getBoundingClientRect(); if (r.width < 40 || r.height < 24) return false;
      const sides = ['Top', 'Right', 'Bottom', 'Left'].filter((s) => parseFloat(cs['border' + s + 'Width']) > 0 && (rgb(cs['border' + s + 'Color'])[3] ?? 1) > 0 && cs['border' + s + 'Style'] !== 'none').length;
      const fill = (rgb(cs.backgroundColor)[3] ?? 1) > 0 && cs.backgroundColor !== getComputedStyle(e.parentElement).backgroundColor && parseFloat(cs.borderRadius) > 0;
      return sides >= 3 || fill; };
    const boxes = [...document.querySelectorAll('main *')].filter(framed);
    const boxSet = new Set(boxes);
    res.boxInBox = boxes.filter((e) => { for (let p = e.parentElement; p && p !== document.body; p = p.parentElement) if (boxSet.has(p)) return true; return false; })
      .map((e) => { let p = e.parentElement; while (!boxSet.has(p)) p = p.parentElement; return [label(p) + ' > ' + label(e), text(e)]; });
    const links = new Map(); for (const a of document.querySelectorAll('main a[href]')) { if (!vis(a)) continue; const k = (a.getAttribute('href') || '').replace(/#.*/, '') + ' | ' + text(a).toLowerCase(); links.set(k, (links.get(k) || 0) + 1); }
    res.saidTwice = [...links].filter(([, n]) => n > 1).map(([k, n]) => [k, n]);
  }
  window.__lines = lines.map(({ x, y, w, h }) => ({ x, y, w, h }));
  window.__lineOwners = lines.map((l) => label(l.el) + ' “' + text(l.el).slice(0, 40) + '”');
  return res;
}

// Decoration over text: the same screen with and without the page's background
// linework, compared only inside the boxes of visible text lines.
async function decorationOverText(page) {
  const height = page.viewportSize().height; const total = await page.evaluate(() => document.documentElement.scrollHeight);
  const crossed = [];
  for (let y = 0; y < Math.min(total, height * 3); y += height) {
    await page.evaluate((y) => window.scrollTo(0, y), y); await page.waitForTimeout(60);
    const sy = await page.evaluate(() => scrollY);
    const on = decode(await page.screenshot());
    await page.addStyleTag({ content: 'body::before, body::after { display: none !important; }' });
    const off = decode(await page.screenshot());
    await page.evaluate(() => document.querySelectorAll('style').forEach((s) => s.textContent.includes('body::before, body::after { display: none') && s.remove()));
    const { lines, owners, dpr } = await page.evaluate(() => ({ lines: window.__lines, owners: window.__lineOwners, dpr: devicePixelRatio }));
    lines.forEach((l, i) => {
      const top = l.y - sy; if (top < 0 || top + l.h > height) return;
      let diff = 0;
      for (let py = Math.floor(top * dpr); py < Math.floor((top + l.h) * dpr); py++) for (let px = Math.floor(l.x * dpr); px < Math.floor((l.x + l.w) * dpr) && px < on.width; px++) {
        const k = (py * on.width + px) * 4; if (Math.abs(on.data[k] - off.data[k]) + Math.abs(on.data[k + 1] - off.data[k + 1]) + Math.abs(on.data[k + 2] - off.data[k + 2]) > 30) diff++;
      }
      if (diff >= 8) crossed.push([owners[i], diff, Math.round(l.y)]);
    });
  }
  return { linesCrossed: crossed.length, examples: [...new Map(crossed.map((c) => [c[0], c])).values()].slice(0, 5) };
}

(async () => {
  const browser = await require('./browser.cjs').launch();
  const results = [];
  try {
    for (const w of widths) {
      const phone = w < 600; const h = phone ? 720 : 768;
      const ctx = await browser.newContext({ viewport: { width: w, height: h }, deviceScaleFactor: 1, colorScheme: SCHEME, reducedMotion: 'reduce' });
      await ctx.route('http://site.local/**', (r) => {
        const u = new URL(r.request().url()); let p = path.join(dist, decodeURIComponent(u.pathname));
        if (fs.existsSync(p) && fs.statSync(p).isDirectory()) p = path.join(p, 'index.html');
        if (!fs.existsSync(p) && fs.existsSync(p + '.html')) p += '.html';
        return fs.existsSync(p) ? r.fulfill({ path: p }) : r.fulfill({ status: 404, body: '' });
      });
      for (const route of pages) {
        const page = await ctx.newPage(); const errors = [];
        page.on('pageerror', (e) => errors.push(e.message.slice(0, 100)));
        try {
          await page.goto(route.startsWith('http') ? route : 'http://site.local' + route, { waitUntil: 'load' }); if (route.startsWith('http')) await page.waitForTimeout(2500);
          await page.evaluate(() => document.fonts.ready); await page.waitForTimeout(150);
          const m = await page.evaluate(measure, { rules: RULES, phone });
          m.decoration = await decorationOverText(page);
          if (m.decoration.linesCrossed || process.env.SHOTS) { await page.evaluate(() => window.scrollTo(0, 0)); await page.screenshot({ path: path.join(out, `${route.replace(/^https?:\/\//, '').replace(/[\/.:?=]/g, '_') || 'home'}-${w}.png`) }); }
          results.push({ route, width: w, errors, ...m });
        } catch (e) { results.push({ route, width: w, error: e.message.split('\n')[0] }); }
        await page.close();
      }
      await ctx.close();
    }
  } finally { await browser.close(); }
  fs.writeFileSync(path.join(out, 'results.json'), JSON.stringify(results, null, 1));
  // Summary: how many page × width runs each check flagged.
  const keys = ['hscroll', 'cut', 'contrast', 'smallTargets', 'decoration', 'primaryButtons', 'exclamations', 'bannedWords', 'boxInBox', 'saidTwice', 'errors'];
  const flagged = (r, k) => k === 'hscroll' ? r.hscroll > 0 : k === 'decoration' ? r.decoration?.linesCrossed > 0 : k === 'primaryButtons' ? r.primaryButtons?.page > 1 : Array.isArray(r[k]) && r[k].length > 0;
  const ok = results.filter((r) => !r.error);
  console.log(`${ok.length} page × width runs (${results.length - ok.length} failed to load)`);
  for (const k of keys) { const hits = ok.filter((r) => flagged(r, k)); if (k in ok[0] || k === 'decoration') console.log(`${k.padEnd(15)} ${String(hits.length).padStart(4)}  ${[...new Set(hits.map((r) => r.route))].slice(0, 6).join(' ')}`); }
})();
