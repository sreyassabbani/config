// node verify.cjs <packet dir> <out dir> <reviewer.json>...
// The programmatic step after the model reviewers. For each finding it checks the
// evidence it cites, then writes a verdict-first report with a crop per finding.
//   unknown state/element  -> dropped (the model cited something that isn't there)
//   "cut" claims           -> confirmed when the inventory marks the element cut or
//                             its box runs past the viewport; otherwise unconfirmed
//   counts and totals      -> marked: the harness stubs data, so confirm on the real app
const { PNG } = require('pngjs');
const fs = require('fs'), path = require('path');
const [packet, out, ...files] = process.argv.slice(2).map((p) => path.resolve(p));
fs.mkdirSync(path.join(out, 'crops'), { recursive: true });

const inv = new Map(); // "P/default" -> { width, height, els: Map(id -> {text, state, box}) }
const loadInv = (v, s) => {
  const key = `${v}/${s}`; if (inv.has(key)) return inv.get(key);
  const f = path.join(packet, v, `${s}.txt`); if (!fs.existsSync(f)) { inv.set(key, null); return null; }
  const lines = fs.readFileSync(f, 'utf8').split('\n');
  const [, w, h] = (lines[0].match(/viewport (\d+)x(\d+)/) || []).map(Number);
  const els = new Map();
  for (const l of lines) { if (!/^e\d+\t/.test(l)) continue; const [id, kind, text, state, box] = l.split('\t'); const [x, y, wh] = box.split(','); const [bw, bh] = wh.split('x').map(Number); els.set(id, { kind, text, state, x: +x, y: +y, w: bw, h: bh }); }
  const r = { width: w, height: h, els }; inv.set(key, r); return r;
};

function crop(v, s, boxes, name) {
  const src = path.join(packet, v, `${s}.png`); if (!fs.existsSync(src)) return null;
  const png = PNG.sync.read(fs.readFileSync(src));
  let x0, y0, x1, y1;
  if (boxes.length) { x0 = Math.min(...boxes.map((b) => b.x)); y0 = Math.min(...boxes.map((b) => b.y)); x1 = Math.max(...boxes.map((b) => b.x + b.w)); y1 = Math.max(...boxes.map((b) => b.y + b.h)); }
  else { x0 = 0; y0 = 0; x1 = png.width; y1 = png.height; }
  const pad = 40; x0 = Math.max(0, x0 - pad); y0 = Math.max(0, y0 - pad); x1 = Math.min(png.width, x1 + pad); y1 = Math.min(png.height, y1 + pad);
  if (x1 - x0 < 320) { const c = (x0 + x1) / 2; x0 = Math.max(0, Math.round(c - 160)); x1 = Math.min(png.width, x0 + 320); }
  const w = Math.round(x1 - x0), h = Math.round(y1 - y0); const o = new PNG({ width: w, height: h });
  PNG.bitblt(png, o, Math.round(x0), Math.round(y0), w, h, 0, 0);
  // Outline the cited elements in amber so the reader sees what the finding means.
  for (const b of boxes) for (let t = 0; t < 2; t++) {
    const bx0 = Math.round(b.x - x0) - 2 - t, by0 = Math.round(b.y - y0) - 2 - t, bx1 = Math.round(b.x + b.w - x0) + 1 + t, by1 = Math.round(b.y + b.h - y0) + 1 + t;
    const dot = (x, y) => { if (x < 0 || y < 0 || x >= w || y >= h) return; const i = (y * w + x) * 4; o.data[i] = 245; o.data[i + 1] = 166; o.data[i + 2] = 35; o.data[i + 3] = 255; };
    for (let x = bx0; x <= bx1; x++) { dot(x, by0); dot(x, by1); } for (let y = by0; y <= by1; y++) { dot(bx0, y); dot(bx1, y); }
  }
  const file = path.join(out, 'crops', `${name}.png`); fs.writeFileSync(file, PNG.sync.write(o)); return path.relative(out, file);
}

const sev = { blocks: 0, 'should-fix': 1, minor: 2 };
const reviews = files.map((f) => JSON.parse(fs.readFileSync(f, 'utf8')));
const all = []; const dropped = [];
for (const r of reviews) for (const [i, f] of (r.findings || []).entries()) {
  const tag = []; const state = (f.state || 'default').replace(/\.png$/, '');
  const st = loadInv(f.version, state);
  if (!st) { dropped.push({ ...f, reviewer: r.reviewer, why: `no state "${state}" in ${f.version}` }); continue; }
  const ids = (f.elements || []).filter(Boolean); const known = ids.filter((id) => st.els.has(id)); const unknown = ids.filter((id) => !st.els.has(id));
  if (ids.length && !known.length) { dropped.push({ ...f, reviewer: r.reviewer, why: `elements ${unknown.join(', ')} not in ${f.version}/${state}` }); continue; }
  if (unknown.length) tag.push(`unknown ids ${unknown.join(',')}`);
  const els = known.map((id) => st.els.get(id));
  if (/\b(cut|truncat|clip|chopp|trail off|ellips|cropped)/i.test(f.problem)) {
    const confirmed = els.some((e) => /cut/.test(e.state || '') || e.x + e.w > st.width + 1 || /…|\.\.\.$/.test(e.text));
    tag.push(confirmed ? 'cut: confirmed by inventory' : 'cut: not confirmed by inventory');
  }
  // Counts come from the harness's stubbed queries, not the app's: a count finding needs the real app.
  if (/\b(count|total|matches|page \d+ of)\b/i.test(f.problem) && els.some((e) => /\d[\d,]*\s*(\/|of)\s*[\d,]+|\b\d[\d,]*\s+(events|rows|matches|results)\b/i.test(e.text))) tag.push('touches stubbed data: confirm on the real app');
  all.push({ ...f, state, reviewer: r.reviewer, tag, img: crop(f.version, state, els, `${r.reviewer}-${f.version}-${i + 1}`.replace(/[^\w.-]/g, '_')) });
}
const versions = [...new Set([...reviews.flatMap((r) => Object.keys(r.glance || {})), ...all.map((f) => f.version)])].sort();
let md = `# UI proof report\n\nReviewers: ${reviews.map((r) => r.reviewer).join(', ')}. Findings kept: ${all.length}; dropped for citing evidence that isn't there: ${dropped.length}.\n`;
for (const v of versions) {
  md += `\n## ${v}\n\n**First look**\n\n${reviews.map((r) => `- ${r.reviewer}: ${r.glance?.[v] ?? '—'}`).join('\n')}\n`;
  const fs_ = all.filter((f) => f.version === v).sort((a, b) => (sev[a.severity] ?? 3) - (sev[b.severity] ?? 3));
  for (const f of fs_) md += `\n**${f.severity} · ${f.state}** (${f.reviewer}, ${f.confidence})${f.tag.length ? ` · _${f.tag.join('; ')}_` : ''}\n\n${f.problem}\n\nRule: ${f.rule}\n${f.img ? `\n![](${f.img})\n` : ''}`;
}
if (dropped.length) md += `\n## Dropped\n\n${dropped.map((d) => `- ${d.reviewer} ${d.version}/${d.state}: ${d.problem.slice(0, 90)}… (${d.why})`).join('\n')}\n`;
fs.writeFileSync(path.join(out, 'report.md'), md);
fs.writeFileSync(path.join(out, 'findings.json'), JSON.stringify({ kept: all, dropped }, null, 1));
console.log(`kept ${all.length}, dropped ${dropped.length}; tags: ${JSON.stringify(all.flatMap((f) => f.tag).reduce((m, t) => ((m[t.replace(/ids .*/, 'ids')] = (m[t.replace(/ids .*/, 'ids')] || 0) + 1), m), {}))}`);
