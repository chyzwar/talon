# Banner proposals

Round 1 has six proposals (`index.html`). **The approved design is `combined.html`** (2026-12-28): see the end of this file.

Six proposals for the header of the home page. Open `index.html` in a browser. It needs no network.
The bar at the top changes light and dark, and desktop and mobile (390 px).

| File | Use |
|---|---|
| `index.html` | The proposals. Generated: do not edit it. |
| `build.mjs`, `banner.css`, `banner.js` | The source. `node research/banner/build.mjs` writes `index.html`. |
| `combined.html` | The approved design: D, E and the bird of B in one banner. Generated: do not edit it. |
| `combined.mjs`, `combined.css`, `combined.js` | The source of `combined.html` (it also uses `banner.css`). `node research/banner/combined.mjs` writes `combined.html`. |

## Measured

Height of the full `<header>`, with navigation and search. The live header is 800 px at 1440 and at 1280, and 560 px at 390 (window height 900 px).

| Option | 1440 | 1280 | 1024 | 768 | 390 | 360 | Lowest contrast, small text | Lowest contrast, title and name |
|---|---|---|---|---|---|---|---|---|
| A Whole bird | 372 | 372 | 372 | 348 | 320 | 320 | 5.61 | 5.61 |
| B From above | 372 | 372 | 372 | 348 | 320 | 320 | 5.61 | 5.61 |
| C Corner | 350 | 350 | 350 | 304 | 300 | 300 | 5.61 | 5.61 |
| D Crystal | 356 | 356 | 356 | 300 | 294 | 294 | 4.66 | 3.38 (72 px bold) |
| E Mountains | 366 | 366 | 366 | 356 | 320 | 320 | 5.61 | 5.61 |
| F Grip | 372 | 372 | 372 | 348 | 320 | 320 | 5.61 | 5.61 |

The contrast is the lowest of light and dark. It comes from the pixels behind each text. For D the reflection was at full strength in a grid of pointer positions (11 x 5 on wide windows, 6 x 5 on mobile).
No option is wider than the window at 360 px. Each link, button and field is at least 44 px high.

## What changes in all options

- The title has one or two lines on a desktop (46 to 72 px) and two or three lines on mobile (30 or 32 px).
- "Make your package discoverable" goes in the row of the three browse links on a desktop. On mobile it stays below them.
- The search field is 64 px high on a desktop (now 80) and 52 px on mobile (now 64).
- Nothing is removed on mobile.

## What each option needs in the site

| Option | Work |
|---|---|
| A, B | One inline SVG with two groups, and two colour tokens for the bird. |
| C | The same SVG, and a different header structure: on a desktop the name and mark are a column at the left. The other pages keep the small logo, so the change from the home page to them needs a check. |
| D | Six elements with `clip-path`, one soft gradient in each, and a small script in `site.js`. The Content-Security-Policy of the site blocks `style` attributes, so the shapes must be classes. The script sets the variables from code, which the policy permits. |
| E | One inline SVG with a fixed size, and four colour tokens (rock and snow, lit and in shade). |
| F | One inline SVG with `rotate(28.8)`. No new colour. |

The prototype uses container queries, because it shows a mobile width in a wide window. In the site they become `sm:`, `lg:` and `min-[1240px]:`.

The script of D: `pointermove` stores the position of the mouse. `requestAnimationFrame` moves the reflection to it and writes two CSS variables. The variables change only `transform`. The loop stops when the reflection arrives. With touch, with no script and with `prefers-reduced-motion`, the reflection stays still at the right, at half strength.

## The Roc logo

- Source: the inline SVG `#homepage-logo` on https://www.roc-lang.org (read 2026-12-28). The six shapes have the same coordinates here. Only the colours are different.
- The same outline is in the repository `roc-lang/roc`, `src/docs/static/favicon.svg`.
- Licence: `LICENSE` of `roc-lang/roc` is the Universal Permissive License 1.0 (UPL-1.0). It gives rights to copyright and patents. It does not speak about trademarks.
- We found no rules for the use of the logo on the home page or in the file names of the repository. We did not read the other pages of the site. Ask the Roc team before you release A, B, C or the approved design.
- The Talon mark fits the bird: the end of its leg (slope -0.741) is parallel to the edge of the belly (slope -0.739). It needs no turn.

## The approved design

The user approved `combined.html` on 2026-12-28. The sky is a very faint crystal (D), the mountains are from E, and the bird comes in from above as in B. The bird does not show below 640 px.

### Layout

| | below 640 | 640 to 719 | 720 to 1023 | 1024 to 1239 | 1240 and up |
|---|---|---|---|---|---|
| Header height, px | 316 | 384 | 384 | 364 | 376 |
| Title size, px | 34 | 48 | 48 | 52 | 64 |
| Title lines | 2 | 2 | 2 | 1 | 1 |
| Title padding, top and bottom | 2, 12 | 8, 24 | 8, 24 | 8, 24 | 8, 24 |
| Search field, height and maximum width | 52, full | 64, 704 | 64, 704 | 64, 660 | 64, 840 |
| Space below the links | 32 | 60 | 60 | 84 | 84 |
| Bird: width; right; top | none | 300; -8; -144 | 350; 10; -168 | 450; 20; -196 | 540; 8; -262 |
| Peaks: width of the SVG; left | 922; 50% - 452 | 1152; 50% - 552 | the same | 2048; 50% - 892 | 2560; 50% - 1280 |
| Peaks that show | 2 | 4 | 4 | 3 | 4 (6 from 1900, 8 from 2500) |
| Foothills height | 17 | 22 | 22 | 28 | 28 |

From 640 to 719 px the links have 15 px text and 16 px between them, so that they stay on one line.
The bird is relative to the 1280 px content box, the peaks and foothills to the full window. Order from back to front: crystal, bird, peaks, foothills, text.

### Colours

| | Light | Dark |
|---|---|---|
| Sky, facets 1 and 4 | `#521bbe` | `#27124f` |
| Facets 2 and 5 | `#511abb` | `#26114d` |
| Facets 3 and 6 | `#531cc0` | `#281351` |
| Brightest point of the reflection | `#5e26cd` | `#321c5e` |
| Rock, lit and in shade | `#cbc0e8`, `#aa9bd3` | `#4d4169`, `#2b243b` |
| Snow, lit and in shade | `#ffffff`, `#dcd3f3` | `#ece6fa`, `#978abd` |
| Foothills | the page colour | the page colour |

The logos have their original colours in both modes. Do not change them.

| Logo | Colours | Source |
|---|---|---|
| Roc | `#8257e5`, `#612bde` | `.logo-light` and `.logo-dark` in `site.css` of https://www.roc-lang.org |
| Talon | `#7c38f5`, `#a371f9`, `#7445d9`, `#7037d2` | `logo/talon-logo.svg` |

The lowest contrast of a text is 7.94 in light mode and 14.35 in dark mode, with the reflection at full strength in a grid of positions. The sky cannot become lighter: its contrast with the dark Roc colour is 1.29, and in D's `#6124d6` the tail of the bird vanishes.

### Shapes (all in `combined.mjs`)

| Shape | Where |
|---|---|
| Roc bird | `ROC`, `viewBox="0 0 51 53"` |
| Talons | `TALON`: the polygons of the logo file, before the bird in the same SVG, with `transform="translate(26.87 38.42) scale(0.018) translate(-153.9 -241.5)"`. The body and the tail hide the end of the leg. |
| Crystal | `FACETS`: a `clip-path` polygon and the offset of its reflection, in px |
| Peaks | `PEAKS` and `peak`, `viewBox="0 0 2560 150"`: a top, two half widths, a snow depth and the foot of the ridge |
| Foothills | `foot`, `viewBox="0 0 100 28"`, `preserveAspectRatio="none"`, full width, 1 px below the banner: `0,28 7,23 16,15 29,9 43,13 57,5 71,9 84,15 93,23 100,28`. The height is 0 at both edges. |

### Light (all in `combined.js`)

| Part | Value |
|---|---|
| Reflection of one facet | A round gradient, radius 340 px, moved with `transform` to the light plus the offset of the facet. Strength of the colour from the middle to the edge: 100% at 0, 72% at 25%, 32% at 52%, 9% at 78%, 0% at 100%. |
| Light, mouse in the banner | At the mouse, scale 1, opacity 1 |
| Light, mouse outside | `far = 1 - exp(-distance / 350)`. Below the banner: y = height x (1 - 0.25 far). Above it: y = -90 far. Scale 1 + 0.7 far, opacity 1 - 0.25 far. |
| Light at rest | x 58% of the width, y 90 px, scale 1, opacity 0.5 |
| Shade of a slope, `--s` | 0 is the shade colour, 1 is the lit colour (`color-mix`). At rest 0.85 for left slopes and 0.2 for right slopes. |
| Sun, only when the mouse is in the banner | `lit` = slope normal x unit vector from the slope to the mouse (the mouse is 150 px in front of the banner). `--s` = 0.05 + 0.9 x clamp(0.05 + 1.05 lit, 0, 1). |
| Slope normal | From the ridge, the outline and a ridge foot that comes to the viewer by 1.1 x the peak height (1.7 for snow) |
| Easing | Each frame moves each value by 13% of the distance that is left |
| Idle | The loop stops when the distance is below 0.003 (0.6 px). Then nothing runs. |
| Events | `pointermove` on the document (mouse only), `scroll`, and `pointerleave` of the page, which goes back to rest |
| Touch, no script, `prefers-reduced-motion` | The rest state, still. It is all in the CSS. |

In the site, the `style` attributes and `data-peak` must become classes or values in the script (Content-Security-Policy).
Ask the Roc team before the release: we found no rules for the use of the Roc logo.
