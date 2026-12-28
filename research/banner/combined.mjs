// Writes combined.html: node research/banner/combined.mjs
// The approved design: the crystal of D, the mountains of E and the bird of B in one banner. The base styles are banner.css of round 1.
import { readFileSync, writeFileSync } from 'node:fs';
const here = new URL('.', import.meta.url);
const read = (f) => readFileSync(new URL(f, here), 'utf8');
const font = (f) => `data:font/woff2;base64,${readFileSync(new URL(`../../site/www/fonts/${f}`, here)).toString('base64')}`;
const poly = (cls, points) => `<polygon class="${cls}" points="${points}"/>`;
const fill = (color, points) => `<polygon fill="${color}" points="${points}"/>`;
const n1 = (v) => +v.toFixed(2);

// The small mark of the navigation bar, as on the live site.
const mark = `<svg class="mark" viewBox="39 156 804 620" aria-hidden="true">${poly('t-beak', '235.3,702.1 295.9,774.9 340.4,653.4')}${poly('t-feather', '235.3,702.1 366.4,518.2 483.2,587.2')}${poly('t-wing', '267.4,157.4 40.4,325.6 483.2,587.2')}${poly('t-feather', '414.7,450.6 789.8,502.8 483.2,587.2')}${poly('t-fold', '414.7,450.6 841.4,309.4 586.5,474.5')}${poly('t-feather', '414.7,450.6 697.5,195.2 589.5,392.7')}</svg>`;
// logo/talon-logo.svg: its polygons and its colours, not changed.
const TALON = read('../../logo/talon-logo.svg').match(/<polygon[^>]*>/g).join('');
// The Roc logo of https://www.roc-lang.org (svg#homepage-logo): its shapes and its colours (.logo-light, .logo-dark), not changed.
const LIGHT = '#8257e5', DARK = '#612bde';
const ROC = fill(DARK, '23.6751,22.7086 17.655,53 27.4527,45.2132 26.4673,39.3424') + fill(LIGHT, '37.2438,19.0101 44.0315,26.3689 45,22 45.9665,16.6324')
  + fill(LIGHT, '23.8834,3.21052 0,0 23.6751,22.7086') + fill(LIGHT, '44.0315,26.3689 23.6751,22.7086 26.4673,39.3424')
  + fill(DARK, '50.5,22 45.9665,16.6324 45,22') + fill(DARK, '23.6751,22.7086 44.0315,26.3689 37.2438,19.0101 23.8834,3.21052');
// The talons hang from the tail end of the belly edge. They are behind the body and the tail, which hide the end of the leg.
// AT: 0 is the tail end of the belly edge, 1 is the neck end. The end of the leg is DEEP units inside the body.
const SIZE = .018, AT = .04, DEEP = .5;
const talons = `<g transform="translate(${n1(26.4673 + AT * 17.5642 - .594 * DEEP)} ${n1(39.3424 - AT * 12.9735 - .804 * DEEP)}) scale(${SIZE}) translate(-153.9 -241.5)">${TALON}</g>`;
const bird = `<svg class="bird" viewBox="0 0 51 53" aria-hidden="true">${talons}${ROC}</svg>`;

// Six facets that meet in one point. x and y: how far the reflection of the facet is from the light, in px (the slope of the facet).
const FACETS = [
  ['0 0,32% 0,20% 100%,0 100%', -70, 0], ['32% 0,63% 44%,20% 100%', -10, 50], ['32% 0,82% 0,63% 44%', 0, -60],
  ['82% 0,100% 0,100% 62%,63% 44%', 60, -25], ['100% 62%,100% 100%,70% 100%,63% 44%', 40, 45], ['63% 44%,70% 100%,20% 100%', -50, 50],
];
const crystal = `<div class="crystal" aria-hidden="true">${FACETS.map(([p, x, y], i) => `<i class="f${i + 1}" style="clip-path:polygon(${p})"><b style="--x:${x}px;--y:${y}px"></b></i>`).join('')}</div>`;

// The peaks, in a box of 2560 x 150 with the middle of the banner at 1280. They do not stretch with the window.
// A peak: x and y of the top, half width left and right, snow depth, x of the ridge foot, class (from which window width it shows).
const PEAKS = [[260, 72, 130, 130, 26, 16, 'at-xl'], [560, 90, 130, 130, 20, -14, 'at-l'], [860, 100, 120, 140, 18, 16, 'at-sm'], [1110, 84, 180, 190, 26, -20, ''], [1680, 70, 150, 150, 28, -18, 'at-wide'], [1450, 28, 230, 240, 50, 30, ''], [2000, 86, 130, 130, 22, 16, 'at-l'], [2300, 64, 130, 130, 28, -16, 'at-xl']];
const peak = ([x, y, l, r, snow, k, at_]) => {
  const h = 150 - y, at = (dx, d, e = d) => `${n1(x + dx * d / h)},${n1(y + e)}`;
  return `<g class="peak ${at_}" data-peak="${[x, y, l, r, k]}">` + poly('rock left', `${x},${y} ${x - l},150 ${x + k},150`) + poly('rock right', `${x},${y} ${x + k},150 ${x + r},150`)
    + poly('snow left', `${x},${y} ${at(-l, snow)} ${at(-l * .42, snow, snow * .72)} ${at(k, snow * 1.15)}`)
    + poly('snow right', `${x},${y} ${at(k, snow * 1.15)} ${at(r * .5, snow, snow * .68)} ${at(r, snow * .95)}`) + '</g>';
};
const range = `<svg class="range2" viewBox="0 0 2560 150" aria-hidden="true">${PEAKS.map(peak).join('')}</svg>`;
// The foothills have the colour of the page. They stretch with the window and slope to height 0 at both of its edges.
const foot = `<svg class="foothills" viewBox="0 0 100 28" preserveAspectRatio="none" aria-hidden="true"><polygon points="0,28 7,23 16,15 29,9 43,13 57,5 71,9 84,15 93,23 100,28"/></svg>`;

const icon = (cls, p) => `<svg class="ico ${cls}" viewBox="0 0 16 16" aria-hidden="true">${p.map((x) => `<polygon points="${x}"/>`).join('')}</svg>`;
const links = `<div class="links"><a href="#">${icon('', ['16,16 0,14 9,11', '16,16 2,4 11,7', '16,16 11,0 16,5'])}<span>80 packages</span></a><a href="#">${icon('amber', ['0,16 4,7 16,0 16,16'])}<span>32 platforms</span></a><a href="#">${icon('', ['16,16 16,5 8,0 0,14 10,9'])}<span>6 tools</span></a><a href="#" class="make"><span>Make your package discoverable</span></a></div>`;
const header = `<header class="hd h-g">${crystal}<div class="art">${bird}</div>${range}${foot}<div class="in"><div class="bar"><a href="#" class="brand">${mark}<span>Talon</span></a><nav aria-label="Site"><a href="#">About</a><a href="#">Publish</a><a href="#">GitHub</a></nav></div>
<h1>Find a Roc package <br>or platform</h1><form class="search" role="search"><label for="q" class="sr">Search packages, platforms and tools</label><input id="q" type="search" autocomplete="off" placeholder="Search packages"><button>Search</button></form>${links}</div></header>`;
const card = (i) => `<article><p class="mu">example/</p><h3>package-${i}</h3><p class="mu">Placeholder text for a card of the page.</p><p class="ver"><b>0.1.0</b> <span class="mu">today</span></p></article>`;
const below = `<div class="below"><div class="in"><div class="bh"><h2>Recently published</h2><a href="#">All, newest first</a></div><div class="cards">${[1, 2, 3, 4, 5, 6, 7, 8, 9].map(card).join('')}</div></div></div>`;

const css = (read('banner.css') + read('combined.css')).replace(/FONT\((.*?)\)/g, (_, f) => `url("${font(f)}") format("woff2")`);
const group = (label, key, items) => `<span class="set" role="group" aria-label="${label}">${items.map(([v, t]) => `<button data-${key}="${v}">${t}</button>`).join('')}</span>`;
writeFileSync(new URL('combined.html', here), `<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>Talon banner, approved design</title><style>${css}</style></head>
<body><div class="tools"><strong>Banner, approved design</strong>${group('Colours', 'theme', [['light', 'Light'], ['dark', 'Dark']])}${group('Width', 'width', [['full', 'Desktop'], ['390', 'Mobile 390']])}<span class="size"></span></div>
<div class="stage">${header}${below}</div><script>${read('combined.js')}</script></body></html>
`);
