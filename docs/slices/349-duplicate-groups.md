# Slice 349: the registry refuses a closure request with one group text two times (Q750)

Status: done and live since 2026-12-26 (Worker d1e36f24, after tln 0.0.8). Checked live: a repeated group gets 400, 2 spellings get 200, and with 2 series of one package `tln update` 0.0.8 works and 0.0.5 stops with the text of this slice.

Decided by the user, 2026-12-26 (relayed by the CLI session; start confirmed by the user the same day).

## 1. Problem

`POST /v1/closure` with one `group` text in 2 items reads them as one ask with both filters (AND, R-AP63). `^1` and `^3` then give no release, and the client gets no error. Slice 348 (Q749) makes `tln` send each group text once.

## 2. Rule

| # | Rule |
| --- | --- |
| 1 | A request where a `group` text is in `groups` two or more times gets 400 `bad-request`. This is also so when the 2 items are equal (same `series` and `range`). |
| 2 | "The same text" is byte equality. 2 spellings of one group in another letter case are 2 asks, as today (slice 319, R-AP16). |
| 3 | The check is the last one of R-AP62 (row 5), after the check of `series` and `range`. So no refusal of today changes. |
| 4 | The answer names one group: the first item, in the order of the request, whose text an earlier item has. |
| 5 | The Worker makes no D1 call for a refused request (R-AP62). |
| 6 | A request with each group text once: the answer does not change. |

Text of `detail` (approved by the user, 2026-12-26): `the group <group> is in groups more than once: send each group once (tln: update to 0.0.8 or later)`

A released `tln` prints the `detail` of a 400, so the user of an old `tln` sees what to do. A request with 2 equal items works today and stops with this slice.

## 3. Design texts

| Place | Change |
| --- | --- |
| R-AP62 | Row 5: a `group` text that an earlier item of `groups` has (Design Q750): 400 `bad-request` |
| R-AP63 | "One `group` text that is in `groups` two times is one ask: a release must fit both filters" becomes: "A `group` text is in `groups` at most once (R-AP62 row 5, Design Q750)" |

## 4. Order

| Step | When |
| --- | --- |
| Tests, review, code | Now, on the branch `slice-349` |
| Merge to `main` | After the `tln` release with slice 348 (0.0.8), so that no other registry deploy takes the check live before it |
| Deploy | After the merge, with the user's word |

## Tests

"Red": the test fails on the code before this slice. "Guard": it passes now and must continue to pass.

| Layer | Case | Rule | Red or guard |
| --- | --- | --- | --- |
| W0 | `ClosureQueryTest`: 2 equal items (no filter; with a series; another host with a range), for `parse` and `windows_json`, full body | R-AP62 row 5 | red (3) |
| W0 | `ClosureQueryTest`: same text with 2 ranges; with 2 series; with a range and with none (both orders) | R-AP62, R-AP63 | red (3) |
| W0 | `ClosureQueryTest`: A, B, B, A names B; A, B, C, A names A | R-AP62 row 5 | red (2) |
| W0 | `ClosureQueryTest`: the 300th item has the text of the first (`parse`) | R-AP62 row 5 | red |
| W0 | `ClosureSpellingTest`: one text two times is refused (was: one ask with both filters) | R-AP62, R-AP63 | red |
| W0 | `ClosureQueryTest`: 2 letter-case spellings, 2 tag forms, 2 file prefixes are accepted | R-AP16, R-AP62 | guard |
| W0 | `ClosureQueryTest`: each group once, also none and 300 | R-AP62 | guard |
| W0 | `ClosureQueryTest`: a bad range or series with a duplicate (before, in, after the pair) gives its own answer | R-AP62 rows 4, 5 | guard |
| W0 | `ClosureQueryTest`: 301 groups or 1001 hashes with a duplicate is 413; `compilers: []` is its own 400 | R-AP46, R-AP62 | guard |
| W0 | `ClosureSpellingTest`: one filter with a series and a range needs both | R-AP63 | guard |
| W0 | `ClosureQueryTest`, the limits test: the 300 groups are now 300 different texts | R-AP46 | guard (changed) |
| W2 | `closure/q750-duplicate-groups` requests 1 to 3: 2 equal items; 2 ranges; A, B, B, A. 400, full body, 0 D1 calls | R-AP62, R-AP63 | red |
| W2 | `closure/q750-duplicate-groups` requests 4, 5: 2 spellings (200, 1 D1 call); duplicate and bad range | R-AP16, R-AP62 | guard |
| W2 | `closure/rc2-filters` requests 7, 8: one text two times. Was 200, now 400 and 0 D1 calls | R-AP62, R-AP63 | red (changed) |
| W2 | `closure/rc2-filters` request 9 (new): the series and the range of 7 in one item. The releases are those that 7 had. `artifacts` is smaller: the bounds intersect, so only json 1.1.0 and its dep are there, not 1.0.0 and 2.0.0 (R-IK5) | R-AP17, R-AP63 | guard |
| W2 | `closure/ap17-answer` request 6: the repeated group is now sent once (the case is about repeated `hashes` and the answer) | R-AP17, R-AP59 | guard (changed) |

Existing cases with one group text two times that do not change:

| Case | Why |
| --- | --- |
| `closure/ap46-limits` request 5 | 300 equal groups in a body over 256 KB: the answer stays 413 `body` (the body limit is first) |
| L2 `registry/of6-online-count-series` (`expect/calls.log`) | It records the request of the present `tln` to a fake registry: `acme/json` two times, series 2 and 1. The registry of this slice refuses that request. Slice 348 changes what `tln` sends, so this file belongs to slice 348 |

The L3 cases with the tag `worker` send no group text two times (15 bodies read from a run of `registry-contract`).

`research/slice-319/gen_w2.py` and `research/slice-110-revert/gen/gen_w2.py` still write the old requests of `rc2-filters` and `ap17-answer`. Do not run them.

No open question.
