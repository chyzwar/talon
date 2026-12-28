const root = document.documentElement;
const sizes = () => { for (const s of document.querySelectorAll('section')) s.querySelector('.size').textContent = `Header height now: ${Math.round(s.querySelector('header').offsetHeight)} px`; };
const mark = () => { for (const b of document.querySelectorAll('.set button')) b.setAttribute('aria-pressed', b.dataset.theme ? b.dataset.theme === root.dataset.theme : b.dataset.width === root.dataset.width); };
root.dataset.theme = matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light';
root.dataset.width = 'full';
document.querySelector('.tools').addEventListener('click', (e) => { const b = e.target.closest('button'); if (b) { Object.assign(root.dataset, b.dataset); mark(); sizes(); } });
document.addEventListener('submit', (e) => e.preventDefault());
document.addEventListener('click', (e) => { if (e.target.closest('.stage a')) e.preventDefault(); });
addEventListener('resize', sizes);
document.fonts.ready.then(sizes);
mark(); sizes();

// The crystal. One pointer position, written as two CSS variables, at most once per frame. The class `lit` makes the reflection full; without it (touch, no script, less motion) it is at half strength and still.
{
  const banner = document.querySelector('.h-d'), crystal = banner.querySelector('.crystal');
  const still = matchMedia('(prefers-reduced-motion: reduce)');
  let to = null, at = null, frame = 0;
  const rest = () => { const r = banner.getBoundingClientRect(); return [r.width * .84, 130]; };
  const step = () => {
    at = at.map((v, i) => v + (to[i] - v) * .14);
    crystal.style.setProperty('--mx', `${at[0].toFixed(1)}px`);
    crystal.style.setProperty('--my', `${at[1].toFixed(1)}px`);
    frame = Math.hypot(to[0] - at[0], to[1] - at[1]) > .5 ? requestAnimationFrame(step) : 0;
  };
  const go = (p) => { at ??= rest(); to = p; frame ||= requestAnimationFrame(step); };
  banner.addEventListener('pointermove', (e) => { if (e.pointerType !== 'mouse' || still.matches) return; const r = banner.getBoundingClientRect(); crystal.classList.add('lit'); go([e.clientX - r.left, e.clientY - r.top]); });
  banner.addEventListener('pointerleave', () => { if (to) go(rest()); crystal.classList.remove('lit'); });
}
