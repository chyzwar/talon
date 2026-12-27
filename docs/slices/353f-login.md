# 353f `tln login`, `tln logout`, `hosts.json`

Phase: P1. Status: accepted by TalonRegistry under the standing approval of the user for issue 2, 2026-12-27 (all recommendations of section 9, the texts of section 8). Decision row: Q763. Base: 24e672530 (slices 353a to 353e). Merged with 99ddc7d8a (slice 353g, `--git` on the hosts), 2026-12-27: `GitFetch.commit!` is the one place of the commit request, and it uses the token selector and the 401 text of this slice. Test agent: this file, the tests, the stubs. The code agent does not edit the tests (TW18).

Source: `docs/slices/353-more-hosts.md` section 5 (Q353-3 A, Q353-4 A) and Q353b-1. No request to a code host or a registry was made, and no real token was read. All token values in the tests are invented and start with `test-token-`, except values such as `abc`.

"The hosts" here: the 4 hosts of the table of `cli/lib/Host.roc`. "Forgejo host": codeberg.org, git.pub.solar, codefloe.com.

## 1. Scope

| In | Out |
| --- | --- |
| `tln login`, `tln login <host>`, `--token-stdin`, `tln logout <host>` | `tln share login` (no change) |
| `hosts.json`: read, write, `setup --check`, `tool remove talon` | The keyring of the system, files of other tools (`glab`, `berg`) |
| The token sources of the 4 hosts (R-HO7), for each API request that exists today | Private repositories (Q353-4 A). A token lifts API limits only |
| The text of a 401, and the login hint in the text of a limit (R-HO14) | Tools of other hosts (353e) |

## 2. Today

| Place | What it does |
| --- | --- |
| `cli/lib/Net.roc:38` | `GITHUB_TOKEN`, then `GH_TOKEN`. With `TALON_GITHUB_API`: no token (`Test`) |
| `cli/lib/Github.roc:419` `ask_gh!` | `gh auth token`, when no variable has a token |
| `Github.roc:486`, `GitInstall.roc:127`, `ToolGitFlow.roc:56`, `ToolFlow.roc:409`, `PrivacyGuard.roc:125`, `PublishFlow.roc:172` | 6 copies of the same `match` on the source of the GitHub token. Each one must use `hosts.json` (case `lg8`) |
| `cli/lib/HostApi.roc:299` | A request to a Forgejo host has no token |
| `cli/lib/Github.roc:366` | A hint from raw.githubusercontent.com has no token. This stays |
| `cli/lib/ShareFlow.roc` `write_via_temp!` | `share.json`: the content first, then `chmod 0600`. `hosts.json` must not do that |
| `GITHUB_SERVER_URL` | Not read. A Forgejo Actions job sends its own `GITHUB_TOKEN` to api.github.com (R-HO10 repairs this) |

## 3. Rules (proposed text)

| Id | Text |
| --- | --- |
| R-HO7 | The token of a Forgejo host: `TALON_TOKEN_CODEBERG`, `TALON_TOKEN_PUBSOLAR` or `TALON_TOKEN_CODEFLOE`, then `hosts.json`. The token of github.com: `GITHUB_TOKEN`, `GH_TOKEN`, `hosts.json`, `gh auth token`. An empty variable is not set. A later source is not read when an earlier one has a token. With `TALON_GITHUB_API`, no token of github.com is read or sent (R-EV19). Talon reads no file of another tool |
| R-HO8 | `hosts.json` is in the data dir: `{"format":1,"hosts":{"codeberg.org":{"token":"..."}}}`. Mode 0600. Talon makes an empty temp file, gives it the mode, writes the content, and renames it. It changes the file under its lock and reads it again in the lock (R-CC6). Members and hosts that Talon does not know stay. A file that does not parse or has a newer format stops the command that needs it with exit code 19, and is never written over. `tln tool remove talon` deletes it, `tln setup --check` reads it. Windows: the rights of the owner only, by the same call |
| R-HO9 | (353b) Also: no token goes to a registry, a hint of raw.githubusercontent.com, a download, a redirect or a `next` URL that is not on the API base |
| R-HO10 | When `GITHUB_SERVER_URL` is set and is not exactly `https://github.com`, Talon does not use `GITHUB_TOKEN`. `GH_TOKEN` is still used |
| R-HO11 | No output, error, `--json`, log, file name or process argument has a token. A token is 1 or more characters from `!` to `~`; one line end after it is dropped. Another text is refused with exit code 2 before the request, from each source. A 401 to a request with a token stops with exit code 15 and names the source. There is no second try with no token, and the body of a 401 is never printed |
| R-HO23 (new) | `tln login <host>` reads the token with no echo, or from stdin with `--token-stdin`. It sends one request to check it, and stores it only after a good answer. With no terminal and no `--token-stdin`: exit code 2, no request. `--token-stdin` with a terminal as stdin: exit code 2. On Windows `--token-stdin` has no terminal check, because Talon cannot see there that stdin is a terminal (R-HF1) |
| R-HO14 | Add: when the reason is a limit and the API request had no token, the text ends with `. Or run: tln login <prefix>` |
| R-SH11 | Add a row: no first-run question before `tln login` and `tln logout` |
| R-EV | New rows: the 3 `TALON_TOKEN_*` variables, and `GITHUB_SERVER_URL` (read only for R-HO10) |

R-HO23 is new in this contract. The headers of the tests name R-HO7 and R-HO11 for its parts, because the id is not in the design yet.

## 4. Commands

### 4.1 `tln login <host>`

`<host>` is a prefix or a host name of the table. The case of the letters does not matter. The first row that stops ends the command.

| # | Step | Stop |
| --- | --- | --- |
| 1 | More than one operand, or a word that is no host | exit 2. The text does not have the word: it can be a token |
| 2 | `env_all!`. `TALON_GITHUB_API` and github.com | exit 2 |
| 3 | `--offline` | exit 15 |
| 4 | `read_files!` of `hosts.json` | exit 19, before the token is typed |
| 5 | Forgejo host: the wait file of 353b, then `clock!` | A wait `page`: exit 15. A wait `limit` does not stop (Q763-2) |
| 6 | The token. `--token-stdin`: `tty!`, then `read_stdin!`. Else interactive mode is needed: 2 lines on stderr, then `ask_secret!` | stdin is a terminal with `--token-stdin`: exit 2, but not on Windows, where `tty!` cannot answer (R-HF1, R353f-1). No terminal, or `--json`: exit 2. Ctrl-C, Ctrl-D: exit 13 |
| 7 | The text of the token (R-HO11) | exit 2 |
| 8 | One `http_get!` (section 6) | exit 15, nothing is stored |
| 9 | `lock!`, `read_files!`, `write_secret!`, `unlock!` | the failures of a write |
| 10 | `delete!` of the wait file, only when step 5 found a wait | |

A second login replaces the token of the host.

### 4.2 `tln login`

One line for each host of the table, in the order of the table: the source of its token. No request, no write; `--offline` is good. For github.com it asks `gh` only when no earlier source has a token.

### 4.3 `tln logout <host>`

| State | What |
| --- | --- |
| A token is stored | Lock, read again, write with no entry of the host, unlock. The last entry leaves `"hosts":{}`. Exit 0 |
| No token is stored | No lock, no write. Exit 0 |
| A variable has a token | A third line says that this token is still used |

No request, so the token stays valid at the host: the text gives the page to delete it.

### 4.4 `--json` data

| Command | `data` |
| --- | --- |
| `login` | `{"hosts":[{"host":"codeberg.org","prefix":"codeberg","source":"stored","stored":true}]}`. `source`: `none`, `stored`, `gh` or the name of a variable |
| `login <host>` | `{"host":"codeberg.org","stored":true,"source":"stored"}`. `source` is the one that the next request uses |
| `logout <host>` | `{"host":"codeberg.org","removed":true}` |

## 5. `hosts.json` and the sources

| Host | 1 | 2 | 3 | 4 |
| --- | --- | --- | --- | --- |
| github.com | `GITHUB_TOKEN` (not with R-HO10) | `GH_TOKEN` | `hosts.json` | `gh auth token` |
| codeberg.org | `TALON_TOKEN_CODEBERG` | `hosts.json` | | |
| git.pub.solar | `TALON_TOKEN_PUBSOLAR` | `hosts.json` | | |
| codefloe.com | `TALON_TOKEN_CODEFLOE` | `hosts.json` | | |

The file is one line and one line end. `calls.log` fixes when it is read:

| Request | `read_files!` of `hosts.json` |
| --- | --- |
| Forgejo host | One for each request, before the read of the wait file, only when no variable has a token |
| GitHub release list | One for a command, at the first request, only when no variable has a token |
| The 5 other GitHub places | One for each place, the same condition |

With no data dir (`HOME` is not set) there is no stored token; this does not stop a command that worked before.

With no `hosts.json`, the order for GitHub is that of today. Old cases that prove it, with no change: `index/di-list-flow`, `index/rg3-token-sources`, `NetTest`, and each case with `fx/programs` = `gh`.

## 6. The request that checks a token

| Host | Request | Good | Refused | Other |
| --- | --- | --- | --- | --- |
| Forgejo | `GET <api>/user` | 200, or 403 in JSON | 401 | not stored |
| github.com | `GET https://api.github.com/rate_limit` | 200 | 401 | not stored |

A stop of 353b (`HostApi.stop`) is looked at before this table and writes the wait file. A 3xx is not followed.

| Fact | State |
| --- | --- |
| Codeberg: a wrong token at `/user` gives 401 in JSON, and the text has the token | Checked live (353 section 12) |
| Forgejo: a token with only `read:repository` gets 403 at `/user` (the route needs `read:user`) | Checked live on codeberg.org by the lead, 2026-12-27: 403, `application/json`, `token does not have at least one of required scope(s): [read:user]`. git.pub.solar and codefloe.com also run Forgejo; not checked, no account there |
| GitHub: `/rate_limit` needs no scope and does not use up the limit; a bad token gives 401 | From the documents |

## 7. Effects

| Effect | Contract |
| --- | --- |
| `ask_secret! : Str => Try(Str, [Stopped, NoTerminal])` | Prompt on stderr, no echo. Enter ends, Backspace takes off one character, Ctrl-C, Ctrl-D and the end of the input give `Stopped`. The echo is as before when it returns. `NoTerminal`: nothing was read |
| `read_stdin! : () => Try(Str, [TooLong, Failed(Str)])` | All of stdin, line ends kept. More than 4096 bytes, or not UTF-8: `TooLong` |
| `write_secret! : { path, content } => Try({}, [NotFound, Denied, Other(Str)])` | Parent dirs, empty temp file, mode 0600, content, rename. A failure deletes the temp file |

basic-cli 0.28.1 has the parts: `Tty.enable_raw_mode!`, `Tty.disable_raw_mode!` and `Path.set_permissions!` with `OwnerOnly`.

| The echo comes back | |
| --- | --- |
| Enter, Ctrl-C, Ctrl-D at the prompt | Yes: in raw mode Ctrl-C is a byte, and `tln` turns the mode off |
| A crash, SIGINT, SIGTERM, SIGHUP, SIGQUIT | Yes: the platform restores the terminal |
| SIGKILL, SIGSTOP | No. No program can do it. `stty sane` repairs the terminal |

`cli/fxprobe.roc` has a call for each effect (L3).

The fake (`tests/commands/FakeFx.roc`): `fx/answers` gives the text of `ask_secret!`, `fx/stdin` that of `read_stdin!`. `calls.log` never has a value. It has the source:

| Header line in `calls.log` | The value came from |
| --- | --- |
| `<token from GITHUB_TOKEN>` (each variable) | A variable |
| `<token of codeberg.org from hosts.json>` | The store, and the entry of this host |
| `<token from gh>` | `gh auth token` |
| `<token that was typed>` | The prompt or stdin |

`tests/commands/run.sh` fails a case when `test-token-` is in stdout, stderr, `calls.log`, a file name, or a file that is not `talon/hosts.json`. A `read_files!` of a `hosts.json` that does not exist is not in `calls.log` (Q763-12).

## 8. Texts (TW24, for approval)

`<h>` is a host name, `<p>` a prefix, `<V>` a variable.

| Case | Exit | Text |
| --- | --- | --- |
| Before the prompt (stderr) | | `Make a token at <page>`, then `It needs the scope read:repository only, and access to public repositories only.` (Forgejo) or `It needs no scope.` (github.com) |
| Prompt | | `Token for <h> (it does not show): ` |
| Stored | 0 | `The token of <h> is stored in <path>` |
| Stored, but hidden | 0 | second line: `<V> is set, so tln uses that token and not the stored one` |
| List | 0 | `<h>  none`, `stored`, `gh` or `<V>`; then ` (the stored token is not used)` or ` (TALON_GITHUB_API is set)` |
| Removed | 0 | `The token of <h> is removed from this computer`, then `It stays valid at <h> until you delete it there: <page>` |
| Nothing to remove | 0 | `No token of <h> is stored` |
| Logout, a variable is set | 0 | last line: `<V> is set, so tln still uses that token` |
| No terminal | 2 | `tln login <p> needs a terminal to ask for the token. Or pass --token-stdin, and give the token on stdin` |
| `--token-stdin` at a terminal | 2 | `stdin is a terminal, so the token would show. Leave out --token-stdin, and tln login <p> asks for the token` |
| `--token-stdin`, no host | 2 | `--token-stdin needs a host: tln login <host> --token-stdin` |
| Unknown host | 2 | `the host is not one that tln knows. The hosts are github, codeberg, pubsolar, codefloe` |
| 2 operands | 2 | `tln login takes one host at most. A token is never a word of the command: use the prompt or --token-stdin` |
| `logout`, no host | 2 | `tln logout takes one host: tln logout <host>` |
| `TALON_GITHUB_API` | 2 | `TALON_GITHUB_API is set, so tln reads and sends no token of github.com` |
| Empty token | 2 | `<what> is empty` |
| Bad token | 2 | `<what> has a space, a line end or another character that no token has` |
| `<what>` | | `the token`, `the token in <V>`, `the token of <h> in <path>` |
| Ctrl-C | 13 | `stopped at the prompt. No token was stored` |
| `--offline` | 15 | `tln login needs the network, and --offline is set` |
| Refused at login | 15 | `<h> refused the token. No token was stored` |
| Other answer at login | 15 | the text of today for the answer, then `. No token was stored`. No answer: `cannot reach <url>: no answer in 20 s. No token was stored` |
| 401 later, variable | 15 | `<h> refused the token from <V>. Set another token, or unset <V>` |
| 401 later, store | 15 | `<h> refused the token from hosts.json. Run: tln login <p>, or tln logout <p>` |
| 401 later, `gh` | 15 | `github.com refused the token from gh auth token. Run: gh auth login` |
| Limit, no token | 15 | the text of 353b, then `. Or run: tln login <p>` |

`<page>`: `https://github.com/settings/tokens` or `https://<h>/user/settings/applications`.

Help rows (after `share`): `login     Store a token of a code host, or list the token sources` and `logout    Remove the stored token of a code host`. The flag `--token-stdin` is the last one of the fixed order. The full texts are in `help/hp1-command-help`.

## 9. Questions

The tests follow the recommendation of each question.

| Id | Question | Options | Recommendation |
| --- | --- | --- | --- |
| Q763-1 | Which request checks a token? | (a) Section 6: `/user`, and a 403 in JSON is good. (b) Forgejo `/repos/search?limit=1`: it can answer 200 with no use of the token. (c) No check | (a), with the live check of section 6 |
| Q763-2 | Login while the host waits (353b), or is down | (a) A `limit` wait: 1 request, because the limit was for requests with no token; a good answer deletes the wait file. A `page` wait stops. Down, 5xx, 3xx, a limit, a web page: not stored. (b) Each wait stops. (c) Store with no check | (a). With (b), a person who follows the hint `tln login codeberg` gets the same limit text again |
| Q763-3 | Where is the hint `Or run: tln login <p>`? | (a) Only a limit of an API request that had no token. (b) Also downloads and web pages. (c) Also the GitHub limit text | (a). A token does not help a download or a bot check. The GitHub text of today stays; it can get the hint later |
| Q763-4 | Which characters can a token have? | (a) `!` to `~`. (b) Letters, digits, `_`, `-` only | (a). It stops header injection and refuses no real token. It applies to variables too, so a `GITHUB_TOKEN` with a space now gives exit 2 and not a bad request |
| Q763-5 | A bad or newer `hosts.json` | (a) Exit 19 for a command that needs it, never written over. (b) A warning, then no token | (a). R-TF3, as other files. A variable is the way around it |
| Q763-6 | Loose permissions of `hosts.json` | (a) Not checked at a read; the next write gives 0600. (b) Refuse, as `ssh`. (c) Repair at each read | (a) |
| Q763-7 | The first-run share question before `tln login` | (a) Skip it for `login` and `logout`. (b) Ask | (a). With (b), a token that a person pastes at once becomes the answer of that question, and it shows |
| Q763-8 | `GH_TOKEN` in a Forgejo Actions job | (a) Still used: no Forgejo job sets it. (b) Left out, as `GITHUB_TOKEN` | (a). GitHub Enterprise Server (`GITHUB_SERVER_URL` is its URL) also loses `GITHUB_TOKEN`: this is right, the token is not one of github.com |
| Q763-9 | The compare of `GITHUB_SERVER_URL` | (a) Exact text `https://github.com`. (b) Accept a `/` at the end and upper case | (a). A wrong "no" costs only a limit |
| Q763-10 | `--token-stdin` when stdin is a terminal | (a) Exit 2. (b) Read it, with the echo | (a) |
| Q763-11 | `logout` with nothing stored | (a) Exit 0. (b) Exit 2 | (a). A script can run it twice |
| Q763-12 | `calls.log` and a `hosts.json` that does not exist | (a) The fake leaves this one read out. (b) About 450 old `calls.log` files get a line | (a). A read of a file that exists is in the log |

## 10. Tests

L0 `tests/unit/LoginTest.roc`, driver `tests/unit/l0-55.roc`: 5 `expect`. L2 `tests/commands/cases/login/`: 12 cases. L3: 4 cases.

"Run" in the last column: the mutant was run on the throwaway implementation, and the test went red.

| Test | What | Rules | Mutant |
| --- | --- | --- | --- |
| `LoginTest` 1 | `plan`: the variables | R-HO7, R-HO10 | `GITHUB_SERVER_URL` with `starts_with`. Run |
| `LoginTest` 2 | `check_token` | R-HO11 | Accept byte 32 or 127 |
| `LoginTest` 3 | `host_of` | R-HO7, R-HO11 | The word in the text |
| `LoginTest` 4, 5 | The form of `hosts.json`, the refusals | R-HO8 | Unknown members are lost |
| `lg1-login` | A person: login, replace, list, logout, Ctrl-C, hidden token | R-HO8, R-HO11, R-CC6 | No second read in the lock. Run |
| `lg2-refused-input` | No terminal, bad tokens, `--json`, `--offline` | R-HO11 | The unknown host shows the word. Run |
| `lg2-windows-stdin` (after the merge) | Windows: `--token-stdin` has no terminal check; a 401 with no body in the text | R-HO23, R-HF1, R-HO11 | |
| `lg3-host-says-no` | The answers of the host, the waits | R-HO11, R-HO14, R-HO16 | 500 is good; the wait file stays; the `page` wait does not stop. All 3 run |
| `lg4-sources` | Which source, for which host | R-HO7, R-HO9, R-HO10 | The token of codefloe.com for a host with none; `gh` before `hosts.json`. Both run |
| `lg5-old-file` | Bad, newer and unknown content | R-HO8, R-TF2, R-TF3 | No check of a stored token. Run |
| `lg6-own-host-only` | Registry, download, `next`, redirect | R-HO9 | `next` is checked with the host as a prefix (`codeberg.org.evil.example`). Run |
| `lg6-hints` | Hints | R-HO9, R-DI9 | A token to raw.githubusercontent.com. Run |
| `lg7-token-refused` | 401 and the limit text, Forgejo | R-HO11, R-HO14 | No check of a variable. Run |
| `lg7-gh-refused` | 401, github.com | R-HO11 | `gh` before `hosts.json`. Run |
| `lg8-github-sites` | The 6 GitHub places | R-HO7, R-HO11 | One place asks `gh` only |
| `lg9-git-on-host` (after the merge) | `--git` on codeberg.org: the commit request has the token, the archive has none; a 401 names `hosts.json` or the variable | R-HO7, R-HO9, R-HO11, R-HO21 | The archive with the token; no `net` in `HostApi.commit!`. Section 14 |
| `hosts/ho14-git-limit`, `hosts/ho14-git-rebuild` (353g, changed) | The login hint in the text of a limit of the commit request, not of a download | R-HO14 | No `net` in `HostApi.commit!`. Section 14 |
| L3 `fx/ws1-real-fx-write-secret` | The real mode with umask 000, and the mode of the temp file before the content (a file size limit of 0 stops the first write) | R-HO8 | The mode after the content. Run |
| L3 `fx/as1-real-fx-ask-secret` | A pseudo terminal with the echo on: nothing shows, and the echo is on after Enter, Ctrl-C and Ctrl-D | R-HO11 | No raw mode. Run |
| L3 `fx/as2-real-fx-read-stdin` | Line ends, 4096 and 4097 bytes, not UTF-8 | R-HO11 | |
| L3 `login/lo1-hosts-json` | The mode 0644 becomes 0600; 3 `tln logout` at the same time lose no change | R-HO8, R-CC6 | No second read in the lock. Run |

A mutant that `as1` does not find: `ask_secret!` does not turn the raw mode off after Ctrl-C. The platform restores the terminal at the end of the process, so the person sees no difference.

### Old tests that change

| Test | Why |
| --- | --- |
| `HelpTest`, `help/hp1-command-help`, `help/sy14-synonym-help`, L3 `help/q7-help`, `help/q7-no-command` | The 2 commands and the flag |
| `hosts/ho14-limit-in-update`, `hosts/ho14-limit-registry` | The login hint (Q353b-1) |
| `hosts/ho14-tool-limit` (353e, changed by the lead after the merge) | The login hint: 4 lines |
| `setup/sc8-check-json-ok` | `hosts.json` in `setup --check` |
| `TalonRemoveTest`, `tool/rm1` to `rm8` | `hosts.json` is deleted with the data. `rm8-login-files` has such a file now |
| `RootsTest` | The path of `Item.HostsJson` |
| `NetTest` | Compares the 5 fields of today one by one, so the code step can add a field to `Net.Settings` |

`SetupTest` does not change: a new field of `Setup.CheckFacts` must be optional.

## 11. Stubs

| File | Stub |
| --- | --- |
| `cli/lib/Login.roc`, `cli/lib/HostsJson.roc` | The types and the functions that the tests call; `crash "todo: slice 353f"`. The code step adds more |
| `cli/lib/Fx.roc` | The 3 effects, complete |
| `cli/RealFx.roc` | The 3 effects crash |
| `cli/lib/Item.roc`, `cli/lib/Roots.roc` | `HostsJson`; its path is the text `todo: slice 353f` |
| `cli/fxprobe.roc` | The 3 calls, complete |

## 12. Red run

| Step | Result |
| --- | --- |
| `check`, `fmt`, `selftest` | Pass |
| `l0` | 11 failed: `LoginTest` 5 (stub), `HelpTest` 4, `RootsTest` 1, `TalonRemoveTest` 1 |
| `l2` | 1355 passed, 23 failed: the 10 new cases (`unknown command 'login'`, no token in the request, or the 401 text of today) and the 13 old cases of section 10 |
| `l3` | 154 passed, 6 failed, 29 skipped: the 3 `fx/` cases (stub), `login/lo1`, `help/q7-help`, `help/q7-no-command` |

The tests can become green: a throwaway implementation passed `l0`, all 1378 L2 cases and all 160 L3 cases that run here. The expected files come from it, and each one was read against sections 4 to 8.

## 13. Not tested

| What | Why |
| --- | --- |
| Windows: the rights of `hosts.json`, the prompt with no echo | No Windows run here. `Path.set_permissions!` and `Tty` have Windows forms in basic-cli; check them by hand |
| macOS: the L3 cases | They use only tools of both systems, but ran on Linux only. The size limit of `ws1` can act in another way there: then this part proves nothing, and the mode of the final file is still checked |
| The scope of a real token of git.pub.solar and codefloe.com | No account there. codeberg.org is checked (section 6) |
| SIGKILL at the prompt | Not possible |
| A good `tln login` with the real network code, in a test | The L3 fake server serves GitHub with `TALON_GITHUB_API`, which turns tokens off. Done by hand by the lead on codeberg.org, 2026-12-27: a false token is refused, a token with `read:repository` only is stored (mode 600), the list says `stored`, `--git` uses it, `logout` removes it |

## 14. Green run

Worktree on 134445ccb with the code of this slice, 2026-12-27, the final code. `sha256sum` of the test files: no change.

| Step | Result |
| --- | --- |
| `check`, `fmt` | Pass |
| `l0`, `l2` | Pass (`l2`: 1387 passed, 0 failed) |
| `l3`, `selftest` | Pass (`l3`: 160 passed, 0 failed, 29 skipped; `selftest`: 90 passed, 0 failed, 1 skipped) |
| `w0` | Pass, alone |

Mutants of the code agent: 16 on a copy, one at a time, with `l0-55`, the L2 groups `login/ hosts/ setup/` (87 cases) or the L3 cases `login/ fx/ws1 fx/as1 fx/as2`. With no mutant all pass.

| Mutant | Stopped by |
| --- | --- |
| `check_token` accepts byte 32 | `LoginTest` 2 |
| `check_token` accepts byte 127 | `LoginTest` 2 |
| The unknown members of `hosts.json` are lost | `LoginTest`, `lg5-old-file` |
| The other members of the object of a host are lost at a new token | `LoginTest` (the L2 app did not build: a warning) |
| `GITHUB_SERVER_URL` with `starts_with` | `LoginTest` 1. L2 does not find it |
| No second read in the lock | `lg1`, `lg2`, `lg3`, `lg5` |
| No check of a 401 in `HostApi.ask!` | `lg7-token-refused` |
| A stored token is not checked | `lg5-old-file` |
| The unknown host shows the word | `LoginTest` 3, `lg2-refused-input` |
| One GitHub place (`PublishFlow`) does not read `hosts.json` | `lg8-github-sites` |
| The body of a 401 is in the text of a login | `lg3-host-says-no` |
| The login hint also with a token | `lg7-token-refused` |
| A token to `raw.githubusercontent.com` | `lg6-hints`, `rg9-no-hint` |
| `write_secret!`: the mode after the content | `fx/ws1-real-fx-write-secret` |
| `HostsJson.token` compares the host with `starts_with` | **Not stopped.** No test has a host such as `codeberg.org.evil.example` in `hosts.json`. The code compares the exact name. A row in `LoginTest` is proposed |
| Raw mode stays on after Ctrl-C and Ctrl-D | **Not stopped**, as section 10 says |

After the merge with 353g (99ddc7d8a), 2026-12-27, the final code. This run replaces the numbers of the table above:

| Step | Result |
| --- | --- |
| `check`, `fmt` | Pass |
| `l0`, `l2` | Pass (`l2`: 1395 passed, 0 failed) |
| `l3`, `selftest` | Pass (`l3`: 160 passed, 0 failed, 29 skipped; `selftest`: 90 passed, 0 failed, 1 skipped) |
| `w0` | Pass, alone |

`LoginTest` now has a check for the survivor `HostsJson.token` with `starts_with` (a longer host name in the file). The mutant was not run again.

| Mutant, with `login/ hosts/` | Stopped by |
| --- | --- |
| The archive request has the token | `login/lg9-git-on-host`, `hosts/ho14-git-limit`, `hosts/r1-roc-git`, `hosts/t23-tool-git`, `hosts/t24-tool-git-update` |
| `HostApi.commit!` with no `net` | `login/lg9-git-on-host`, `hosts/ho14-git-limit`, `hosts/ho14-git-rebuild` |

The input of `lg9-git-on-host` changed: the token of run 3 is in `fx/env`, and runs 1 and 2 have the word `env:TALON_TOKEN_CODEBERG=` (empty). The first form had the token as a word of `fx/commands`, which the runner prints on stdout, and its own check for token texts stopped the case.

## 15. Readings of the code agent

The contract did not say these things.

| Id | Point | What the code does |
| --- | --- | --- |
| R353f-1 | `--token-stdin` on Windows. `RealFx.tty!` always gives `stdin: True` there (R-HF1), so the command always stopped with exit code 2 | Decided by TalonRegistry, 2026-12-27: no terminal check on Windows (`fx.windows!`, asked only when `tty!` says that stdin is a terminal). Test: `login/lg2-windows-stdin` |
| R353f-2 | The place of the 401 check | Before the wait of a host and before the rate limit text: a 401 with a token is always the token, also with a web page as body. At `tln login` the stop of R-HO14 and R-HO16 is first |
| R353f-3 | A 401 or a bad token where a failure is ignored today | The hints (`PickLoop.hints!`) and the note of `GitInstall` stay best effort: no failure. The request for the default branch now stops the command |
| R353f-4 | `tln x` and a refused token | The failure has the kind `Network`, so `tln x` can use the cached build, as for each other failure of the list |
| R353f-5 | The login hint | Only for a limit, not for a bot check. The text of a limit of GitHub does not change |
| R353f-6 | `hosts.json` that exists and cannot be read | Exit code 18, `cannot read <path>`. It is never taken as empty, because the next write would destroy it |
| R353f-7 | `tln login` with no host | Names the sources and does not check the text of a token |
| R353f-8 | A bad token from `gh` | `the token from gh auth token has a space, ...` |
| R353f-9 | stdin of more than 4096 bytes, or not UTF-8 | The text of a token with a bad character, exit code 2. A read error: `cannot read stdin: <why>`, exit code 18 |
| R353f-10 | The write of `hosts.json` fails | `cannot write <path>: <error>`, exit code 18. The temp file is deleted |
| R353f-11 | `HostApi.releases!` with no `net` | `net` is optional, because the test harness `L2HostApi.roc` calls it with no `net`: then no token and no login hint. Each command gives it |
| R353f-12 | The terminal check of `ask_secret!` | `tty!` first, then raw mode: `Tty.enable_raw_mode!` can find a terminal that is not stdin |
| R353f-13 | `tln setup --check` | Reads `hosts.json` with `HostsJson.read`, so a file with no text `token` in a host is a fault too |
| R353f-14 | Rule ids | R-CM29, R-CM30 (commands), R-EV31, R-EV32 (variables) are the next free ids of this tree. Not reserved with the other session |
| R353f-15 | Texts of `--help` | `login`: `[<host>] FLAGS`, `--token-stdin  Read the token from stdin, not from a prompt` |
| R353f-16 | R-HO23 in `scripts/rules.sh` | It has 0 tests by name: the tests name R-HO7 and R-HO11 for its parts (section 3) |
