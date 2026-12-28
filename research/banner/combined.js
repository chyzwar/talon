const root = document.documentElement, banner = document.querySelector('.h-g');
const show = () => {
  for (const b of document.querySelectorAll('.set button')) { const [k, v] = Object.entries(b.dataset)[0]; b.setAttribute('aria-pressed', root.dataset[k] === v); }
  document.querySelector('.size').textContent = `Header height: ${Math.round(banner.offsetHeight)} px`;
};
root.dataset.theme = matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light';
root.dataset.width = 'full';
document.querySelector('.tools').addEventListener('click', (e) => { const b = e.target.closest('button'); if (b) { Object.assign(root.dataset, b.dataset); show(); } });
document.addEventListener('submit', (e) => e.preventDefault());
document.addEventListener('click', (e) => { if (e.target.closest('.stage a')) e.preventDefault(); });
addEventListener('resize', show);
document.fonts.ready.then(show);
show();

// The light. The mouse is a lamp for the crystal anywhere on the page, and a sun for the mountains when it is in the banner.
// One list of numbers moves to its target. One loop, which stops when the numbers arrive.
{
  const crystal = banner.querySelector('.crystal'), range = banner.querySelector('.range2');
  const still = matchMedia('(prefers-reduced-motion: reduce)');
  const unit = (v) => { const d = Math.hypot(...v); return v.map((c) => c / d); };
  // Each slope has a normal: x to the right, y down, z to the viewer. Snow is a little steeper than rock.
  const slopes = [...range.querySelectorAll('.peak')].flatMap((g) => {
    const [x, y, l, r, k] = g.dataset.peak.split(',').map(Number), h = 150 - y;
    return [...g.children].map((el) => {
      const z = h * (el.classList.contains('snow') ? 1.7 : 1.1), left = el.classList.contains('left');
      return { el, x, y: y + h / 3, rest: left ? .85 : .2, n: unit(left ? [-h * z, -l * z, h * (l + k)] : [h * z, -r * z, h * (r - k)]) };
    });
  });
  let mouse = null, now = null, to = null, frame = 0;
  const targets = () => {
    const box = banner.getBoundingClientRect(), rest = slopes.map((s) => s.rest);
    if (!mouse) return [box.width * .58, 90, 1, .5, ...rest];
    const x = mouse[0] - box.left, y = mouse[1] - box.top, out = Math.max(0, y - box.height, -y);
    // Outside the banner the light is far away: its reflection stays at the edge and becomes wide and softer.
    const far = 1 - Math.exp(-out / 350), ry = y < 0 ? -90 * far : y > box.height ? box.height * (1 - .25 * far) : y;
    const lamp = [x, ry, 1 + .7 * far, 1 - .25 * far];
    if (out || x < 0 || x > box.width) return [...lamp, ...rest];
    const r = range.getBoundingClientRect(), scale = r.width / 2560;
    return [...lamp, ...slopes.map((s) => {
      const sun = unit([mouse[0] - r.left - s.x * scale, mouse[1] - r.top - s.y * scale, 150]);
      const lit = sun[0] * s.n[0] + sun[1] * s.n[1] + sun[2] * s.n[2];
      return Math.min(1, Math.max(0, .05 + 1.05 * lit)) * .9 + .05;
    })];
  };
  const draw = () => {
    ['--mx', '--my', '--k', '--lit'].forEach((name, i) => crystal.style.setProperty(name, i < 2 ? `${now[i].toFixed(1)}px` : now[i].toFixed(3)));
    slopes.forEach((s, i) => s.el.style.setProperty('--s', now[i + 4].toFixed(3)));
  };
  const step = () => {
    let left = 0;
    now = now.map((v, i) => { const d = to[i] - v; left = Math.max(left, i < 2 ? Math.abs(d) / 200 : Math.abs(d)); return v + d * .13; });
    draw();
    frame = left > .003 ? requestAnimationFrame(step) : 0;
  };
  const go = () => { if (still.matches) return; if (!now) { const m = mouse; mouse = null; now = targets(); mouse = m; } to = targets(); frame ||= requestAnimationFrame(step); };
  document.addEventListener('pointermove', (e) => { if (e.pointerType === 'mouse') { mouse = [e.clientX, e.clientY]; go(); } }, { passive: true });
  addEventListener('scroll', () => { if (mouse) go(); }, { passive: true });
  root.addEventListener('pointerleave', () => { if (mouse) { mouse = null; go(); } });
}
