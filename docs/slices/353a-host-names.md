# 353a Host names

Phase: P1. Status: done; the disputes (section 10) and Q353a-10 are decided. Base: db539f35b (slice 352 merged). Test agent: this file, the tests, the stub `cli/lib/Host.roc`.

Source: `docs/slices/353-more-hosts.md` sections 3, 4, 7, 8 and row 353a of section 9. The user accepted the recommendations of section 10. No request to a code host or to the registry was made for this slice: all network in the tests is fake.

## 1. Scope

| In | Out |
| --- | --- |
| `cli/lib/Host.roc` (new, pure): the table, `of_name`, `of_url`, `name_of`, `with_default_host` | The request functions of `Host` (`releases_url`, `auth_header` and so on) |
| `codeberg:`, `pubsolar:`, `codefloe:`, `github:` in a typed name and in a file; the refusal of the `<host>/` forms | Any request to a new host (353b to 353h) |
| The name of a release URL of a Forgejo host of the table (R-ID3) | `gitlab:`, `sourcehut:`, `tangled:`: unknown prefixes until their slices |
| Unknown prefix: exit 2 on the command line, exit 19 in a file | A migration of files that are there |
| `min-release-age-exclude` with a prefix (R-C12) | |
| No group and no name of another host goes to a registry | |
| Talon writes the prefix `github:` to files and to `--json` (user decisions of 2026-12-26; slice 356 is not used) | |
| `scripts/check-default-host.sh`: no `github:` in a string of `cli/` outside `Host.roc` | |

The `github:` writes (user decisions of 2026-12-26, after the approval of the first tests):

| Item | Decision |
| --- | --- |
| Files | Each time a command writes an entry of `talon.toml` or `config.toml`, its GitHub name has `github:`: `[dependencies]`, `[overrides]`, `[tools]` `ref`, channel `source`. This includes a key that only gets a new name, a `[tools]` entry whose `url` or `bin` changes while the `ref` does not move, and a `[channels]` table that is copied |
| `github.com/acme/x` | Refused as a name (section 10) |
| Not written | An entry that the command does not write keeps its text. `drop_bin` with no `bin` writes nothing |
| `--json` | Each field that holds a package or repository name, a `ref` or a `toml` value has `github:` (section 7a) |
| No change | URLs, group texts (`github.com/...{v}/`), human text (`message`, `notes`), file paths, screen text that is not the text of a file, prompts, registry request and answer bodies, `tests/contract` |
| Internal state | `tools.json`, `.talon.json` and `projects.json` do not change (R-TF2) |
| One place | `Host.with_default_host` is the only place of the implicit default host |

Compatibility: tln 0.0.8 reads `source = "github:..."` as a bad value (exit 19), and a `[tools]` `ref` `github:...` does not agree with its URL there. The user accepted this (the change is coordinated). A script that reads a name from `--json` of 0.0.8 sees a new form.

## 2. Proposed rules

| Id | Where | Text |
| --- | --- | --- |
| R-HO1 | Design 4.1 | The name of a package on a host of the host table is `<prefix>:<owner>/<repo>`, and `<prefix>:<owner>/<repo>/<shown>` for a prefixed package. On the screen and in internal state, a `github.com` name has no prefix. In `talon.toml`, in `config.toml` and in `--json` Talon writes it with `github:`. A host that is not in the table has no name, as before. Talon accepts only `<prefix>:<path>`, and `<owner>/<repo>` for `github.com`. A prefix is lower case only and needs `owner/repo`. An unknown prefix, a bad prefixed name or a `<host>/<path>` name of the table is exit code 2 with no request on the command line, and exit code 19 in a file (R-TF4). |
| R-HO2 | CLI 2 | A stored name with no prefix means `github.com`, for ever. A name with `github:` or with no prefix is one package. Talon writes `github:` in each name of an entry that it writes to `talon.toml` or `config.toml`, and in each name of `--json`. It does not change an entry that the command does not write. The default host of a name with no prefix is in one function (`Host.with_default_host`). If Talon gets another default host, the default changes only what a typed name means: a stored name with no prefix stays `github.com`. |
| R-HO3 | CLI 2 | A short name searches the registry index only (Registry R-SN3 stays). A failed search or a 404 never tries another host. A name of another host is never asked at GitHub. |
| R-RG4 (one more sentence) | CLI 1 | Talon sends no name, group or URL of a host other than `github.com` to a registry. The hash of a header entry stays in the closure query. |
| R-C12 (change) | Resolution | A pattern is `owner/repo`, `owner/*`, or one of these after a prefix. A pattern with no prefix and a pattern with `github:` match `github.com` only. A pattern with another prefix matches that host only. |

New function names (proposal): `Host.of_name`, `Host.of_url`, `Host.name_of` (the shown name), `Host.with_default_host` (a name with no prefix and no host gets `github:`; a prefix, another host and a selector stay; a short name is not its input). `of_name` calls it to read a name with no prefix.

## 3. Output (TW24 proposal)

New or changed texts. The exit is 2 (`usage`) on the command line and 19 (`input`) in a file.

| Case | Text |
| --- | --- |
| Unknown prefix | `'foo:acme/other' has the unknown prefix 'foo:'. The prefixes are github:, codeberg:, pubsolar: and codefloe:.` |
| A package of another host (`add`, `install`, a `talon.toml` value; both modes) | `'codeberg:acme/other' is not on github.com: tln finds packages on github.com only. Put the release URL in the header.` |
| `tool install`, `x`, `[tools]` (both modes) | `'codeberg:acme/other' is not on github.com: tln installs tools from github.com only.` |
| `--git` (not changed) | `--git takes a GitHub repository as owner/repo, not 'codeberg:acme/other'` |
| `codeberg:lib` | `'codeberg:lib' is not a package name: use a short name, owner/repo or host/path` |
| In a file | `<path>:<line>: <key>: <text above>` and the line `A newer tln may know this value. Update tln: tln tool update talon` |

The quoted text is the name with no selector. `list` and `why` show `codeberg:acme/parser 1.0.0` and not the URL form; `why codeberg:acme/parser` and `add codeberg:acme/parser` find the header entry.

Hints that tell a person what to put in `talon.toml` (not tested; proposal for the review):

| Where | Text now | Proposal |
| --- | --- | --- |
| `cli/lib/PickAsk.roc:274` | `<key> = "<owner>/<repo>@<range>"` | `<key> = "github:<owner>/<repo>@<range>"` |
| `cli/lib/PickAsk.roc:278` | The same | The same |
| `cli/lib/ClosureRequest.roc:202`, `cli/lib/PickFlow.roc:610` and `:650`, `cli/lib/PickAsk.roc:287` | `use full names (owner/repo)` | No change: a name with no prefix is valid |
| `cli/lib/Channel.roc:347`, `cli/lib/Base.roc:385` | `Copy the table from config.toml to talon.toml` | No change: the copy is valid in both forms |

## 4. Readings of the test agent

| Item | Reading | Source |
| --- | --- | --- |
| Short name and another host | `parser` does not match `codeberg:acme/roc-parser`, also in the project | Registry R-SN3, CLI R-SC8 |
| A look-alike host (`codeberg.org.evil.com`) | No host of the table | 353 section 8 |
| `codefloe` | The host is `codefloe.com` (the coordinator, from a web search) | Q353a-1 |
| Where the prefix is added | At the functions that write text: `IntentEdit`, `ToolsToml`, `Channel.table_text`, the `--json` data and the printed lines of a file. `Vars.full_name_writes`, `Lags.rewrites`, `ToolsPlan.add_ref` and `upgrade_ref` give names as Talon holds them | The tests |
| A name with a version in `--json` (`label`, `causes[].release`) | It is a name field: `github:acme/json 2.1.0`, `the platform github:acme/pf 0.1.0` | Test agent |
| `data.notes[].item` of `audit` (`someone/roc-gone@1.0.0:yanked`) | No change: it is the text of the `ignore` item of the user | Test agent |
| `source` of a channel in `--json` | It is a repository name: `github:roc-lang/nightlies` | Test agent |
| `repository` of `publish` | It is a package name: `github:acme/json/engine` | Test agent |
| `talon.toml: <key> = ... (was "...")` | Both values are the text of the file | Section 1 |
| Entries of other hosts | Stay anchors, with the present lines | 353 section 7, R-DI11 |

## 5. Traps for the code step

A name for a Codeberg entry changes more than `IndexQuery.groups`. `PickFlow` reads the index for each free variable that has a name (`free_names`, `PickIndex.counted!`). A Codeberg entry outside its range is free in `install`. Without a host filter there, `install --registry direct` stops with exit 2. The guard case `hn-other-host-entry` catches this. It was checked with a temporary change (names for `codeberg.org` with no filter): the case failed on the codeberg group in the POST body and on the `direct` run.

`Ident.github_repo` must refuse `codeberg:acme/x`: today it gives the owner `codeberg:acme`.

`Channel.read` must give `source` with no `github:`: each comparison, `.talon.json` and the built-in `roc-lang/nightlies` use `owner/repo`. `Channel.table_text` adds the prefix.

| Trap | Why |
| --- | --- |
| `Toolchain.meta_from` (`cli/lib/Toolchain.roc:402`) writes `source` to `.talon.json` | It is internal state: no prefix. `--json` of `roc list` reads it and adds the prefix |
| `Lags.was` and `InstallWrite.override_was` give the text of the file | A parsed name has no prefix, so they must keep the text as written (`UpgradeTest`, the `pre` row) |
| `ToolsToml.drop_bin` with no `bin` | It writes nothing: the `ref` keeps its text (`ToolbinTest`) |
| The read side strips `github:` | The check refuses the literal outside `Host.roc`: read it with a `Host` function |

## 6. Tests

| Layer | Path | Rules | Now |
| --- | --- | --- | --- |
| L0 | `HostTest.roc` (driver `l0-49.roc`): 25 `expect`s. New: `with_default_host`, the writes of `IntentEdit`, the writes of `ToolsToml` | R-HO1 to R-HO3 and the ids of each `expect` | 19 red, 6 `GUARD` green |
| L0 | 29 present unit files (writers, `--json` data, reading of `source`) | R-HO2 | 51 `expect`s red; the `Lags.was` row is green (guard) |
| L2 | `registry/hn-other-host-entry` (privacy flow) | R-RG4, R-DI11, R-AP16, R-AP28 | GUARD, green |
| L2 | `registry/hn-other-host-name` | R-ID3, R-SC7, R-AD2, R-AD20 | red: the URL form; `why codeberg:...` is not in the project |
| L2 | `registry/hn-github-prefix` | R-HO1, R-SC7, R-AD20, R-AD22 | red: GitHub is asked for `github:acme` |
| L2 | `registry/hn-other-host-stops` (18 runs) | R-HO1, R-HO3, R-RG4, R-T10, R-R1, R-TF4 | red: GitHub is asked for `codeberg:acme` and `foo:acme`; the registry gets `?short=codeberg:lib`; the `p7` run (pattern) is as now |
| L2, L3 | 135 and 23 present cases | R-HO2 | red only because of `github:` |
| L0, L2 | Readers of a full name with `github:` (and the refusal of `github.com/`): `parse_item`/`ignore`, `MoveCheck.name`, `Init.read`, `Channel.source_of_url`, `GitRef.read`, `ToolGit.read`, `ToolManage.read`, `XCmd.read` (9 new `expect`s), `ptool/hn-tool-ref-prefixed` | R-HO1 and the ids of each row | red |
| check | `scripts/check-default-host.sh` (a part of the `check` step; row `default_host` of `tests/selftest.sh`) | R-HO1 | green now (guard) |

The expected files of the present cases have the output of a temporary prototype of the writes, taken only where the file with each `github:` removed equals the base commit. The lines `causes[].release` of the platform were put by hand (`the platform github:...`).

Present tests with an old text of a `host/path` name (not changed): `tests/commands/cases/tool/ti2-refusals` (`rules` row 13 and `expect/stderr:26`: `'example.com/pkgs/json' is not an owner/repo name. ...`). `example.com` is not a host of the table, so its text can stay. The sources of the old texts are `cli/lib/FullName.roc:223`, `PickIndex.roc:78`, `ToolFlow.roc:365`.

## 7. Where Talon writes a package name or a source to a file

| File | Name | Code |
| --- | --- | --- |
| `talon.toml` `[dependencies]`, `[overrides]` | `<name>@<range>` for a short key with one match | `cli/lib/Vars.roc:157`, written at `cli/lib/InstallWrite.roc:249` |
| The same | A `<name>@<range>` value that `upgrade` or `update` changes | `cli/lib/Lags.roc:77` and `:152` (`rewrites`, `with_name`) |
| `talon.toml` `[tools]` `ref`, new entry | `add_ref` | `cli/lib/ToolsPlan.roc:109-114`, written at `cli/lib/ToolsStep.roc:408` |
| `talon.toml` `[tools]` `ref`, moved entry | `upgrade_ref` | `cli/lib/ToolsPlan.roc:118-129` |
| `config.toml` and `talon.toml` channel `source` | `owner/repo` of a compiler fork | `cli/lib/Channel.roc:551` (`table_text`), from `add_edit`, `use_edit`, `header_use_edit` |
| `tools.json` `name` (internal) | The tool name, no prefix | `cli/lib/ToolsJson.roc:436` |
| `talon/x/.../.talon.json` `name` (internal) | The tool name, no prefix | `cli/lib/XCache.roc:83` |

The header gets URLs only. The other writes of `talon.toml` write a range, a path or a hash. `cli/lib/ChannelCmd.roc:169` is `--json` data, not a file write.

## 7a. The `--json` fields that change

| Field | Commands in the tests |
| --- | --- |
| `data.added[].name` | `add`, `install` |
| `data.removed[].name` | `remove` |
| `data.moved[].from.name`, `.to.name`; `data.packages.moved[]` the same | `add`, `install`, `update`, `upgrade`, `verify` |
| `data.toml[].value` | `install` |
| `data.tools[].name`, `data.tools[].ref` | `add`, `install`, `update`, `upgrade`, `tool list`, `tool update`, `tool rebuild` |
| `data.name` | `move`, `patch`, `tool install`, `tool remove`, `yank` |
| `data.successor`, `data.offer` | `move` |
| `data.members[].package.name`, `.packages[].name`, `.packages[].successor`, `.series[].name` | `why`, `list`, `outdated` |
| `data.index_notes[].name`, `data.owner_changes[].name` | `outdated`, `update` |
| `data.audit_warnings[].name`, `.successor` | `add`, `install`, `update` |
| `data.findings[].name`, `.successor`; `data.notes[].name` (also in `error.details`) | `audit` |
| `data.label`, `error.details.label` | `probe` |
| `error.details.causes[].release` | `upgrade` |
| `error.details.moves[].name` | `add`, `update`, `upgrade` |
| `data.publish.repository`, `data.publish[].repository`, `error.details.published[].repository` | `publish` |
| `data.channels[].source`, `data.compilers[].source`, `data.source` | `roc channel list`, `roc list`, `roc channel add` |
| `source` of `roc uninstall` (`cli/lib/Manage.roc:476`) | No test has a channel source there |

## 8. Where a name goes to the registry

| Request | What | Code | State for another host |
| --- | --- | --- | --- |
| `POST /v1/closure` `groups` | Scoped variables | `IndexQuery.groups` (`PickFlow.roc:152`, `SuccessorFlow.roc:113`) | Leak after naming: L0 and `hn-other-host-entry` |
| The same, held move | Movable variables | `IndexQuery.second_groups` (`PickFlow.roc:756`) | Not movable today (`can_move`); L0 |
| The same, `outdated` | `Indexed` only | `IndexQuery.report_groups` (`OutdatedFlow.roc:112`) | Filtered; L0 guard |
| The same, new names and wants | From the R-AP1 answer | `PickFlow.fresh_items!` | Only after `Ident.github_repo`; L0, `hn-other-host-stops` |
| `POST /v1/closure` `hashes` | Header hashes, each host | `ClosureRequest.request`, `AuditFlow.roc:80`, `ProbeShareFlow.roc` | Stays (353 section 7) |
| `GET /v1/packages?short=` | Short names and short keys | `PickAsk.roc:195` | `codeberg:lib` goes out today; `hn-other-host-stops` |
| `GET /v1/packages/{owner}/{repo}/releases` | A full name | `FullName.read_told!` (`PickFlow.roc:268`, `ToolFlow.roc:419`, `Init.roc:313`, `SuccessorFlow.roc:168`) | Guarded by `Ident.github_repo`; L0, `hn-other-host-stops` |
| `POST /v1/releases` (ingest) | A release URL | `UnknownValues.roc:195` (`classify`: `github.com` only), `FullName.roc:266` (GitHub list only) | `hn-other-host-entry` (no ingest) |
| `GET /v1/releases?group=` | A URL form | `PublishFlow.roc:304` (the GitHub job repository); `ClosureIndex.roc:269` reads copies offline | No online path for another host |
| `POST /v1/compat` | Hashes, nightly, target, module names, no package name | `QueueSend.roc` | Not changed |
| `move`, `yank` | GitHub names | `MoveCheck.name` refuses `:`; `yank` reads `GITHUB_REPOSITORY` | Not changed |

## 9. Questions

| # | Question | Answer (2026-12-26) |
| --- | --- | --- |
| Q353a-1 to Q353a-6 | First round | The coordinator (sections 1 to 4) |
| Q353a-7 | A key that only gets a new name | It gets `github:` too (user) |
| Q353a-8 | `--json` | `github:owner/repo` in each name field (user) |
| Q353a-9 | The spelling `github.com/acme/x` | The name is `github:acme/x`; `github.com/acme/x` is refused, exit 2, or 19 in a file (user, second answer). The same for the other hosts of the table (coordinator) |
| Q353a-10 | R-J6: a changed meaning of a `data` field gives a new `schema` number, and since the first release R-OUT5 gives no exception. The names in `--json` get `github:`. Must `schema` become 2? The approved tests have `"schema": 1` | No, it stays 1 (user, 2026-12-26). The release notes say that it is a breaking change with no new number |

## 10. Disputes (from the code agent)

In each of the 3 tests, a row says that `github.com/owner/repo` is refused. R-HO1 accepts `<host>/<path>` for each host of the table, and the brief of the code agent names `github.com/` for these two readers. The new rows of `GitTest` and `ChanneladdTest` test `github:` only. Decision (user, 2026-12-26): the old rows are right. R-HO1 now refuses `<host>/<path>` everywhere, the 3 rows do not change, and the code changes. The code changed in step 2 (section 12): the 3 tests are green. The table shows the code before that decision.

| # | Test | Old row | Now |
| --- | --- | --- | --- |
| 1 | `tests/unit/GitTest.roc:92` | `roc install --git github.com/roc-lang/roc@main` is not a GitHub repository name | `roc-lang/roc` at `main` |
| 2 | `tests/commands/cases/roc/gi4-operand` (`expect/stderr` line 4, `calls.log`) | The same operand: exit 2, no request | One request to the fake GitHub, `no commit main in roc-lang/roc` |
| 3 | `tests/unit/ChanneladdTest.roc:29`, row "no scheme, with the host" | `github.com/a/b` is `BadUrl` | `a/b` |

Not made: the 2 hint texts of `PickAsk.roc` (section 3). 4 locked cases (`registry/q753-*`) have the old text, and a name with no prefix is valid.

## 11. Red run (2026-12-26, base code on the slice 355 commit)

| Run | Result |
| --- | --- |
| `scripts/test.sh check fmt l0 l2 l3` | `check` pass (with the new script), `fmt` pass, `l0` 70 `expect`s red (19 in `HostTest`), `l2` 1181 passed and 138 failed (135 present and 3 `hn-`), `l3` 133 passed, 23 failed, 29 skipped |
| Not run | L1, W0 to W2, registry-contract, the whole `selftest` step (only the row `default_host`), the skipped L3 cases (slow, net, real-roc) |

## 12. Green run (2026-12-26, code step 2: `<host>/<path>` is refused)

| Run | Result |
| --- | --- |
| `scripts/test.sh check fmt l0` | pass, 0 red `expect`s |
| `l2`, full | 1321 passed, 0 failed |
| `l3` | 156 passed, 0 failed, 29 skipped |
| selftest row `default_host` | ok, run alone |
| Not run | L1, W0 to W2, registry-contract, the whole `selftest` step, the 29 skipped L3 cases (slow, net, real-roc) |

`Host.refused_text` makes the text `Write <name>.`. `Ref.form_of` (command line, `[tools]` `ref`) and `Ref.stored_name` (`[dependencies]`, `[overrides]`) use it. With `--git`, `Ref.form_of` gives the present `--git` text.

A probe (not a test in the repository) ran 17 command lines with `github.com/` or `codeberg.org/` through the fake Fx: `tool install`, `tool remove`, `install --tool`, `roc install`, `roc default`, `--git`, `roc channel add`, `init`, `audit --ignore`, `why`, `remove`, `update`, `probe`, `patch` and `move`. Each stopped with its text, and there was no request.

Mutants of step 2, in a copy, with the full L0 and the L2 filter `hn-` (6 cases). The copy with no mutant had no failure.

| # | Mutant | Killed by |
| --- | --- | --- |
| 1 | A `[dependencies]` value is not refused | `HostTest:410` |
| 2 | An audit item is not refused | `AuditcheckTest:975` |
| 3 | The refusal has the hint line | `HostTest:410` |
| 4 | The host is compared with letter case | `HostTest:139`, `AuditcheckTest:975` |
| 5 | No early stop for another host in `PickFlow` | `registry/hn-add-second-other-host` |

Mutants of step 1 (full L0, and the L2 filters `hn-`, `ch13`, `ch15` and `tool/ti`). They did not run again after step 2.

| # | Mutant | Killed by |
| --- | --- | --- |
| 1 | No host filter in `IndexQuery.groups` | `HostTest`; `hn-other-host-entry`, `hn-other-host-name` |
| 2 | No host filter in the index read of `PickFlow` | `hn-other-host-entry`, `hn-other-host-name` |
| 3 | `github_repo` accepts another host | `HostTest` |
| 4 | `acme/*` matches codeberg | `HostTest` (2 `expect`s) |
| 5 | `Toolchain.meta_from` writes the prefix | `ChannelinstallTest`; `ch13-install-first` |
| 6 | `Lags.was` gives the default host | `UpgradeTest` |
| 7 | Double prefix | 28 `expect`s, 5 cases |
| 8 | No early stop for another host in `PickFlow` | Survived in step 1; now killed (mutant 5 of step 2) |
