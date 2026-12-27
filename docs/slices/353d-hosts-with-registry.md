# 353d Packages of Forgejo hosts in a run with a registry

Phase: P1. Status: done 2026-12-27 (green run in section 12, readings of the code agent in section 13). The tests, the texts and the 7 recommendations of section 9 are accepted by TalonRegistry under the standing approval of the user for issue 2 (2026-12-27). Decision row: Q761. Base: 631e7584e (353a, 353b, 353c and 355 are in it).

Source: `docs/slices/353-more-hosts.md` sections 7, 8, 9 (row 353d) and 12, and the open points of Q760. No request to a code host or to the registry was made: all network in the tests is fake.

The decision of the user (Q353-2, option A): with a registry, the versions of a Codeberg package come from Codeberg directly. The registry does not index these hosts. Nothing changes in the Worker, the bot, the database or the website.

"Forgejo host": a host of the table of `Host.roc` with the kind `Forgejo` (codeberg.org, git.pub.solar, codefloe.com).

## 1. Scope

| In | Out |
| --- | --- |
| `add`, `update`, `update -i`, `upgrade`, `outdated`, `install`, `verify` and the bases of `tln patch`, with a registry: GitHub packages from the registry, Forgejo packages from their own host, one solve | Tools (353e), login and tokens (353f), `--git` (353g, 353h), sourcehut (353l), GitLab |
| The same after a fall back from the built-in default (R-RG9) | A change of the registry |
| `tln init --platform` with a platform on a Forgejo host (section 8) | The release lists of Forgejo packages in `tln audit` (Q761-2) |
| The letter case of the owner and the repository, for each host of the table | |
| The line for the first entry of a host | |
| A key of `talon.toml` that is the name of a package on a host does not go to the registry (Q761-7) | |

### Which index a run uses

| Run | GitHub packages | Forgejo packages |
| --- | --- | --- |
| A registry | The registry | Their host |
| A registry, `--snapshot <time>` | The registry | Their host, without the releases younger than the time |
| A registry, `--snapshot log:N` | The registry at `log:N` | Anchor, with the line `fixed: not in the registry index` (Q761-1) |
| A registry, `--offline` | The kept answers | The kept pages of the host |
| The built-in default does not answer (R-RG9) | GitHub | Their host |
| `direct` | GitHub | Their host, as in 353c |

`min-release-age` uses the `published_at` of the host, with the code of 353c. A yank is a fact of the registry, thus of GitHub packages only. The registry has no compatibility result for a Forgejo package: the probes find it on this computer.

### Is a registry change necessary for the letter case (Q760-2)?

No. This was read in the code of the Worker, not tried live. The Worker indexes `github.com` groups only, and it ignores the letter case for `github.com/` only. Talon sends it no group of a Forgejo host. So the comparison is only in `tln` (`Ident.same_form`).

## 2. Functions

| Function | Contract | Stub |
| --- | --- | --- |
| `ResolveBase.reads_hosts : ResolveBase.Request -> Bool` | Does the run read the release lists of the Forgejo hosts? The table is in its comment | The value of today (`is_direct`) |
| `Index.from_host : Str -> Bool` | Is the release list of the URL read from its own host, not from a registry? | `False` |
| `InstallPlan.host_notes : { registry : Bool, names : List(Str), entries : List(Str) } -> List(Str)` | The lines for the first entry of a host | `[]` |
| `FullName.no_log : { name : Str, log : U64 } -> Fail` | The stop for a new name with `log:N` | The text of today |
| `Vars.no_host_keys : List({ key : Str, short : Str, from : Str, range : Str }) -> Try({}, Fail)` | The first short key that names a host stops the command | `Ok({})` |

These functions of today get a new result, with no new signature: `IndexQuery.groups`, `IndexQuery.report_groups`, `Ident.same_form`, `AuditReport` (the reason text).

## 3. Changes for each file (code step)

| File | Change |
| --- | --- |
| `ResolveBase.roc`, `Index.roc`, `FullName.roc`, `Vars.roc`, `InstallPlan.roc` | The bodies of section 2. `is_direct` stays: the line of the first entry uses it |
| `IndexQuery.roc` | `groups` and `report_groups` leave out each name with `Host.other_host` |
| `Ident.roc` | `same_form`: the letter case of the owner and the repository is ignored for each host of the table. The host text is exact |
| `PickFlow.roc`, `OutdatedFlow.roc`, `Resolve.roc` (`picks!`), `PickLoop.roc` (`hinted!`), `PickIndex.roc` | `is_direct` becomes `reads_hosts`, where the question is "is the host read?" |
| `PickFlow.roc` `prepare!` | `Vars.no_host_keys` runs before the `?short=` request. The stop is `no_log` for `log:N`, else the text of today |
| `PickFlow.roc` `fresh_items!`, `query!`, `second_index!` | A Forgejo name gets no R-AP1 request and no ingest. A Forgejo URL that the registry does not know gives no `fixed:` line. No second query when it has no group |
| `PickIndex.roc` `gather!`, `choose!` | A Forgejo name uses the path of `direct`, also with an answer of the registry. The check for a bare app is the same as with `direct` |
| `PickLoop.roc` `hints!` | The `.roc-version` hints of Forgejo releases are read in both modes |
| `PatchFlow.roc` | `base_request` goes away: the base uses the request of the command |
| `InstallFlow.roc` `finish!` | Prints the lines of `host_notes`, and puts them in `data.notes` |
| `AuditReport.roc` | The reason text for each Forgejo name |
| `Init.roc` | The release list of a Forgejo platform, in both modes, and the line of the first entry |
| `Vars.roc` | The comment near `in_direct` still says `is_direct`: correct it |

`PrivacyGuard.roc` does not change: it already gives no check for a name of another host.

A throwaway implementation passed all the tests. It is not in this branch: `.tmp/proto353d/impl.patch` in the main checkout.

## 4. Texts (TW24, for approval)

| Id | When | Text | `--json` |
| --- | --- | --- | --- |
| T1 | A command writes (or with `--dry-run`, would write) the first entry of a Forgejo host in the project, and the setting is a registry. Also with `--offline`, after a fall back, and in `init`. Not with `direct`. One line for each host | `note: codeberg.org is not in the registry: tln reads it directly` (stdout) | The text without `note: ` in `data.notes` |
| T2 | A new name of a Forgejo host, with `--snapshot log:50`. Exit 2 | `'codeberg:acme/x' is not on github.com, and the snapshot log:50 has packages of github.com only. Use a UTC time for the snapshot, or put the release URL in the header.` | The usual error form |
| T3 | `tln audit`, for each package of a Forgejo host. Exit code as before | `note: not checked: codeberg:acme/text 1.0.0: tln audit does not read the releases of codeberg.org` | The kind stays `not-indexed` |
| T4 | A key of `talon.toml` that is the name of a package on a host. Exit 2 | `<file>:2: 'codeberg:acme/x' is the name of a package, and the key is an alias. Write <alias> = "codeberg:acme/x@^2".` | The usual error form |
| T5 | The same with a host text | `<file>:2: 'codeberg.org/acme/x' is not a package name. Write codeberg:acme/x.` | The usual error form |
| T6 | The same with a host that is not in the table. Exit 2 | `<file>:2: 'gitlab.com/acme/x' is not a package name: tln does not read releases on gitlab.com. Put the release URL in the header.` | The usual error form |

T1 is one text in place of the two texts of 353 sections 7 and 8: a second line for the first package of a host has no more facts.

These texts of today are used again: `<alias>: fixed: not in the registry index` (for `log:N`), `no repository codeberg:acme/x (or it is private)`, and the text for no kept page with `--offline` (exit 15, now also in `init`).

### The places that say "github.com only" (Q760-5)

| Place | Text | Correct after this slice? |
| --- | --- | --- |
| `FullName.not_on_github` | `tln finds packages on github.com only` | Yes. Only names of tools can get it now. 353e changes it |
| `PickIndex.roc` | `'<name>' is not on github.com: an index of other hosts needs a registry (--registry)` | A guard. A Forgejo name does not get to it |
| `ToolFlow.roc` | `tln installs tools from github.com only` | Yes, until 353e |
| `MoveCheck.roc` (2 texts) | `tln move runs on github.com only` | Yes: `move` needs the login of GitHub Actions |
| `ToolGit`, `GitRef` | `--git takes a GitHub repository as owner/repo` | Yes, until 353g and 353h |
| `tln publish`, `tln yank` | No such text | Nothing to change |
| `tln init` | No such text. A Forgejo name was refused as "not a name" | It is accepted now |

## 5. Requests

"Host" is `GET <api>/repos/<owner>/<repo>/releases?limit=50`. A kept page that is young enough gives no request.

| Command | To the registry | To the Forgejo host |
| --- | --- | --- |
| `add codeberg:o/r` | The closure query: the hashes of the header entries, and the GitHub groups only. No R-AP1, no ingest | 1 list |
| `add o/r` (GitHub) in a header with Forgejo entries | As today | None for an entry that does not move |
| `update`, `upgrade` | The closure query, as above | 1 list for each repository that can move |
| `update -i` | As above, after the person picks | Only for the picked entries |
| `outdated` | The compiler list and the closure query | 1 list for each repository |
| `install` | As today | 1 list for each new name in `talon.toml` |
| `verify` | The closure query, as `update` | As `update` |
| `patch`, base of a Forgejo entry | As the search of the command | As the search of the command |
| `init --platform codeberg:o/r` | No R-AP1 for the platform | 1 list |
| `audit` | The closure query, as today | None |
| Probe order | None | `.roc-version` of a release, when the budget cuts the round |
| `probe --share`, the share queue | The hash of the header entry in the closure query, as today. No fact of the package is sent | None |

A header with only Forgejo packages still gives a closure query with `"groups":[]`, because of the hashes (transitive GitHub packages can be known there).

### Privacy

| Goes to a registry | Does not go |
| --- | --- |
| The hash of a header entry, as today | The name, the group, the owner or a URL of a Forgejo package: not in the index, closure, short name, ingest, search or share requests |

A script read the 83 registry requests in the recorded calls of the 25 cases: none has a name of a Forgejo host.

Before this slice there was one leak (Q761-7): a key `"codeberg:acme/x" = "^2"` in `talon.toml` went to the registry in `?short=`.

## 6. Rule texts for the design (the code agent moves them)

`DESIGN-CLI.md`:

| Id | Text |
| --- | --- |
| R-HO4 | Each host has one index in a command. `github.com`: the registry, or GitHub with `direct`. A Forgejo host: its own API, in each run: `GET <api>/repos/<owner>/<repo>/releases?limit=50`, with the pages in `talon/index/<host>/<owner>/<repo>/`. No name, group or URL of its packages goes to a registry. With `--snapshot log:N` its entries are anchors (R-DI11), and a new name of it stops with exit code 2: a host has no log. The first entry of such a host in a project gives one line when the setting is a registry. A host that is not in the table: an anchor. (Design Q760, Q761) |
| R-HO3 | The last sentences become "A name of another host is never asked at GitHub or at a registry. A name of a Forgejo host is asked at its own host (R-HO4). A command that cannot do this stops with exit code 2 before any request." |
| R-DI11 | The last sentence becomes "With `--snapshot log:N` this is also true for a Forgejo host (R-HO4)." |
| R-DI14 | Add: "A run with a registry reads the releases of a Forgejo host from that host (R-HO4). Thus one command can use the registry and hosts, but each package has one index." |
| R-RG9 row 3 | "The Forgejo hosts stay anchors (R-HO4)" becomes "The Forgejo hosts are read as with a registry (R-HO4)." |
| R-RG4 | Add: "A package of another host gets no check: its name never goes to a registry (R-HO3)." |
| R-AD34 | Add: "A short key of `talon.toml` that names a code host stops with exit code 2 before the request." |
| R-IN1 | Add: "`--platform` takes a name of a Forgejo host too (R-HO4)." |
| R-AU1 | Add: "`audit` reads no release list of a Forgejo host. Each such package is in the output as not checked." |

`DESIGN.md`:

| Place | Text |
| --- | --- |
| 4.1, the paragraph "With `direct`, Talon finds..." | "Talon finds and reads releases on `github.com` and on the Forgejo hosts of the table (CLI R-HO4). With a registry, the releases of `github.com` come from the registry, and those of a Forgejo host from the host." |
| R-ID2 | The letter case of the owner and the repository has no effect for each host of the host table |
| R-I2 | A key is an alias. A key that names a code host is an error |
| New row Q761 | Slice 353d: the answers of section 9 |

## 7. Tests

L0: `tests/unit/HostregistryTest.roc` (13 expects), driver `tests/unit/l0-52.roc`. "GUARD" is a test that is green before the code too.

L2, new:

| Case | Checks |
| --- | --- |
| `hosts/rg4-mixed-header` | One header with 3 hosts: `outdated`, `update`, `upgrade`, `install`, `verify`. The privacy of each request |
| `hosts/id3-same-repo-registry` | `acme/x` on 3 hosts: 3 packages. Only the GitHub group is sent, one time, and its range is not wider because of the Forgejo entry |
| `hosts/ad34-short-key-two-hosts` | A short key matches `github.com` only, and does not take the entry of codeberg.org. A key that names a host stops before a request |
| `hosts/ho4-add-registry` | `add`, and when the line T1 is printed |
| `hosts/id2-letter-case` | `add codeberg:Acme/Text` is the entry `acme/text`, with a registry and with `direct` |
| `hosts/id2-letter-case-github` | The same for github.com, for the compare |
| `hosts/id2-letter-case-update` | `update`: an entry keeps its spelling, also when a project has 2 entries in 2 spellings (GUARD) |
| `hosts/rg9-fell-reads-hosts` | After the fall back the hosts are read |
| `hosts/rg9-down-in-the-middle` | The registry stops in the middle: exit 15, no header is written, no request to the host |
| `hosts/ho14-limit-registry` | 429 from the host while the registry works: exit 15. Only the wait file is written. Not the header, also not the GitHub entry |
| `hosts/dt3-snapshot-registry` | A time, and `log:N` |
| `hosts/ix6-offline-registry` | `--offline` with and without a kept page |
| `hosts/di7-deps-two-hosts` | A dependency from GitHub to Codeberg and the reverse. The registry knows the parent only |
| `hosts/sp16-host-moves` | The second search when only Forgejo entries can move |
| `hosts/yk5-yank-github-only` | A yank does not reach the package of the same name on the other host |
| `hosts/au1-host-not-read` | `audit`, with a registry and with `direct` |
| `hosts/sp14-picker-registry` | `update -i` |
| `hosts/di8-hints-registry` | The `.roc-version` hints of the hosts |
| `init/in1-platform-host` | `init`, with a registry, `direct` and `--offline` |
| `share/sh3-other-host` | No fact of a Forgejo package is shared |

L2, added after the code step, for the gaps in sections 12 and 13. All are green with the code. Each mutant was made on a copy, and the case failed.

| Case | Checks | Mutant that it stops |
| --- | --- | --- |
| `hosts/di6-bare-app-registry` | `add` of a repository whose newest bare release is an app: the same package, or the same failure, with a registry and with `direct` | No check for a bare app for a Forgejo name (`PickIndex.choose!`) |
| `init/in8-platform-host-app` | The same for `init --platform` | No check for a Forgejo name (`Init.first_release!`) |
| `hosts/ap32-same-archive-two-hosts` | The closure answer has rows with the hashes of the Forgejo entry and a GitHub group, 2 of them yanked: the entry keeps its host and its versions, and the yank does not reach it (`outdated`, `update`, `audit`) | The row is matched by the hash only (`AuditCheck`) |
| `hosts/i2-key-other-host` | A key with `gitlab.com/acme/x`: exit 2 with the text T6 before any request, with a registry and with `direct` | Only the hosts of the table stop (`Vars.no_host_keys`) |
| `share/pb6-probe-other-host` | `probe --share` of an entry that the registry does not know: only the hash in the closure query, no fact is sent | An unknown hash is permitted (`ShareQueue`) |
| `patch/pa13-base-registry` | The base of a patch with a registry, without and with `snapshot = "log:50"`: a GitHub base and a Forgejo base | The code of 631e7584e: the Forgejo runs fail, the requests of the GitHub runs are the same |

L2, old cases that must change. Each one has the "until 353d" result of 353c, which this slice replaces:

| Case | New result |
| --- | --- |
| `hosts/rg9-fell-stays` | After the fall back `text` moves. `add codeberg:acme/csv` asks the host: `no repository codeberg:acme/csv (or it is private)`, exit 2 |
| `hosts/rg9-no-hint` | The list and the hint are read after the fall back. No `fixed:` line. The fixture got the list of the host |
| `patch/pa6-forgejo-base` | Runs 1 and 2 (registry) give the diff. They use a second home directory, so that runs 3 and 4 do not change |
| `registry/hn-add-second-other-host` | Run 1 stops first at the check of the GitHub name, exit 2 |
| `registry/hn-other-host-entry`, `registry/hn-other-host-name` | `parser` is read from its host. The results with a registry and with `direct` are the same. The fixtures got the list of the host |
| `registry/hn-other-host-stops` | `add codeberg:acme/other` asks the host: `no repository codeberg:acme/other (or it is private)`, exit 2 |

### Wrong implementations that the tests find

14 mutants of the throwaway implementation, one at a time, with the 41 L2 cases near this slice. Each one failed 1 case or more.

| Mutant | Cases that fail |
| --- | --- |
| `is_direct` in place of `reads_hosts`: `PickFlow`, `PickIndex`, `OutdatedFlow`, `Resolve.picks!`, `PickLoop.hinted!` (5 mutants) | 29, 21, 5, 1, 2 |
| `reads_hosts` is False for `Fell`; is True for `log:N`; is False for `Off` with `--offline` | 3, 1, 1 |
| The `fixed:` line is not suppressed | 15 |
| The second query is sent with no group | 1 |
| T1 is printed with `direct` too: `InstallPlan`, `Init` | 3, 1 |
| The text of today for `log:N` | 1 |
| No `no_host_keys` call | 1 |

One more mutant showed a condition with no effect in the throwaway code (a second read of a list that was already read). The condition was removed.

## 8. Behaviour of today that changes

| # | Change |
| --- | --- |
| 1 | With a registry, Forgejo entries can move in `update`, `upgrade`, `install` and `verify`, and `outdated` shows newer versions. `add` of such a name works |
| 2 | The same after a fall back |
| 3 | A Forgejo repository that is gone (404) stops `update` with exit 2 with a registry too. Before, the entry was an anchor |
| 4 | A limit or no answer of a Forgejo host stops a command that needs its list with exit 15, also when the registry works. `outdated` then shows no package. A command for GitHub packages only (`update json`) continues |
| 5 | The text T3 replaces the old reason in `audit` |
| 6 | `init --platform codeberg:o/r` works. It uses the list code of 353c and the flow of `upgrade`, so the cost is low |
| 7 | A key of `talon.toml` that names a host is an error. Before, it went to the registry as a short name |
| 8 | `tln patch` finds the base of a Forgejo entry with a registry |
| 9 | `codeberg:Acme/X` and `codeberg:acme/x` are one package |

## 9. Questions

The tests follow the recommendation of each question.

| Id | Question | Options and consequences | Recommendation |
| --- | --- | --- | --- |
| Q761-1 | `--snapshot log:N` and a Forgejo package | (a) The entries are anchors with a line, and a new name stops with exit 2. The result can be made again later. (b) Use the time of the log position: the client does not have it, and a host can change old releases. (c) Read all releases: the snapshot then has releases that are younger | (a) |
| Q761-2 | `tln audit` and Forgejo packages (Q760-7) | (a) Not checked, and the text says so. No request. The user knows that nothing was looked at. (b) Read the list of each group, one request at a time for each host. `audit` then finds a release that is gone, but no yank or withdrawal, because the host has no such fact. A limit of the host stops an `audit` in CI. (c) (b) only with a new flag | (a) now. (c) as its own slice, if users ask |
| Q761-3 | The line T1: how many texts, and when | (a) One text, for the first entry of the host in the project, only when the setting is a registry. (b) At each `add`: noise. (c) Also with `direct`: the line says nothing new there | (a) |
| Q761-4 | A Forgejo host is limited or down while the registry works | (a) Exit 15, no header is written, as with `direct`. (b) The entry becomes an anchor with a warning: one command line then has 2 results | (a) |
| Q761-5 | `init` with a Forgejo platform | (a) In this slice. (b) Later: `add` accepts a name that `init` refuses | (a) |
| Q761-6 | The built-in default does not answer, and the command has `--snapshot log:N`. R-RG9 row 4 says exit 15. The code of today falls back and ignores `log:N` (exit 0). This is older than this slice, and no new test has it | (a) Correct it in its own slice. (b) Correct it here | (a), before the release |
| Q761-7 | A key of `talon.toml` that is the name of a package on a host | (a) Stop with exit 2 before a request (T4, T5). (b) Read it as the package: a key is then sometimes an alias and sometimes a name. (c) Leave it: the name goes to the registry | (a) |

## 10. Red run

| Step | Red (stubs) | Throwaway implementation |
| --- | --- | --- |
| `check`, `fmt` | Pass | Pass |
| L0, `l0-52.roc` | 8 of 13 fail. The 5 that pass are GUARD tests | 13 pass |
| L0, all other drivers | Pass | Pass (2292 expects with `l0-52.roc`) |
| L2, the 18 new and 7 changed cases | 25 of 25 fail | 25 pass |
| L2, all other cases | 1335 pass, 0 fail | 1335 pass, 0 fail |

## 11. Not tested

| Item | Reason |
| --- | --- |
| A real Forgejo host, the real registry | No network in this slice. That the registry gives `unknown` for a Forgejo hash was read in the code |
| `tln probe --share` of a Forgejo entry | Tested after the code step: `share/pb6-probe-other-host`. Not tried with the real registry |
| L1, L3, W2 | Not run |
| codefloe.com in L2 | It is a row of the same table. L0 has it |

Problems that are older than this slice, and stay:

| # | Problem |
| --- | --- |
| 1 | Q761-6 |
| 2 | `outdated` prints the warning of the fall back 2 times when the compiler list and the closure query both get no answer |
| 3 | `init --offline` with a GitHub platform and no kept page says that no release is old enough. The Forgejo path has the correct text |
| 4 | `outdated` with `log:N` can say `fixed: codeberg.org has no index without a registry` in a run that has a registry |

## 12. Green run (2026-12-27)

| Step | Result |
| --- | --- |
| `check`, `fmt` | Pass |
| `l0` | 55 drivers, 2292 tests passed, 0 failed (`l0-52`: 13 of 13) |
| `l1` | Pass: `diff` and `epochs` with 20000 inputs each, `pubgrub` with 8000 |
| `l2` | 1360 passed, 0 failed (the 25 cases of this slice are in it) |
| `l3` | 156 passed, 0 failed, 29 skipped |
| `selftest` | 90 passed, 0 failed, 1 skipped |
| `w0` | Pass: 1640 tests of the Worker, 392 of the records with each of the 2 compilers. In the first run the Worker driver passed its limit of 30 s on a computer with a high load. Alone it passed in 26 s |

Mutants of the code agent: 9 on a copy, one at a time, with `l0-52` and 68 L2 cases (`hosts/`, `registry/hn-`, `registry/gs7`, `patch/pa6`, `init/in1-platform`, `share/sh3-other`, `audit/`).

| Mutant | Stopped by |
| --- | --- |
| `fresh_items!` drops a new name of a Forgejo host | 7 cases |
| `Ident.same_form` ignores the letter case for `github.com` only | `l0-52`, `hosts/id2-letter-case` |
| The time of a kept page of a host is lost (R-DI12) | 3 cases |
| The `fixed:` line is hidden with `log:N` too | `hosts/dt3-snapshot-registry` |
| `report_groups` sends the groups of a Forgejo host | `l0-52`, 3 cases |
| `init --offline` with no kept page of a host | `init/in1-platform-host` |
| `AuditCheck` takes a registry row with the hash of the entry and another group | `audit/q735-old-group-yanked`; `hosts/ap32-same-archive-two-hosts` (added after the code step) |
| The check for a bare app in `add` is not done for a Forgejo name with a registry (`PickIndex.choose!`) | `hosts/di6-bare-app-registry` (added after the code step) |
| The same in `init` (`Init.first_release!`) | `init/in8-platform-host-app` (added after the code step) |

## 13. Readings of the code agent

The contract did not say these things.

| Id | Point | What the code does |
| --- | --- | --- |
| R353d-1 | A key with a host that is not in the table (`"gitlab.com/acme/x" = "^2"`) went to the registry in `?short=` | It stops with the text T6 (the text T4 would show a form that does not work; changed in the review). `Vars.no_host_keys` looks for a `.` in the part before the first `/`. Test: `hosts/i2-key-other-host` |
| R353d-2 | A key `"acme/x" = "^2"` (a full name of `github.com`) goes to the registry in `?short=` with no privacy check | Not changed: a run with only GitHub packages must send the same requests. It is older than this slice, and needs a decision |
| R353d-3 | Which request finds the base of a patch | The base is one release that is known by its hash. The read uses the request of the command with no registry setting: the list of GitHub or of the host. So it also works with `log:N`, with `--offline` and a kept page, and a GitHub base sends the same requests as before |
| R353d-4 | `no_host_keys` with `direct` | It runs for each `install` and `add`, also with `direct` |
| R353d-5 | The `.roc-version` hints with `--offline` and a registry | None. R-IX6 permits only local facts |
| R353d-6 | The same archive on GitHub and on a Forgejo host | The registry can know the hash. A compatibility fact of that hash is then used and shared, because it is a fact of the bytes. The release state (yank, owner change) is not used: it needs the same group or the same name |

Read, with no change: `ProbeShareFlow`, `ProbeShare`, `ShareHook`, `ShareRound`, `ShareQueue`.

| Command | A Forgejo entry |
| --- | --- |
| `tln probe --share` | `PrivacyGuard` gives no check. One closure query has the hash, no group and no URL. `NotInAnswer` stops each fact when the registry does not know the hash, so no fact request is sent |
| The share queue | It sends no request for a new hash. Only a hash that is in an answer of the registry gets in the queue (R-SH3 filter 4) |
