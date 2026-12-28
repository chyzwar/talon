// Slice 362: the checks of the header (site/tests/e2e/banner.mjs) against the approved prototype: node research/slice-362/proof.mjs
// The prototype has class names and no hooks, so this file adds them. It does not run the checks of the site: the addresses, the served HTML,
// the layout of today, client navigation and typing. `?low` makes the header of another page (decision 7): 80 px, with the sky alone. Set TMPDIR. Needs google-chrome and no server.
// `node research/slice-362/proof.mjs mutants`: each mutant breaks the prototype in one way, and the check of that rule must fail.
import { launch } from '../../site/tests/e2e/browser.mjs';
import { banner, bannerPages } from '../../site/tests/e2e/banner.mjs';

const ADAPT = `(() => {
  // The bar of the prototype is not a part of the page. It is hidden, not removed: the script of the prototype writes into it after a resize.
  document.querySelector('.tools')?.style.setProperty('display', 'none');
  // Decision 8: the prototype shows the design before it. Its bird and talons (in .art) go before the checks.
  document.querySelector('header .art')?.remove();
  const set = (s, k, v) => { for (const e of document.querySelectorAll(s)) e.dataset[k] = v; };
  set('header .crystal', 'banner', 'sky');
  set('header .range2', 'banner', 'peaks'); set('header .foothills', 'banner', 'foothills');
  for (const face of ['rock', 'snow']) for (const side of ['left', 'right']) for (const e of document.querySelectorAll('header .' + face + '.' + side)) { e.dataset.face = face; e.dataset.slope = side; }
  for (const e of document.querySelectorAll('.range2, .foothills, .crystal')) e.setAttribute('aria-hidden', 'true');
  return 1;
})()`;
// The header of another page: the brand, the search and the navigation in one row of 80 px, and the sky.
const LOW = `(() => {
  const q = (s) => document.querySelector(s);
  q('header .bar').insertBefore(q('header .search'), q('header nav'));
  for (const s of ['.range2', '.foothills', '.links', 'h1']) q('header ' + s).remove();
  Object.assign(q('header .search').style, { flex: '1', height: '48px' });
  Object.assign(q('header .in').style, { paddingBottom: '0' });
  q('header').style.height = '80px';
  // Below 640 the search has its own row, as on the site.
  if (innerWidth < 640) {
    Object.assign(q('header .bar').style, { flexWrap: 'wrap', justifyContent: 'space-between' });
    Object.assign(q('header .search').style, { flex: '1 0 100%', order: '1' });
    q('header').style.height = '136px';
  }
  return 1;
})()`;

// [the fault, the rule that must fail, the group of checks, what the fault does in the page]
const style = (css) => `for (const [s, k, v] of ${JSON.stringify(css)}) for (const e of document.querySelectorAll(s)) e.style.setProperty(k, v);`;
const MUTANTS = [
  ['the mark has another colour', 'S-138', /S-138/, style([['header .mark .t-feather', 'fill', '#c9b2ff']])],
  ['a Roc bird is back', 'S-137', /S-133 to/, `document.querySelector('header').insertAdjacentHTML('beforeend', '<svg viewBox="0 0 51 53"><polygon points="23.8834,3.21052 0,0 23.6751,22.7086"/></svg>');`],
  ['large talons are back', 'S-137', /S-133 to/, `const t = document.querySelector('header .mark').cloneNode(true); t.removeAttribute('class'); t.style.cssText = 'position:absolute;width:400px;right:0;top:0'; document.querySelector('header').append(t);`],
  ['a peak goes out of the window', 'S-142 no peak is cut', /S-133 to/, style([['header .range2', 'transform', 'translateX(-500px)']])],
  ['a mountain covers a link', 'S-142 no link', /S-133 to/, style([['header .range2', 'transform', 'translateY(-60px)']])],
  ['the foothills do not come down at the edges', 'S-141 the foothills have height 0', /S-133 to/, style([['header .foothills', 'bottom', '12px']])],
  ['the peaks are in front of the foothills and the text', 'S-139', /S-139/, style([['header .range2', 'z-index', '2']])],
  ['the sheen is strong', 'S-143', /^S-143 light/, style([['header.h-g', '--spot', '#8a4cfa']])],
  ['the slopes are lit from the wrong side', 'S-144', /S-144/, `for (const e of document.querySelectorAll('header [data-slope]')) e.dataset.slope = e.dataset.slope === 'left' ? 'right' : 'left';`],
  ['the loop does not stop', 'S-145', /S-145/, `const spin = () => requestAnimationFrame(spin); addEventListener('pointermove', spin, { once: true });`],
  ['the light moves with reduced motion', 'S-146', /S-146/, `const c = document.querySelector('header .crystal'); document.addEventListener('pointermove', (e) => c.style.setProperty('--mx', e.clientX + 'px'));`],
  ['a text is too faint', 'S-147', /S-147/, style([['header .links a', 'color', '#b9a0ee']])],
];

let bad = 0, good = 0, failed = [], fault = '';
const ok = (name, v, more = '') => { v ? good++ : bad++; if (!v) failed.push(name); if (!process.argv[2]) console.log(v ? 'ok  ' : 'FAIL', name, v ? '' : more); };
const clean = (name, p) => ok(`${name}: no console errors`, p.problems().length === 0, p.problems().join(' | '));
const base = 'file://' + new URL('../banner', import.meta.url).pathname;
const limit = setTimeout(() => { console.log('FAIL time limit'); process.exit(1); }, 560_000);
const chrome = await launch(base);
const open = async (p, u) => { await p.goto(u); await p.until("document.readyState === 'complete'"); await p.ev(ADAPT); if (u.endsWith('?low')) await p.ev(LOW); if (fault) await p.ev(`(() => { ${fault} return 1; })()`); };
const options = { chrome, ok, clean, base, proto: true, home: '/combined.html', open };
const run = async (only) => {
  await banner({ ...options, only });
  if (!only) await bannerPages({ ...options, pages: [['/combined.html?low', 'full']] });
};
let missed = 0;
try {
  if (!process.argv[2]) await run();
  else for (const [name, rule, only, change] of MUTANTS) {
    fault = change; failed = [];
    await run(only);
    const seen = failed.some((f) => f.startsWith(rule));
    if (!seen) missed++;
    console.log(seen ? 'ok  ' : 'FAIL', `${rule} sees the fault: ${name}`, `(${[...new Set(failed)].filter((f) => f.startsWith(rule))[0] ?? 'no failure'})`);
  }
} finally { await chrome.close(); clearTimeout(limit); }
if (process.argv[2]) { console.log(missed ? `${missed} faults not seen` : `all ${MUTANTS.length} faults seen`); process.exit(missed ? 1 : 0); }
console.log(bad ? `${bad} FAILED, ${good} passed` : `all ${good} passed`);
process.exit(bad ? 1 : 0);
