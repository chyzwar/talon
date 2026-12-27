# 353g `--git` on the Forgejo hosts

Phase: P1. Status: accepted by TalonRegistry under the standing approval of the user for issue 2, 2026-12-27 (all recommendations of section 8, the texts of section 4). Decision row: Q764. Base: 24e672530 (353a to 353e are in it).

Source: `docs/slices/353-more-hosts.md` (row 353g, sections 3.2 and 12), 353b (request rules), 353e (tools). No request to a code host was made: all network in the tests is fake. The form of the commit answer is from a saved answer of codeberg.org.

"Forgejo host": codeberg.org, git.pub.solar, codefloe.com (`Host.roc`, kind `Forgejo`). "Git source": a repository and a ref that Talon builds.

## 1. Scope

| In | Out |
| --- | --- |
| `tool install --git <prefix>:owner/repo@<ref>` with `--path`, and `tool install <prefix>:owner/repo@<sha>` | Hosts that need the program `git` (353h: sourcehut, Tangled), GitLab |
| `tool update` and `tool rebuild` of such a tool | Login and tokens (353f) |
| `roc install --git`, `roc install <prefix>:owner/repo@<sha>`, `roc default --git`, `SOURCE` of `roc list` | Compiler channels (353i) |
| The `--git` command in the text "no release" of a host tool (T3 and T4 of 353e) | `tln x --git`: not built for github.com also (Q764-7) |

For github.com the requests and the output do not change.

### What happens today

| Place | Today |
| --- | --- |
| `GitRef.roc:182`, `:205` (`git_source`, `sha_source`) | `roc install --git codeberg:...` stops: `--git takes a GitHub repository as owner/repo, not '...'`. A sha with no `--git` goes to the release code: `no compiler matches ...` |
| `ToolGit.roc:190`, `:210` (`git_source`, `bare_sha`) | The same text for a tool. A sha with no `--git` is read as a release selector |
| `Ref.roc:142` (`form_of`) | `--git codeberg.org/acme/x@main` gets the same text. A pasted `https://codeberg.org/acme/x` is "not a package name" |
| `GitRef.roc:74`, `:117` | The 2 requests have the form of the GitHub API |
| `GitRef.roc:109` (`sha_id`) | The id is `git-<sha8>`, with no host |
| `GitBuild.roc:161` | A typed sha has at most 40 digits |
| `Manage.roc:510` (`short_repo`) | Only a URL of github.com gets a short form in `roc list` |
| `ToolUpdate.roc:75` (`origin`) | A git tool `codeberg:acme/x` gives the owner `codeberg:acme`, on github.com. No command writes such an entry today |
| `ToolInstall.roc:383` (`no_candidate`) | A host tool gets no `--git` command (Q762-5) |

### Behavior for each command

| Command | Result |
| --- | --- |
| `tool install --git codeberg:o/r@<ref>` | The commit of the ref from the host. The same commit is installed: no build. Else the archive, the build, `tools.json`. The registry setting has no effect, as for github.com |
| `tool install codeberg:o/r@<sha>` | The same (R-SL10) |
| `tool update <tool>` | A branch or a tag: the commit now, from the host in the name of the tool. The same: up to date. A sha: pinned, no request |
| `tool rebuild <tool>` | The archive of the commit in `tools.json`. No commit request |
| `roc install --git codeberg:o/r@<ref>`, `roc install codeberg:o/r@<sha>` | The compiler `git-codeberg-<sha8>` |
| `roc default --git codeberg:o/r@<ref>` | The newest build of that host, repository and ref. No request |
| `roc list` | `SOURCE` is `codeberg:o/r@<ref>`. `--json` has the URL, as today |
| Any of them with `--offline` | Exit 15 when the commit must be found (R-DI12) |

## 2. Requests

A build has 2 requests to the host: the commit, then the archive. An installed commit has 1.

| Request | github.com (no change) | Forgejo host |
| --- | --- | --- |
| Commit of a ref | `<api>/repos/<o>/<r>/commits/<ref>`, `Accept: application/vnd.github.sha` | `<host api>/repos/<o>/<r>/commits?sha=<ref>&limit=1&stat=false&verification=false&files=false` |
| Source | `<api>/repos/<o>/<r>/tarball/<sha>` | `<host api>/repos/<o>/<r>/archive/<sha>.tar.gz` |
| Token | `GITHUB_TOKEN`, `GH_TOKEN`, `gh` | None in this slice; since 353f the token of that host, for the commit request only. A GitHub token never goes to another host |
| `TALON_GITHUB_API` | Used | Not used |
| Curl | `--retry 2` | `--user-agent tln/<version>`, no second try (`Download.command`, 353b) |
| Limits | R-DI13 | Wait file, R-HO12 to R-HO16 |

The ref is encoded with `Registry.encode`, so `feat/ui` is `feat%2Fui`, and `#`, `&`, `%` and `+` cannot change the request.

### Commit answer (`GitRef.commit_of`)

| Answer | Result |
| --- | --- |
| 200, a JSON array, `sha` of the first item has 40 or 64 lower case hex digits | That commit |
| The same, but the typed ref is a whole sha (40 or 64) and it is another one | Exit 15, T5 |
| 200, any other JSON (`[]`, no `sha`, another length) | Exit 15, T5 |
| 404, 409, 422 | Exit 2, `no commit <ref> in codeberg:o/r` |
| 429, 403 with a limit, 503 with `Retry-After` | Exit 15, wait file (R-HO14) |
| Not JSON | Exit 15, wait file, 10 minutes (R-HO16) |
| Any other status | Exit 15, `codeberg.org answered <status> for <url>` |

A short sha is not compared with the answer: `20261015` can be a tag.

### Steps for the archive (tools and compilers)

| # | Step |
| --- | --- |
| 1 | `HostApi.waits!`: the host waits: exit 15, no download |
| 2 | Curl, as today |
| 3 | `clock!`. After a download with no failure: one `read_files!` of the archive |
| 4 | `HostApi.download_stop`. A stop: the wait file, the scratch dir is deleted, exit 15, no `tar` |
| 5 | `sha256` (compilers), `tar`, and all later steps as today |

The order of the calls is in `calls.log` of `hosts/t23-tool-git`, `hosts/r1-roc-git` and `hosts/ho14-git-limit`.

### What is known

| Question | Answer | From |
| --- | --- | --- |
| Form of `/commits?sha=<branch>&limit=1` | An array, `sha` has 64 digits in a sha256 repository, 3.3 KB, no ETag, `ratelimit` headers | Saved answer of codeberg.org, 2026-12-26 |
| A tag, an annotated tag, a short sha, a whole sha as `sha=` | Forgejo reads the value as git does: all give the commit; an annotated tag gives its commit | Memory. Live read L1 |
| One name for a branch and a tag | git prefers the tag. GitHub also has a rule of its own. Talon takes what the host gives, and `tools.json` has the commit | Memory. Live read L2 |
| The archive URL by commit | `/archive/<sha>.tar.gz` | Memory (353, table 2.1, "n.c."). Live read L3 |
| The top dir of the archive | `<repo>/`. `--strip-components=1` removes it, with each name. An admin can turn the top dir off: then `main.roc` is not found, exit 2 | Memory. L3 |
| An archive that the host makes first | The host holds the connection and makes it. Curl has no limit for the whole download, only 30 s to connect | Memory. L3 |
| Source archives are off | 404: `download of ... failed: 404 (...)`, exit 15 | Memory. No read is possible |
| LFS files | The archive has the pointer files, as on GitHub | Memory. Not tested |
| Submodules | Not in the archive, as on GitHub | Memory. Not tested |
| `..` and links in the archive | The same `tar` command and the same checks as today (R-SE9) | `Toolchain.tar_command`, no change |

## 3. Forms in files

| File | Form |
| --- | --- |
| `tools.json` | `"name":"codeberg:acme/app","source":{"kind":"git","commit":"<40 or 64>","ref":"feat/ui","path":"apps/cli"}`. `format` stays 1. A name with no prefix is on github.com for ever (R-HO2) |
| `.talon.json` of a compiler | `"id":"git-codeberg-3b9f7c1d","repo":"https://codeberg.org/acme/roc","sha":"<40 or 64>","ref":"main"` |
| Dir, `default-roc`, `roc +<id>`, `-Dcompiler-version` | `git-codeberg-3b9f7c1d`. All readers test `git-` only, so they need no change |
| Wait file | `talon/index/<host>/.wait` (353b) |

Two hosts with the same `owner/repo`:

| Kind | Rule |
| --- | --- |
| Tools | 2 tools. The second one needs `--as` (Q762-4). An equal commit is no reuse |
| Compilers | 2 ids, 2 dirs. A host that shows the first 8 digits of a commit of github.com does not get the place of that build |

## 4. Texts (TW24)

| # | Text | Exit |
| --- | --- | --- |
| T1 | `'codeberg:acme/app' has no ref: use codeberg:acme/app@ref` | 2 |
| T2 | `'https://codeberg.org/acme/app' is not a package name. Write codeberg:acme/app.` (the text of 353a, now also for the URL of the page, with an optional `.git` or `/` at its end; each command) | 2 |
| T3 | `--git takes a repository as codeberg:owner/repo, not 'codeberg:acme/app/app'` | 2 |
| T4 | `no commit <ref> in codeberg:acme/app` (the text of today with the name of the host) | 2 |
| T5 | `codeberg.org gave no commit sha for codeberg:acme/app@main at <url>` | 15 |
| T6 | `codeberg:acme/lib has no release with an app bundle. tln does not build from source by itself. Run: tln tool install --git codeberg:acme/lib@1.0.0` | 2 |
| T7 | `codeberg:acme/none has no release with a package. tln does not build from source by itself. Run: tln tool install --git codeberg:acme/none@<branch>` | 2 |

T6 and T7 replace T3 and T4 of 353e. For an app `codeberg:acme/lib/app` the command has the repository `codeberg:acme/lib`. The other lines (`Build roc from ...`, `building ...`, `installed ...`) are those of today with the prefix in the name.

## 5. Functions and stubs

| Function | Contract | Stub in this branch |
| --- | --- | --- |
| `GitRef.Source` | New field `host : Host`. It is not optional: a place that forgets it does not compile | Type, and `Host.github` at each place that makes one |
| `GitRef.build_id : { source, sha } -> Str` | github.com: `git-<sha8>`. Another host: `git-<prefix>-<sha8>` | `sha_id` for each host |
| `ToolUpdate.origin` | `Archive` has `host`, from the name of the tool. A name that is not a repository: the failure of today | `Host.github` |
| `Host` | `is_eq : _`, for the tests that compare sources | Done |

New results with no new signature: `GitRef.read`, `commit_url`, `archive_url`, `repo_url`, `name_text`, `commit_of`, `ToolGit.read`, `GitBuild.newest`, `ToolInstall.no_candidate`, `Manage.ls_report`, `Host.refused_text`.

### Changes for each file (code step)

| File | Change |
| --- | --- |
| `GitRef.roc` | The host in each function above. `api` is for github.com only |
| `HostApi.roc` | A public function for one commit request (`ask!` with `stop`), and the steps 1, 3 and 4 of the archive |
| `ToolGitFlow.roc`, `GitInstall.roc` | The commit and the archive of a Forgejo host. The two copies of the commit request can become one |
| `ToolGit.roc`, `ToolUpdate.roc`, `ToolUpdateFlow.roc` | The host of the source |
| `GitBuild.roc` | A typed sha of 7 to 64 digits |
| `Manage.roc` | `short_repo` of a host of the table |
| `Host.roc`, `Ref.roc` | T2. A name `github.com/o/r` with `--git` keeps its text |
| `ToolInstall.roc` | T6, T7 |
| `TalonUpdateFlow.roc` | Only when the signature of `ToolGitFlow.head!` changes |

## 6. Rule texts (proposal)

The ids R-HO17 to R-HO20 are in the design of 353l, so these are R-HO21 and R-HO22. Change them if 353f has them.

| Rule | Text |
| --- | --- |
| R-HO21 (new) | A git source of a Forgejo host has 2 requests to that host: `GET <api>/repos/<owner>/<repo>/commits?sha=<ref>&limit=1` (the ref is percent-encoded) and `GET <api>/repos/<owner>/<repo>/archive/<sha>.tar.gz`. The commit is the first item, 40 or 64 hex digits. A typed whole sha must be equal to it, else exit code 15. No name, URL or commit of the source goes to a registry or to another host, and no GitHub token goes to the host. R-HO12 to R-HO16 apply to both requests |
| R-HO22 (new) | The id of a compiler that Talon builds from a Forgejo host is `git-<prefix>-<sha8>`. A build of one host never stands for a build of another host |
| R-R1 (add) | On a Forgejo host the id is `git-<prefix>-<sha8>` (R-HO22) |
| R-R3 (add) | For a Forgejo host: R-HO21 |
| R-R5 (add) | "That branch" is the branch of that repository on that host |
| R-R14 (change) | `owner/repo@ref` can have the prefix of a Forgejo host. The URL of the page of a repository is no operand: the text gives the form with the prefix |
| R-T23 (add) | The repository can be on a Forgejo host (R-HO21) |
| R-T24 (add) | The host is the one in the name in `tools.json` |

## 7. Tests

L0: driver `tests/unit/l0-57.roc`, module `GithostsTest.roc` (6 tests, 5 red, 1 guard), and 1 red test in `HosttoolsTest.roc`. L2: 5 new cases, 2 old cases with new expected files. The expected files come from a throwaway implementation in `.tmp/proto353g/`, and each was read. Each mutant below was run on that implementation, and the named test failed. "The code of today" is the red run on the stubs.

| Test | Checks | Mutant |
| --- | --- | --- |
| L0 what the user types | Prefix, sha of 7 to 64 digits, T1 to T3 | The code of today |
| L0 requests and id | URLs, encoding, names, ids | The ref is not encoded. The page URL is on github.com. The id has no host |
| L0 GUARD github.com | The same functions for github.com | Green today, must stay green |
| L0 commit answer | The table of section 2 | Only 40 digits. No check of a whole sha |
| L0 `newest`, `SOURCE` | 2 hosts, 64 digits, a look-alike host | At most 40 digits. The URL as `SOURCE` |
| L0 `origin` | The host of the name, no prefix, a third part | The host is github.com |
| L0 `no_candidate` | T6, T7 | The command has the name of the app |
| `hosts/t23-tool-git` | A ref with `/`, 64 digits, reuse, a sha with no `--git`, the same name on 3 hosts, a registry and `share = true` with no request, no GitHub token | The token goes to the host. No wait check before the archive |
| `hosts/t23-git-refusals` | T1 to T5, `--offline`, a ref with `#` and `&` | The ref is not encoded. No check of a whole sha |
| `hosts/t24-tool-git-update` | `update` of tools of 3 hosts, a name with no prefix, `rebuild` with a path | The host is github.com |
| `hosts/ho14-git-limit` | 429 for the commit and for an archive, a web page as the archive, the next run waits, the scratch dir is deleted | No stop after the archive (tool, compiler). The name drops the prefix |
| `hosts/r1-roc-git` | 3 hosts with the same 8 digits, `list`, `default` | The id has no host. The page URL is on github.com |

Why they are red: `--git` refuses the name, a sha with no `--git` is not a git source, and the pure functions use github.com.

### Old tests that change

| Test | Change | Why |
| --- | --- | --- |
| `registry/hn-other-host-stops`, runs 11 and 12 | Now 1 request to codeberg.org and `no commit main in codeberg:...` | The command works |
| `hosts/t10-tool-refusals` | T6 and T7 | Q764-6 |
| `HosttoolsTest.roc` | The same, and 1 new row | Q764-6 |
| `GitTest`, `ToolSourceTest`, `TalonUpdateTest`, `FormatTest`, `FormatconstTest` | `host: Host.github` in the input or the expected source. No other value changes. They are green | The new field |

GitHub is unchanged when these stay green: `GitTest`, `ToolSourceTest`, `tool/tg1-git`, `tool/tg2-gitstops`, `tool/tu1-update`, `tool/tr1-rebuild`, `tool/tr2-rebuildstops`, `tool/np12-git`, `roc/gi1-install` to `roc/gi5`.

## 8. Questions

| # | Question | Options | Recommendation |
| --- | --- | --- | --- |
| Q764-1 | The commit request | A: `/commits?sha=<ref>&limit=1`: its form is known from a live answer, and a `/` is safe in a query. B: `/git/commits/<ref>`: one object, but a ref with `/` is doubtful in a path, and no answer is saved | A |
| Q764-2 | The id of a compiler of a host | A: `git-<prefix>-<sha8>`. B: `git-<sha8>` for all, and the repository in `.talon.json` is compared: a second build with the same 8 digits needs a failure or another id. C: more digits for all: old ids change | A |
| Q764-3 | A pasted URL of the page | A: exit 2 with the form to write, as `codeberg.org/o/r` (Q757). B: take it as the name. Then each command and each file must take 2 spellings | A. The text is for each command, because the reader of a name is one function. A URL of github.com keeps its text in this slice |
| Q764-4 | A typed whole sha, and the host answers with another commit | A: exit 15. B: build what came | A |
| Q764-5 | No ref: the default branch? | A: exit 2, as for github.com (R-R14). B: ask the host | A |
| Q764-6 | T3 and T4 of 353e ("from a release only") are not true any more | A: T6 and T7. For no release the branch is `<branch>`: the default branch costs one more request. B: leave them | A |
| Q764-7 | `tln x --git codeberg:...` | R-FL14 has `x --git`, but it is `not built yet` for github.com. A: leave it, in a slice for all hosts. B: build it here | A |
| Q764-8 | The text `--git takes a GitHub repository as owner/repo, not 'foo'` for a name with no `/` | A: keep it here: the output for github.com does not change, and 353h changes the list of hosts again. B: `--git takes a repository as owner/repo, or <prefix>:owner/repo ...`: `roc/gi4-operand`, `GitTest` and `ToolSourceTest` change | A |
| Q764-9 | The note of R-R2 (a commit that is a nightly) for a compiler of a host | A: keep it. The list request has no name and no commit of the host. A mirror of `roc-lang/roc` has the same commits, so the note helps. B: no note, 1 request less | A |

## 9. Live reads that are needed (the lead)

Each is one request to codeberg.org, on a small public repository, with a wait between them. None stops the code step. L1 and L3 must be done before the release.

| # | Read | Decides |
| --- | --- | --- |
| L1 | `/commits?sha=<annotated tag>&limit=1`, then the same with a sha of 7 digits | `sha` is the commit, not the id of the tag object |
| L2 | The same with a name that does not exist | 404 (we also take 409 and 422) |
| L3 | `/archive/<sha>.tar.gz` by commit: status, redirect and its host, `tar -tzf` for the top dir | The URL and `--strip-components=1`. Use the sha256 repository of the saved answer: 64 digits are then checked also |
| L4 | 1 build in full: `tln tool install --git codeberg:<owner>/<app>@<branch>` with the new binary | All together |

### Results of the live reads (the lead, 2026-12-27, 6 single requests to codeberg.org, `removewingman/restricted-roc`, a sha256 repository)

| # | Result |
| --- | --- |
| L1 | `sha=v0.3.0` (an annotated tag: the tag list gives another id for the tag object) gives the commit, 64 digits. The first 7 digits of it give the same commit |
| L2 | An unknown ref: 404, `application/json`, body `null` |
| L3 | `<api>/repos/<o>/<r>/archive/<64 digits>.tar.gz`: 200, `application/gzip`, no redirect, top dir `restricted-roc/` (no commit in the name). With no token. The page URL `/<o>/<r>/archive/<sha>.tar.gz` gives a file of the same size |
| L4 | Partly done with the new binary, 2026-12-27: `tool install --git codeberg:removewingman/restricted-roc@v0.3.0 --path test` found the commit, got the archive, unpacked it, and stopped with `has no main.roc in test` (right: no app is there). An unknown ref: `no commit no-such-ref in codeberg:...`. A build to the end needs a repository on such a host with an app and a platform URL; none is known |

## 10. Found in the present code

| Place | What | Proposal |
| --- | --- | --- |
| `GitRef.roc:74` | The ref goes into the URL of github.com with no encoding. `--git o/r@a#b` asks for `a`, and builds it when it exists | A small fix: encode all but `/`. Not here: "github.com does not change" |
| `ToolGit.roc:194` | `--git acme/x/foo@main` asks github.com for `acme/x/foo`: 404, "no commit". For a Forgejo host it is T3 | The same text for github.com, later |
| `GitRef.roc:109` | 2 repositories of github.com with commits that share 8 digits (not forks) share an id. The second install says "already installed", and `roc default --git` does not find it. It is very rare. For 2 forks with one commit, the same install result is by design (R-R1), but `roc default --git fork2@main` fails too | A note in R-R5, or a compare of the repository |
| `ToolInstall.no_candidate` | For an app `acme/lib/app` of github.com the command is `--git acme/lib/app@...`, which cannot work | The repository, as for the hosts |

## 11. Not tested

| What | Why |
| --- | --- |
| Real hosts | Section 9 |
| LFS, submodules, archives that are off, a slow archive | They are as on GitHub, or need a real host |
| `..` and links in an archive | No change of the `tar` command. The tests of R-SE9 apply. `calls.log` fixes the command |
| Two runs at one time to one host | One process has one request at a time (R-HO12). Processes do not wait for each other (353b) |
| An older `tln` with a new `tools.json` | It asks github.com for `codeberg:acme/app` in `tool update` and gets a failure. So the name goes to github.com. The same choice as Q762-10: `format` stays 1 |

## 12. Green run (2026-12-27)

| Step | Result |
| --- | --- |
| `check`, `fmt` | Pass |
| `l0` | 2306 tests passed, 0 failed (`l0-57`: 6 of 6) |
| `l1` | Not run: the version search did not change |
| `l2` | 1382 passed, 0 failed |
| `l3` | 156 passed, 0 failed, 29 skipped |
| `selftest` | 90 passed, 0 failed, 1 skipped |
| `w0` | Pass (31.0 s), alone |

Mutants of the code agent: 10 on a copy, one at a time, with `l0-1`, `l0-3`, `l0-4`, `l0-7`, `l0-49`, `l0-53`, `l0-57` and the L2 groups `hosts/ tool/ roc/ registry/hn` (285 cases).

| Mutant | Stopped by |
| --- | --- |
| The commit request of a Forgejo host is the one of github.com (token, `Accept`, no wait file) | 5 cases of `hosts/`, `registry/hn-other-host-stops` |
| The archive is read after a failed download too | `hosts/ho14-git-limit` |
| No wait file after a stop of the archive | `hosts/ho14-git-limit` |
| `--git github.com/o/r` gets the text with the prefix | `l0-3`, `roc/gi4-operand` |
| `SOURCE` of a URL with more parts | `l0-1` |
| A third part of a name is ignored | `l0-57`, `hosts/t23-git-refusals` |
| The wait file is read before the archive, but a host that waits is not a stop | Not stopped then. Now it has a test |
| `origin`: a name with an unknown prefix (`foo:acme/x`) is on github.com | Not stopped then. Now it has a test |
| A typed whole sha is compared with its letter case | Not stopped then. Now it has a test |
| T2 for a URL with more parts (`https://codeberg.org/o/r/releases`) | Not stopped then. Now it has a test |

The 4 that were not stopped had no test. TalonRegistry added the tests after the review: the case `hosts/ho14-git-rebuild` (a rebuild has no commit request, so only the check before the archive stops it) and 1 row in 3 tests of `GithostsTest.roc` (`origin`, the commit answer, what the user types).

## 13. Readings of the code agent

The contract did not say these things.

| Id | Point | What the code does |
| --- | --- | --- |
| R353g-1 | The place of the shared requests | A new module `GitFetch.roc`: `commit!` and `archive!`. `GitInstall`, `ToolGitFlow`, `ToolUpdateFlow` and `TalonUpdateFlow` use it, so there is one copy of the commit request and one of the archive download. `ToolGitFlow.head!` is gone. `HostApi` got only `commit!` and `download_stopped` (the text of `Fetch.download_stopped`, moved). `GitRef` selects the form of a request, `GitFetch` the way to send it |
| R353g-2 | The host waits before the archive | The text is that of a stopped download: `download of <what> failed: <host> limits requests ... (<url>)` |
| R353g-3 | A typed whole sha in upper case | The compare ignores the letter case (R-R14: upper-case hex is a sha). The host answers in lower case |
| R353g-4 | A name with an unknown prefix in `tools.json` (`foo:acme/x`, from a newer `tln` or written by hand) | The failure "is not owner/repo", with no request. Before, `foo:acme` was an owner on github.com |
| R353g-5 | T3 for a compiler (`roc install --git codeberg:acme/roc/x@main`) | The text of today, "is not a package name ...", exit 2: `Ref.parse` refuses a third part in the scope `Roc` first. T3 is for `tool install` |
| R353g-6 | A third part and a sha with no `--git` (`tool install codeberg:acme/app/x@dd03c09e`) | Not a git source: the release code reads it, as before |
| R353g-7 | T2: which URLs | `https://` only, exactly an owner and a repository. The host name has no letter case, as in Q757. A longer URL keeps its text. A value in `talon.toml` gets T2 too, in place of "unknown prefix 'https:'" |
| R353g-8 | Characters of the owner and the repository in the request | They are not encoded and not checked, as for github.com. `codeberg:acme/app#x` asks for `acme/app`, whose answer is an object and not a list, so exit 15 and no build (from reading, not tested). The release list checks them (`Ident.safe_part`) |
| R353g-9 | Rules that also changed | Design R-HO1 (T2), R-SE12 (the trust is TLS to the host), R-T10, and T3 and T4 of 353e |
