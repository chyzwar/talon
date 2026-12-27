# 359 A tool written as a table `[tools.bar]`

Phase: P2. Status: built, 2026-12-27 (Q771). Base: 5465168c7. The user approved the slice, 2026-12-27 (Q771). Test agent: this file, 1 L0 module, 3 L2 cases. No stub in `cli/`.

## Rules

CLI R-PT1, R-PT3, R-PT5, R-PT7, R-PT18, R-PT19, R-PT25; R-HO2; R-TF8.

## Defect

Talon reads an entry that is a table, but it cannot write it.

| Command | Failure today | Function of `cli/lib/ToolsToml.roc` |
| --- | --- | --- |
| `update --tool`, `upgrade --tool` to a new `url`; `install` with no `url` | exit 19: `<path>: the key tools.bar cannot be written` | `put` |
| `update --tool` with new `bin` values for the same `url` | internal error: `the key 'bar' is not there` | `put_bin` |
| `remove --tool` | the same internal error | `drop` |
| (no command seen) | the same internal error | `drop_bin` |

Cause: `Toml.replace` and `Toml.remove` of `roc-toml` 0.2.1 change only an entry `key = value`. For a table that a header or a dotted key makes, they give `NoEntry`.

| `roc-toml` 0.2.1 | A key in the table | The table |
| --- | --- | --- |
| `replace` | works | `NoEntry` |
| `insert` | works: after the last key of the table | `KeyExists` |
| `remove` | works: the line and its comment go | `NoEntry`. No function removes a header line |
| `line` | works | `NoEntry` |

A change of `roc-toml` is not necessary. Talon changes the keys one by one, and removes the header lines from the text itself.

## Behaviour

| Case | Result |
| --- | --- |
| Each write | The form stays: a table, `[tools.bar.bin]`, dotted keys. The comments, the empty lines, the key order, the unknown subkeys, `bin = false` and the other entries stay, byte for byte |
| A new `ref` or `url` | The value changes where it is |
| No `url`, or no `bin` | The new key goes after the last key of the table. `bin` is an inline table there |
| New `bin` values, `bin = { ... }` in the table | The value changes where it is |
| New `bin` values, `[tools.bar.bin]` | A target that is there gets its value where it is. A new target goes after the last key. A target that is not in the new list goes. No target: the header stays (the same as `bin = {}`) |
| New `url` | The old `bin` values go, with the unknown keys (R-PT19). With no new values, the header `[tools.bar.bin]` goes too |
| `remove --tool` | The header and each key go, with the comments on their lines, also each sub-table `[tools.bar.*]` |
| `remove --tool`: comment lines above a header, and empty lines | They stay, as for an inline entry (`drop`, R-PT3) |
| Output | As for the inline form. The printed line keeps the inline form |

A line of a text value can look like a header. It is not a header.

## Tests

| Layer | Case | Checks | Now |
| --- | --- | --- | --- |
| L0 | `TooltablesTest` (driver `l0-67`) | `put`, `put_bin`, `drop_bin`, `drop`: 27 `expect`s | 24 red, 3 guards green |
| L2 | `ptool/pt18-table-update` | `update --tool` (5 projects), `upgrade --tool` (2), `install --frozen` after each | Red: exit 19 or an internal error |
| L2 | `ptool/pt19-table-install` | `install` with no `url` (3 projects), `install --frozen` after each, `--dry-run` | Red: exit 19, then exit 14 |
| L2 | `ptool/pt20-table-remove` | `remove --tool`: first, middle, last, dotted; `install --frozen` after 3 of them. Guards: `--dry-run`, an inline entry next to a table | Red: internal error |

`apply` of `ToolsStep.roc` calls `put` and then `put_bin`. For a table, `put` removes the place of `bin`, so `put_bin` cannot keep it. `pt18` (p3, p4) checks that the place stays: the two writes must become one.

## Out of scope

- The warning for an unknown sub-table (`[tools.bar.extra]`) has the line 1, not the line of the header (`TomlKeys.key_line`).
- An array of tables in an entry (`[[tools.bar.x]]`) has no test.

## Decisions

Design Q771: the user approved the slice, 2026-12-27.

## Decisions (Q771)

Accepted by TalonRegistry, 2026-12-27: (a) for each. The last 2 `expect`s of `TooltablesTest` check them.

| # | Question | Options | Recommendation |
| --- | --- | --- | --- |
| 359-1 | `remove --tool`: what happens to a comment line inside the table, between the header and its last key? | (a) It goes: it is in the entry. (b) It stays, as the comment lines above an entry | (a): with (b) the comment stays in the file with no tool, and looks like a comment on the table before it |
| 359-2 | `[tools.bar.bin]`: a new target comes before a target or an unknown key that is there. Which order? R-PT18 says text order | (a) The keys that are there stay, new targets go after the last key. (b) Talon writes all targets again in text order, then the unknown keys | (a): the comments and the lines of the user stay. The order has no effect on the read |

## Disputes

None.

## Verify results

The last run, 2026-12-27, in 3 parts one after the other: `check fmt l0 l2`, `l3`, `selftest w0`.

| Step | Result | Seconds | Count |
| --- | --- | --- | --- |
| check | pass | 6.6 | |
| fmt | pass | 1.2 | |
| l0 | pass | 23.2 | |
| l2 | pass | 91.3 | 1449 passed |
| l3 | pass | 32.4 | 162 passed, 29 skipped |
| selftest | pass | 44.5 | 90 passed, 1 skipped |
| w0 | pass | 21.9 | |

Mutants, each with a time limit, with `l0-67`, `pt18`, `pt19` and `pt20`.

| Mutant | Result |
| --- | --- |
| A sub-table is not removed | Dies: `l0-67`, `ptool/pt20-table-remove` |
| The header search ends a text value of 3 quotes at its first line end | Dies: `l0-67` |
| `put`, then `put_bin`, as two writes | Dies: `ptool/pt18-table-update` |
| A comment inside the table stays | Dies: `l0-67` |
| Not in the plan: the header search ends an array at its first line end | Lives: no test has an array with a line that starts with `[` |
