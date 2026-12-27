# 353b Polite transport

Phase: P1. Status: done. The tests and the 10 recommendations of section 6 are accepted by TalonRegistry under the standing approval of the user for issue 2 (2026-12-27, Design Q758). Base: 9a6185de1. Test agent: this file, the tests, the stubs.

Source: `docs/slices/353-more-hosts.md` sections 8, 9 (row 353b) and 12. No request to a code host or to the registry was made: all network in the tests is fake.

"Forgejo host" here: a host of the table of `Host.roc` with the kind `Forgejo` (codeberg.org, git.pub.solar, codefloe.com).

## 1. Scope

| In | Out |
| --- | --- |
| `cli/lib/HostApi.roc` (new): the release list of a Forgejo host, its cache, the stop answers, the wait file | A command that calls `HostApi.releases!` (353c), and a test hook for its URL |
| Downloads from a Forgejo host (`Download.roc`, `Fetch.roc`). **This changes a command of today**: `tln install` with such a release URL in a header | Tokens and `tln login` (353f). In 353b a Forgejo host gets no token |
| `Clock.parse_http` | GitHub, the registry, ziglang.org: no change |

## 2. Rules (in the design since the code step: CLI 7.3, R-DA3, R-DA5)

| Id | Text | Change from 353 |
| --- | --- | --- |
| R-HO9 | A token goes only in the auth header of an HTTPS request whose URL starts with the API base of its host. A `next` link on another base stops the command with exit code 15, and nothing is written. Talon follows no redirect with a token. A download never has a token | None. GitHub has it (slice 355). `HostApi` uses the same `Github.on_base` |
| R-HO12 | In one process: one request at a time for each Forgejo host, downloads included. Different hosts can work at the same time. GitHub and hosts that are not in the table keep 8 downloads (R-DA5) | "In one process" (Q8) |
| R-HO13 | A page with an `ETag` is read again after 60 s with `If-None-Match`. A page with no `ETag` is used for 10 minutes, then read again in full | None |
| R-HO14 | A limit is: 429, 403 with `Retry-After` or with no requests left, or 503 with `Retry-After`. Talon stops with exit code 15 and names the time. It keeps the time in `talon/index/<host>/.wait`: the latest time of the answer, 60 s when it has no usable time, at most 1 hour. Until then this file stops each request of each `tln` to that host. A page that is still young, and `--offline`, need no request and do not read the file. No automatic second try, and no `--retry` for `curl` on these hosts | 503 (Q5), the cap (Q3), no `tln login` in the text (Q1) |
| R-HO15 | `User-Agent: tln/<version>` on each API request and on each download from a Forgejo host. No name of a user, a project or a machine. Never the text of a browser | Downloads: Forgejo hosts only (Q10) |
| R-HO16 | An API answer that is not JSON, and is not a limit, a redirect, a 304 or a 5xx, is a bot check or a login page. Talon stops with exit code 15 and waits 10 minutes, as R-HO14. Nothing of it goes in the cache. A download whose file is text that starts with `<` gives the same, not `integrity` | Redirect and 5xx are out (Q5) |

## 3. `HostApi.stop`: the first row that matches

| # | Answer | Result |
| --- | --- | --- |
| 1 | 429 | Limit |
| 2 | 403 with `Retry-After`, `x-ratelimit-remaining: 0`, or an item with `r=0` in `ratelimit` | Limit |
| 3 | 503 with `Retry-After` | Limit |
| 4 | 3xx or another 5xx | No stop. The usual failure text (or the cached page for 304) |
| 5 | The body is not JSON | Page, 600 s |
| 6 | Other | No stop |

Time of a limit: the latest of `Retry-After` (seconds or a date), `t` of each `ratelimit` item with `r=0`, and `x-ratelimit-reset` when `x-ratelimit-remaining` is 0. None of them after now: 60 s. More than 3600 s: 3600 s.

Wait file: `until <seconds since the epoch>`, then `why limit` or `why page`. Not a wait: no number, a time that is over, or a time more than 3600 s from now.

## 4. Flows

`HostApi.releases!` is `Github.releases!` with these changes:

| Step | Change |
| --- | --- |
| First URL | `<api>/repos/<owner>/<repo>/releases?limit=50` |
| Before each request (also page 2) | `read_files!` of the wait file, then `clock!`. A wait that holds: exit 15, no request |
| Request | `User-Agent`, and `If-None-Match` when there is an ETag. No other header |
| After a stop answer | `write_atomic!` of the wait file only. Pages that were read before it are not written |

Downloads in `Fetch.packages!`:

| Step | What |
| --- | --- |
| Rounds | `Download.rounds`. Each round is one `spawn_all!`. The n-th URL of a Forgejo host is in round n; all other URLs are in round 1 |
| Before a round with a Forgejo host | One `read_files!` of the wait files of its hosts, then `clock!`. An item of a host that waits does not start |
| After it | `clock!`, one `read_files!` of the archives of its Forgejo hosts that arrived, and one `write_atomic!` of wait files when there is a stop |
| All rounds done | One `spawn_all!` of `roc unbundle`, as today |

With no Forgejo URL the calls are those of today.

## 5. Texts (TW24, for approval)

| Case | Exit | Text |
| --- | --- | --- |
| Limit, first time and each later time | 15 | `codeberg.org limits requests. tln sends it no request until 2026-10-15T12:01:00Z` |
| Bot check or login page, the same | 15 | `codeberg.org sent a web page in place of data (a bot check or a login page). tln does not solve it, and sends it no request until 2026-10-15T12:10:00Z` |
| Download | 15 | `download of codeberg:acme/x 1.0.0 failed: <one of the 2 texts> (<url>)` |
| Next page on another host | 15 | `codeberg.org gave a next page outside https://codeberg.org/api/v1 (host <host>) for <url>` |
| Other status (a 401 body is never printed) | 15 | `codefloe.com answered 401 for <url>` |
| 404 | 2 | `no repository codeberg:acme/gone (or it is private)` |
| Bad name | 2 | `'codeberg:../x' is not a codeberg.org repository name` |
| No answer | 15 | The text of today: `cannot reach <url>: no answer in 20 s. Use --offline to work with the cached index.` |

## 6. Questions

The tests follow the recommendation of each question.

| Id | Question | Recommendation |
| --- | --- | --- |
| Q353b-1 | R-HO14 and R-HO16 name `tln login <host>`, which does not exist before 353f | Leave it out now. 353f adds `. Or run: tln login codeberg` |
| Q353b-2 | A wait file with bad content, or with a time far in the future (another clock, an edit) | No wait. The next answer of the host writes a good file. `tln cache clean` also removes it |
| Q353b-3 | A host says `Retry-After: 86400` | Wait at most 1 hour, then ask one time again. The other choice is to obey the full time; then a wrong header blocks the host for a day |
| Q353b-4 | `Retry-After` as an HTTP date | Read the one form that RFC 9110 lets a server send. Others: 60 s |
| Q353b-5 | 5xx and redirects with a web page. A proxy sends HTML for 502; a renamed repository gives 301 with HTML | Not a bot check: the usual failure, no wait. 503 with `Retry-After` is a limit. A bot check that comes as 503 with no `Retry-After` then gets no wait |
| Q353b-6 | A download gives only a status with `curl`, and none with `wget` | `curl` 429: 60 s. 403 and each `wget` failure: the text of today and no wait, because 403 can also mean a private file |
| Q353b-7 | A Forgejo host that is not in the table (Talon cannot know what it is) | As today: 8 downloads, `--retry 2` |
| Q353b-8 | Two `tln` at once | The wait file has no lock: temp and rename, the last one wins (as R-CC11). A shorter wait can replace a longer one. "One at a time" holds in one process only. The other choice is a lock for each host, held during downloads |
| Q353b-9 | An owner can have the name `wait`, and the first design had `talon/index/<host>` + `/wait` as the file: a dir and a file with one name | The file is `.wait`: an owner cannot start with `.`. The tests have it |
| Q353b-10 | `User-Agent` on downloads from GitHub, its CDN and ziglang.org. Today `tln` sends it on each GitHub API and registry request, and not on `curl`/`wget` downloads and the ziglang.org index | Forgejo hosts only. All downloads would change the GitHub command line, R-DA3, and hundreds of expected files |

The time is the real clock (`Fx.clock!`), not `TALON_NOW`, as for the age of a page (Q639). R-DA3 ("no header") needs the exception of R-HO15.

## 7. Tests

| File | What | Rules |
| --- | --- | --- |
| `tests/unit/HostapiTest.roc` (driver `l0-50`) | 10 `expect`: `stop` (30 rows), HTTP date, wait file, `plan`, URL and paths, texts, `download_stop`, `rounds`, the Forgejo command line, and 1 GUARD | R-HO12 to R-HO16, R-SE18, R-DA3 |
| `hosts/ho9-list` | 10 runs: 2 pages, the 10 minutes, `--offline`, 304, foreign next, bad name, 404, 301, 401 with a token in the body, no answer | R-HO9, R-HO12 to R-HO16, R-DI2, R-DI12, R-DI13 |
| `hosts/ho14-wait` | 429 on page 2, the next run, a wait that is over, a young page, `--offline`, an old page | R-HO14 |
| `hosts/ho16-bot-page` | A web page with 200, the next run | R-HO16 |
| `fetch/ho12-downloads` | 2 rounds, GitHub at the same time, `curl` and `wget` | R-HO12, R-HO14, R-HO15 |
| `fetch/ho14-download-stop` | 429, the next run, a web page as the archive | R-HO14, R-HO16 |

GUARD: a look-alike host (`codeberg.org.example.com`), a host outside the table and a loopback host keep the command line of today. It goes red when the code compares the host with `contains` or `starts_with`.

`hosts/` uses the new entry `hostapi` (`tests/commands/L2HostApi.roc`), because no command calls the module yet.

## 8. Red run

| Step | Result |
| --- | --- |
| `check`, `fmt` | Pass |
| `l0-50` | 9 failed (`todo: slice 353b`; the command line `expect` shows `--retry 2` and no `--user-agent`), 1 passed (the GUARD) |
| L2, all cases | 1321 passed, 5 failed: the 5 new cases. The 3 of `hosts/` stop at the stub. The 2 of `fetch/` show the downloads of today |

The tests can become green: a throwaway implementation (not in the slice) passed `l0-50` and all 1326 L2 cases, so no expected file of an old case changes. The expected files come from it, and each one was read against sections 2 to 5.

## 9. Green run (2026-12-27)

| Step | Result |
| --- | --- |
| `check`, `fmt` | Pass |
| `l0` | 53 drivers, 2264 tests passed, 0 failed (`l0-50`: 10 of 10) |
| `l2` | 1326 passed, 0 failed |
| `l3` | 156 passed, 0 failed, 29 skipped (they need the real roc, the network or a Worker build) |
| `selftest` | 90 passed, 0 failed, 1 skipped (it needs a Worker build) |

Shared with `Github.roc`: `on_base`, `repo_dir`, `page_files`, `cached_page!`, `page_answer`, `plan_within`, `older`, and the 2 failure texts with the name of the host.

## 10. Readings of the code agent

The slice did not say these things, and no test checks them. Accepted in the review of TalonRegistry, 2026-12-27.

| Id | Point | What the code does |
| --- | --- | --- |
| R353b-1 | The progress display (R-DA13, R-DA14) of a download list with 2 or more rounds | Each round is one wait: its own display and its own final line |
| R353b-2 | The wait file cannot be written | The command gives the text of the stop, not `cannot write <path>`. The next request is then not stopped |
