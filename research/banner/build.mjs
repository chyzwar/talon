// Writes index.html: node research/banner/build.mjs
import { readFileSync, writeFileSync } from 'node:fs';
const here = new URL('.', import.meta.url);
const font = (f) => `data:font/woff2;base64,${readFileSync(new URL(`../../site/www/fonts/${f}`, here)).toString('base64')}`;

const poly = (cls, points) => `<polygon class="${cls}" points="${points}"/>`;
const svg = (cls, box, inner) => `<svg class="${cls}" viewBox="${box}" aria-hidden="true" stroke-width=".4" stroke-linejoin="round">${inner}</svg>`;

// logo/talon-logo.svg, the same six polygons.
const TALON = poly('t-beak', '235.3,702.1 295.9,774.9 340.4,653.4') + poly('t-feather', '235.3,702.1 366.4,518.2 483.2,587.2')
  + poly('t-wing', '267.4,157.4 40.4,325.6 483.2,587.2') + poly('t-feather', '414.7,450.6 789.8,502.8 483.2,587.2')
  + poly('t-fold', '414.7,450.6 841.4,309.4 586.5,474.5') + poly('t-feather', '414.7,450.6 697.5,195.2 589.5,392.7');
// The Roc logo of https://www.roc-lang.org (svg#homepage-logo), the same six shapes in absolute coordinates.
const ROC = `<g class="roc" stroke-width=".06">` + poly('r-dark', '23.6751,22.7086 17.655,53 27.4527,45.2132 26.4673,39.3424')
  + poly('r-light', '37.2438,19.0101 44.0315,26.3689 45,22 45.9665,16.6324') + poly('r-light', '23.8834,3.21052 0,0 23.6751,22.7086')
  + poly('r-light', '44.0315,26.3689 23.6751,22.7086 26.4673,39.3424') + poly('r-dark', '50.5,22 45.9665,16.6324 45,22')
  + poly('r-dark', '23.6751,22.7086 44.0315,26.3689 37.2438,19.0101 23.8834,3.21052') + `</g>`;
// The end of the leg is parallel to the belly edge (slopes -0.741 and -0.739), so the leg sits flush on the belly.
const S = 0.036, MID = [34.7, 33.25];
const pair = (cls, box = '0 0 60.2 53') => svg(cls, box, `<g class="talon" transform="translate(${(MID[0] - 153.9 * S).toFixed(3)} ${(MID[1] - 241.5 * S).toFixed(3)}) scale(${S})">${TALON}</g>${ROC}`);
const mark = svg('mark', '39 156 804 620', TALON);

const brand = `<a href="#" class="brand">${mark}<span>Talon</span></a>`;
const nav = `<nav aria-label="Site"><a href="#">About</a><a href="#">Publish</a><a href="#">GitHub</a></nav>`;
const search = (id) => `<form class="search" role="search"><label for="q-${id}" class="sr">Search packages, platforms and tools</label><input id="q-${id}" type="search" autocomplete="off" placeholder="Search packages"><button>Search</button></form>`;
const icon = (cls, p) => `<svg class="ico ${cls}" viewBox="0 0 16 16" aria-hidden="true">${p.map((x) => `<polygon points="${x}"/>`).join('')}</svg>`;
const links = `<div class="links"><a href="#">${icon('', ['16,16 0,14 9,11', '16,16 2,4 11,7', '16,16 11,0 16,5'])}<span>80 packages</span></a><a href="#">${icon('amber', ['0,16 4,7 16,0 16,16'])}<span>32 platforms</span></a><a href="#">${icon('', ['16,16 16,5 8,0 0,14 10,9'])}<span>6 tools</span></a><a href="#" class="make"><span>Make your package discoverable</span></a></div>`;
const H2 = `<h1>Find a Roc <br class="m">package <br class="d">or platform</h1>`;
const H1 = `<h1>Find a Roc package <br class="m">or platform</h1>`;
const plain = (id, h1, art, claw = '') => `<header class="hd h-${id}">${art}<div class="in"><div class="bar">${brand}${nav}</div>${h1}<div class="hold">${claw}${search(id)}</div>${links}</div></header>`;

// D: six facets that meet in one point. x and y are the slope of the facet: how far its reflection is from the pointer, in px.
const FACETS = [
  ['0 0,32% 0,20% 100%,0 100%', -70, 0, 1, 0], ['32% 0,63% 44%,20% 100%', -10, 50, 2, 0], ['32% 0,82% 0,63% 44%', 0, -60, 3, 0],
  ['82% 0,100% 0,100% 62%,63% 44%', 60, -25, 4, 1], ['100% 62%,100% 100%,70% 100%,63% 44%', 40, 45, 5, 1], ['63% 44%,70% 100%,20% 100%', -50, 50, 6, 0],
];
const crystal = `<div class="crystal" aria-hidden="true">${FACETS.map(([p, x, y, n, far]) => `<i class="f${n}${far ? ' far' : ''}" style="clip-path:polygon(${p})"><b style="--x:${x}px;--y:${y}px"></b></i>`).join('')}</div>`;

// E: a range in a 2560 x 190 box, not scaled with the window. Each peak: x, y of the top, half width left and right, snow depth.
const peak = ([x, y, l, r, snow, k]) => {
  const at = (side, d) => [x + (side < 0 ? -l : r) * d / (190 - y), y + d].map((v) => +v.toFixed(1)).join(',');
  const f = x + k, fold = (d) => [x + k * d / (190 - y), y + d].map((v) => +v.toFixed(1)).join(',');
  return poly('rock', `${x},${y} ${x - l},190 ${f},190`) + poly('rock-shade', `${x},${y} ${f},190 ${x + r},190`)
    + poly('snow', `${x},${y} ${at(-1, snow)} ${[x - l * .42 * snow / (190 - y), y + snow * .72].map((v) => +v.toFixed(1)).join(',')} ${fold(snow * 1.15)}`)
    + poly('snow-shade', `${x},${y} ${fold(snow * 1.15)} ${[x + r * .5 * snow / (190 - y), y + snow * .68].map((v) => +v.toFixed(1)).join(',')} ${at(1, snow * .95)}`);
};
const PEAKS = [[250, 96, 210, 190, 34, 30], [520, 118, 190, 170, 26, -20], [2330, 92, 220, 230, 36, 30], [2060, 74, 200, 210, 42, -24], [1590, 92, 190, 170, 36, 26], [1780, 22, 250, 260, 62, 34], [1330, 126, 150, 150, 24, 20], [980, 136, 170, 170, 20, -20]];
const range = svg('range', '0 0 2560 190', PEAKS.map(peak).join('') + poly('foot', '0,190 0,164 210,152 430,170 700,156 960,172 1190,160 1420,170 1660,150 1900,166 2160,148 2380,164 2560,154 2560,190'));

// F: the mark, turned 28.8 degrees, so that two talon tips are on one level line.
const claw = svg('claw', '-133 267 722 555', `<g transform="rotate(28.8)">${TALON}</g>`);

const OPTIONS = [
  ['A', 'Whole bird', 'The complete Roc bird flies on the plain banner. The Talon mark is its foot. The bird is quiet and the talons are bright, so the eye goes to Talon.', plain('a', H2, `<div class="art">${pair('pair')}</div>`)],
  ['B', 'From above', 'The same pair, much larger, and the top edge cuts the bird. You see a belly, a tail and the talons that come down. The Roc logo is a shape here, not a badge.', plain('b', H2, `<div class="art">${pair('pair')}</div>`)],
  ['C', 'Corner', 'The bird comes in at the top left corner. Its talons are the Talon logo, with the name below. The corner replaces the small logo of the navigation bar.', `<header class="hd h-c"><div class="in"><a href="#" class="lockup">${pair('pair')}<span>Talon</span></a><div class="col"><div class="bar">${nav}</div>${H1}${search('c')}${links}</div></div></header>`],
  ['D', 'Crystal', 'No bird. Six very large facets, almost one colour. Move the mouse on the banner: a soft reflection follows it, and it breaks at the edges, because each facet has its own slope.', plain('d', H1, crystal)],
  ['E', 'Mountains', 'No bird. The banner is a flat sky. The foot of the mountains has the colour of the page, so the range becomes the page. Dark mode shows the same range at night.', plain('e', H1, range)],
  ['F', 'Grip', 'No bird. The Talon mark comes down from the top edge and stands on the search field. The mark is turned 28.8 degrees and its shape is not changed.', plain('f', H2, '', claw)],
];

const card = (owner, name, text, ver, sub) => `<article><p class="mu">${owner}/</p><h3>${name}</h3><p class="mu">${text}</p><p class="ver"><b>${ver}</b> <span class="mu">${sub}</span></p></article>`;
const below = `<div class="below"><div class="in"><div class="bh"><h2>Recently published</h2><a href="#">All, newest first</a></div><div class="cards">${card('lukewilliamboswell', 'roc-native-macos', 'Roc platform for native macOS applications', '0.1.0', 'today')}${card('lukewilliamboswell', 'roc-parser', 'A parser package', 'Example', 'card')}${card('roc-lang', 'basic-cli', 'A platform for command-line apps', 'Example', 'card')}</div></div></div>`;

const css = readFileSync(new URL('banner.css', here), 'utf8').replace(/FONT\((.*?)\)/g, (_, f) => `url("${font(f)}") format("woff2")`);
const js = readFileSync(new URL('banner.js', here), 'utf8');
writeFileSync(new URL('index.html', here), `<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>Talon banner proposals</title><style>${css}</style></head>
<body><div class="tools"><strong>Banner proposals</strong><span class="jump">${OPTIONS.map(([l]) => `<a href="#${l}" aria-label="Option ${l}">${l}</a>`).join('')}</span>
<span class="set" role="group" aria-label="Colours"><button data-theme="light">Light</button><button data-theme="dark">Dark</button></span>
<span class="set" role="group" aria-label="Width"><button data-width="full">Desktop</button><button data-width="390">Mobile 390</button></span></div>
${OPTIONS.map(([l, name, text, html]) => `<section id="${l}" aria-label="Option ${l}, ${name}"><div class="stage">${html}${below}</div><div class="cap"><h2>${l}. ${name}</h2><p>${text}</p><p class="size"></p></div></section>`).join('\n')}
<script>${js}</script></body></html>
`);
