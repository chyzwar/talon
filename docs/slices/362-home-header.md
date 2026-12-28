# 362 The header of the site

Status: built, 2026-12-28. Base: f7cf0be46. Site only: no change in `cli/`, the registry or the data, and no new dependency.
Test agent: this file, `site/tests/e2e/banner.mjs` (sections `banner`, `banner_pages` and `banner_nav`), changes in `e2e.mjs`, `research/slice-362/proof.mjs`.

## The decisions of the user (Q774, 2026-12-28)

In the order of the messages, word for word:

1. "a fat header on roc-talon.org is nice, but it is too large now. Limit it to 400px in height on desktop and even less on mobile"
2. "Combine D with E. The crystal shine responds to the mouse anywhere on the page, instead of inside the banner; if the mouse is in the banner, the mountains' slopes shades also change as if the mouse was a sun (soft, not strong effect). Peaks are shaded individually."
3. "Don't adjust shades of neither Roc not Talon logos"
4. "Make the crystal sheen on tha background barely noticable"
5. "The gray bottom of the background color on the mountain range ... should touch the [b]ottom of the image so this is not noticable"
6. "Remove the bird on mobile, and I approve the design"
7. After the review of the rules and tests: "Yes. Also, make sure the color of the header on pages other than home matches the color and crystal sheen"

8. On the built site: "Remove the bird image from the header everywhere, with the talons attached to it."
9. After decision 8, the user tried `#7c38f5` in the light sky: "I like the deeper violet. Stop dev servers, commit, push and deploy". So `#521bbe` stays.

Decision 8 means: no Roc bird and no large talons in the header of any page, at any width. The small Talon mark beside the name stays. It replaces the parts of decisions 3 and 6 about the bird.

Decision 7 means: each page has the sky of the home page in its header, with the same colour, the same faint facets and the same sheen. The other pages have no peaks or foothills, and they keep their header height, links, search and layout.

Light sky: `#521bbe`. Standing rule: "Use only tailwindcss for styling"; small semantic classes are allowed.

The approved design is `research/banner/combined.html`. Its tables of layout, colours, shapes and light are in `research/banner/README.md`, section "The approved design". They are a part of this contract, but for the bird and the talons (decision 8). `research/banner/` shows the design before decision 8. Do not change the prototype.

## 1. Rules

"Header" is the header of each page. "Home" is `/`, "other pages" is all else. S-133, S-135, S-141, S-142 and S-144 are for the home page only. "Width" is the width of the window as a media query sees it (the scroll bar is a part of it).

| Id | Rule |
| --- | --- |
| S-133 | Header height, within 4 px, and never more than 400 px: below 640: 316; 640 to 1023: 384; 1024 to 1239: 364; from 1240: 376. Search field height: 52 below 640, else 64. Form width: full below 640; at most 704 (from 640), 660 (from 1024), 840 (from 1240) |
| S-134 | No page scrolls to the side, from 360 px |
| S-135 | The title is "Find a Roc package or platform". One line from 1024, two lines below. Size: 34, 48 (from 640), 52 (from 1024), 64 px (from 1240) |
| S-136 | The brand, "About", "Publish", "GitHub", the search field, "Search", the three counts and "Make your package discoverable" keep their addresses, labels and order. The search form keeps `action`, method, role, label and placeholder; the field has the focus on load. Each target is in the window and at least 44 px in each direction. The three counts are in one row. From 640 the link "Make your package discoverable" is in that row; below 640 it has its own line |
| S-137 | No Roc bird and no large talons in the header of any page, at any width: not in the HTML and not drawn. The header has no picture but the Talon mark, the icons of the links, the peaks and the foothills |
| S-138 | The small Talon mark beside the name keeps the shapes, size (36 px high) and colours of before (white and `#d3bfff`), on each page, light and dark. No opacity, filter or blend mode applies to it, and the light does not change it. The rest of the old S-138 (the Roc logo and the large talons) is retired by decision 8 |
| S-139 | Order from back to front: sky (crystal), peaks, foothills, text. On other pages: the sky fills the header, also when a narrow width makes it taller, and is behind the brand, the search and the navigation |
| S-140 | The colours of the table "Colours" of the README, light and dark. The sky colour and the facets are the same on each page. At rest a left slope is 85% lit and a right slope 20% lit. The foothills have the page colour |
| S-141 | The foothills cover the full width of the window and go down to the end of the header. Their height is 17 (below 640), 22 (from 640), 28 px (from 1024), and 0 at both edges of the window |
| S-142 | Peaks that show: 2 (below 640), 4 (from 640), 3 (from 1024), 4 (from 1240), 6 (from 1900), 8 (from 2500). The SVG of the peaks: width 922, 1152, 2048, 2560 and left 50% - 452, 552, 892, 1280. No peak is cut by an edge of the window. No text of a link, no field and no button lies on a mountain |
| S-143 | On each page, the sheen of the crystal follows the mouse anywhere on the page, also after a scroll. It is faint: each channel of each pixel of the sky is within 18 (of 255) of the sky colour. When the mouse leaves the window, it goes back to rest |
| S-144 | The shades of the slopes change only while the mouse is in the header. Each peak is shaded by itself: a peak left of the mouse is lit on its right slope, a peak right of the mouse on its left slope. Each slope stays between its two colours. Outside the header the slopes are at rest |
| S-145 | On each page, one loop moves the light, with at most one frame request for each frame. It stops when the light arrives |
| S-146 | On each page: with touch, with `prefers-reduced-motion` and with no JavaScript, the header shows the rest state and it does not move. The server HTML has all the graphics of its page |
| S-147 | On each page, the contrast of each small text of the header (brand, links) is 4.5 or more, at each position of the light, light and dark. The search field and its button have their own background and do not change |
| S-148 | On each page, the graphics are `aria-hidden`, hold nothing that takes the focus and have `pointer-events: none` |
| S-149 | On each page: no violation of the Content-Security-Policy. The served HTML has no `style` attribute but the one of the router |
| S-150 | Other pages have the sky and no peaks or foothills. They keep the header height of today (136 px below 768, else 80 px) and the place of the brand, the search and the links. The light works after each client navigation, in each direction, with one loop, no added listeners and no leak. After a client navigation the light stays where it was, before the mouse moves. A header that the client makes again gets the light too. On the search page, a new render while the user types does not stop the light and does not send it back to rest. Each page change keeps the sky colour and the view transition names `site-field` and `site-search` |
| S-151 | Typing in the search field works as before |

The value 18 of S-143 and the tolerances were proposals of the test agent; they are approved with the rules. The reflection of the prototype differs from the sky by 15 at most.

## 2. The light in the low header

The proposal is the formula of the README with the real height of the header (80 px, or 136 px below 768).

| Part | In a header of 80 px |
| --- | --- |
| Facets | Their outlines are in % of the header (`combined.mjs`, `FACETS`). Thus the same six facets show, pressed to the low height. They are not cut off |
| Reflections | Their sizes are in px (radius 340, offsets -70 to 60 across, -60 to 50 down), made for a header of about 376 px. The header shows a low band of them |
| Rest | x 58%, y 90 px (10 px below the header), opacity 0.5 |
| Mouse in the header | At the mouse |
| Mouse outside | `far = 1 - exp(-distance / 350)`. Below: y = 80 x (1 - 0.25 far). Above: y = -90 far |
| Taller header (narrow width) | The sky covers all of it |

Question 5 is about the facets. No test depends on the answer.

### The colour `field` and `vt-field` today

| Use | Where | With decision 7 |
| --- | --- | --- |
| `bg-field` | Only the `<header>` in `Layout.boink` (both branches). The package page, the search page, `/about`, `/publish` and the page for a missing address all use this header | It becomes the sky |
| `--color-field` (`#7c38f5`, dark `#2a1458`) | `site.css`; no other user | Recommendation: its value becomes the sky colour (`#521bbe`, `#27124f`) |
| `vt-field` (`view-transition-name: site-field`) | Only the `<header>` | It stays on each page |
| `focus-ring-field` (white outline) | Brand, navigation and the links of the home header | No change. White on the sky has more contrast than on the old field |
| `NotFound.boink`, `Trouble.boink` | They do not use the colour (they use `text-muted`, `bg-sheet`) | No change |
| `theme-color` in `shell/index.html`, `theme_color` in `www/app.webmanifest` | The same two values, typed again | No change (question 2). Thus the bar of the browser keeps the old violet |
| `www/favicon.svg`, `--color-wing` and the colours of the Talon logo | Logo colours, not the field | No change |

## 3. The hooks for the tests

The tests find the graphics by these attributes, not by class names. All other names are the choice of the code agent.

| Hook | On | Needs |
| --- | --- | --- |
| `data-banner="sky"` | The layer of the crystal | The sheen is in this element and its children |
| `data-banner="peaks"` | The `<svg>` of the peaks. Its box has the width and left of S-142 | |
| `data-peak` | One `<g>` for each of the 8 peaks, in the peaks | The first point of its first `<polygon>` is the top of the peak. A peak that does not show has `display: none` (or a parent has) |
| `data-slope="left"` or `"right"`, `data-face="rock"` or `"snow"` | The 4 `<polygon>`s of each peak | The computed `fill` of the polygon is its shade |
| `data-banner="foothills"` | The `<svg>` of the foothills | |

All hooks are in the `<header>`, in the server HTML, at each width. CSS hides what does not show. `data-banner="sky"` is on each page; `peaks`, `foothills`, `data-peak` and `data-slope` are only on the home page. No element has `data-banner="bird"` or `"talons"`. The loop uses `window.requestAnimationFrame` (the tests count its calls).

## 4. Notes for the code agent

| Point | Text |
| --- | --- |
| Policy | No `style` attribute: the `clip-path` polygons and offsets of the facets become classes. The script can set values through the CSSOM |
| Prototype and site | The prototype uses container queries. The site uses media queries: `sm:`, `lg:` and `min-[720px]:`, `min-[1240px]:`, `min-[1900px]:`, `min-[2500px]:` |
| Pointer events | The prototype does not set `pointer-events: none` on the sky, the peaks and the foothills. S-148 needs it |
| Script | `site.js` is loaded one time for all pages. The header of the home page comes and goes with client navigation: the script must not keep old elements, and must not add a listener at each visit (S-150) |
| Title | Keep a space before the `<br />`, so that the text of the title has its words apart |
| Hydration | The section `hydrate` must stay green: `/` with no repair |
| One sky | One sky element for both branches of the header, which stays through client navigation. Then the light keeps its place when the page changes (S-150) |
| Low header | The sky needs `relative overflow-hidden` on the header of each page. Check that the focus rings of the header are not cut |

### Files that the code agent changes

| File | Change |
| --- | --- |
| `site/routes/Layout.boink` | The header of all pages. A new component (for example `site/Banner.boink`) is possible |
| `site/styles/site.css` | The colour tokens and small classes (facets, rock, snow) |
| `site/shell/site.js` | The light |
| `site/README.md` | One row: where the header and its light are |

No change in `site/worker.js`, `site/Shell.roc` or the policy.

## 5. Tests

All new checks are in `site/tests/e2e/banner.mjs`, in three e2e sections. Run each alone: the limit of one run is 280 s.

| Section | Content | Time (load average 85 to 135 on 24 cores) |
| --- | --- | --- |
| `banner` | The home page, S-151 | 225 s |
| `banner_pages` | Each other page: `/publish` (all checks, light and dark), `/search?q=ascii`, a package page, `/about` (dark), `/nope`; the layout and the server HTML | 234 s |
| `banner_nav` | The change of page: client navigation, the place of the light, listeners, typing on the search page | 100 s |

`banner_pages` and `banner_nav` were one section. With the header it took 271 s of the limit of 280 s, so it is two now.

| Rules | Check | How |
| --- | --- | --- |
| S-133 to S-135, S-141, S-142 | Sizes, places, counts | 17 widths from 360 to 2560; polygons in screen coordinates |
| S-136 | Addresses, order, 44 px, the row of the links | 360 and 1280 px; the 17 widths for the row |
| S-137 | No bird, no large talons | The pictures, polygons, `viewBox`es and hooks of the header at 17 widths on `/`; at 360 and 1280 px on the other pages; after each client navigation; the served HTML |
| S-138 | The mark | Points, fills, effects and size; `/` light and dark, and each other page |
| S-139, S-140 | Paint order, colours | Computed styles, pixels of screenshots, `elementsFromPoint`; light and dark |
| S-143 | The sheen | Screenshots of the sky alone with the mouse at many places; where it becomes brighter |
| S-144 | The slopes | Computed `fill` of each slope, mouse at 5 places |
| S-145 | The loop | Count of `requestAnimationFrame` calls; wait for 20 quiet frames with a limit |
| S-146 | Rest state | The picture of the graphics against the picture at load, 1280 light and 390 dark |
| S-147 | Contrast | Pixels behind each link, 390, 640 and 1280 px, 5 places of the mouse |
| S-148 | Pointer and `aria-hidden` | 390, 800 and 1280 px |
| S-149 | Policy | `securitypolicyviolation`, the console, the served HTML |
| S-139, S-140, S-143 to S-149 on other pages | Sky, sheen, loop, rest state, contrast | `banner_pages` |
| S-150 | Layout of today | Header height and boxes of 5 pages at 360, 768, 1024 and 1280 px, against the values of f7cf0be46 |
| S-150 | Client navigation (`banner_nav`) | `/publish`, `/`, the search, a package page, `/about` and back, 3 rounds; the listeners through CDP `DOMDebugger`; typing on the search page |
| S-150 | The place of the light (`banner_nav`) | `/publish` to `/` and back, mouse at a place in both headers: the sky before a move is the sky after a move to that place, and is not the rest state |
| S-151 | Typing | On `/` with mouse moves; the sections `typing` and `seamless` too |

No check in `checks.roc`: the slice adds no pure decision in Roc.

### Old checks that this design makes wrong

| Check in `e2e.mjs` | Old | New | Reason |
| --- | --- | --- | --- |
| `register`, the place of "Make your package discoverable" | Below the counts, on its own line (1280 px) | In the row of the counts, after them | README, "What changes in all options"; S-136. Below 640 the own line is checked in `banner` |
| `seamless`, "the bar moved to the top" | The field starts below 200 px on `/` | Below 140 px | S-133: with a header of 376 px the field starts near 170 px |
| Header comment | | `banner`, `banner_pages` and `banner_nav` run alone | The run limit |

### The prototype as a second proof

| Command | Result |
| --- | --- |
| `TMPDIR=$PWD/.tmp/tmp node research/slice-362/proof.mjs` | The design checks of `banner.mjs` against `combined.html`, and the checks of the low header against the prototype cut down to 80 px (136 px at 390). The script adds the hooks and takes the bird and the talons out. 105 pass, 5 fail. All 5 are S-148: see section 4, "Pointer events" |
| `... proof.mjs mutants` | 12 faults put into the prototype one at a time; the check of each rule fails |

Not run on the prototype: the addresses and labels of S-136, the served HTML (S-146, S-149), the layout and navigation of S-150, and S-151.

## Out of scope

The layout of the header of other pages, the footer, the cards, the `theme-color` of the shell, the social preview image, round 1 of the proposals (A to F), a deploy.

## Questions

None stops a part of the slice.

| Nr | Question | Answer or recommendation |
| --- | --- | --- |
| 1 | The header of `/` becomes `#521bbe`. What about the other pages? | Answered (user, 2026-12-28, decision 7): all pages have the sky |
| 2 | The `theme-color` of the shell is `#7c38f5` (light) and `#2a1458` (dark). Change it? | Approved: no change |
| 3 | The README of the prototype says: ask the Roc team before the release, because we found no rules for the use of the Roc logo | Closed (decision 8): the site does not use the logo |
| 4 | "No link lies on a mountain": the text and icon, or the 44 px box? | Approved: the text and icon |
| 5 | In the low header, the facets of the prototype formula are pressed to 80 px (their outlines are in %). The other form is a crystal of 376 px that is cut off at the bottom of the header. Which one? | The pressed form: it is the formula of the prototype, and needs no second set of numbers. The user can look at it on the built site |

After client navigation, a new page shows the light in its last place before the mouse moves (section 4, "One sky"; S-150).

## Disputes (from the code agent)

| Nr | Check | Problem | Proposal |
| --- | --- | --- | --- |
| 1 | `banner_pages`, S-140 and S-150, "/ to /publish: the same sky colour", light and dark (2 checks) | The helper `arrived` leaves the mouse at (20, 120) on `/`. Then it reads the pixel (2, 40) of `/publish` and permits a difference of 6. The light keeps its place (section 4, "One sky"), so the sheen is on that pixel: `89,33,200`, not `82,27,190`. When the mouse goes to x = 900, the pixel is `82,27,190`. Thus the sky colour is correct | Move the mouse to the right side before the pixel is read. The other choice is a light that goes back to rest at each page change; this is against section 4 |

| Nr | Answer of the test agent (2026-12-28) |
| --- | --- |
| 1 | Accepted. The test was wrong. In `arrived` (`banner.mjs`) the mouse now goes to the right side, and the light settles, before the pixel is read. The tolerance stays 6. A new check says what the contract says about the place of the light (S-150) |

## Verify results

### After decision 8

The test agent ran these on 2026-12-28: the size build with decision 8, offline fakes, its own servers. The load average was 85 to 135 on 24 cores, with two runs at a time.

| Run | Result | Time |
| --- | --- | --- |
| `banner` | 79 pass | 225 s |
| `banner_pages` | 100 pass | 234 s |
| `banner_nav` | 52 pass | 100 s |
| `register`, `seamless`, `hydrate`, `axe`, `typing`, `publish` | 177 pass | 80 s |
| `proof.mjs` | 105 pass, 5 fail (S-148, the prototype) | |
| `proof.mjs mutants` | 12 of 12 faults seen | |

Then the rest, on the same build (`site.043ad547.css`), after decision 9, with at most three runs at a time:

| Run | Result |
| --- | --- |
| `http` to `about_text` (16 sections) | 276 pass |
| `new_version` | 30 pass |
| `app_bare`, `repo_text` | 37 pass |
| `readme` | 79 pass |
| `readme_later` | 36 pass |
| `compat_cache` | 10 pass |
| `readme_marker` (a new test build of a copy of `site/`) | 11 pass |
| `tests/unit/w0.roc`, `checks.roc` | 635 and 484 pass |
| `roc fmt --check` of `site/*.roc` | Valid |

No run reached a limit. `banner` and `banner_pages` are near the limit of 280 s when the computer is this busy.

The first runs of `proof.mjs` found two faults of the script itself, now corrected: a backtick in a comment inside the page script, and the removal of the bar of the prototype, which its own script writes into after a resize.

### Before decision 8

The header had the bird and the talons.

Red run (2026-12-28): the present build of f7cf0be46, offline fakes.

| Run | Result |
| --- | --- |
| `banner` | 66 fail, 18 pass |
| `banner_pages` | 84 fail, 28 pass |
| The other sections (`http` to `about_text`, `new_version`, `axe`, `app_bare`, `repo_text`, `readme`, `readme_later`, `compat_cache`), run before decision 7; no check of them changed after | 483 pass, 1 fails: the changed check of `register` |
| `readme_marker` | Not run: it needs a test build. This slice does not touch it |

The checks that pass now are guards: they must stay green.

| Rule | Checks that pass now |
| --- | --- |
| S-134 | 1: no sideways scroll |
| S-136 | 6: addresses, order, form, 44 px |
| S-147 | 10: contrast on `/` and `/publish` (5.61 light, 15.68 dark) |
| S-149 | 14: policy, console, served HTML |
| S-150 | 12: layout of other pages, view transition names, listeners, console |
| S-151 | 3: typing |

Green run (2026-12-28): size build with Boink 0.0.9, offline fakes, after the last change of the code.

| Run | Result |
| --- | --- |
| `banner` | 84 pass |
| `banner_pages` | 71 pass (after dispute 1: the test is corrected and the section is split) |
| `banner_nav` | 43 pass, with 2 new checks of the place of the light |
| `http` to `about_text` (16 sections) | 276 pass |
| `new_version`, `axe` | 46 pass |
| `app_bare`, `repo_text` | 37 pass |
| `readme` | 79 pass |
| `readme_later` | 36 pass |
| `compat_cache` | 10 pass |
| `readme_marker` (test build) | 11 pass |
| `tests/unit/w0.roc`, `checks.roc` | 635 and 484 pass |
| `roc fmt --check` of `site/*.roc` | Valid. Boink 0.0.9 has no format command for `.boink` files |

Mutant for the new check: a copy of the built site, with a script added to the served `site.js` that puts the light back to rest at each change of page. `banner_nav` on it: 40 pass, 3 fail. The 2 new checks fail (difference from rest: 0), and so does the typing check, because its URL changes.

Mutants of the code agent: 9 of 9 caught. Each fault was put into the served `site.js` or CSS, not into the source.

| Fault | Caught by |
| --- | --- |
| A listener at each visit of a page | S-150, number of listeners |
| The loop does not stop | S-145 |
| A frame request for each value | S-145 |
| The slopes react to a mouse outside the header | S-144 |
| The bird shows at 639 px | S-137 |
| Another sky colour on the other pages | S-140 |
| The peaks of the first visit are kept | S-150, 3 rounds |
| Reduced motion is ignored | S-146 |
| A scroll does not move the light | S-143, S-144 |

Sizes in bytes, raw / gzip -9:

| File | Before | After |
| --- | --- | --- |
| HTML of `/` | 23253 / 4567 | 28422 / 5706 |
| HTML of `/publish` | 20517 / 5338 | 20773 / 5414 |
| HTML of `/search?q=ascii` | 16554 / 3888 | 16810 / 3963 |
| CSS | 27804 / 6549 | 32553 / 7593 |
| `site.js` | 2043 / 978 | 6363 / 2656 |
