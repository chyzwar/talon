// The small parts that need no Roc: copy buttons, the key "/", the load of a new version, the light of the header and the mark that the page is alive.
document.addEventListener("click", async (event) => {
  const button = event.target.closest("[data-copy]");
  if (!button || button.dataset.busy) return;
  const label = button.querySelector("[data-copy-label]");
  const before = label.textContent;
  button.dataset.busy = "1";
  try {
    await navigator.clipboard.writeText(button.dataset.copy);
    label.textContent = "Copied";
  } catch {
    label.textContent = "Not copied";
  }
  setTimeout(() => { label.textContent = before; delete button.dataset.busy; }, 1600);
});

document.addEventListener("keydown", (event) => {
  if (event.key !== "/" || event.ctrlKey || event.metaKey || event.altKey) return;
  if (event.target.closest("input, textarea, select, [contenteditable]")) return;
  const field = document.getElementById("q");
  if (!field) return;
  event.preventDefault();
  field.focus();
  field.select();
});

// Slice 341, S-114: the tab cannot read an answer of the server. `reload` asks the server, also for a URL with a `#`.
document.addEventListener("click", (event) => {
  if (event.target.closest("[data-reload]")) location.reload();
});
// The page has the same module, so this import only waits for the mount. The timer: the router changes the URL first (S-116).
import("/_boink/boot.js").then(() => {
  window.app.onPort("reload", () => setTimeout(() => location.reload()));
  // Slice 342, S-124: the README came after the page. Go to the part that the URL names. The app does not know the `#` of a first load.
  window.app.onPort("readme", () => setTimeout(() => {
    if (!location.hash.startsWith("#readme-")) return;
    try {
      document.getElementById(decodeURIComponent(location.hash.slice(1)))?.scrollIntoView({ behavior: "instant" });
    } catch {} // The URL has a bad `%`.
  }));
}, () => {});

// The copy buttons show when this script runs; they need nothing from the app.
document.documentElement.classList.add("live");

// Slice 362: the light of the header. The mouse is a lamp for the sky on each page, and a sun for the peaks when it is in the header of the home page.
// The light at rest is in site.css. With touch, with reduced motion and before the first move, nothing here writes a value.
const still = matchMedia("(prefers-reduced-motion: reduce)");
// The values of each graphic, by its element. The router makes the peaks again at each visit of the home page: a WeakMap lets the old ones go.
const known = new WeakMap();
let mouse = null;
let frame = 0;

// One moving value: a CSS variable of an element. It arrives when it is nearer to its target than `near`.
const value = (element, name, near, more) => {
  const rest = Number(getComputedStyle(element).getPropertyValue(name));
  return { element, name, near, rest, now: rest, to: rest, ...more };
};
const unit = (v) => v.map((n) => n / Math.hypot(...v));

const skyValues = (sky) => [value(sky, "--light-x", 0.0005), value(sky, "--light-y", 0.5), value(sky, "--light-size", 0.003), value(sky, "--light-power", 0.003)];

// The polygons of a peak: rock left, rock right, snow left, snow right. The snow has the direction of the rock below it, a little steeper.
// The foot of the ridge comes to the viewer (z). The normal is the cross product of the outer edge and the ridge, on the side of the viewer.
const slopeValues = (peaks) => [...peaks.querySelectorAll("[data-peak]")].flatMap(({ children }) => [...children].map((element, i) => {
  const [top, outer, foot] = children[i % 2].points;
  const height = foot.y - top.y, side = outer.x - top.x, ridge = foot.x - top.x;
  const z = height * (i < 2 ? 1.1 : 1.7), sign = Math.sign(side);
  const normal = unit([sign * height * z, -Math.abs(side) * z, sign * height * (side - ridge)]);
  return value(element, "--lit", 0.003, { x: top.x, y: top.y + height / 3, normal });
}));

function valuesOf(name, make) {
  const element = document.querySelector(`[data-banner="${name}"]`);
  if (!element) return [];
  if (!known.has(element)) known.set(element, make(element));
  return known.get(element);
}
const values = () => [...valuesOf("sky", skyValues), ...valuesOf("peaks", slopeValues)];

// Gives each value its target. Outside the header the lamp is far away: the sheen stays near the edge, wide and faint, and the slopes are at rest.
function aim() {
  for (const v of values()) v.to = v.rest;
  const sky = valuesOf("sky", skyValues);
  if (!mouse || !sky.length) return;
  const box = sky[0].element.getBoundingClientRect();
  const x = mouse.x - box.left, y = mouse.y - box.top;
  const out = Math.max(0, -y, y - box.height), far = 1 - Math.exp(-out / 350);
  const edge = y < 0 ? -90 * far : box.height * (1 - 0.25 * far);
  [x / box.width, out ? edge : y, 1 + 0.7 * far, 1 - 0.25 * far].forEach((to, i) => { sky[i].to = to; });
  const slopes = valuesOf("peaks", slopeValues);
  if (out || !slopes.length) return;
  const at = slopes[0].element.ownerSVGElement.getScreenCTM();
  for (const v of slopes) {
    // The sun is 150 px in front of the header.
    const sun = unit([mouse.x - at.a * v.x - at.e, mouse.y - at.d * v.y - at.f, 150]);
    const lit = sun.reduce((sum, n, i) => sum + n * v.normal[i], 0);
    v.to = 0.05 + 0.9 * Math.min(1, Math.max(0, 0.05 + 1.05 * lit));
  }
}

// One loop, which stops when each value arrives.
function step() {
  frame = 0;
  for (const v of values()) {
    if (v.now === v.to) continue;
    v.now += (v.to - v.now) * 0.13;
    if (Math.abs(v.to - v.now) < v.near) v.now = v.to;
    else frame ||= requestAnimationFrame(step);
    v.element.style.setProperty(v.name, v.now);
  }
}
function move(to) {
  mouse = to;
  if (still.matches) return;
  aim();
  frame ||= requestAnimationFrame(step);
}

document.addEventListener("pointermove", (event) => { if (event.pointerType === "mouse") move({ x: event.clientX, y: event.clientY }); }, { passive: true });
document.documentElement.addEventListener("pointerleave", () => { if (mouse) move(null); });
addEventListener("scroll", () => { if (mouse) move(mouse); }, { passive: true });
still.addEventListener("change", () => {
  if (!still.matches) return;
  cancelAnimationFrame(frame);
  frame = 0;
  for (const v of values()) {
    v.now = v.rest;
    v.element.style.removeProperty(v.name);
  }
});
