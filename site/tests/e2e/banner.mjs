// Slice 362 (Q774, docs/slices/362-home-header.md): the header of the site, S-133 to S-151. e2e.mjs runs `banner` (the home page) and `bannerPages`
// (the other pages and the change of page, decision 7) as the sections `banner`, `banner_pages` and `banner_nav`.
// research/slice-362/proof.mjs runs the checks of the design against research/banner/combined.html (`proto: true`).
// The checks find the graphics by the hooks of the slice file (`data-banner`, `data-peak`, `data-slope`, `data-face`), never by class names.
// No check waits for a fixed time to see a change of the light: `settle` waits for frames and then for two equal pictures.
import { readFileSync } from 'node:fs';
import { inflateSync } from 'node:zlib';
import { sleep } from './browser.mjs';

// The approved design: research/banner/README.md, "The approved design".
const byWidth = (w) => ({
  height: w < 640 ? 316 : w < 1024 ? 384 : w < 1240 ? 364 : 376,
  size: w < 640 ? 34 : w < 1024 ? 48 : w < 1240 ? 52 : 64,
  lines: w < 1024 ? 2 : 1,
  field: w < 640 ? 52 : 64,
  form: w < 640 ? w - 32 : Math.min(w - 64, w < 1024 ? 704 : w < 1240 ? 660 : 840),
  range: w < 640 ? [922, 452] : w < 1024 ? [1152, 552] : w < 1240 ? [2048, 892] : [2560, 1280],
  peaks: w < 640 ? 2 : w < 1024 ? 4 : w < 1240 ? 3 : w < 1900 ? 4 : w < 2500 ? 6 : 8,
  foot: w < 640 ? 17 : w < 1024 ? 22 : 28,
});
const WIDTHS = [360, 390, 639, 640, 719, 720, 1023, 1024, 1239, 1240, 1280, 1440, 1899, 1900, 2499, 2500, 2560];
const rgb = (hex) => [1, 3, 5].map((i) => parseInt(hex.slice(i, i + 2), 16));
const THEMES = {
  light: { sky: rgb('#521bbe'), rock: [rgb('#cbc0e8'), rgb('#aa9bd3')], snow: [rgb('#ffffff'), rgb('#dcd3f3')], field: rgb('#7c38f5') },
  dark: { sky: rgb('#27124f'), rock: [rgb('#4d4169'), rgb('#2b243b')], snow: [rgb('#ece6fa'), rgb('#978abd')], field: rgb('#2a1458') },
};
// The sheen is faint: no channel of a sky pixel is farther than this from the sky colour (S-143).
const FAINT = 18;
const norm = (s) => s.trim().split(/[\s,]+/).map(Number).join(' ');
// Decision 8: no Roc bird and no large talons. The points of their shapes tell a shape that came back.
const ROC = Object.fromEntries([
  ['23.6751,22.7086 17.655,53 27.4527,45.2132 26.4673,39.3424', '#612bde'], ['37.2438,19.0101 44.0315,26.3689 45,22 45.9665,16.6324', '#8257e5'],
  ['23.8834,3.21052 0,0 23.6751,22.7086', '#8257e5'], ['44.0315,26.3689 23.6751,22.7086 26.4673,39.3424', '#8257e5'],
  ['50.5,22 45.9665,16.6324 45,22', '#612bde'], ['23.6751,22.7086 44.0315,26.3689 37.2438,19.0101 23.8834,3.21052', '#612bde'],
].map(([p, c]) => [norm(p), rgb(c).join()]));
const TALON = Object.fromEntries([...readFileSync(new URL('../../../logo/talon-logo.svg', import.meta.url), 'utf8').matchAll(/<polygon[^>]*>/g)]
  .map(([tag]) => [norm(/points="([^"]*)"/.exec(tag)[1]), rgb(/fill="(#[0-9a-fA-F]{6})"/.exec(tag)?.[1] ?? /fill:\s*(#[0-9a-fA-F]{6})/.exec(tag)[1]).join()]));

// S-138: the small mark beside the name has the shapes of the Talon logo, in white and pale violet.
const MARK = Object.keys(TALON).map((points, i) => [points, (i % 2 ? rgb('#d3bfff') : [255, 255, 255]).join()]);

// An 8-bit RGB or RGBA PNG with no interlace, which is what Chrome writes.
function png(buf) {
  let at = 8, width, height, bpp;
  const data = [];
  while (at < buf.length) {
    const n = buf.readUInt32BE(at), type = buf.toString('latin1', at + 4, at + 8), body = buf.subarray(at + 8, at + 8 + n);
    if (type === 'IHDR') { width = body.readUInt32BE(0); height = body.readUInt32BE(4); bpp = body[9] === 6 ? 4 : 3; }
    if (type === 'IDAT') data.push(body);
    at += 12 + n;
  }
  const raw = inflateSync(Buffer.concat(data)), line = width * bpp, px = Buffer.alloc(line * height);
  for (let y = 0; y < height; y++) {
    const f = raw[y * (line + 1)];
    for (let x = 0; x < line; x++) {
      const i = y * line + x, a = x >= bpp ? px[i - bpp] : 0, b = y ? px[i - line] : 0, c = y && x >= bpp ? px[i - line - bpp] : 0;
      const p = a + b - c, pa = Math.abs(p - a), pb = Math.abs(p - b), pc = Math.abs(p - c);
      px[i] = raw[y * (line + 1) + 1 + x] + [0, a, b, (a + b) >> 1, pa <= pb && pa <= pc ? a : pb <= pc ? b : c][f];
    }
  }
  const at2 = (x, y) => { const i = (Math.round(y) * width + Math.round(x)) * bpp; return [px[i], px[i + 1], px[i + 2]]; };
  return { width, height, bpp, px, at: at2 };
}
const far = (a, b) => Math.max(...a.map((v, i) => Math.abs(v - b[i])));
const worst = (a, b) => { let m = 0; for (let i = 0; i < a.px.length; i++) if (i % a.bpp < 3) m = Math.max(m, Math.abs(a.px[i] - b.px[i])); return m; };
const off = (img, colour) => { let m = 0; for (let i = 0; i < img.px.length; i += img.bpp) for (let c = 0; c < 3; c++) m = Math.max(m, Math.abs(img.px[i + c] - colour[c])); return m; };
// Where `a` is brighter than `b`: the weighted middle of these pixels.
function centre(a, b) {
  let sx = 0, sy = 0, n = 0;
  for (let y = 0; y < a.height; y++) for (let x = 0; x < a.width; x++) {
    const i = (y * a.width + x) * a.bpp, d = a.px[i] + a.px[i + 1] + a.px[i + 2] - b.px[i] - b.px[i + 1] - b.px[i + 2];
    if (d > 2) { sx += d * x; sy += d * y; n += d; }
  }
  return n ? [sx / n, sy / n] : [NaN, NaN];
}
const lum = (c) => c.reduce((s, v, i) => { const x = v / 255; return s + [.2126, .7152, .0722][i] * (x <= .04045 ? x / 12.92 : ((x + .055) / 1.055) ** 2.4); }, 0);
const ratio = (a, b) => { const [x, y] = [lum(a), lum(b)].sort((m, n) => n - m); return (x + .05) / (y + .05); };
const light = (c) => c[0] + c[1] + c[2];

// Before each document: count the frames that the page asks for, and keep the violations of the policy.
const INIT = `(() => {
  const frame = window.requestAnimationFrame.bind(window);
  window.__frame = frame; window.__raf = 0; window.__csp = [];
  window.requestAnimationFrame = (f) => { window.__raf++; return frame(f); };
  document.addEventListener('securitypolicyviolation', (e) => window.__csp.push(e.violatedDirective + ' ' + e.blockedURI));
})()`;

// The helpers in the page.
const HELPERS = `(() => {
  const all = (s, r = document) => [...r.querySelectorAll(s)];
  const header = () => document.querySelector('header');
  const hook = (n) => document.querySelector('header [data-banner="' + n + '"]');
  const shown = (e) => !!e && e.checkVisibility() && e.getBoundingClientRect().width > 0;
  const rect = (e) => { const r = e.getBoundingClientRect(); return { l: r.left, t: r.top, r: r.right, b: r.bottom, w: r.width, h: r.height }; };
  const colour = (s) => { const n = (s.match(/-?[\\d.]+(e-?\\d+)?/g) || []).map(Number); return s.startsWith('color(srgb') ? n.slice(0, 3).map((v) => Math.round(v * 255)) : n.slice(0, 3).map(Math.round); };
  const fill = (e) => colour(getComputedStyle(e).fill);
  const points = (e) => { const m = e.getScreenCTM(); return [...e.points].map((p) => [m.a * p.x + m.c * p.y + m.e, m.b * p.x + m.d * p.y + m.f]); };
  const inside = ([x, y], p) => p.reduce((v, [ax, ay], i) => { const [bx, by] = p[(i + 1) % p.length]; return (ay > y) !== (by > y) && x < ax + (y - ay) / (by - ay) * (bx - ax) ? !v : v; }, false);
  const cross = (a, b, c, d) => { const s = (p, q, r) => Math.sign((q[0] - p[0]) * (r[1] - p[1]) - (q[1] - p[1]) * (r[0] - p[0])); return s(a, b, c) * s(a, b, d) < 0 && s(c, d, a) * s(c, d, b) < 0; };
  const hits = (p, r) => {
    const q = [[r.l, r.t], [r.r, r.t], [r.r, r.b], [r.l, r.b]];
    return p.some(([x, y]) => x > r.l && x < r.r && y > r.t && y < r.b) || q.some((c) => inside(c, p))
      || p.some((a, i) => q.some((c, j) => cross(a, p[(i + 1) % p.length], c, q[(j + 1) % 4])));
  };
  // The visible text and icons of an element: what the eye sees, not the 44 px box.
  const ink = (e) => {
    const out = all('svg', e).filter(shown).map(rect);
    const walk = document.createTreeWalker(e, NodeFilter.SHOW_TEXT);
    for (let n = walk.nextNode(); n; n = walk.nextNode()) {
      if (!n.textContent.trim()) continue;
      const g = document.createRange(); g.selectNodeContents(n);
      for (const r of g.getClientRects()) if (r.width > 1) out.push({ l: r.left, t: r.top, r: r.right, b: r.bottom, w: r.width, h: r.height });
    }
    return out;
  };
  const links = () => all('a', header()).filter(shown);
  const peaks = () => all('[data-peak]', header()).filter(shown);
  const polys = (e) => e ? all('polygon', e).filter(shown).map(points) : [];
  // Opacity 0 for all of the header but \`keep\`: the focus of the field stays.
  let hidden = [];
  const only = (keep) => {
    const walk = (e) => { for (const c of e.children) { if (keep && c.matches(keep)) continue; if (keep && c.querySelector(keep)) walk(c); else { hidden.push([c, c.style.opacity]); c.style.opacity = '0'; } } };
    walk(header());
  };
  const back = () => { for (const [e, v] of hidden) e.style.opacity = v; hidden = []; };
  const tidy = (s) => s.trim().split(/[\\s,]+/).map(Number).join(' ');
  const brand = () => all('a', header()).find((a) => a.textContent.trim() === 'Talon');
  // S-137: each thing that is a Roc bird or large talons, or that could draw one. An empty list: none.
  const birds = () => {
    const roc = ${JSON.stringify(Object.keys(ROC))}, talons = ${JSON.stringify(Object.keys(TALON))}, mark = brand(), out = [];
    for (const e of all('[data-banner="bird"], [data-banner="talons"], svg[viewBox="0 0 51 53"]')) out.push('the hook or the box of the bird: ' + e.tagName);
    for (const e of all('polygon', header())) {
      const p = tidy(e.getAttribute('points') || '');
      if (roc.includes(p)) out.push('a shape of the Roc logo');
      if (talons.includes(p) && !mark.contains(e)) out.push('a shape of the talons, not in the mark');
      if (['130,87,229', '97,43,222'].includes(fill(e).join())) out.push('a Roc colour');
    }
    for (const e of all('svg', header())) if (!mark.contains(e) && !e.closest('a') && !['peaks', 'foothills'].includes(e.dataset.banner)) out.push('another picture, viewBox ' + e.getAttribute('viewBox'));
    for (const e of all('img, picture, canvas, video, object, use', header())) out.push('a ' + e.tagName);
    for (const e of [header(), ...all('*', header())]) if (getComputedStyle(e).backgroundImage.includes('url(')) out.push('a background picture');
    return [...new Set(out)];
  };
  // S-138: the shapes of the mark, with their colours and each effect on them.
  const mark = () => {
    const svg = brand().querySelector('svg');
    if (!svg) return { shapes: [], width: 0, height: 0 };
    return { ...rect(svg), width: rect(svg).w, height: rect(svg).h, shapes: all('polygon', svg).map((x) => {
      let changed = '';
      for (let a = x; a && a !== document.body; a = a.parentElement) { const c = getComputedStyle(a); if (c.opacity !== '1' || c.filter !== 'none' || c.mixBlendMode !== 'normal') changed = a.tagName + ' ' + c.opacity + ' ' + c.filter + ' ' + c.mixBlendMode; }
      const c = getComputedStyle(x);
      return { points: tidy(x.getAttribute('points')), fill: fill(x).join(), fo: c.fillOpacity, stroke: c.stroke === 'none' ? '' : colour(c.stroke).join(), changed };
    }) };
  };
  window.__b = { all, header, hook, shown, rect, colour, fill, points, inside, hits, ink, links, peaks, polys, only, back, birds, mark };
  return 1;
})()`;

// `only`: a RegExp over the names of the groups of checks (research/slice-362/proof.mjs uses it).
const PKG = '/packages/lukewilliamboswell/roc-parser';
// The pages with the low header. /publish asks for no data, so it has each check.
const PAGES = [['/publish', 'full'], ['/search?q=ascii'], [PKG], ['/about', 'dark'], ['/nope']];
// The layout of the header of these pages at f7cf0be46: its height, and x, y, width and height of the brand, the form, the field, the button and the links.
const NARROW = (w) => [136, `16,16,118,44 16,72,${w - 32},48 16,72,${w - 128},48 ${w - 112},72,96,48 ${w - 154},16,76,44 ${w - 78},16,74,44`];
const TODAY = {
  360: NARROW(360),
  768: [80, '32,18,118,44 174,16,400,48 174,16,304,48 478,16,96,48 598,18,76,44 674,18,74,44'],
  1024: [80, '32,18,118,44 174,16,472,48 174,16,376,48 550,16,96,48 670,18,91,44 761,18,93,44 854,18,76,44 930,18,74,44'],
  1280: [80, '32,18,118,44 174,16,672,48 174,16,576,48 750,16,96,48 926,18,91,44 1017,18,93,44 1110,18,76,44 1186,18,74,44'],
};

function kit({ chrome, ok, clean, open, base, home = '/', only }) {
  async function tab({ width = 1280, height = 900, url = home, ...o } = {}) {
    const p = await chrome.page({ width, height, ...o });
    await p.send('Emulation.setScrollbarsHidden', { hidden: true });
    await p.send('Page.addScriptToEvaluateOnNewDocument', { source: INIT });
    await open(p, url, o);
    await sleep(o.js === false ? 400 : 150);
    if (o.js !== false) await p.ev('document.fonts.ready.then(() => 1)');
    await p.ev(HELPERS);
    p.size = [width, height];
    p.mouse = (x, y) => p.send('Input.dispatchMouseEvent', { type: 'mouseMoved', x, y });
    p.resize = async (w, h = height) => { await p.send('Emulation.setDeviceMetricsOverride', { width: w, height: h, deviceScaleFactor: 1, mobile: false }); p.size = [w, h]; await p.ev('new Promise((r) => window.__frame(() => window.__frame(() => r(1))))'); };
    return p;
  }
  // The picture of the header. `keep`: a selector, and only these parts of the header show. "": the background of the header alone.
  async function shot(p, keep) {
    const box = await p.ev(`(() => { const h = __b.header().getBoundingClientRect(); ${keep === undefined ? '' : `__b.only(${JSON.stringify(keep)});`} return { width: document.documentElement.clientWidth, height: Math.round(h.height), y: h.top + scrollY }; })()`);
    try {
      const { data } = await p.send('Page.captureScreenshot', { format: 'png', captureBeyondViewport: false, clip: { x: 0, y: box.y, width: box.width, height: box.height, scale: 1 } });
      return png(Buffer.from(data, 'base64'));
    } finally { await p.ev('__b.back(); 1'); }
  }
  const quiet = (p) => p.ev(`new Promise((done) => { let last = -1, same = 0, n = 0; const step = () => { same = window.__raf === last && !document.getAnimations().some((a) => a.playState === 'running') ? same + 1 : 0; last = window.__raf; if (same >= 20) done(true); else if (++n > 600) done(false); else window.__frame(step); }; window.__frame(step); })`);
  // Wait until the light is still.
  async function settle(p) {
    await quiet(p);
    let a = await shot(p);
    for (let i = 0; i < 10; i++) { const b = await shot(p); if (a.px.equals(b.px)) return; a = b; }
  }
  const move = async (p, x, y) => { await p.mouse(x, y); await settle(p); };
  const height = (p) => p.ev('Math.round(__b.header().getBoundingClientRect().height)');
  const SKY = '[data-banner="sky"]';
  const GRAPHICS = '[data-banner]';
  const hasHooks = (p) => p.ev("['sky', 'peaks', 'foothills'].every((n) => !!__b.hook(n)) && __b.all('header [data-peak]').length === 8");
  const fills = (p) => p.ev("__b.peaks().map((g) => ({ x: __b.points(g.querySelector('polygon'))[0][0], slopes: __b.all('[data-slope]', g).map((e) => ({ side: e.dataset.slope, face: e.dataset.face, fill: __b.fill(e) })) }))");
  const rule = async (name, f) => { if (only && !only.test(name)) return; try { await f(); } catch (e) { ok(`${name}: ran`, false, e.message.slice(0, 300)); } };
  // S-138 on the page of `p`: the mark is as before, at rest and after the mouse moves.
  async function markKept(p, label) {
    const before = await p.ev('__b.mark()');
    const good = before.shapes.length === MARK.length && before.shapes.every((x, i) => x.points === MARK[i][0] && x.fill === MARK[i][1] && x.fo === '1' && !x.changed && (!x.stroke || x.stroke === x.fill));
    ok(`S-138 ${label}: the Talon mark beside the name has its shapes, its size and its colours`, good && Math.abs(before.height - 36) <= 1 && Math.abs(before.width - 46.7) <= 1.5, `${Math.round(before.width)} x ${before.height} ${before.shapes.map((x) => x.fill + x.changed).join(' ')}`);
    await move(p, p.size[0] * .7, 30);
    ok(`S-138 ${label}: the light does not change the mark`, before.shapes.length > 0 && JSON.stringify((await p.ev('__b.mark()')).shapes) === JSON.stringify(before.shapes));
  }
  return { ok, clean, base, tab, shot, quiet, settle, move, height, SKY, GRAPHICS, hasHooks, fills, rule, markKept };
}

export async function banner(options) {
  const { proto = false, base } = options;
  const { ok, clean, tab, shot, quiet, settle, move, height, SKY, GRAPHICS, hasHooks, fills, rule, markKept } = kit(options);

  await rule('S-133 to S-137, S-141, S-142', async () => {
    const p = await tab();
    const bad = {};
    const note = (k, w, v) => (bad[k] ??= []).push(`${w}: ${v}`);
    for (const w of WIDTHS) {
      await p.resize(w);
      const want = byWidth(w);
      const got = await p.ev(`(() => {
        const b = __b, h = b.rect(b.header()), q = (s) => document.querySelector(s);
        const h1 = q('header h1'), form = q('header form'), field = b.rect(q('#q'));
        const tops = new Set(b.ink(h1).map((r) => Math.round(r.t)));
        const one = (e) => e && b.shown(e) ? b.rect(e) : null;
        const peaks = b.peaks(), foot = b.hook('foothills'), range = b.hook('peaks');
        const mountains = peaks.flatMap(b.polys), targets = [...b.links().flatMap((a) => b.ink(a)), b.rect(form)];
        const footPoly = b.polys(foot);
        const on = targets.filter((r) => [...mountains, ...footPoly].some((x) => b.hits(x, r))).map((r) => Math.round(r.l) + ',' + Math.round(r.t));
        const edge = (x) => Math.min(...footPoly.flatMap((p) => p.flatMap(([ax, ay], i) => { const [bx, by] = p[(i + 1) % p.length]; return ax !== bx && (ax - x) * (bx - x) <= 0 ? [ay + (x - ax) / (bx - ax) * (by - ay)] : []; })));
        const cut = peaks.filter((g) => b.polys(g).flat().some(([x]) => x < -0.5 || x > innerWidth + 0.5)).length;
        const rows = ['packages', 'platforms', 'tools'].map((k) => b.rect(q('header a[href="/search?kind=' + k + '"]') || b.links().find((a) => a.textContent.trim().endsWith(k))));
        const make = b.rect(b.links().find((a) => a.textContent.trim() === 'Make your package discoverable'));
        return {
          sw: document.documentElement.scrollWidth, h, size: parseFloat(getComputedStyle(h1).fontSize), lines: tops.size,
          text: h1.textContent.replace(/\\s+/g, ' ').trim(), field: field.h, form: b.rect(form).w, rows, make,
          roc: b.birds(),
          range: one(range), peaks: peaks.length, slopes: peaks.map((g) => b.all('[data-slope]', g).map((e) => e.dataset.slope + e.dataset.face).sort().join()), cut, on,
          foot: one(foot), left: footPoly.length ? edge(0.5) : null, right: footPoly.length ? edge(innerWidth - 0.5) : null,
        };
      })()`);
      const near = (a, b, t) => Math.abs(a - b) <= t;
      if (!(near(got.h.h, want.height, 4) && got.h.h <= 400)) note('h', w, `${Math.round(got.h.h)}, not ${want.height}`);
      if (!(near(got.field, want.field, 1) && near(got.form, want.form, 1))) note('search', w, `${Math.round(got.form)} x ${Math.round(got.field)}, not ${want.form} x ${want.field}`);
      if (got.sw > w) note('scroll', w, got.sw);
      if (!(got.lines === want.lines && got.text === 'Find a Roc package or platform' && near(got.size, want.size, 0.5))) note('title', w, `${got.lines} lines, ${got.size} px, "${got.text}"`);
      const tops = got.rows.map((r) => Math.round(r.t));
      const counts = tops.every((t) => t === tops[0]);
      const make = w < 640 ? got.make.t >= got.rows[2].b - 1 : Math.round(got.make.t) === tops[0] && got.make.l >= got.rows[2].r;
      if (!(counts && make)) note('row', w, `counts at ${tops}, Make at ${Math.round(got.make.t)}`);
      if (got.roc.length) note('nobird', w, got.roc.join(', '));
      if (!(got.foot && got.foot.l <= 0.5 && got.foot.r >= w - 0.5 && got.foot.b >= got.h.b - 0.5 && near(got.foot.h, want.foot, 1))) note('foot', w, got.foot ? `${Math.round(got.foot.l)} to ${Math.round(got.foot.r)}, height ${got.foot.h}, bottom ${got.foot.b - got.h.b} from the header` : 'none');
      if (!(got.left >= got.h.b - 1.5 && got.right >= got.h.b - 1.5)) note('ends', w, `the top at the edges is ${got.left} and ${got.right}, the header ends at ${got.h.b}`);
      const [rw, offset] = want.range;
      if (!(got.peaks === want.peaks && got.range && near(got.range.w, rw, 2) && near(got.range.l, w / 2 - offset, 2))) note('peaks', w, `${got.peaks} peaks, not ${want.peaks}; svg ${got.range ? `${Math.round(got.range.w)} at ${Math.round(got.range.l)}` : 'none'}`);
      if (!(got.peaks > 0 && got.slopes.every((s) => s === 'leftrock,leftsnow,rightrock,rightsnow'))) note('slopes', w, got.slopes.join(' | ') || 'no peak');
      if (!(got.peaks > 0 && got.cut === 0)) note('cut', w, got.peaks ? `${got.cut} cut` : 'no peak');
      if (!(got.peaks > 0 && got.on.length === 0)) note('on', w, got.peaks ? `targets at ${got.on.join(' ')}` : 'no peak');
    }
    for (const [key, name] of [
      ['h', 'S-133 the header has the height of the design at each width, at most 400 px'],
      ['search', 'S-133 the search field has the height and the width of the design'],
      ['scroll', 'S-134 no sideways scroll from 360 px'],
      ['title', 'S-135 the title: one line from 1024, two below; its size and its text'],
      ['row', 'S-136 the three counts are in one row; "Make your package discoverable" is in it from 640, below it else'],
      ['nobird', 'S-137 no Roc bird and no large talons in the header, at any width'],
      ['foot', 'S-141 the foothills cover the full width, with their height, down to the end of the header'],
      ['ends', 'S-141 the foothills have height 0 at both edges of the window'],
      ['peaks', 'S-142 the number and the place of the peaks at each width'],
      ['slopes', 'S-142 each peak has two rock slopes and two snow slopes'],
      ['cut', 'S-142 no peak is cut by the edge of the window'],
      ['on', 'S-142 no link, field or button lies on a mountain'],
    ]) ok(name, !bad[key], (bad[key] ?? []).slice(0, 5).join('; '));
    await p.close();
  });

  await rule('S-136', async () => {
    for (const width of [360, 1280]) {
      const p = await tab({ width });
      const got = await p.ev(`(() => {
        const b = __b;
        const list = b.all('header a, header input[type=search], header form button').filter(b.shown);
        const input = document.querySelector('#q'), form = input.form;
        return {
          order: list.map((e) => e.tagName === 'A' ? e.textContent.trim().replace(/^\\d+ /, '') + ' ' + e.getAttribute('href') : e.tagName.toLowerCase() + ' ' + (e.name || e.textContent.trim())),
          small: list.map((e) => [e.textContent.trim() || e.tagName, b.rect(e)]).filter(([, r]) => r.h < 44 || r.w < 44 || r.l < 0 || r.r > innerWidth).map(([n, r]) => n + ' ' + Math.round(r.w) + 'x' + Math.round(r.h) + ' at ' + Math.round(r.l)),
          form: [form.getAttribute('action'), form.getAttribute('method'), form.getAttribute('role'), input.labels[0]?.textContent.trim(), input.placeholder].join('|'),
          focus: document.activeElement === input,
        };
      })()`);
      const counts = (w) => (proto ? '#' : `/search?kind=${w}`);
      const link = (t, h) => `${t} ${proto ? '#' : h}`;
      const want = [link('Talon', '/'), link('About', '/about'), link('Publish', '/publish'), link('GitHub', 'https://github.com/roc-talon/talon#readme'),
        proto ? 'input ' : 'input q', 'button Search', `packages ${counts('packages')}`, `platforms ${counts('platforms')}`, `tools ${counts('tools')}`, link('Make your package discoverable', '#register')];
      if (!proto) {
        ok(`S-136 ${width}: the links, the field and the button keep their addresses, labels and order`, got.order.join('|') === want.join('|'), got.order.join('|'));
        ok(`S-136 ${width}: the search form is as before, the field has the focus`, got.form === '/search|get|search|Search packages, platforms and tools|Search packages' && got.focus, `${got.form} ${got.focus}`);
      }
      ok(`S-136 ${width}: each target is in the window and at least 44 px`, got.small.length === 0, got.small.join('; '));
      await p.close();
    }
  });

  for (const theme of ['light', 'dark']) await rule(`S-138, S-140 ${theme}`, async () => {
    const t = THEMES[theme], p = await tab({ dark: theme === 'dark' });
    const [W] = p.size, H = await height(p);
    const hooks = await hasHooks(p);
    // S-140: the colours. The sky first: a pixel at the left edge, then each pixel of the sky.
    const corner = (await shot(p)).at(2, H / 3);
    ok(`S-140 ${theme}: the header has the sky colour`, far(corner, t.sky) <= 6, `${corner}, not ${t.sky}`);
    const sky = hooks ? off(await shot(p, SKY), t.sky) : null;
    ok(`S-140 ${theme}: each pixel of the sky is near the sky colour`, hooks && sky <= FAINT, hooks ? sky : 'no hooks');
    const rest = await fills(p);
    const wrong = rest.flatMap((g) => g.slopes.filter((s) => { const [lit, dim] = t[s.face], k = s.side === 'left' ? .85 : .2; return far(s.fill, lit.map((v, i) => v * k + dim[i] * (1 - k))) > 3; }).map((s) => `${s.face} ${s.side} ${s.fill}`));
    ok(`S-140 ${theme}: rock and snow at rest: left slopes light, right slopes in shade`, hooks && rest.length === 4 && wrong.length === 0, hooks ? wrong.slice(0, 4).join('; ') : 'no hooks');
    const page = await p.ev("[__b.colour(getComputedStyle(document.body).backgroundColor).join(), __b.hook('foothills') ? [...new Set(__b.all('polygon', __b.hook('foothills')).map((e) => __b.fill(e).join()))].join('|') : '']");
    const pixels = await shot(p);
    ok(`S-140, S-141 ${theme}: the foothills have the page colour, in the middle at the bottom`, page[0] === page[1] && far(pixels.at(W / 2, H - 2), page[0].split(',').map(Number)) <= 2 && far(pixels.at(1, H - 3), page[0].split(',').map(Number)) > 20, `page ${page[0]}, fill ${page[1]}, pixel ${pixels.at(W / 2, H - 2)}, edge ${pixels.at(1, H - 3)}`);

    await markKept(p, theme);
    await p.close();
  });

  await rule('S-139, S-148', async () => {
    const bad = [], met = new Set(), loud = [], aria = [];
    for (const width of [390, 800, 1280]) {
      const p = await tab({ width });
      const got = await p.ev(`(() => {
        const b = __b, H = b.header().getBoundingClientRect().height;
        const hooks = b.all('header [data-banner]');
        const parts = hooks.flatMap((e) => [e, ...b.all('*', e)]);
        const events = parts.filter((e) => e.checkVisibility() && getComputedStyle(e).pointerEvents !== 'none').map((e) => e.closest('[data-banner]').dataset.banner);
        const open = hooks.filter((e) => !e.closest('[aria-hidden="true"]') || e.querySelector('a, button, input, [tabindex]')).map((e) => e.dataset.banner);
        const saved = parts.map((e) => e.style.pointerEvents); for (const e of parts) e.style.pointerEvents = 'auto';
        const rank = { sky: 0, peaks: 1, foothills: 2, text: 3 };
        const layer = (e) => e.closest('header h1, header form, header a') ? 'text' : e.closest('header [data-banner]')?.dataset.banner;
        const order = [], met = new Set();
        for (let y = 2; y < H; y += 6) for (let x = 3; x < innerWidth; x += 9) {
          const list = [];
          for (const e of document.elementsFromPoint(x, y)) { const n = layer(e); if (n && list[list.length - 1] !== n) list.push(n); }
          if (list.some((n, i) => i && rank[n] > rank[list[i - 1]])) order.push(x + ',' + y + ' ' + list.join('>'));
          list.forEach((n, i) => list.slice(i + 1).forEach((m) => met.add(n + '>' + m)));
        }
        parts.forEach((e, i) => { e.style.pointerEvents = saved[i]; });
        let top = 0;
        for (let y = 2; y < H; y += 12) for (let x = 3; x < innerWidth; x += 18) if (document.elementFromPoint(x, y)?.closest('[data-banner]')) top++;
        return { n: hooks.length, events: [...new Set(events)], open, order: order.slice(0, 3), met: [...met], top };
      })()`);
      if (got.order.length) bad.push(`${width}: ${got.order.join(' ')}`);
      got.met.forEach((m) => met.add(m));
      if (got.n < 3 || got.events.length || got.top) loud.push(`${width}: ${got.n} hooks, pointer events on ${got.events}, ${got.top} points take the pointer`);
      if (got.n < 3 || got.open.length) aria.push(`${width}: ${got.n} hooks, not hidden ${got.open}`);
      await p.close();
    }
    const need = ['text>sky', 'peaks>sky', 'foothills>peaks', 'foothills>sky'];
    ok('S-139 the order from back to front: sky, peaks, foothills, text', bad.length === 0 && need.every((n) => met.has(n)), bad.join('; ') || `missing: ${need.filter((n) => !met.has(n))}`);
    ok('S-148 the graphics take no pointer events', loud.length === 0, loud.join('; '));
    ok('S-148 the graphics are aria-hidden and hold nothing for the focus', aria.length === 0, aria.join('; '));
  });

  for (const theme of ['light', 'dark']) await rule(`S-143 ${theme}`, async () => {
    const t = THEMES[theme], p = await tab({ dark: theme === 'dark' });
    const [W, Hw] = p.size, H = await height(p), sky = () => shot(p, SKY);
    const hooks = await hasHooks(p);
    const rest = await sky();
    const at = async (x, y) => { await move(p, x, y); return sky(); };
    const left = await at(W * .1, H + 150), right = await at(W * .9, H + 150);
    const moved = hooks && worst(left, right);
    const [lx] = centre(left, right), [rx] = centre(right, left);
    ok(`S-143 ${theme}: the sheen follows the mouse below the header, left and right`, hooks && moved >= 3 && rx - lx > W * .2, hooks ? `difference ${moved}, middle ${Math.round(lx)} and ${Math.round(rx)}` : 'no hooks');
    const high = await at(W * .5, 20), low = await at(W * .5, H - 30);
    const [, ty] = centre(high, low), [, by] = centre(low, high);
    ok(`S-143 ${theme}: and up and down in the header`, hooks && by - ty > H * .15, hooks ? `middle ${Math.round(ty)} and ${Math.round(by)}` : 'no hooks');
    const bottom = await at(W * .1, Hw - 5);
    ok(`S-143 ${theme}: and at the bottom of the window, far from the header`, hooks && worst(bottom, right) >= 3, hooks ? worst(bottom, right) : 'no hooks');
    let most = 0;
    if (hooks) for (const x of [.05, .3, .5, .7, .95]) for (const y of [20, H / 2, H - 20]) most = Math.max(most, off(await at(W * x, y), t.sky));
    ok(`S-143 ${theme}: the sheen is faint: no sky pixel is more than ${FAINT} from the sky colour`, hooks && most <= FAINT, hooks ? most : 'no hooks');
    await move(p, W * .2, H + 100);
    const away = await sky();
    await move(p, -10, -10);
    const gone = await sky();
    ok(`S-143 ${theme}: the mouse leaves the window: the sheen goes back to rest`, hooks && worst(away, rest) >= 3 && worst(gone, rest) <= 2, hooks ? `away ${worst(away, rest)}, after ${worst(gone, rest)}` : 'no hooks');
    await p.close();
  });

  await rule('S-143 scroll, S-144', async () => {
    const p = await tab({ height: 700 });
    const [W] = p.size, H = await height(p);
    const hooks = await hasHooks(p);
    const rest = await fills(p);
    const same = (a) => JSON.stringify(a) === JSON.stringify(rest);
    const near = (a) => hooks && a.length === rest.length && a.every((g, i) => g.slopes.every((s, j) => far(s.fill, rest[i].slopes[j].fill) <= 1));
    await move(p, W * .5, H + 120);
    ok('S-144 the mouse below the header: each slope stays as at rest', near(await fills(p)) && same(await fills(p)), hooks ? '' : 'no hooks');
    const failed = [], range = [];
    let tried = 0, both = false;
    for (const [x, y] of [[20, 120], [W * .5, 100], [W * .56, H - 20], [W - 20, 120], [W * .3, 30]]) {
      await move(p, x, y);
      const got = await fills(p), sides = new Set();
      for (const g of got) {
        for (const s of g.slopes) { const [lit, dim] = THEMES.light[s.face]; if (s.fill.some((v, i) => v < Math.min(lit[i], dim[i]) - 2 || v > Math.max(lit[i], dim[i]) + 2)) range.push(`${s.fill}`); }
        if (Math.abs(g.x - x) < 100) continue;
        const one = (side) => light(g.slopes.find((s) => s.side === side && s.face === 'rock').fill);
        const want = g.x < x ? 'right' : 'left';
        sides.add(want);
        tried++;
        if (one(want) <= one(want === 'right' ? 'left' : 'right')) failed.push(`mouse ${Math.round(x)},${Math.round(y)}, peak at ${Math.round(g.x)}: the ${want} slope is not the lit one`);
      }
      if (sides.size === 2) both = true;
    }
    ok('S-144 mouse in the header: a peak left of it is lit on its right slope, and the reverse', tried > 8 && failed.length === 0, failed.slice(0, 3).join('; ') || `${tried} peaks`);
    ok('S-144 each peak is shaded by itself: with the mouse between two peaks, they are lit from two sides', both && failed.length === 0);
    ok('S-144 the effect is soft: each slope stays between its shade colour and its lit colour', tried > 8 && range.length === 0, range.slice(0, 3).join('; '));
    await move(p, W * .5, H + 120);
    ok('S-144 the mouse leaves the header: the slopes go back to rest', tried > 8 && near(await fills(p)));
    await move(p, W * .5, 100);
    const lit = await fills(p);
    // S-143: a scroll moves the header under a mouse that stands still.
    await move(p, W * .2, 300);
    const inside = await shot(p, SKY);
    await p.ev('window.scrollTo({ top: 250, behavior: "instant" }); 1');
    await settle(p);
    const slopes = await fills(p);
    await p.ev('window.scrollTo({ top: 0, behavior: "instant" }); 1');
    await settle(p);
    ok('S-143, S-144 a scroll moves the light: the slopes of a header that left the mouse go back to rest', hooks && !same(lit) && near(slopes.map((g, i) => ({ ...g, x: rest[i].x }))), hooks ? '' : 'no hooks');
    ok('S-143 and after the scroll back the sheen is as before it', hooks && worst(await shot(p, SKY), inside) <= 2, hooks ? '' : 'no hooks');
    await p.close();
  });

  await rule('S-145, S-149', async () => {
    const p = await tab();
    const [W] = p.size, H = await height(p);
    let runs = 0, stops = 0, changes = 0;
    for (const [x, y] of [[W * .2, H + 100], [W * .8, 100], [-10, -10]]) {
      const a = await shot(p, GRAPHICS), n = await p.ev('window.__raf');
      await p.mouse(x, y);
      const rate = await p.ev('new Promise((done) => { const n = window.__raf; let i = 0; const step = () => ++i < 10 ? window.__frame(step) : done(window.__raf - n); window.__frame(step); })');
      if (await quiet(p)) stops++;
      await settle(p);
      if ((await p.ev('window.__raf')) > n) runs++;
      if (worst(await shot(p, GRAPHICS), a) >= 3) changes++;
      ok(`S-145 one move makes one loop: at most one frame request for each frame (mouse ${Math.round(x)},${Math.round(y)})`, rate >= 1 && rate <= 12, `${rate} requests in 10 frames`);
    }
    ok('S-145 the loop runs when the mouse moves and stops when the light arrives', runs === 3 && stops === 3 && changes === 3, `ran ${runs}, stopped ${stops}, changed ${changes}`);
    ok('S-149 no violation of the content security policy with the light in use', (await p.ev('window.__csp.join()')) === '', await p.ev('window.__csp.join()'));
    clean('S-149 banner', p);
    await p.close();
    if (!proto) {
      const html = await (await fetch(base + '/')).text();
      ok('S-149 the served home page has no style attribute but the root of the router, and no <style>', !html.includes('<style') && (html.match(/\sstyle="/g) ?? []).length === 1, (html.match(/\sstyle="[^"]*"/g) ?? []).slice(0, 3).join());
      ok('S-146 the server HTML has the graphics', ['sky', 'peaks', 'foothills'].every((n) => html.includes(`data-banner="${n}"`)));
      ok('S-137 the server HTML of the home page has no Roc bird and no large talons', noBird(html), 'in the header');
    }
  });

  await rule('S-146', async () => {
    for (const [width, dark] of [[1280, false], [390, true]]) {
      const name = `${width}${dark ? ' dark' : ''}`;
      const j = await tab({ width, dark });
      const hooks = await hasHooks(j);
      const rest = await shot(j, GRAPHICS);
      await j.close();
      for (const [kind, o] of [['reduced motion', { reduced: true }], ['no JavaScript', { js: false }], ['touch', {}]]) {
        const p = await tab({ width, dark, ...o });
        if (kind === 'touch') await p.send('Emulation.setTouchEmulationEnabled', { enabled: true, maxTouchPoints: 1 });
        const first = await shot(p, GRAPHICS), n = await p.ev('window.__raf || 0');
        const H = await height(p);
        for (const [x, y] of [[width - 30, 150], [30, H + 100], [width / 2, 90]]) {
          if (kind !== 'touch') { await p.mouse(x, y); continue; }
          for (const [type, points] of [['touchStart', [{ x, y }]], ['touchMove', [{ x: x - 20, y: y + 10 }]], ['touchEnd', []]]) await p.send('Input.dispatchTouchEvent', { type, touchPoints: points });
        }
        await sleep(300);
        if (o.js !== false) await settle(p);
        const last = await shot(p, GRAPHICS), asked = (await p.ev('window.__raf || 0')) - n;
        ok(`S-146 ${kind} ${name}: the picture is the rest state`, hooks && first.px.length === rest.px.length && worst(first, rest) <= 2, hooks ? (first.px.length === rest.px.length ? worst(first, rest) : 'another size') : 'no hooks');
        ok(`S-146 ${kind} ${name}: it stays still`, hooks && last.px.length === first.px.length && worst(last, first) <= 1 && asked === 0, hooks ? `difference ${worst(last, first)}, ${asked} frames` : 'no hooks');
        await p.close();
      }
    }
  });

  await rule('S-147', async () => {
    for (const dark of [false, true]) for (const width of [390, 640, 1280]) {
      const p = await tab({ width, dark });
      const H = await height(p);
      let least = 99, where = '';
      for (const spot of [null, [width * .15, 60], [width * .5, H - 60], [width * .8, 30], [width * .4, H + 80]]) {
        if (spot) await move(p, ...spot);
        // The small text: the links. Each text and icon is made clear, and the pixels behind it are read.
        const texts = await p.ev(`(() => { const out = __b.links().flatMap((a) => __b.ink(a).map((r) => ({ ...r, c: __b.colour(getComputedStyle(a).color), n: a.textContent.trim() }))); window.__clear = __b.links().map((a) => [a, a.getAttribute('class')]);
          for (const a of __b.links()) { a.style.color = 'transparent'; a.style.textDecorationColor = 'transparent'; for (const s of a.querySelectorAll('svg')) s.style.opacity = '0'; } return out; })()`);
        const img = await shot(p);
        await p.ev("for (const [a] of window.__clear) { a.style.color = ''; a.style.textDecorationColor = ''; for (const s of a.querySelectorAll('svg')) s.style.opacity = ''; } 1");
        const top = await p.ev('__b.header().getBoundingClientRect().top');
        for (const r of texts) for (let y = Math.ceil(r.t - top); y < r.b - top && y < img.height; y += 2) for (let x = Math.ceil(r.l); x < r.r && x < img.width; x += 2) {
          const v = ratio(r.c, img.at(x, y));
          if (v < least) { least = v; where = `${r.n} at ${x},${y}`; }
        }
      }
      ok(`S-147 ${width}${dark ? ' dark' : ''}: small text has a contrast of 4.5 or more at each light position`, least >= 4.5, `${least.toFixed(2)} ${where}`);
      await p.close();
    }
  });

  if (proto) return;

  await rule('S-151', async () => {
    const p = await tab();
    await p.until("history.scrollRestoration === 'manual'");
    let i = 0;
    for (const c of 'ascii') { await p.mouse(200 + 150 * i++, 100 + 60 * i); await p.send('Input.insertText', { text: c }); }
    ok('S-151 typing while the light moves: the field keeps the focus and the text', await p.ev("document.activeElement.id === 'q' && document.activeElement.value === 'ascii' && document.activeElement.selectionStart === 5 && location.pathname === '/'"));
    await p.key('Enter');
    ok('S-151 Enter opens the results', await p.until("location.pathname + location.search === '/search?q=ascii'"));
    await p.close();
  });
}

// S-137 in the served HTML: no hook or box of the bird, no shape of the Roc logo, and the shapes of the talons one time only, in the mark.
function noBird(html) {
  const head = /<header[\s\S]*?<\/header>/.exec(html)?.[0];
  if (!head) return false;
  const shapes = [...head.matchAll(/ points="([^"]*)"/g)].map((m) => norm(m[1]));
  return !/data-banner="(bird|talons)"|viewBox="0 0 51 53"/.test(html) && !shapes.some((s) => s in ROC) && MARK.every(([s]) => shapes.filter((x) => x === s).length === 1);
}

// Decision 7: each page has the sky of the home page, with no bird and no mountain. `pages`: [address, 'full' | 'dark'].
// With `proto`, the address is the prototype with a low header, and the checks of the site (layout, HTML, navigation) do not run.
// `part`: 'sky' is each page on its own, 'nav' is the change of page. One run has a limit, so they are two sections.
export async function bannerPages({ pages = PAGES, part = 'sky', ...options }) {
  const { proto = false, base, home = '/' } = options;
  const { ok, clean, tab, shot, quiet, settle, move, height, SKY, fills, rule, markKept } = kit(options);
  const hooks = (p) => p.ev("[...document.querySelectorAll('header [data-banner]')].map((e) => e.dataset.banner).join()");
  const rate = (p) => p.ev('new Promise((done) => { const n = window.__raf; let i = 0; const step = () => ++i < 10 ? window.__frame(step) : done(window.__raf - n); window.__frame(step); })');
  const short = (u) => (u.startsWith('/packages/') ? 'a package page' : u);
  // The mouse goes from one side to the other below the header: the sheen follows, with one loop that stops.
  async function follows(p) {
    if ((await hooks(p)) === '') return { ok: false, why: 'no hooks' };
    const [W] = p.size, H = await height(p);
    await move(p, W * .1, H + 150);
    const left = await shot(p, SKY);
    await p.mouse(W * .9, H + 150);
    const n = await rate(p), stopped = await quiet(p);
    await settle(p);
    const right = await shot(p, SKY);
    const [lx] = centre(left, right), [rx] = centre(right, left);
    return { ok: worst(left, right) >= 3 && rx - lx > W * .2 && n >= 1 && n <= 12 && stopped, why: `difference ${worst(left, right)}, middle ${Math.round(lx)} and ${Math.round(rx)}, ${n} requests in 10 frames` };
  }

  for (const [url, mode] of part === 'sky' ? pages : []) for (const dark of mode === 'full' ? [false, true] : [mode === 'dark']) {
    const t = THEMES[dark ? 'dark' : 'light'], name = `${short(url)}${dark ? ' dark' : ''}`;
    await rule(`S-140, S-143 ${name}`, async () => {
      const p = await tab({ url, dark });
      const [W, Hw] = p.size, H = await height(p);
      const list = await hooks(p), sky = list === 'sky';
      const rest = await shot(p, SKY);
      const pixel = (await shot(p)).at(2, H / 2);
      ok(`S-140 ${name}: the header has the sky colour of the home page`, far(pixel, t.sky) <= 6, `${pixel}, not ${t.sky}`);
      ok(`S-150 ${name}: the header has the sky, and no peaks or foothills`, sky, list || 'no hooks');
      for (const width of [360, W]) {
        await p.resize(width);
        const roc = await p.ev('__b.birds()');
        ok(`S-137 ${name} ${width}: no Roc bird and no large talons in the header`, roc.length === 0, roc.join(', '));
      }
      await markKept(p, name);
      await move(p, -10, -10);
      const f = await follows(p);
      ok(`S-143, S-145 ${name}: the sheen follows the mouse, with one loop that stops`, f.ok, f.why);
      await move(p, W * .1, Hw - 5);
      const bottom = await shot(p, SKY);
      ok(`S-143 ${name}: also from the bottom of the window`, sky && worst(bottom, await (async () => { await move(p, W * .9, Hw - 5); return shot(p, SKY); })()) >= 3, sky ? '' : 'no hooks');
      let most = sky ? off(rest, t.sky) : null;
      if (sky) for (const x of [.05, .3, .5, .7, .95]) for (const y of [10, H / 2, H - 5]) { await move(p, W * x, y); most = Math.max(most, off(await shot(p, SKY), t.sky)); }
      ok(`S-140, S-143 ${name}: each pixel of the sky is within ${FAINT} of the sky colour`, sky && most <= FAINT, sky ? most : 'no hooks');
      await move(p, W * .2, H + 100);
      const away = await shot(p, SKY);
      await move(p, -10, -10);
      const gone = await shot(p, SKY);
      ok(`S-143 ${name}: the mouse leaves the window: the sheen goes back to rest`, sky && worst(away, rest) >= 3 && worst(gone, rest) <= 2, sky ? `away ${worst(away, rest)}, after ${worst(gone, rest)}` : 'no hooks');
      clean(`S-149 ${name}`, p, (x) => url === '/nope' && x.includes('404'));
      await p.close();
    });
    if (mode !== 'full') continue;

    await rule(`S-139, S-147, S-148 ${name}`, async () => {
      for (const width of [390, 1280]) {
        const p = await tab({ url, dark, width });
        const [W] = p.size, H = await height(p);
        const sky = (await hooks(p)) === 'sky';
        const got = await p.ev(`(() => {
          const b = __b, e = b.hook('sky'); if (!e) return null;
          const parts = [e, ...b.all('*', e)], h = b.rect(b.header()), s = b.rect(e);
          const events = parts.filter((x) => x.checkVisibility() && getComputedStyle(x).pointerEvents !== 'none').length;
          const hidden = !!e.closest('[aria-hidden="true"]') && !e.querySelector('a, button, input, [tabindex]');
          const saved = parts.map((x) => x.style.pointerEvents); for (const x of parts) x.style.pointerEvents = 'auto';
          const items = b.all('a, form', b.header()).filter(b.shown);
          const under = items.filter((i) => { const r = b.rect(i); const list = document.elementsFromPoint(r.l + r.w / 2, r.t + r.h / 2); const top = list.findIndex((x) => x === i || i.contains(x)), back = list.findIndex((x) => e === x || e.contains(x)); return top < 0 || back < 0 || top > back; }).length;
          parts.forEach((x, i) => { x.style.pointerEvents = saved[i]; });
          return { events, hidden, under, items: items.length, covers: s.l <= h.l + .5 && s.t <= h.t + .5 && s.r >= h.r - .5 && s.b >= h.b - .5 };
        })()`);
        ok(`S-139 ${name} ${width}: the sky fills the header, behind the brand, the search and the navigation`, sky && got.covers && got.items >= 4 && got.under === 0, sky ? JSON.stringify(got) : 'no hooks');
        ok(`S-148 ${name} ${width}: the sky is aria-hidden and takes no pointer events`, sky && got.hidden && got.events === 0, sky ? JSON.stringify(got) : 'no hooks');
        // S-147: the brand and the links on the sky. The field and the button have their own background.
        let least = 99, where = '', opaque = true;
        for (const spot of [null, [W * .1, 30], [W * .5, H - 8], [W * .9, 30], [W * .4, H + 80]]) {
          if (spot) await move(p, ...spot);
          const texts = await p.ev(`(() => { const out = __b.links().flatMap((a) => __b.ink(a).map((r) => ({ ...r, c: __b.colour(getComputedStyle(a).color), n: a.textContent.trim() }))); window.__links = __b.links();
            for (const a of __links) { a.style.color = 'transparent'; a.style.textDecorationColor = 'transparent'; for (const s of a.querySelectorAll('svg')) s.style.opacity = '0'; } return out; })()`);
          const img = await shot(p);
          await p.ev("for (const a of window.__links) { a.style.color = ''; a.style.textDecorationColor = ''; for (const s of a.querySelectorAll('svg')) s.style.opacity = ''; } 1");
          for (const r of texts) for (let y = Math.ceil(r.t); y < r.b && y < img.height; y += 2) for (let x = Math.ceil(r.l); x < r.r && x < img.width; x += 2) {
            const v = ratio(r.c, img.at(x, y));
            if (v < least) { least = v; where = `${r.n} at ${x},${y}`; }
          }
          const [field, button] = await p.ev("['#q', 'header form button'].map((s) => { const r = document.querySelector(s).getBoundingClientRect(); return [r.left + 8, r.top + 8]; })");
          // The button has the lighter amber when the mouse is on it.
          opaque &&= far(img.at(...field), [255, 255, 255]) <= 2 && Math.min(far(img.at(...button), [255, 194, 26]), far(img.at(...button), [255, 219, 115])) <= 2;
        }
        ok(`S-147 ${name} ${width}: brand and links have a contrast of 4.5 or more, the field and the button stay as they are`, least >= 4.5 && opaque, `${least.toFixed(2)} ${where}, opaque ${opaque}`);
        await p.close();
      }
    });

    await rule(`S-146 ${name}`, async () => {
      const width = dark ? 390 : 1280;
      const j = await tab({ url, dark, width });
      const sky = (await hooks(j)) === 'sky';
      const rest = await shot(j, SKY);
      await j.close();
      for (const [kind, o] of [['reduced motion', { reduced: true }], ['no JavaScript', { js: false }], ['touch', {}]]) {
        const p = await tab({ url, dark, width, ...o });
        if (kind === 'touch') await p.send('Emulation.setTouchEmulationEnabled', { enabled: true, maxTouchPoints: 1 });
        const first = await shot(p, SKY), n = await p.ev('window.__raf || 0'), H = await height(p);
        for (const [x, y] of [[width - 8, 8], [30, H + 100], [width / 2, H - 5]]) {
          if (kind !== 'touch') { await p.mouse(x, y); continue; }
          for (const [type, points] of [['touchStart', [{ x, y }]], ['touchMove', [{ x: x - 5, y: y + 2 }]], ['touchCancel', []]]) await p.send('Input.dispatchTouchEvent', { type, touchPoints: points });
        }
        await sleep(300);
        if (o.js !== false) await settle(p);
        const last = await shot(p, SKY), asked = (await p.ev('window.__raf || 0')) - n;
        ok(`S-146 ${kind} ${name}: the rest state, and it stays still`, sky && first.px.length === rest.px.length && last.px.length === rest.px.length && worst(first, rest) <= 2 && worst(last, first) <= 1 && asked === 0,
          sky ? `from rest ${first.px.length === rest.px.length ? worst(first, rest) : 'another size'}, moved ${last.px.length === first.px.length ? worst(last, first) : 'another size'}, ${asked} frames` : 'no hooks');
        await p.close();
      }
    });
  }

  if (proto) return;

  if (part === 'sky') await rule('S-149, S-146 server', async () => {
    for (const [url] of pages) {
      const html = await (await fetch(base + url)).text();
      ok(`S-146, S-150 the server HTML of ${short(url)} has the sky and no other graphics`, html.includes('data-banner="sky"') && !/data-banner="(peaks|foothills)"/.test(html), (html.match(/data-banner="\w+"/g) ?? []).join());
      ok(`S-137 the server HTML of ${short(url)} has no Roc bird and no large talons`, noBird(html), 'in the header');
      ok(`S-149 the served ${short(url)} has no style attribute but the root of the router, and no <style>`, !html.includes('<style') && (html.match(/\sstyle="/g) ?? []).length === 1, (html.match(/\sstyle="[^"]*"/g) ?? []).slice(0, 3).join());
    }
  });

  if (part === 'sky') await rule('S-150 layout', async () => {
    const p = await tab({ url: '/publish' });
    const bad = [];
    for (const [url] of pages) {
      await p.resize(1280);
      await p.goto(url); await p.until("document.readyState === 'complete' && window.app?.hydration"); await p.ev('document.fonts.ready.then(() => 1)');
      await p.ev(HELPERS);
      for (const [w, [h, want]] of Object.entries(TODAY)) {
        await p.resize(Number(w));
        const got = await p.ev("(() => [Math.round(__b.header().getBoundingClientRect().height), __b.all('a, form, input, button', __b.header()).filter(__b.shown).map((e) => { const r = e.getBoundingClientRect(); return [r.x, r.y, r.width, r.height].map(Math.round); })])()");
        const rects = want.split(' ').map((r) => r.split(',').map(Number));
        if (!(Math.abs(got[0] - h) <= 1 && got[1].length === rects.length && got[1].every((r, i) => far(r, rects[i]) <= 2))) bad.push(`${short(url)} ${w}: ${got[0]} ${got[1].join(' ')}`);
      }
    }
    ok('S-150 other pages keep their header height and the place of the brand, the search and the links', bad.length === 0, bad.slice(0, 3).join('; '));
    await p.close();
  });

  if (part !== 'nav') return;

  // The listeners of the light: the same number after each change of page.
  const listeners = async (p) => {
    const out = [];
    for (const target of ['window', 'document', 'document.documentElement', 'document.body']) {
      const { result } = await p.send('Runtime.evaluate', { expression: target });
      const { listeners: l } = await p.send('DOMDebugger.getEventListeners', { objectId: result.objectId });
      for (const e of l) if (/^(pointer|mouse|scroll|resize)/.test(e.type)) out.push(`${target} ${e.type}`);
    }
    return out.sort().join();
  };
  const routed = (p) => p.until("history.scrollRestoration === 'manual'");
  // The page at `path` came with no page load. The header has the sky colour and its view transition names, and the light works.
  async function arrived(p, label, path, dark = false) {
    await p.until(`location.pathname === '${path}' && !document.querySelector('main[aria-busy=true]')`);
    await p.ev('window.scrollTo({ top: 0, behavior: "instant" }); 1');
    await sleep(100);
    const t = THEMES[dark ? 'dark' : 'light'], H = await height(p);
    const names = await p.ev("[document.querySelector('header'), document.querySelector('header form')].map((e) => getComputedStyle(e).viewTransitionName).join()");
    ok(`S-150 ${label}: no page load, the view transition names stay`, (await p.ev('window.mark')) === 1 && names === 'site-field,site-search', `${await p.ev('window.mark')} ${names}`);
    // The light keeps its place, so the mouse goes to the right side first: the sheen must not lie on the pixel at the left (dispute 1).
    await move(p, p.size[0] - 100, 120);
    const pixel = (await shot(p)).at(2, H / 2);
    ok(`S-140, S-150 ${label}: the same sky colour`, far(pixel, t.sky) <= 6, `${pixel}, not ${t.sky}`);
    const f = await follows(p);
    ok(`S-150 ${label}: the light works, with one loop`, f.ok, f.why);
    const list = await hooks(p);
    const roc = await p.ev('__b.birds()');
    ok(`S-137 ${label}: no Roc bird and no large talons`, roc.length === 0, roc.join(', '));
    if (path !== '/') ok(`S-150 ${label}: no mountain`, list === 'sky', list || 'no hooks');
    else {
      const rest = list.includes('peaks') ? (await move(p, p.size[0] / 2, H + 150), await fills(p)) : [];
      if (rest.length) await move(p, 20, 120);
      ok(`S-150 ${label}: the mountains are back, and the slopes follow the mouse`, list.split(',').sort().join() === 'foothills,peaks,sky' && rest.length > 0 && JSON.stringify(await fills(p)) !== JSON.stringify(rest), list || 'no hooks');
    }
  }

  await rule('S-150 navigation', async () => {
    for (const dark of [false, true]) {
      const name = dark ? ' dark' : '';
      // Another page first: the light must find the header of the home page later.
      const p = await tab({ url: '/publish', dark });
      await routed(p);
      await p.ev("window.mark = 1; document.querySelector('header a[href=\"/\"]').click()");
      await arrived(p, `/publish to /${name}`, '/', dark);
      await p.ev("document.querySelector('header nav a[href=\"/publish\"]').click()");
      await arrived(p, `/ to /publish${name}`, '/publish', dark);
      await p.close();
    }
    const p = await tab();
    await routed(p);
    const count = await listeners(p);
    await p.ev("window.mark = 1; document.querySelector('#q').focus(); 1");
    await p.send('Input.insertText', { text: 'parser' });
    await p.key('Enter');
    await arrived(p, '/ to the search', '/search');
    await p.until(`!!document.querySelector('#results a[href="${PKG}"]')`);
    await p.ev(`document.querySelector('#results a[href="${PKG}"]').click()`);
    await arrived(p, 'the search to a package page', PKG);
    await p.ev("document.querySelector('footer a[href=\"/about\"]').click()");
    await arrived(p, 'a package page to /about', '/about');
    await p.ev("document.querySelector('header a[href=\"/\"]').click()");
    await arrived(p, '/about to /', '/');
    for (let i = 0; i < 3; i++) {
      await p.ev("document.querySelector('header nav a[href=\"/publish\"]').click()");
      await p.until("location.pathname === '/publish'");
      await p.mouse(300 + i, 200);
      await p.ev('history.back()');
      await p.until("location.pathname === '/' && !!document.querySelector('#recent')");
    }
    await arrived(p, '3 rounds to /publish and back', '/');
    ok('S-150 after all these changes of page there are no more listeners', (await listeners(p)) === count, `${count} -> ${await listeners(p)}`);
    clean('S-150 banner', p);
    await p.close();
  });

  // One sky: after client navigation the light is where it was, before the mouse moves. The mouse is at a place that is in the header
  // of both pages, so both pages give it the same light: what the new page shows at once is what it shows after a move to that place.
  await rule('S-150 the light keeps its place', async () => {
    const restOf = async (url) => { const p = await tab({ url }); const picture = await shot(p, SKY); await p.close(); return picture; };
    const rest = { '/': await restOf(home), '/publish': await restOf('/publish') };
    for (const [from, to, link] of [['/publish', '/', 'header a[href="/"]'], ['/', '/publish', 'header nav a[href="/publish"]']]) {
      const p = await tab({ url: from });
      await routed(p);
      const [W] = p.size, x = Math.round(W * .2), y = 20;
      const sky = (await hooks(p)).split(',').includes('sky');
      await move(p, x, y);
      const lit = worst(await shot(p, SKY), rest[from]);
      await p.ev(`window.mark = 1; document.querySelector(${JSON.stringify(link)}).click()`);
      await p.until(`location.pathname === '${to}' && !!document.querySelector('header')${to === '/' ? " && !!document.querySelector('#recent')" : ''}`);
      await p.ev(HELPERS);
      await settle(p);
      const first = await shot(p, SKY);
      await p.mouse(x + 1, y);
      await move(p, x, y);
      const moved = await shot(p, SKY);
      const sized = first.px.length === rest[to].px.length && first.px.length === moved.px.length;
      ok(`S-150 ${from} to ${to}: the light stays where it was, before the mouse moves`,
        sky && lit >= 3 && sized && (await p.ev('window.mark')) === 1 && worst(first, rest[to]) >= 3 && worst(first, moved) <= 2,
        sky && sized ? `lit before ${lit}, from rest ${worst(first, rest[to])}, from the same place after a move ${worst(first, moved)}` : 'no hooks, or another size');
      await p.close();
    }
  });

  // The search page renders again while the user types. The light does not stop, and it does not go back to rest.
  await rule('S-150 typing on the search page', async () => {
    const p = await tab({ url: '/search?q=ascii' });
    await routed(p);
    const [W] = p.size, H = await height(p);
    const sky = (await hooks(p)) === 'sky';
    const rest = await shot(p, SKY);
    await move(p, W * .1, H + 300);
    const before = await shot(p, SKY);
    await p.ev("document.querySelector('#q').focus(); document.querySelector('#q').select(); 1");
    for (const c of 'parser') await p.send('Input.insertText', { text: c });
    await p.until(`location.search === '?q=parser' && !!document.querySelector('#results a[href="${PKG}"]')`);
    await settle(p);
    const after = await shot(p, SKY);
    ok('S-150 typing on the search page: the light stays where it was', sky && worst(before, rest) >= 3 && before.px.length === after.px.length && worst(before, after) <= 2, sky ? `from rest ${worst(before, rest)}, changed by the typing ${worst(before, after)}` : 'no hooks');
    ok('S-151 the field keeps the focus and the text while the page renders again', await p.ev("document.activeElement.id === 'q' && document.activeElement.value === 'parser'"));
    const f = await follows(p);
    ok('S-150 after the typing the light follows the mouse, with one loop', f.ok, f.why);
    await p.close();
  });
}
