# 353h `--git` with the program `git`

Phase: P1. Status: code done, 2026-12-27 (section 13). Contract, red tests and Q765-1 to Q765-9 (each the recommendation) accepted by TalonRegistry under the standing approval of the user for issue 2, 2026-12-27. Base: 99ddc7d8a (353a to 353e and 353g are in it). Questions: Q765-1 to Q765-9 (section 9).

Source: `docs/slices/353-more-hosts.md` (row 353h and the text after the table), 353b (request rules), 353g (`--git` on the Forgejo hosts), 353l (names of sourcehut). No request to a real host was made. The texts and the request counts of git are measured: git 2.53.0 and a local server (`git http-backend` on 127.0.0.1). "(M)" marks what is from memory.

"Git host": a host of the kind `Git`: git.sr.ht, tangled.org, and each host that is not in the host table.

## 1. Scope

| In | Out |
| --- | --- |
| `tool install --git <name>@<ref>` with `--path`, `tool install <name>@<sha>`, `tool update`, `tool rebuild` | Private repositories, login, SSH |
| `roc install --git`, `roc install <name>@<sha>`, `roc default --git`, `roc list` | A platform from source |
| `<name>`: `sourcehut:~user/repo`, `tangled:user.example/repo`, `git.example.org/path/repo` | A release list of a Git host (353l for sourcehut) |
| | GitLab (353j), Radicle and Fossil (refused), Git LFS files (the archive has the pointer text), submodules |

github.com and the Forgejo hosts do not change: no process of git, the same requests, the same output.

### What happens today

| Place | Today |
| --- | --- |
| `GitRef.repo_of` | `--git git.example.org/a/b@main`: `--git takes a GitHub repository as owner/repo, not '...'` |
| `Host.roc` | `sourcehut:` and `tangled:` are unknown prefixes (exit 2) |
| `ToolUpdate.origin` | A git tool with such a name: "is not owner/repo, so the source archive is not known". No command writes such an entry |

### Names

| Typed | Result |
| --- | --- |
| `sourcehut:~user/repo` | git.sr.ht. `~` in the middle of a word needs no quotes in `bash` and `dash` (353l) |
| `sourcehut:user/repo` | Exit 2: `... Write sourcehut:~user/repo.` (the text of 353l) |
| `tangled:user.example/repo` | tangled.org. The handle has no `@` |
| `tangled:@user.example/repo` | Exit 2: `... Write tangled:user.example/repo.` |
| `git.sr.ht/~u/r`, `https://tangled.org/u.example/r` | Exit 2 with the form that has the prefix, as for each table host (R-HO1, Q764-3) |
| `git.example.org/a/b/c` | The path has 1 part or more. The last part is the repository and the default tool key |
| `Git.Example.org/...`, a port, a user name, `..`, `//`, `%`, `?`, a part that starts with `-` | Exit 2 |
| `gitlab.com/...`, `chiselapp.com/...` | Exit 2: `--git does not take a repository of <host>` (Q765-5) |
| `rad:...` | Exit 2: unknown prefix, as today |

The 2 new rows of the host table have the kind `Git`. 353l changes the kind of the sourcehut row and nothing in its name.

### Behavior for each command

| Command | Result | Processes with network |
| --- | --- | --- |
| `tool install --git`, `roc install --git`, new commit | Commit, source, `tar`, build, record | `ls-remote`, `fetch` |
| The same, commit installed | "is installed", no build (R-T26, R-R6) | `ls-remote` |
| A typed whole sha (40 or 64 digits, any letter case) | It is the commit. `--git` is not necessary | `fetch` (none when it is installed) |
| `tool update` | The commit of the ref now. The same: up to date. A tool with a sha: pinned | `ls-remote`, and `fetch` for a new commit. Pinned: none |
| `tool rebuild` | The commit in `tools.json` | `fetch` |
| `roc default --git` | The newest installed build of that URL | none |
| `roc list` | `SOURCE` is the prefix form for sourcehut and Tangled, and the URL for another host, as today | none |
| `tool install sourcehut:~u/r` (no `--git`), `tln add sourcehut:~u/r` | Exit 2 before a request: no release list is read | none |

## 2. The processes of git

`GitFetch` starts each one with `Fx.probes!` (pool 1): it has a working dir, an environment, a time limit that kills the process tree, no stdin, and the whole stdout and stderr. No new `Fx` field. No shell.

| Step | Arguments after `git` | Limit | Requests |
| --- | --- | --- | --- |
| `Refs` | `-c protocol.version=2 -c credential.helper= ls-remote <url> refs/tags/<ref> refs/tags/<ref>^{} refs/heads/<ref>` | 120 s | 2 |
| `Init` | `init --quiet --bare --template= [--object-format=sha256]` | 600 s | 0 |
| `Fetch` | `-c protocol.version=2 -c credential.helper= -c fetch.fsckObjects=true -c gc.auto=0 -c maintenance.auto=false fetch --quiet --depth=1 --no-tags --no-recurse-submodules <url> <sha>` | 1800 s | 2 |
| `Commit` | `rev-parse --verify --quiet FETCH_HEAD^{commit}` | 600 s | 0 |
| `Archive` | `-c core.autocrlf=false -c core.eol=lf archive --format=tar.gz --prefix=src/ --output=<dest> <sha>` | 600 s | 0 |

`<url>` is `https://<host>/<path>`, with no `.git`. The bare repository is `<dest>.git` in the scratch dir. The caller deletes the scratch dir after a success and after a failure (R-CC2). The steps after the archive (sha256, `tar --strip-components=1`, build) do not change.

**`ls-remote` is a step before the 4 decided steps.** Reasons (Q765-1):

| | `fetch <ref>` first | `ls-remote` first (recommended) |
| --- | --- | --- |
| Commit is installed, `tool update` with no change | 3 requests and the whole tree | 2 small requests, no tree (R-T26, R-R6) |
| New commit | 3 requests | 4 requests |
| sha256 repository | Fails: `mismatched algorithms: client sha1; server sha256` | Works: the sha has 64 digits, so `init` gets the format |
| The branch moves between 2 steps | - | No effect: the fetch asks for the sha |
| `rebuild`, whole sha | Another path | The same path without `Refs` |

### Options: why

| Option | Without it |
| --- | --- |
| `protocol.version=2` | An old git uses version 0: the server sends all refs, and refuses a sha that is not a head |
| `credential.helper=` | A helper that is built in (Apple's git (M)) can give a password |
| `fetch.fsckObjects=true` | A tree with `..`, `.git`, or 2 entries with one name arrives |
| `gc.auto=0`, `maintenance.auto=false` | A process can stay in the background after the end |
| `--no-tags`, `--no-recurse-submodules` | More requests, also to other hosts |
| `--template=` | The hooks of a template dir |
| `--output`, `--prefix=src/` | Bytes on stdout; no top dir for `--strip-components=1` |
| `core.autocrlf=false`, `core.eol=lf` | CRLF in text files on Windows |

### Environment

The variables are added to the environment of `tln`: `Fx` cannot remove one.

| Variable | Value | Why |
| --- | --- | --- |
| `GIT_DIR` | the bare repository; for `Refs` a path that does not exist | git reads no repository of the working dir |
| `HOME`, `XDG_CONFIG_HOME` | as `GIT_DIR` | **git reads `~/.netrc` through curl: with the real home, it sent the user's password after a 401 (measured)**. Also `~/.gitconfig` |
| `GIT_CONFIG_NOSYSTEM`, `GIT_ATTR_NOSYSTEM` | `1` | `/etc/gitconfig`, `/etc/gitattributes` |
| `GIT_CONFIG_GLOBAL` | a file that does not exist | A value of the user wins over `HOME`. Not `/dev/null`: Windows |
| `GIT_CONFIG_COUNT`, `GIT_CONFIG_PARAMETERS` | `0`, empty | `url.<x>.insteadOf` in the environment sends the request to another host (measured) |
| `GIT_ALTERNATE_OBJECT_DIRECTORIES` | empty | Objects of another repository |
| `GIT_ALLOW_PROTOCOL` | `https` | No `http`, `ssh`, `file`, `ext`, also for a redirect |
| `GIT_TERMINAL_PROMPT`, `GIT_ASKPASS`, `SSH_ASKPASS` | `0`, empty, empty | No question, no window |
| `LC_ALL` | `C` | The texts of section 4 are English |

`GIT_SSL_NO_VERIFY` turns the TLS check off when it is set, also when it is empty (M). `GIT_WORK_TREE`, `GIT_OBJECT_DIRECTORY` and `GIT_COMMON_DIR` break `init`, also when they are empty (measured). No value repairs them, so a set one stops the command: exit 18, "Unset it".

What stays from the user: `https_proxy`, `no_proxy`, `SSL_CERT_FILE`, `GIT_SSL_CAINFO`, `GIT_TRACE*`. A proxy and a company certificate must work, as for curl.

### The ref

| Case | Result |
| --- | --- |
| Branch, tag | The commit from `ls-remote`. Full names are asked: the pattern `main` also gives `refs/heads/feat/main` |
| Annotated tag | The `^{}` line: the commit, not the tag object |
| A branch and a tag with one name | The tag, as `git fetch` does |
| `HEAD`, `refs/...` | Asked as typed |
| 40 or 64 hex digits | The commit, in lower case. A server can refuse a commit that is not a head: exit 2 (section 4). The sha of an annotated tag or of a file: exit 2, `... is not a commit of ...` |
| Short sha | Asked as a name first (a tag can be `20261015`). No match: exit 2, and the text asks for the whole sha |
| Starts with `-` or `+`, or is not a ref for `git check-ref-format` | Exit 2 before a process |

### Polite rules (R-HO12 to R-HO16)

| Rule | Here |
| --- | --- |
| One at a time, no second try | One process at a time. git itself does not try again |
| Wait file | `HostApi.waits!` before `Refs` and before `Fetch`. One file for each host: `talon/index/<host>/.wait` |
| 403, 429, 503 | 60 s. git does not print `Retry-After` (Q765-3) |
| A web page in place of the answer | 10 minutes, as 353b |
| User agent | That of git (`git/<version>`), not `tln/<version>` (Q765-4) |

## 3. Forms in files

| File | Value |
| --- | --- |
| `tools.json` | `name`: `sourcehut:~u/r`, `tangled:u.example/r`, `git.example.org/a/b/c`. `source`: `{"kind":"git","commit":"<40 or 64>","ref":"<as typed>"}` |
| `.talon.json` of a compiler | `repo`: `https://<host>/<path>`, `sha`, `ref` |
| Id of a compiler | `git-sourcehut-<sha8>`, `git-tangled-<sha8>`, `git-<host>-<sha8>` for a host with no prefix: `git-git.example.org-3b9f7c1d` (Q765-6) |
| `talon/index/<host>/.wait` | As 353b |

A tln of today that reads such a `tools.json` stops only for that tool, with "is not owner/repo, so the source archive is not known".

## 4. Failures and texts (TW24)

Only lines of git itself (`fatal: `, `error: `) are read. A line of the server starts with `remote: ` and is never shown. A text of git that tln shows has no control character (C0, DEL, C1) and at most 200 bytes.

| Cause | Line of git | Exit | Text |
| --- | --- | --- | --- |
| No git | the process did not start | 18 | `tln needs the program git for <host>, and it is not on PATH. Install git and run the command again.` |
| Variable | - | 18 | `<NAME> is set, and it changes what git does. Unset it and run the command again.` |
| No repository, or it needs a login | `repository '...' not found`, `could not read Username ...` | 2 | `no repository <name> (or it is private)` |
| No such ref | empty output | 2 | `no commit <ref> in <name>` |
| Short sha | empty output | 2 | `no branch or tag <ref> in <name>. For a commit of <host>, write the whole sha (40 digits).` |
| No such commit, or the server does not give it | `upload-pack: not our ref`, `unadvertised object` | 2 | `<host> does not give the commit <sha> of <name>: it is not there, or the server gives only the commits of a branch or a tag` |
| Not a commit | - | 2 | `<sha> is not a commit of <name>` |
| Bad ref | - | 2 | `'<ref>' is not the name of a branch or a tag` |
| Limit | `returned error: 429` (403, 503), also in `error: RPC failed; HTTP 429` | 15 | `cannot read <url>: <host> limits requests. tln sends it no request until <time>` |
| Bot page | `not valid: is this a git repository?` | 15 | `cannot read <url>: <host> sent a web page in place of data (...)` |
| Another status | `returned error: 500` | 15 | `<host> answered 500 for <url>` |
| No network, DNS, TLS, a redirect to `http` | `unable to access '...': <why>` | 15 | `cannot read <url>: <why>` |
| Time limit | - | 15 | `cannot read <url>: git did not end in 120 s` |
| Any other, also an option that an old git does not know | the first `fatal:` or `error:` line | 15 (`Refs`, `Fetch`), else the internal code | `git fetch failed for <name>: <line>` |
| No release list | - | 2 | `tln does not read the releases of <host>. It can build an app from source: tln tool install --git <name>@<branch>` |

git cannot tell a private repository from one that is not there when the server answers 404 or 401, so they have one text (it is the text of github.com).

### Git version, Windows

| Topic | Answer |
| --- | --- |
| Oldest git | About 2.18 (`protocol.version=2`), 2.29 for a sha256 repository (M). An older git ignores a `-c` key that it does not know (M). An unknown option gives the last-but-one row. No version check: one more process for each run |
| Windows | Git for Windows, the same options. `GIT_CONFIG_GLOBAL` is a missing file, not `/dev/null`. Not run (section 12) |

### What the repository can do

| In the tree | Result |
| --- | --- |
| `export-ignore`, `export-subst` in `.gitattributes` | `git archive` applies them. The archives of GitHub and Forgejo do the same (M), so a repository gives one source everywhere |
| `filter=x` | Nothing runs: no configuration defines `x` (tested in L3) |
| `..`, `.git`, 2 entries with one name | `fetch` refuses (tested for `..`) |
| A symbolic link that points out of the tree | It arrives as a link. No present check after `tar` stops it (section 11) |

## 5. Test hook

`TALON_GIT_BASE=http://127.0.0.1:<port>` (R-EV33), in the way of `TALON_GITHUB_API`: the URL is `<base>/<host>/<path>` and `GIT_ALLOW_PROTOCOL` is `http`. Any other value (another host, a path, a user part, `https`, `file`) is exit 2, so the variable cannot send a name to another computer or turn TLS off for one. `GitFetch` reads it, for a Git host only.

## 6. Functions and stubs

| Function | Stub now |
| --- | --- |
| `Host.kind`: the tag `Git` | In the type. The 2 rows of the table are not there |
| `Host.source_of : Str -> Try({ host, owner, repo }, [NoRepo, Refused(Str)])` | The names of today |
| `GitRef.checked : Source -> Try(Source, Fail)` | Always `Ok` |
| `GitProgram` (new, pure): `base`, `url`, `check_env`, `env`, `refs_args`, `init_args`, `fetch_args`, `commit_args`, `archive_args`, `spec`, `whole_sha`, `head_of`, `why`, `stop_of`, `failure`, `no_ref`, `clean` | Wrong values |
| `HostApi.no_list` | A wrong text |

### Changes for each file (code step)

| File | Change |
| --- | --- |
| `Host.roc` | 2 table rows, `source_of`, the missing `~` in `refused`, the page URL of a Git host |
| `Ref.roc` | `tangled:@user/repo`: the first `@` starts the selector, so the parser makes the text |
| `GitRef.roc` | `repo_of` with `Host.source_of`; an empty owner gives no `//`; `read` calls `checked` |
| `GitFetch.roc` | `commit!` and `archive!` have a path for the kind `Git`. `archive!` gets the source and the sha |
| `GitInstall.roc`, `ToolGitFlow.roc`, `ToolUpdateFlow.roc`, `TalonUpdateFlow.roc` | No check for curl for a Git host; the new argument of `archive!` |
| `ToolGit.roc`, `ToolUpdate.roc` | `checked`; `origin` with `Host.source_of` |
| `HostApi.roc`, `Index.roc`, `AuditReport.roc`, `Init.roc` | The kind `Git`: no list, no index (`direct_kind` stays `Fixed`), the same notes as a Forgejo host |

`Net.Settings` does not change (`NetTest` compares the whole record). A header URL on git.sr.ht stays "fixed: git.sr.ht has no index without a registry" in `update`, `upgrade` and `outdated`: tried with copies of the 3 cases `hosts/ho4-*-direct`.

## 7. Rule texts (proposal)

| Id | Text |
| --- | --- |
| R-HO1, R-HO3 | Add the prefixes `sourcehut` (git.sr.ht) and `tangled` (tangled.org) |
| R-HO22 | Add: for a host with no prefix the id is `git-<host>-<sha8>` |
| R-HO24 | A git source can be on git.sr.ht, tangled.org or a host that is not in the host table (`<host>/<path>`). Talon gets it with the program `git`, over HTTPS. No name, URL or commit of it goes to a registry or to another host, and no token goes to the host. The host can redirect git to its own storage server (Tangled does); Talon itself sends nothing there. Talon reads no release list of such a host. |
| R-HO25 | Each process of git has the fixed options and the fixed environment of this slice: no configuration, credential, prompt, hook, filter, submodule or checkout. A variable that breaks this and that Talon cannot undo stops the command (exit 18). No program `git`: exit 18, for these hosts only. |
| R-HO26 | `ls-remote` gives the commit of a ref (a tag wins over a branch). A typed whole sha is the commit. `fetch --depth=1` asks for the sha, and `FETCH_HEAD^{commit}` must be equal to it. A short sha is refused. |
| R-HO27, R-EV33 | `TALON_GIT_BASE` (tests only): section 5. |
| R-HO28 | The failures of git: section 4. A text of a server is never shown with control characters. 403, 429 and 503 stop the requests to the host for 60 s, a web page for 10 minutes. |
| R-SE12 | Add: for a Git host the trust is TLS to the host, and git checks each object against the sha. |

## 8. Tests

| Layer | Test | Checks |
| --- | --- | --- |
| L0 | `tests/unit/l0-58.roc` (`GitprogramTest`, 16 tests) | Names, refs, URL, id, hook, variables, arguments, commit of a ref, reasons, wait, texts, `Host.outside`, `Host.outside_url` |
| L0 | `HostTest` (changed rows) | The 2 prefixes |
| L2 | `hosts/t23-git-program` | Install, install again, whole sha, update to a sha256 commit, rebuild. Runs 6 to 8: install, update and rebuild of an app with no `roc:` pin. `calls.log` has each argument and variable, and no request to the registry |
| L2 | `hosts/r1-git-program` | Compiler: id, list, default, no curl on the computer |
| L2 | `hosts/ho28-git-program-stops` | 17 ways to stop. Runs 16 and 17: `rebuild` with a `commit` that is not a whole sha |
| L2 | `hosts/au1-git-tool-not-sent` | `audit`: the hash of a `[tools]` URL on git.sr.ht or tangled.org is not in the query, and the output names the tool as not checked. It was red at first (found in the review); the code now gives the reason `tln audit does not read the releases of <host>` for such a URL |
| L3 | `tools/ti5-git-program` | The real git, `tar` and `Fx` against `tests/tools/githttp.py`. A hostile `~/.gitconfig`, `~/.netrc` and `GIT_CONFIG_COUNT`. `git.log` counts the requests |

### Mutants (in a copy of the tree, with a throwaway implementation)

| Mutant | Dies in |
| --- | --- |
| `HOME` of the user stays | L2, L3 (the hostile files) |
| `GIT_CONFIG_COUNT` stays | L2, L3 |
| No empty `credential.helper` | L0, L2 |
| `fsckObjects=false` | L2, L3 (`..`) |
| The branch wins over the tag | L0, L2, L3 |
| No `--object-format=sha256` | L0, L2, L3 |
| C1 control characters stay | L0 |
| The test hook takes any `http://` value | L0, L2 |
| No wait check before a process | L2, L3 |
| No wait file after a stop | L2, L3 |
| `FETCH_HEAD` is not compared with the sha | L2 |
| A ref can start with `-` | L0 |

### Old tests that change

| Test | Change |
| --- | --- |
| `HostTest` | `sourcehut:acme/x` and `tangled:acme/x` were unknown prefixes; the list of the prefixes |
| `ToolSourceTest` | `--git git.example.com/a/b@main` was a failure and is now a source |
| `registry/hn-other-host-stops` | The list of the prefixes in 2 lines of `stderr` |

Tests that prove that nothing else changes. github.com: `GitTest`, `ToolSourceTest`, `tool/tg1-git`, `tool/tg2-gitstops`, `tool/tu1-update`, `tool/tr1-rebuild`, `tool/tr2-rebuildstops`, `roc/gi1-install` to `roc/gi5`, `tools/ti3-tool-git`. Forgejo: `GithostsTest`, `hosts/t23-tool-git`, `hosts/t23-git-refusals`, `hosts/t24-tool-git-update`, `hosts/ho14-git-*`, `hosts/r1-roc-git`.

## 9. Questions

| Id | Question | Options | Recommendation |
| --- | --- | --- | --- |
| Q765-1 | How does tln find the commit? The decided list has no `ls-remote` | (a) `ls-remote`, then `fetch <sha>`. (b) `fetch <ref>` always, as decided | (a): section 2. Less traffic for a tool that did not change, and sha256 repositories work |
| Q765-2 | Are sourcehut and Tangled in the host table now? | (a) Yes, kind `Git`. (b) Only as `host/path` until 353l | (a): with (b) the name in `tools.json` changes later |
| Q765-3 | Does 403 make a wait of 60 s? | (a) 403, 429, 503. (b) 429 and 503 only | (a): bot walls answer 403. A private repository also can, then the text is not exact |
| Q765-4 | The user agent | (a) That of git. (b) `tln/<version>` with `http.userAgent` | (a): some bot walls let `git/` pass (M), and the host sees what the program is. R-HO15 gets this exception |
| Q765-5 | `gitlab.com/...` and `chiselapp.com/...` as `host/path` | (a) Refuse. (b) Take gitlab.com with git now | (a): 353j gives GitLab a prefix, and a table host has no `host/path` name. Fossil is not git |
| Q765-6 | The id of a compiler of a host with no prefix | (a) `git-<host>-<sha8>`. (b) `git-<sha8>` | (a): (b) can be the build of another repository (R-HO22) |
| Q765-7 | A host with a port | (a) Refuse. (b) Take `host:port/path` | (a) now: `:` starts a path after a prefix in this grammar. 353k can add it |
| Q765-8 | A variable such as `GIT_SSL_NO_VERIFY` is set | (a) Stop with exit 18. (b) A new `Fx` way to remove it | (a): no new `Fx`, and the user sees why |
| Q765-9 | Does `roc list` show `git.example.org/a/b@main` in place of the URL? | (a) The URL, as today (353g tests it). (b) The typed form | (a) in this slice |

## 10. Live reads that are needed (the lead)

One at a time, with a pause. `<sha>` is a commit that is not the head of a branch. The git options of section 2 are not necessary for the reads.

| # | Command | To learn |
| --- | --- | --- |
| 1 | `git ls-remote https://git.sr.ht/~<u>/<r> refs/heads/<b>` | No bot page, no redirect |
| 2 | `git init -q --bare x && git -C x fetch --depth=1 https://git.sr.ht/~<u>/<r> <sha>` | Does the server give a commit that is not a head? |
| 3 | `git ls-remote https://tangled.org/<handle>/<r> refs/heads/<b>` | The same; a redirect to a "knot" server on another host? |
| 4 | As 2, with the URL of 3 | As 2 |
| 5 | `git ls-remote https://tangled.org/@<handle>/<r> refs/heads/<b>` | Only if 3 fails: is the `@` necessary? |
| 6 | After the code step: one `tln tool install --git` for each host | The whole flow |

Results, 2026-12-27, git 2.53.0 with the options of section 2 (`sourcehut:~jwoudenberg/roc`, `tangled:tangled.org/core`):

| # | Result |
| --- | --- |
| 1 | The commit. No bot page, no redirect |
| 2 | Exit 0: the server gives a commit that is not a head. `fsckObjects` passes |
| 3 | The commit. git prints `warning: redirecting to https://knot1.tangled.sh/did:plc:.../`: a repository of Tangled is on a "knot" server |
| 4 | Exit 0: a commit that is not a head, from the "knot" server. `fsckObjects` passes |
| 5 | Not necessary |
| 6 | With the real binary, in an empty home with a hostile `~/.gitconfig` (`insteadOf`). `sourcehut:~jwoudenberg/roc@no-such-ref`: `no commit`, exit 2. `sourcehut:~jwoudenberg/roc@main` and `tangled:tangled.org/core@master`: fetched and unpacked, then exit 2, because the repository has no `main.roc` at its top. No temp dir stays. Not done: a full build of an app from such a host (no such app is known) |

git follows the redirect of Tangled (HTTPS only), as curl does for GitHub. So R-HO24 says: "The host can redirect git to its own storage server (Tangled does); Talon itself sends nothing there." The line `warning:` is not a failure and is never shown. The wait file stays that of `tangled.org`.

## 11. Found in the present code

| Place | Problem |
| --- | --- |
| `ToolGitFlow.fetch_and_read!`, `GitInstall.fetch!` | A `main.roc`, or a dir of `--path`, that is a symbolic link out of the source tree is read and built (all hosts). The compiler reads such files as well. The content can go into the binary, not to a server. A check needs its own slice |
| `Ref.roc` | `--git https://git.example.org/a/b@main` gives "unknown prefix 'https:'". A better text: `Write git.example.org/a/b.` Not in this slice |
| `GitRef.commit_url` | The ref is not percent-encoded in the github.com URL (known from 353g) |
| `GitRef.build_id` | 2 repositories of one host with the same 8 digits share an id (known from 353g). For a host with no prefix it is the same |
| `HostApi.waits!` | The wait file is for the exact host name. A Tangled "knot" host has no own file |

## 12. Not tested

| What | Why |
| --- | --- |
| A real host | The lead (section 10) |
| TLS, a redirect to `http`, `GIT_ALLOW_PROTOCOL=https` with a real git in the suite | No HTTPS server in L3. The value is fixed in L2. In the lab: `transport 'http' not allowed`, no request |
| `GIT_SSL_NO_VERIFY` turns TLS checks off | From memory of the source of git |
| Windows, macOS, an old git | No computer here. The L3 case has the tag `linux-x64`, as `ti3-tool-git` |
| The time limits | `probes!` has its own tests |
| Symbolic links in the tree | Section 11 |

## 13. Code step (2026-12-27)

Final run on the final code: `check`, `fmt`, `l0`, `l2`, `l3`, `selftest` and `w0` pass. The tests are not changed (sha256 list).

### New mutants (`l0-58` and the L2 cases `git-program`, `tool-git`, `audit`)

| Mutant | Dies in |
| --- | --- |
| `rev-parse` has no fixed environment | L2 |
| The text after `remote error: ` is read as a reason of git | L0, L2 |
| The check for curl also for a Git host | L2 |
| `GIT_ALLOW_PROTOCOL` has `http` and `https` | L0, L2 |
| The bare repository is not in the scratch dir | L2 |
| `rebuild` does not check that the commit in `tools.json` is a whole sha | L2 (`hosts/ho28-git-program-stops`, runs 16 and 17) |
| `ToolFlow.log_base` gives the registry for a `host/path` tool | L2 (`hosts/t23-git-program`, run 7). `tool install --git` and `tool rebuild` do not use the registry of the facts |
| `audit` sends the hash of a `[tools]` URL on git.sr.ht or tangled.org | L2 (`hosts/au1-git-tool-not-sent`) |

### Differences from the contract

| Place | Difference |
| --- | --- |
| Rule id | `R-EV33` in place of `R-EV31` (353f uses R-EV31 and R-EV32). No test names it |
| Section 4, "No release list" | Only for `sourcehut:` and `tangled:`. `tool install <host>/<path>` with no `--git` keeps its text `is not an owner/repo name`, because `tool/ti2-refusals` fixes it |
| `ls-remote` with an answer that is not a sha | New text: `<host> gave no commit sha for <name>@<ref> at <url>`, exit 15 |
| git fails with no `fatal:` or `error:` line | New text: `git <command> failed for <name>: it gave no reason` |
| A commit in `tools.json` that is not a whole sha | New stop, exit 19: `'<text>' is not the whole sha of a commit of <name>` |
| `Authentication failed for ...` | The same text as `could not read Username` |
| `Host.outside`, `Host.outside_url` (new) | No hash of a `host/path` tool, or of a tool URL on git.sr.ht or tangled.org, goes to a registry |
| `Login.hosts` (new) | The hosts that take a token. A Git host is not in it |
| `Host.is_host` | A Git host is not in it: a header URL there is compared as text, as before |
