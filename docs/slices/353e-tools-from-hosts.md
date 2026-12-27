# 353e Tools from Forgejo hosts

Phase: P1. Status: accepted by TalonRegistry under the standing approval of the user for issue 2, 2026-12-27 (all recommendations of section 9, the texts of section 4). Decision row: Q762. Base: 5121db496 (353a to 353d are in it).

Source: `docs/slices/353-more-hosts.md` (row 353e), Q758 (request rules), Q760 (`direct`), Q761 (registry). No request to a code host or to the registry was made: all network in the tests is fake.

"Forgejo host": a host of the table of `Host.roc` with the kind `Forgejo` (codeberg.org, git.pub.solar, codefloe.com). "Host tool": an app with releases on a Forgejo host.

## 1. Scope

| In | Out |
| --- | --- |
| `tool install`, `tool update`, `x` of a host tool | `--git` (353g), login and tokens (353f) |
| `[tools]`: `add --tool`, `install`, `update --tool`, `upgrade --tool`, `install --frozen` | Prebuilt binaries of host tools (R-PT20: attestations are of GitHub only) |
| `tool list`, `tool remove`, `audit` of host tools | The release lists of Forgejo hosts in `tln audit` (Q761-2) |
| | Tool rows in `tln outdated`: the code has none for GitHub tools also (section 10) |

### What happens today

| Place | Today |
| --- | --- |
| `ToolFlow.roc:361` (`on_github`, called at :371 and :423) | `tool install`, `tool update`, `x`, `add --tool` and `install` of a `ref` with no `url` stop with exit code 2: `tln installs tools from github.com only.` |
| `ToolsStep.roc` (`locked!`) | A `[tools]` entry with a `url` on a Forgejo host is built already. With a hand-written `bin` hash, Talon downloads `<hash>-<target>` from the host (`ToolsStep.roc:344`, `ToolBinUse.use`) |
| `Index.roc:66`, `Index.roc:321` | `tool_candidates` uses `Host.github`. The names that it compares have no host prefix |
| `AppName.roc:107` | `repo_of` reads GitHub names only |
| `ToolUpdateFlow.roc:173`, `:182` | One registry origin for all tools of the run |
| `AuditFlow.roc:79` | The hash of each tool URL is in the closure query, also of a Forgejo URL |
| `tool list`, `tool remove`, `ToolsJson` | They take a host name already |

### Behavior for each command

A tool of github.com does the same as today in each cell: same requests, same output.

| Command | `direct` | A registry (set, or the built-in default) | `--offline` | `--snapshot` |
| --- | --- | --- | --- | --- |
| `tool install` | List of the host, build from source | The same. No request to the registry. The line T1 | The kept list; no kept list: exit 15 | No such flag |
| `tool update` | List of each host tool from its host | The same. The compat facts are read only for GitHub tools | The kept list; no kept list: exit 15, as for GitHub | No such flag |
| `x` | List of the host. An installed or cached build is used first. Note of today | The same. The note T2 in place of the note of `direct`. No T1 | An installed or cached build (R-B7, R-B8), else exit 15 | No such flag |
| `add --tool`, `update --tool`, `upgrade --tool`, `install` with no `url` | List of the host, build from source. No `gh`, no `bin` key | The same. The line T1 for the first `url` of a host | The kept list | UTC time: younger releases are hidden. `log:N`: the failure of today for each tool (Q762-8) |
| `install --frozen` | No list. The `url` is the lock | The same | The same | No effect on tools |
| `audit` | "not checked" (T of 353d) | The same. The hash of the host tool is not sent (Q762-2) | As today | No such flag |

Fall back (R-RG9): a run of a host tool only sends no request to the built-in default registry, so there is no fall back. In a mixed `tool update` the rule for the GitHub tools does not change.

## 2. Functions

| Function | Contract | Stub in this branch |
| --- | --- | --- |
| `Index.tool_candidates : { host ?: Host, owner, repo, pages, known, name }` | With `host`, the list is of that host: the URLs, the links (R-HO5) and the derived name (`Host.name_of`). No `host`: GitHub | The field is accepted and not used |

These functions get a new result with no new signature: `AppName.repo_of`, `ToolInstall.no_candidate`, `ToolFlow.origin_for`, `ToolFlow.log_base_for`. `XCmd.reuse_note` and `ToolFlow.index_for` need a third tag for a Forgejo host (free choice of the code step, for example `OtherHost(Str)`). T1 uses `InstallPlan.host_notes` of 353d.

## 3. Changes for each file (code step)

| File | Change |
| --- | --- |
| `Index.roc` | `tool_candidates` with the host. `read_assets` compares the full name with the prefix of the host |
| `AppName.roc` | `repo_of` of a host name |
| `ToolFlow.roc` | `on_github` goes away. `release_list!` reads a host tool with `HostApi.releases!`. `list_from!` uses that path for a host tool in each registry mode. `origin_for` and `log_base_for` are `Err(None)` for a host tool. No default-branch request for it. T1 after the list was read and before the build |
| `ToolUpdateFlow.roc` | The origin is per tool: `job.facts.?origin` in the two reads of the compat facts |
| `ToolInstall.roc` | `no_candidate`: T3 and T4 |
| `XCmd.roc`, `XTake.roc`, `XFlow.roc` | T2 |
| `ToolsFlow.roc`, `ToolsStep.roc` | T1: in `add --tool` after the pick; in the tools step before the first list, one time for each host. `ensure!`: no `bin` value for a host tool (Q762-12) |
| `AuditFlow.roc` | `registry!`: no tool URL of a Forgejo host in the entries of the query |
| `FullName.roc` | `not_on_github`: remove it if nothing uses it |

A throwaway implementation passes all the tests and all 1373 L2 cases. It is not in this branch: `.tmp/proto353e/impl.patch` in the main checkout.

## 4. Texts (TW24, for approval)

| Id | When | Text |
| --- | --- | --- |
| T1 | The first tool of a host, with a registry (text of 353d) | stderr: `note: codeberg.org is not in the registry: tln reads it directly` |
| T2 | `x` uses an installed or cached build of a host tool, with a registry | stderr: `note: no yank and advisory data: codeberg.org is not in the registry` |
| T3 | The newest release has only a package | exit 2: `codeberg:acme/foo has no release with an app bundle. tln installs a tool of codeberg.org from a release only.` Replaced in slice 353g (its T6) |
| T4 | No release with a package file | exit 2: `codeberg:acme/foo has no release with a package. tln installs a tool of codeberg.org from a release only.` Replaced in slice 353g (its T7) |
| T5 | A tool name that is not a name of a repository (before: `tln tool install reads the releases of GitHub repos only.`, which is not true now) | exit 2: `'example.com/pkgs/json' is not an owner/repo name. For a repository on another host, write its prefix, for example codeberg:owner/repo.` |

Texts of today with a new use: `no repository codeberg:acme/foo (or it is private)`; `codeberg.org limits requests. tln sends it no request until <time>`; `foo is the binary name of codeberg:acme/foo already. Use --as <name> to install pubsolar:acme/foo under another binary name.`; `foo is a tool of codeberg:acme/foo in <file>. Pass --as <key> ...`; `using cached foo 1.0.0 (1.1.0 is available: tln x codeberg:acme/foo@latest)`.

The text `tln installs tools from github.com only` goes away.

### Forms in the files

| File | Form |
| --- | --- |
| `tools.json`, `x` manifest | `"name":"codeberg:acme/foo"`, or `"codeberg:acme/two/two"` for the full name of the app. `format` stays 1. A GitHub name in the file has no prefix, as today |
| `talon.toml` | `foo = { ref = "codeberg:acme/foo@^1.0.0", url = "https://codeberg.org/acme/foo/releases/download/1.0.0/<hash>.tar.zst" }`. No `bin` key |

## 5. Requests

| Request | To | When |
| --- | --- | --- |
| `GET https://<host>/api/v1/repos/<owner>/<repo>/releases?limit=50` | The host | The list of a host tool. The rules of 353b and 353c: one at a time for each host, the user agent `tln/<version>`, no second try, the page is kept for 600 s |
| `GET <browser_download_url>` (`curl`) | The host | The bundle of the chosen release |
| `GET /v1/artifacts/<hash>/compat` | The registry | GitHub tools only |
| `POST /v1/closure` | The registry | As today, with no hash of a host tool |
| R-AP1, ingest, `?short=`, log proof, GitHub API, `gh` | | Never for a host tool |

Privacy: a script read each registry request in the `calls.log` of the changed and new cases: 7 requests, none with a name or URL of a Forgejo host. The `au1` case shows that the hash of the host tool is not in the body.

## 6. Rule texts for the design

| Rule | Text to add |
| --- | --- |
| R-HO4 | A tool of a Forgejo host is found, listed and built from its host in each run. No name, URL or hash of it goes to a registry: no compat read (R-AP4), no log check, and `tln audit` leaves its hash out of the query. With a registry, the first tool of a host gives the line of the first entry |
| R-T10 | For a Forgejo host the failure gives no `--git` command, and no request asks for the default branch |
| R-T30 | Step 2 reads no registry facts for a tool of a Forgejo host |
| R-PT20, R-PT21 | A `bin` value of a tool on a Forgejo host is not used: the tool is built from source |
| R-C12 | The pattern `codeberg:owner/repo` includes the app `codeberg:owner/repo/<shown>` |
| R-C6 | With a registry and a tool of a Forgejo host, the note names the host |

## 7. Tests

L0: `tests/unit/HosttoolsTest.roc`, driver `l0-53.roc`: 7 expects, 3 red, 4 `GUARD`.

| Expect | Rules | Now |
| --- | --- | --- |
| Candidates of codeberg.org: URLs, derived name, prefix file, link | R-T10 R-HO4 R-HO5 | red |
| `repo_of` of a host name | R-C12 R-HO3 | red |
| Texts T3 and T4, and the GitHub text | R-T10 R-EC1 | red |
| No `host` is GitHub; `update_name`; `ToolsJson.clash` of 2 hosts; `ToolBinCheck.source` | R-T10 R-T24 R-TF2 R-T28 R-PT20 | guard |

Added after the code step (green on the code, red with the mutant of section 12): `tests/unit/Hosttools2Test.roc`, driver `l0-54.roc`: 1 expect.

| Expect | Rules |
| --- | --- |
| A release with a bare file and a file with the derived prefix: the prefix file wins, in each order of the files, on codeberg.org as on github.com | R-T10 R-DI4 R-HO3 R-HO4 |

L2, new, in `tests/commands/cases/hosts/`:

| Case | Subject | Rules | Mutant that it stops |
| --- | --- | --- | --- |
| `t10-tool-install` | 3 hosts, same name on 2 hosts, `--as`, T1, `tool list` | R-T1 R-T10 R-T28 R-HO4 R-AP4 | `origin_for` not host aware; T1 ignores the installed tools; T1 with `direct` |
| `t10-tool-refusals` | Only a package, no release, 404, too young, `--offline`, link | R-T10 R-HO5 R-IX6 | The GitHub text of `no_candidate` |
| `t13-tool-update` | GitHub and Codeberg tools in one run | R-T13 R-T30 R-AP4 R-TF2 | The shared origin; no origin for all |
| `ho14-tool-limit` | 429: nothing is written, the installed tool runs | R-HO14 R-B7 R-B8 R-LF4 | (none tried) |
| `b1-x-tool` | Build, cached build, notes, `--offline` | R-B1 R-B3 R-C6 R-HO4 | T2 as for GitHub |
| `pt3-project-tool` | `[tools]`: 9 runs | R-PT1 to R-PT7 R-PT20 R-DT4 R-UP5 | The prebuilt binary of a host |
| `au1-tool-not-sent` | The closure query | R-AU1 R-PT8 R-RG4 | The hash is sent |
| `pt9-prebuilt-entry` (after the code step) | `run` and `x <key>` with prebuilt entries of codeberg.org (not used) and github.com (used) | R-PT9 R-PT20 R-PT22 R-RUN3 R-X2 R-HO3 R-HO4 | `RunTools.bin!` uses the `bin` value |
| `rg4-tool-url-host` (after the code step) | `install` of a `ref` of github.com with a `url` on codeberg.org: no compat request | R-HO4 R-RG4 R-PT2 R-PT6 R-T30 | `ToolsStep.ensure!` keeps the origin of the `ref` |

One more mutant, `tool_candidates` with no host, is stopped by L0 and by 5 of these cases. All 10 mutants were run on the throwaway implementation, and each was stopped.

L2, changed: `registry/hn-other-host-stops`. It showed the text of `on_github` in 4 runs (`tool install`, `x`, a `[tools]` ref with `direct` and with a registry). Now each sends 1 request to codeberg.org, which has no such repository: exit 2. `tool/ti2-refusals`: the text of run 13 is T5.

GitHub tools do not change: `tool/k10-direct-unchanged` (`direct`), `tool/t30a-registry-pass`, `tool/t30b-update-registry` and `tool/np8-registry` (registry), `ptool/k13-add-tool-github-only` (`[tools]`). They are green before and after, with the same `calls.log`.

## 8. Red run

`scripts/test.sh check fmt l0`: check and fmt pass; l0 fails only in `l0-53.roc` (3 of 7). `tests/commands/run.sh hosts/ registry/hn`: 40 pass, 8 fail (the 7 new cases and the changed one).

| Group | Why it is red |
| --- | --- |
| `t10-*`, `t13`, `ho14`, `b1`, `pt3`, `hn-other-host-stops` | `on_github` stops the command with exit code 2 |
| `pt3` run 9 | Talon downloads the file `<hash>-x64musl` from codeberg.org: exit 16 |
| `au1-tool-not-sent` | The hash of the Codeberg tool is in the closure query |
| L0 | The host is not used; `repo_of` and `no_candidate` know GitHub only |

## 9. Questions

| Id | Question | Options and consequences | Recommendation |
| --- | --- | --- | --- |
| Q762-1 | Does Talon ask the registry for the compat facts of the hash of a host tool? | A: no. The compiler is found by a try on this computer. B: yes. The hash goes out, and the registry has no facts for it | A |
| Q762-2 | Is the hash of a host tool in the closure query of `audit`? Today it is | A: leave it out. The output is the same: "not checked". B: keep it, as 353d keeps the hashes of header entries | A. A hash that is also a header entry stays (353d) |
| Q762-3 | The note of `x` with a registry | A: T2. B: no note: the user can think that yanks were checked. C: the note of `direct`: "without a registry" is false | A |
| Q762-4 | The same repository name on 2 hosts | A: the key is the repository name; the second tool needs `--as`, exit 2. B: a key with the host: the command name changes | A, the rule of today |
| Q762-5 | The failure when no release has an app | A: T3 and T4, no command. B: the `--git` text of today: that command fails until 353g | A. 353g can add the command |
| Q762-6 | A host that limits requests or is down in `tool update` of tools of 2 hosts | A: exit 15 before any build; `tool update <name>` updates the others. B: skip these tools with a warning: exit code 0 hides a failure | A, the rule of today for GitHub |
| Q762-7 | When is T1 printed for a tool? | A: when no installed tool (or no `url` of `[tools]`) is of that host; never for `x`. B: each time. C: never | A |
| Q762-8 | `--snapshot log:N` with a host tool | A: the failure of today for each tool (`needs a registry: direct has no log`). B: a new text | A. The text is not exact when a registry is set. That is so for GitHub tools also, thus a change is a separate slice |
| Q762-9 | Does `min-release-age-exclude = ["codeberg:acme/foo"]` include `codeberg:acme/foo/foo`? | A: yes, as for GitHub. B: no | A |
| Q762-10 | An older `tln` reads a `tools.json` with `codeberg:` | A: `format` stays 1. `tool update` of an older `tln` can fail for that tool. B: `format` 2: an older `tln` cannot read the file | A |
| Q762-11 | `tln x foo` for a cached host tool that is not installed | A: only the key of an installed tool, or the full name (353a). B: the short name also | A |
| Q762-12 | A hand-written `bin` hash for a host tool. Today Talon downloads that file | A: do not use it, build from source, no message. B: use it: the hash is checked, but no attestation was. C: stop with exit code 19 | A |

## 10. Found in the present code (not changed here)

| Item | Detail |
| --- | --- |
| `add --tool acme/foo` of a release with the file `foo-<hash>.tar.zst` writes a lock that `install --frozen` refuses | exit 14: `the url is of acme/foo/foo, the ref is of acme/foo`. The same for GitHub: seen in a probe with a GitHub tool. `ToolsPlan.is_app_of` accepts the pair only for a file with no prefix. The tests here use files with no prefix in that place |
| `tln outdated` has no row for a project tool | R-CM6 and R-PT8 say that it has |

## 11. Not tested

| Item | Reason |
| --- | --- |
| A real host | No request to a real host in tests |
| A mixed `tool update` when the built-in default registry does not answer | The rule for the GitHub part does not change |
| `ho14-tool-limit` has no mutant | The limit code is of 353b and has its own cases |
| The new `min-release-age-exclude` result in a command | L0 only |

## 12. Green run (2026-12-27)

| Step | Result |
| --- | --- |
| `check`, `fmt` | Pass |
| `l0` | 57 drivers, 2300 tests (after the 3 tests that the review asked for) passed, 0 failed (`l0-53`: 7 of 7) |
| `l1` | Not run: the version search did not change |
| `l2` | 1373 passed, 0 failed |
| `l3` | 156 passed, 0 failed, 29 skipped |
| `selftest` | 90 passed, 0 failed, 1 skipped |
| `w0` | Pass (15.9 s) alone. The first run, with `l0`, `l2`, `l3` and the mutants at the same time, failed at 35.7 s: the log has no failed test and no result of the Worker driver, which has a limit of 30 s |

Mutants of the code agent: 11 on a copy, one at a time, with `l0-53` and the L2 groups `hosts/ tool/ ptool/ registry/hn audit/` (235 cases). They ran before the last 2 changes of `ToolsStep.roc` (R353e-7 and the last row of this table).

| Mutant | Stopped by |
| --- | --- |
| `log_base` gives the registry for a host tool too | `hosts/t10-tool-install`, `hosts/t13-tool-update` |
| `tool update`: the origin comes from the shared facts, not from the tool | `hosts/t13-tool-update` |
| T1 ignores the installed tools | `hosts/t10-tool-install` |
| T1 with `direct` | `hosts/t10-tool-install`, `registry/hn-other-host-stops` |
| T2 as for a tool of the registry | `hosts/b1-x-tool`, `hosts/t10-tool-install` |
| The `bin` value of a host tool is used | `hosts/pt3-project-tool` |
| `audit` sends the hash | `hosts/au1-tool-not-sent` |
| The default branch of a host is asked for | `hosts/t10-tool-refusals` |
| `read_assets` compares the derived name with no host prefix | `l0-54` (added later) |
| `RunTools.bin!` uses the `bin` value of a host tool | `hosts/pt9-prebuilt-entry` (added later) |
| `ToolsStep.ensure!` keeps the origin of the `ref` when the `url` is of a Forgejo host | `hosts/rg4-tool-url-host` (added later) |
| T1 for each chosen entry, not only for those whose list is read | Not stopped: the result is the same, because the host of an entry with a `url` is there already. The filter was removed |

The test agent ran the 3 mutants marked "added later" on a copy, one at a time, with `l0-53`, `l0-54` and the 2 new cases: each was stopped by the test in its row only. On the code with no mutant: `check` and `fmt` pass, `l0-53` 7 of 7, `l0-54` 1 of 1, L2 `hosts/ tool/ ptool/ run/ x/` 235 passed, 0 failed.

## 13. Readings of the code agent

The contract did not say these things.

| Id | Point | What the code does |
| --- | --- | --- |
| R353e-1 | T1 in `tool install` when the list or the pick fails | No T1. It is printed after the pick and after "is installed already", before the take-over of a cached build and before the download. So a release with no app gives T1, then T3 |
| R353e-2 | A take-over of a cached build as the first tool of a host | T1, then T2 |
| R353e-3 | T1 in the step of `[tools]` | It is printed before the first list, one time for each host of the chosen entries. So a 404 comes after T1. In `add --tool` it comes after the pick |
| R353e-4 | A registry setting that is not valid, and a host tool | The command stops, as for a GitHub tool, although the list needs no registry |
| R353e-5 | The check of the binary name with a registry | For a host tool it is done before any request, as with `direct` |
| R353e-6 | A prebuilt `x` entry that an older `tln` made for a host tool | `tln run` and `tln x <key>` do not use it either (`ToolBinUse.of_release` in `RunTools.bin!`). The host of the `url` decides, not the `ref`. Test: `hosts/pt9-prebuilt-entry` |
| R353e-7 | An entry with a `ref` of GitHub and a hand-written `url` on a Forgejo host. Only `--frozen` compares the two | `ensure!` sends no compat request for it. Without this, `tln install` would send the hash to the registry. Test: `hosts/rg4-tool-url-host` |
| R353e-8 | One reader for tools and packages | `HostApi.list!` selects `Github.releases!` or `HostApi.releases!`. `PickIndex.host_list!` and `ToolFlow.release_list!` use it. `ToolFlow` does not call `host_list!`, because that function uses `Index.candidates` (packages), not `Index.tool_candidates` |
| R353e-9 | `FullName.not_on_github` | It stays: `PickIndex`, `PickFlow` and `FullName` use it |
| R353e-10 | Rules that were wrong after the change | R-B3 (the note was "only with `direct`") and R-AU1 also changed. R-C6 and R-C12 are in `DESIGN-RESOLUTION.md` |
