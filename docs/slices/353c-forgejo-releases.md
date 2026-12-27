# 353c Releases of Forgejo hosts with `direct`

Phase: P1. Status: done 2026-12-27 (green run in section 12, readings of the code agent in section 13). Tests and the 7 recommendations of section 9 accepted by TalonRegistry under the standing approval of the user for issue 2 (2026-12-27). Decision row: Q760. Base: 1a4c149df (353a, 353b and 355 are in it). Test agent: this file, the tests, the stubs.

Source: `docs/slices/353-more-hosts.md` sections 3, 4, 6, 9 (row 353c) and 12. No request to a code host or to the registry was made: all network in the tests is fake.

"Forgejo host": a host of the table of `Host.roc` with the kind `Forgejo` (codeberg.org, git.pub.solar, codefloe.com). "`direct` run": no registry is set and `TALON_REGISTRY` or `--registry` is `direct`.

## 1. Scope

| In | Out |
| --- | --- |
| `add`, `update`, `upgrade`, `outdated`, `install` in a `direct` run, for a name (`codeberg:acme/x`) and for a header URL | A run with a registry (353d) |
| Release times with an offset | Tools (353e), login and tokens (353f), `--git` (353g, 353h) |
| The `.roc-version` hint | sourcehut (353l), GitLab |
| The form of a release URL in one place: `Host.asset_url` and `Host.release_of` | `tln audit`: it reads no release list of a Forgejo host (Q760-7) |
| | `tln init` with a platform on a Forgejo host: refused, as today |

### A run with a registry, until 353d

Nothing changes: a header entry of a Forgejo host is an anchor, `add` of such a name stops with exit code 2 before any request, and no request goes to its API. This is also true with `--offline`, and after a fall back to `direct` (R-RG9; Q760-3).

## 2. Functions

| Function | Contract | Stub |
| --- | --- | --- |
| `Host.github` | The host of a name with no prefix | Has its value |
| `Host.asset_url` | The URL of a release file. The only place that makes one | `crash` |
| `Host.release_of` | The parts of a release URL, or `NoRelease` | `crash` |
| `Clock.parse_offset` | An RFC 3339 time with `Z` or an offset, in seconds | `crash` |
| `Index.candidates` | New optional field `host`; no field: GitHub | Reads GitHub as today |
| `Index.direct_kind` | `host_kind` for a `direct` run | `crash` |
| `Vars.in_direct` | The variables with `direct_kind` | `crash` |
| `ResolveBase.is_direct` | `registry` is `Off` and `index` is `Direct` | `crash` |
| `PairOrder.host_asks` | The Forgejo releases that the loop asks a hint for | `crash` |
| `HostApi.hint_url`, `hint_file`, `hint_ref`, `hint_stop`, `hint!` | The hint of a Forgejo release | `crash` |

The signatures and the full contracts are in the comments of the stubs. No command calls a stub.

## 3. Changes for each file (code step)

| File | Change |
| --- | --- |
| `Host.roc` | The bodies. The path `releases/download` is chosen by the kind, so 353l adds one branch |
| `Ident.roc` | `form_name` reads the form with `Host.release_of` |
| `Clock.roc` | `parse_offset`. `parse_utc` stays for `TALON_NOW` and `--snapshot` |
| `Index.roc` | `candidates` makes the URL with `Host.asset_url`, the name with `Host.name_of`, the time with `parse_offset`. Links (R-HO5) are taken out before R-DI4 |
| `Vars.roc`, `ResolveBase.roc` | `in_direct`, `is_direct` |
| `PickFlow.roc` `prepare!` | In a `direct` run: the variables of `Vars.in_direct`, and no stop for the name of another host |
| `PickIndex.roc` `gather!` | `Host.of_name`; `Github.releases!` or `HostApi.releases!` by the kind; one list for each host and repository |
| `OutdatedFlow.roc`, `Resolve.roc` (`picks!`) | `Vars.in_direct` in a `direct` run |
| `HostApi.roc` | The hint functions. The private request function gets the stop test as a value |
| `Github.roc` | `kept_hint` becomes public |
| `PickLoop.roc` `hints!` | After the asks of GitHub: `HostApi.hint!` for `PairOrder.host_asks`. A failure is no hint |
| `EvidenceFlow.roc` | The kept hint file of a Forgejo release (rank 4) |

There is no second index reader: R-DI3, R-DI4, R-DI6, R-DI15 and the ranges are the code of today.

## 4. Texts (TW24, for approval)

One text is new. The others are texts of today with the name in its form (R-HO1).

| Case | Exit | Text |
| --- | --- | --- |
| **New.** A package file that is a link | - | `warning: codeberg:acme/linked 1.0.0: the asset <file> is a link to another place. It is not a package asset.` |
| The repository is not there | 2 | `no repository codeberg:acme/gone (or it is private)` |
| No package file, no release, or only a link | 2 | `no release of codeberg:acme/docs matches 'latest'.` |
| Limit | 15 | `codeberg.org limits requests. tln sends it no request until 2026-10-15T12:09:00Z` |
| Web page | 15 | The text of 353b (R-HO16) |
| JSON that is no release list | 15 | `the release list of pubsolar:acme/csv (page 1) is not a list of releases` |
| `--offline`, new name, no kept page | 15 | `the index of codeberg:acme/yaml has no cached page and --offline is set. Run the command without --offline.` |
| Moves | 0 | `~ text: codeberg:acme/text 1.0.0 -> 1.1.0`, `+ csv: pubsolar:acme/csv 0.2.3` |
| Unknown host | 0 | `fixed: example.org has no index without a registry` (no change) |

`--json`: no new field. `name` has the prefix (R-HO2): `"name":"codeberg:acme/text"`. `outdated` lists a Forgejo host in `packages`, and in `fixed` only the hosts that have no index.

## 5. Requests to a Forgejo host

| Command | Release lists | Other |
| --- | --- | --- |
| `add codeberg:a/x` | 1 for each 50 releases | 1 download for each archive that the solver opens and the cache does not have |
| `update`, `upgrade` | 1 for each free repository in the header (and each 50 releases) | The same downloads |
| `outdated` | 1 for each repository in the header | None |
| `install`, header is good | 0 | Downloads that the cache does not have |
| `install`, a key moves or adds an entry | 1 for each such repository | The same downloads |
| `install --frozen` | 0 | The same downloads |
| Transitive packages | 0 (R-DI1) | The same downloads |
| Hint | - | At most 1 for each tag, only when the budget cuts a round of probes |
| Each command with `--offline` | 0 | 0 |

A page is used for 10 minutes (R-HO13), so a second command sends no list request.

### A limit in the middle of a command

| Thing | State after exit 15 |
| --- | --- |
| Pages of the repositories that were read before | Kept |
| Wait file of the host | Written |
| Header, `talon.toml` | Not changed |
| The next command for that host | Uses the kept pages. It stops, with no request, only when it needs a page that is not there |
| Other hosts | Work |

A limit or a web page as the answer to a hint does not stop the command, because a hint only orders the search (R-EF2). The wait file is written, so no more requests go to that host.

## 6. Rule texts for the design (the code agent moves them)

`DESIGN-CLI.md`:

| Id | Text |
| --- | --- |
| R-HO4 (new, 7.3) | Each host has one index in a command. `github.com`: the registry, or GitHub with `direct`. A Forgejo host with `direct`: its own API, `GET <api>/repos/<owner>/<repo>/releases?limit=50`, with the pages in `talon/index/<host>/<owner>/<repo>/`. A Forgejo host in a run that started with a registry (also after R-RG9): an anchor (R-DI11), until slice 353d. A host that is not in the table: an anchor. (Design Q760) |
| R-HO5 (new, 7.3) | The candidate URL of a release on a Forgejo host is `https://<host>/<owner>/<repo>/releases/download/<tag>/<file>`. An asset with a `type` that is not `attachment`, or with a `browser_download_url` that is not on that host and in that repository (no letter case of the owner and the repository), is a link. A link is not a package asset. Talon prints one warning for a link that has the name of a package asset (R-DI4). (Design Q760) |
| R-DI3 | "a release that GitHub marks `prerelease`" becomes "a release that the host marks `prerelease`" |
| R-DI5 | Add: "On a Forgejo host the URL is that of R-HO5." |
| R-DI8 | Add: "For a Forgejo host the hint comes from `<api>/repos/<owner>/<repo>/raw/.roc-version?ref=<tag>` (the tag percent-encoded), and the file is `talon/index/<host>/<owner>/<repo>/<tag>.roc-version`. R-HO12 to R-HO16 apply. A body that starts with `<` is a web page. A stop of R-HO14 or R-HO16 gives no hint and does not stop the command." |
| R-DI10 | "The release time is the GitHub `published_at`" becomes "The release time is the `published_at` of the release. It can have an offset (`2026-12-22T00:23:19+01:00`); Talon compares the UTC time. A time that Talon cannot read makes the page bad (exit code 15)." |
| R-DI11 | The first sentence becomes "A URL whose host is not in the host table (Design 4.1) has no index in `direct` mode." The sentence about `tln add` stays for a host that is not in the table. Add: "In a run that started with a registry this is also true for a Forgejo host (R-HO4)." |
| R-DI14 | "GitHub Releases are the index" becomes "the releases of the host are the index: GitHub, or a Forgejo host (R-HO4)" |
| R-RG9 row 3 | Add: "The Forgejo hosts stay anchors (R-HO4)." |
| R-HO3 | The last sentence becomes "A name of another host is never asked at GitHub or at a registry. With `direct`, a name of a Forgejo host is asked at its own host (R-HO4). A command that cannot do this stops with exit code 2 before any request." |

`DESIGN.md` 4.1, the paragraph "Talon finds and reads releases on `github.com` only...": "With `direct`, Talon finds and reads releases on `github.com` and on the Forgejo hosts of the table (CLI R-HO4). In a run with a registry it reads the name of an entry on a Forgejo host, shows it, and keeps the entry as an anchor (CLI R-HO3, R-DI11)." The row Q760 goes in the decision table.

## 7. Tests

| File | What | Rules |
| --- | --- | --- |
| `tests/unit/ForgejoTest.roc` (driver `l0-51`) | 15 `expect` (2 are GUARD): the release URL and its parts, times with an offset, the candidates, links, warnings, the hosts with an index, the hint | R-HO1, R-HO4, R-HO5, R-HO14, R-HO16, R-ID2, R-ID3, R-DI3 to R-DI5, R-DI8, R-DI10, R-DI11, R-DI15 |
| `hosts/ho4-add-direct` | 9 runs: 1 host, 3 hosts in one command, a name that is in the header, `--as`, no repository, no package file, no release, a link, a good name with a bad name | R-HO4, R-HO5, R-DI2 to R-DI5, R-HO12, R-HO13, R-HO15, R-AD2, R-AD22 |
| `hosts/ho4-update-direct` | 6 runs: 2 GitHub entries, codeberg.org, git.pub.solar and example.org in one header; a GitHub package that depends on a Codeberg URL; `--json`; `talon.toml` | R-HO4, R-DI1, R-DI11, R-SP2, R-SP3, R-SP5, R-J3 |
| `hosts/ho4-upgrade-direct`, `ho4-outdated-direct` | A new series; the table and `--json` | R-HO4, R-DI11, R-UP1, R-UP3, R-CM6, R-J3 |
| `hosts/ho4-install-direct` | `--frozen` before and after, a key outside its range, a key with no entry, a good header, a key with no repository | R-HO4, R-I8, R-SP19 to R-SP21 |
| `hosts/ho4-offline-direct` | `update`, `outdated`, `add` with kept pages, while the host waits | R-DI12, R-HO14 |
| `hosts/ho14-limit-in-update` | 429 at the second repository, then 3 more runs | R-HO14, R-DI13 |
| `hosts/ho16-page-in-add` | A web page, `--json`, JSON that is no list | R-HO16 |
| `hosts/di10-age-offset` | `min-release-age`, its patterns and `--snapshot`. A reader that ignores the offset gives the opposite result for both packages | R-DI10, R-C7, R-C12, R-C15 |
| `hosts/di8-hint-order` | The hint orders the probes; 404; a web page; `--offline` | R-DI8, R-AL4, R-EF1 |
| `hosts/sp14-picker` | The list of `update -i` | R-SP14 |
| `hosts/rg9-fell-stays` | GUARD: a fall back keeps the state of today | R-RG9, R-HO3 |
| `hosts/ho4-same-repo` | Added after the green run. The same `acme/x` on github.com, codeberg.org and git.pub.solar, with other versions on each host, and the 2 Forgejo hosts only: `outdated`, `update` | R-HO4, R-DI2, R-HO5, R-HO1 |
| `hosts/rg9-no-hint` | Added after the green run. No request to codeberg.org after a fall back: `upgrade` with a compiler that moves and a probe round that `probe.max` cuts (no hint request), and `outdated` with a fall back at the compiler list | R-RG9, R-HO4, R-DI8, R-DI11 |
| `patch/pa6-forgejo-base` | Added after the green run. `tln patch <alias> --diff` with a base on codeberg.org: a registry, a registry with `--offline`, `direct` with `--offline`, `direct` | R-PA13, R-HO4, R-HO3, R-DI12 |
| `verify/ho4-direct` | Added after the green run. `tln verify` with and without the check, both exit 0 | R-CM11, R-HO4, R-DI11 |

The fake answers have the form of the real answer of Codeberg (353 section 12), with neutral names.

### Old cases with a new expected result

The command lines and the fixtures are the same. Each one has a run of today's behaviour with `direct` that this slice changes.

| Case (`registry/`) | Run | Before | Now |
| --- | --- | --- | --- |
| `hn-other-host-entry` | 2 | The Codeberg entry is an anchor: exit 0 | Its list is read; the fake host has no such repository: exit 2 |
| `hn-other-host-name` | last | The same | The same |
| `hn-add-second-other-host` | 2 | Stops for `codeberg:acme/y` before a request | Reads the lists in order. `acme/x` is not there: exit 2 |
| `hn-other-host-stops` | 4 | Stops before a request | 1 request, no such repository: exit 2 |

## 8. Behaviour of today that changes (only in a `direct` run)

| Command | Change |
| --- | --- |
| `update`, `upgrade`, `outdated`, `install` | A Forgejo entry was an anchor with a `fixed:` line. Now its host gets a request and the entry can move. An entry whose repository is not there any more stops the command (exit 2), as for GitHub |
| `add codeberg:a/x` | Was exit 2 |
| `update -i` | The list has the Forgejo entries |
| `verify`, and a patch base (`tln patch`) | They use the same pick code, so they also read the host. Tests: `verify/ho4-direct`, `patch/pa6-forgejo-base` |
| `why` and the evidence | Read the kept hint file of a Forgejo release |

## 9. Questions

The tests follow the recommendation of each question.

| Id | Question | Options and consequences | Recommendation |
| --- | --- | --- | --- |
| Q760-1 | Which URL gives `.roc-version`? No answer is saved for it, so it is not proved live | (a) API: `<api>/repos/<o>/<r>/raw/.roc-version?ref=<tag>`. A 404 is JSON. (b) Web: `/<o>/<r>/raw/tag/<tag>/.roc-version`. A 404 is an HTML page, which looks like a bot check | (a). One live request to confirm it before the release |
| Q760-2 | `codeberg:Acme/X` and a header with `acme/x`. `Ident.same_form` ignores the letter case for `github.com` only; Design R-ID2 (Q726) does not limit it to one host | (a) Leave it: `add` can give a second entry of one repository. (b) Ignore the case for each host of the table. The registry has the same rule and must change too | (b), in 353d, together with the registry. Not in this slice |
| Q760-3 | A run that started with a registry and fell back to `direct` (R-RG9) | (a) Forgejo entries stay anchors: a host that is down does not change which entries move. (b) They are read: more useful, but one command line then has 2 results | (a), until 353d reads them in both modes |
| Q760-4 | 353 section 8 has a line for the first package of a host, and section 7 a line `codeberg.org is not in the registry: tln reads it directly` | (a) Print them now with `direct`. (b) In 353d. With `direct` all lists are read directly, so the line says nothing new | (b) |
| Q760-5 | With a registry the text says `tln finds packages on github.com only`. This is not exact after this slice | (a) Change it now to name `--registry direct`. (b) Leave it, 353d removes it | (b) when 353d is in the same release, else (a) |
| Q760-6 | A link with the name of a package asset | (a) A warning. (b) Silent. (c) Stop. With (b) the user sees only `no release matches` | (a) |
| Q760-7 | `tln audit` with `direct` reads the list of each group in the closure (R-AU1), transitive groups too | (a) Leave Forgejo out: a removed release there is not found. (b) Read them: many polite requests, one at a time | (a) now. Decide with 353d |

## 10. Red run

| Step | Result |
| --- | --- |
| `check`, `fmt` | Pass |
| `l0-51` | 13 failed (`todo: slice 353c`, or the GitHub URL in place of the Forgejo URL), 2 passed (the GUARDs). The other drivers pass |
| L2, all cases | 1323 passed, 15 failed: 11 of the 12 new cases, and the 4 old cases of section 7. `rg9-fell-stays` passes (GUARD) |

The tests can become green: a throwaway implementation (not in the slice) passed `check`, `fmt`, all of `l0` (`l0-51`: 15 of 15) and all 1338 L2 cases. The expected files come from it, and each one was read against sections 1 to 6.

## 11. Not tested

| What | Why |
| --- | --- |
| The hint request in a command against a real host | The URL form of Q760-1 (a) was confirmed live on 2026-12-27 with 2 requests to codeberg.org: a file at a tag gives 200 `text/plain` with an `ETag`; a file that is not there gives 404 with JSON |
| More than 1 page in a command | `hosts/ho9-list` tests 2 pages of `HostApi.releases!` |
| L3 with a fake server | The test hook `TALON_HOST_API` (353 section 4) is not made. No slice has it yet |

## 12. Green run (2026-12-27)

| Step | Result |
| --- | --- |
| `check`, `fmt` | Pass |
| `l0` | 54 drivers, 2279 tests passed, 0 failed (`l0-51`: 15 of 15) |
| `l1` | `diff` and `epochs` pass (20000 inputs each). `pubgrub` has no result: its optimized build did not end in 600 s, 2 times, on a computer with a high load. The slice does not change its code (`packages/resolve`) |
| `l2` | 1338 passed, 0 failed |
| `l3` | 156 passed, 0 failed, 29 skipped |
| `selftest` | 90 passed, 0 failed, 1 skipped |
| `w0` | 392 tests passed, 0 failed |

Mutants: 9 on a copy, with `l0-51` and the L2 cases `hosts/`, `registry/hn-` and `patch/`. 5 stopped by a test: the sign of the offset, no link check, a Forgejo name asked at GitHub, a hint answer read as a list answer, the picker with no registry setting. 4 not stopped:

After the code step the test agent added a test for each of these 4 (`hosts/ho4-same-repo`, `hosts/rg9-no-hint`, `patch/pa6-forgejo-base`), and each one is stopped now. The fall back that shows the second mutant is at the closure query, not at the compiler list.

| Mutant | Test that was missing |
| --- | --- |
| One release list for the same `owner/repo` on 2 hosts (`PickIndex.gather!`) | A header with `github:acme/x` and `codeberg:acme/x`. One run with a temporary fixture gave the correct 2 lists |
| `ResolveBase.is_direct` is true after a fall back | A fall back at the read of the compiler list, before the pick |
| The hints of a Forgejo host in any run with the index `Direct` | A probe order with a cut budget after a fall back (R353c-5) |
| `tln patch --diff` with a registry reads a Forgejo host | R353c-4 |

Shared with GitHub: `Github.hint_with!` (the steps of a hint) and `Github.kept_hint`. `Host.asset_url` and `Host.release_of` are the only 2 places with the form of a release URL of a Forgejo host. `Ident.form_name` uses `release_of`.

## 13. Readings of the code agent

The slice did not say these things. No test checks R353c-1 and the percent-encoded name of R353c-3. Accepted in the review of TalonRegistry, 2026-12-27.

| Id | Point | What the code does |
| --- | --- | --- |
| R353c-1 | An asset with no `browser_download_url`, or with no `type` | The absent field says nothing: the asset is no link because of it. Talon makes the URL from its parts (R-HO5) |
| R353c-2 | A link and a real asset with the same file prefix | The links go out before the count of R-DI4. The real asset is a candidate |
| R353c-3 | A link whose name must be percent-encoded, or that is no package file | No warning |
| R353c-4 | `tln patch <alias> --diff` made its request with no registry setting, so it looked like a `direct` run also with a registry | `PatchFlow.base_request` reads the setting. With a registry, `--offline` with a registry, or a setting that is not valid, a Forgejo base stops with exit code 2, as before the slice. A GitHub base is read as before |
| R353c-5 | The hints after a fall back (R-RG9) | The index of such a run is `Direct` too, so `PickLoop.hints!` gets the member `direct`. After a fall back it asks no Forgejo host |
| R353c-6 | A local time before 1970-01-01 with a `-` offset | `BadTime`, also when the UTC time is in 1970 |

`verify` and the base of a patch (section 8), read and then run one time with temporary L2 fixtures (not in the slice):

| Command | Result |
| --- | --- |
| `tln verify --no-check`, `direct`, a Forgejo entry | Reads the list of the Forgejo host and picks its newest release in the range |
| `tln patch <alias> --diff`, `direct`, a base that is not in the cache | Reads the list of the Forgejo host, fetches the base by its hash, prints the diff |
| The same with `--registry`, also with `--offline` | Exit code 2 before a request to the Forgejo host |
| The same with `--registry`, a GitHub base | Reads the list of GitHub, as before |
