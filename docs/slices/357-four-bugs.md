# 357 Four older bugs

Phase: P0 (bugs 3 and 4) and P2 (bugs 1 and 2). Status: built, 2026-12-27 (Q770). Base: 22e1270fe. The tests of the first review are approved; the tests of the answers 357-3 and 357-5 are new. Test agent: this file, 1 L0 module, 6 new L2 cases, 1 changed L2 case, 1 L3 case. No stub in `cli/`.

## Rules

| Bug | Rules |
| --- | --- |
| 1 | CLI R-RG4, R-AD34; Design R-I2, R-I8 |
| 2 | CLI R-RG9 row 4, R-FL9, R-DT4 |
| 3 | CLI R-FL5, R-RG1, R-RG3, R-CV1; Resolution R-SO9 |
| 4 | CLI R-PT7, R-PT3, R-PT5, R-PT6, R-PT19; Resolution R-LF1 |

## Causes

| # | Defect | Cause |
| --- | --- | --- |
| 1 | `"acme/x" = "^1"` in `talon.toml` sends `?short=acme%2Fx` to the registry. Talon did not ask GitHub if the repository is public | `cli/lib/Vars.roc`, `want_of`: a key with no name in its value is `Short(d.key)`, also with a `/`. `Vars.no_host_keys` stops only a key that names a host |
| 2 | With `log:N` and no answer of the built-in default, the run goes on in `direct`. It ignores the snapshot (exit 0) | `cli/lib/Fallback.roc`, `decide!` does not know the snapshot. 3 callers do not check it: `PickAsk.roc:199`, `PickFlow.roc:300`, `PickFlow.roc:707`. `Nightlies.roc:631` has the check |
| 3 | `tln init --registry direct` causes `GET /v1/toolchains` | `cli/lib/OnPath.roc`, `found!`: see below |
| 4 | `install --frozen` refuses the lock that `add --tool acme/foo` wrote for `foo-<hash>.tar.zst` (exit 14) | `cli/lib/ToolsPlan.roc:246`, `is_app_of` uses `AppName.same_tool` only for a file with no prefix. For a bundle `cli-<hash>` of `acme/bar`, `cli/lib/ToolsFlow.roc` (`fresh!`) writes the name that the user typed, not the name of the app |

Bug 3 needs an old launcher as the first `roc` on `PATH`. `init` itself obeys the flag. The note of the bug named `IndexQuery.list_source` with `flag: Err(Unset)`: that is not the path of `init`.

```mermaid
flowchart LR
    I["tln init --registry direct"] --> P["R-SO9: is the first roc<br/>on PATH the launcher?"]
    P -->|"same size and sha256"| N["not run"]
    P -->|"other bytes: an old tln"| V["runs: roc version"]
    V --> X["the child is a Talon proxy.<br/>It has no --registry flag"]
    X --> R["GET /v1/toolchains<br/>of the set registry"]
```

The child also writes the registry rows to `compat.db` and `toolchains.json`.

## Behaviour

| # | Case | Result |
| --- | --- | --- |
| 1 | A short key of `[dependencies]` or `[overrides]` has a `/` | Exit 2 before each registry request of the command (Q770) |
| 1 | A key with no `/` | As today: `?short=` |
| 2 | `log:N` (flag or `[resolution] snapshot`), the built-in default gives no answer or a 5xx | Exit 15, the message of a set registry, no warning, no request of a GitHub release list |
| 2 | No snapshot, or a time | As today: the fall back |
| 3 | An old launcher is the first `roc` on `PATH` | The check of R-SO9 causes no request to a registry |
| 4 | `ref` is `owner/repo`, and the app of `url` is the derived name of that repository | Locked |
| 4 | `add --tool owner/repo`, and the bundle has a prefix that is not the derived name | `ref` has the full name: `github:owner/repo/<app>@<selector>`. The key and the other output stay |
| 4 | `add --tool owner/repo` again, and the entry of the key has `owner/repo/<app>` | The same app: acts as `update <key>`, and the `ref` keeps its 3 parts |
| 4 | `add --tool owner/repo`, and the bundle has no prefix or the derived name | `ref` keeps 2 parts, as today |
| 4 | `install`, `update` or `upgrade` writes or keeps a `url` whose bundle has a prefix that is not the derived name, and the `ref` is `owner/repo` of the same repository | They write the full name in `ref`. The text from the `@` stays (`upgrade` can move it, R-PT5). The `bin` of a `url` that stays, the comments and the other keys stay. The repair of a locked entry makes no request. With `--dry-run`: shown, not written |
| 4 | `install --frozen` with such an entry that is not repaired | Exit 14, as today. It writes nothing |
| 4 | The `url` is of another repository than the `ref` | No repair. `install --frozen`: exit 14, as today |
| 4 | Another repository, or another app than the `ref` names | Exit 14, as today |

## Tests

| Layer | Case | Checks | Now |
| --- | --- | --- | --- |
| L0 | `FourbugsTest` (driver `l0-66`) | Bugs 1 and 4, pure: 13 `expect`s | 5 red, 8 guards green |
| L2 | `registry/rg4-full-name-key` | Bug 1: both tables, 3 parts, next to a short key, `direct`, `add`. Guard: `x` is sent | Red: `?short=acme%2Fx` in 5 runs |
| L2 | `registry/rg9-log-down` | Bug 2: `update`, `install`, `upgrade`, `--json`, the key in `talon.toml`. Guard: a time snapshot falls back | Red: warning, GitHub lists, exit 0 |
| L2 | `registry/rg9-log-add-down` | Bug 2: `add` with a full name and with a short name | Red: warning, exit 2 |
| L2 | `ptool/pt7-named-prefix` | Bug 4: `add --tool`, then `install --frozen`. Guards: 2 locks of another app | Red: exit 14 in run 2 |
| L2 | `ptool/pt3-full-name-ref` | Bug 4, answer 357-3: `add --tool acme/bar` with `cli-<hash>`, `--json`, the second `add`, `update`, `install --frozen` after each. Guards: the full name typed, a 2-part `ref` by hand | Red: `ref` has 2 parts, exit 14 in 3 runs |
| L2 | `ptool/pt7-ref-repair` | Bug 4, answer 357-5: a `ref` with no `url` (`install`, `update --tool`) and the lock of 0.0.8 (`update --tool`, `upgrade --tool`, `install`), `install --frozen` after each. Guards: a range, an exact version, `bin`, comments, the derived name, no prefix, `--frozen` and `--dry-run` write nothing, another repository | Red: `ref` has 2 parts, exit 14 after each command |
| L2 | `ptool/k13-add-tool-github-only` (old, changed) | The `ref` of `acme/qux` with `engine-<hash>` has the full name. The calls are not changed | Red: `ref` has 2 parts |
| L3 | `compilers/so9-old-launcher` | Bug 3: the requests of the real `tln` and of the old launcher | Red: one more line, `GET /v1/toolchains?after=0` |

Bug 3 has no L2 case: the fake `Fx` runs no child, so it cannot see the request of the child.

## Output (proposed)

| # | Text |
| --- | --- |
| 1 | `<from>: 'acme/x' is the name of a package, and the key is an alias. Write <alias> = "acme/x@^1".` (the text of slice 353d) |
| 2 | No new text: `the registry <url> (the built-in default) gave no answer: <why>. Use --registry direct, or ...` |
| 4 | A repair with no other change prints the line of the file only: `<path>: tools.bar = { ref = "github:acme/bar/cli@^1.0", url = "..." }` |

## Out of scope

- `init --platform` with a set registry and no compiler reads the compiler list from GitHub, not from the registry (seen in the code, `Init.downloads_of`; not tested).

## Decisions

Design Q770, all five accepted.

| # | Question | Answer |
| --- | --- | --- |
| 357-1 | What does a key that is a full name do? | Exit 2 before the request, with the text of slice 353d |
| 357-2 | The message for `log:N` says `Use --registry direct`, but `direct` refuses `log:N` | The text of today stays. Not in this slice |
| 357-3 | `add --tool acme/bar` with the only bundle `cli-<hash>` | `add --tool` writes the full name in `ref`: `github:acme/bar/cli@^<version>`. `--frozen` stays strict |
| 357-4 | How does Talon ask an old launcher for its version with no request? | It runs `roc version` with `ROC_TOOLCHAIN=<an id that is not installed>` and `TALON_AUTO_INSTALL=no`. This also works for released launchers (checked with 0.0.5) |
| 357-5 | A `ref` with 2 parts, written by hand or by 0.0.8, and the `url` of `cli-<hash>` | (a): `install`, `update` and `upgrade` write the full name in `ref` too. `--frozen` stays strict |

For 357-4: the jobs of `Fx.spawn_all!` have no environment. An `env` program in `argv` is not good: with a `PATH` that has no `env`, `compilers/so9-launcher` fails.

## Questions

None.

## Disputes

None.

## Verify results

The last run, 2026-12-27, in 3 parts one after the other: `check fmt l0 l2`, `l3`, `selftest w0`.

| Step | Result | Seconds | Count |
| --- | --- | --- | --- |
| check | pass | 1.5 | |
| fmt | pass | 0.5 | |
| l0 | pass | 16.3 | |
| l2 | pass | 53.2 | 1446 passed |
| l3 | pass | 22.7 | 162 passed, 29 skipped |
| selftest | pass | 27.6 | 90 passed, 1 skipped |
| w0 | pass | 14.3 | |

Mutants, each with a time limit. They ran before the last change of `ToolsToml.put_ref`.

| Mutant | Killed by |
| --- | --- |
| Bug 1: the old condition of `Vars.no_host_keys` | `l0-66`, `registry/rg4-full-name-key` |
| Bug 2: `Fallback.decide!` falls back with `log:N` | `registry/rg9-log-down`, `registry/rg9-log-add-down` |
| Bug 3: `PathRoc.version_job` with no variables | `compilers/so9-old-launcher` |
| Bug 4: `is_app_of` admits each app of the repository | `l0-66`, `ptool/pt3-full-name-ref`, `ptool/pt7-ref-repair`, `ptool/k13-add-tool-github-only` |
