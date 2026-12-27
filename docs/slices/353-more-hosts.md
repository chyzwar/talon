# 353 More hosts for packages, tools and compilers

Status: design. The user accepted the 6 recommendations of section 10 on 2026-12-26. Section 13 is decided too. Source: GitHub issue 2. No code host was asked for this design (no API call, no clone). The example repository was not read.

Words: "GitHub shape" is the release JSON and the URL form of GitHub. "Host" is a code host (Codeberg), not a machine target.

Marks in the tables: `doc` = read in the official documentation (links in section 2.2). `n.c.` = not confirmed. An `n.c.` cell says what we expect, and a slice must prove it before it uses it.

## 0. Summary

| Item | Recommendation |
| --- | --- |
| Name | `codeberg:owner/repo[/<shown>][@selector]`. No prefix means GitHub. `github:` is allowed when typed, and Talon does not write it |
| Header URL | No change: the full release URL of the host with the hash |
| Index | Each host is its own index. `github.com` comes from the registry (or `direct`). The other hosts always come from their own API |
| First hosts | One Forgejo implementation: Codeberg, git.pub.solar, Codefloe |
| No release files | `--git` builds of tools and compilers, with the program `git` over HTTPS |
| Login | `tln login <host>`, `tln logout <host>`, a file with mode 0600, a token for the API of its own host only |
| Later | GitLab, Forgejo compiler channels, self-hosted instances |
| Refuse now | Radicle, Fossil |

## 1. What exists today

A package on another host works today when a person pastes its URL into the header. roc and `tln install` fetch it and check the hash. Talon does not find new versions of it.

| Place | Rule | What it does for a host that is not GitHub |
| --- | --- | --- |
| `cli/lib/Ref.roc:114` `form_of` | R-SL1, R-SC7 | `codeberg.org/a/b` is `HostPath`. `codeberg:a/b` is read as `Full` with the owner `codeberg:a`: a wrong reading that slice 353a repairs. `git.example.org/x` (2 parts) is `Full` too |
| `cli/lib/Ident.roc:73` `form_name`, `:123` `github_repo` | R-ID3 | No name (`NoName`). Version, series, group and hash work for each host |
| `cli/lib/Ident.roc:132` `same_form` | R-ID2 (slice 317) | Exact text. Only `github.com` ignores the letter case |
| `cli/lib/Index.roc:203` `host_kind`, `:218` `fixed_line` | R-DI11 | `Fixed(host)`: an anchor, `fixed: <host> has no index without a registry` |
| `cli/lib/Vars.roc:261`, `:386`, `:424` | R-DI11, R-SP2 | A `Fixed` variable does not move |
| `cli/lib/PickIndex.roc:78` | R-DI11, R-AD2 | `tln add codeberg.org/a/b`: exit 2, `is not on github.com` |
| `cli/lib/Index.roc:289` `read_assets` | R-DI5 | Builds the URL with the constant `https://github.com/` |
| `cli/lib/Github.roc:21`, `:69`, `:311` | R-DI2 | The list, the cache dir `talon/index/github/`, the pages. GitHub only |
| `cli/lib/Github.roc:52` `hint_ref` | R-DI8 | No `.roc-version` hint |
| `cli/lib/ToolFlow.roc:365` | R-T10 | Exit 2, `reads the releases of GitHub repos only` |
| `cli/lib/GitRef.roc:63`, `:72`, `:111`, `:173`; `cli/lib/ToolGit.roc` `git_source` | R-R1, R-R3, R-T23 | `--git takes a GitHub repository as owner/repo` |
| `cli/lib/ToolsJson.roc:33` | R-T4 | A git source has `commit` and `ref`. The host can only come from the tool name |
| `cli/lib/Channel.roc:360`, `:387`; `cli/lib/Nightlies.roc:783` | R-CH4, R-CH12, R-CV3 | Exit 2. A compiler needs the asset `digest`. CLI 6.6 names the later shapes `forgejo-release` and `gitlab-release` |
| `cli/lib/ToolBinCheck.roc:173` | R-PT20, Q234 | No prebuilt binary, always a source build |
| `cli/lib/PrivacyGuard.roc:30` | R-RG4 | No check. Talon sends no name of another host |
| `cli/lib/ClosureRequest.roc:36` | R-AP16 | The hash of the header URL goes to the registry, no name and no URL |
| `cli/lib/AuditDirect.roc:129`, `cli/lib/MoveCheck.roc`, `cli/lib/Publish.roc` | R-AU1, R-MV2, R-PUB | GitHub only |
| Resolution R-C12 | `min-release-age-exclude` | A release with no name matches no pattern |
| Registry R-PU40, R-SN3, Design Q155, Q706 | | The registry indexes `github.com` only. No short name for another host |
| `cli/lib/Net.roc:26-43` | R-RG3, R-EV3 | Token sources: `GITHUB_TOKEN`, `GH_TOKEN`, `gh auth token`. Talon stores no code host token |

Two facts of the code that help:

- `Fx.http_get!` follows no redirect (`cli/RealFx.roc:247`, basic-cli `max_redirects` is 0). `http_all!` refuses a request with a credential (`cli/RealFx.roc:305`). Downloads carry no header (`cli/lib/Download.roc`, R-DA3).
- The group rule of roc (`roc:src/base/url.zig`) names no host. So the URL of each host is a good group when it has one `X.Y.Z` and ends with the hash.

One weak point of today: `cli/lib/Github.roc:412-471` sends the token to the URL in `Link: rel="next"` with no check of its host. Slice 353b closes this for all hosts (R-HO9).

**There is no "platform from source" in Talon today.** The issue asks to use the "existing functionality for building from source (for platforms and tools)". It exists for tools (R-T23) and compilers (R-R1 to R-R15). For a platform, a person can clone it, build its host files and use a path entry. See Q353-6.

## 2. Host matrix

### 2.1 Table

| | Codeberg, git.pub.solar, Codefloe (Forgejo) | GitLab | sourcehut | Tangled | Radicle | Fossil (chiselapp.com) |
| --- | --- | --- | --- | --- | --- | --- |
| Release files | Yes: releases are in the API scope `repository` (doc F2). `GET /api/v1/repos/{o}/{r}/releases`, GitHub shape (n.c.) | Yes, as links: `GET /projects/:id/releases` (doc G1) | Files on annotated tags, by a web form (doc S1). A list by GraphQL (n.c.) | n.c. | Not in the guide (doc R1) | "Unversioned files", newest version only (doc O1) |
| Tags | Yes (API n.c.) | Yes (doc G1) | Yes (doc S1) | n.c. | The guide does not say | Yes, on check-ins (doc O2) |
| Archive of a commit | Yes, an admin can turn it off (doc F3). `/api/v1/repos/{o}/{r}/archive/{sha}.tar.gz` (n.c.) | `GET /projects/:id/repository/archive.tar.gz?sha=`, also `path=` (doc G3) | Tag tarballs (doc S1), URL n.c. | n.c. | No | `/tarball/`. Bots can get a CAPTCHA (doc O2) |
| Raw file | `/{o}/{r}/raw/tag/{tag}/{path}` (n.c.) | `/repository/files/:path/raw?ref=` (doc G4) | n.c. | n.c. | n.c. | n.c. |
| Auth header | `Authorization: Bearer` or `token` (doc F1) | `PRIVATE-TOKEN:` or `Authorization: Bearer` (doc G5) | `Authorization: Bearer` (doc S2) | n.c. | Node keys, no token (doc R1) | Login and cookie (doc O2) |
| Token scope | `read:repository`. A token "public only" exists (doc F2) | `read_api` (doc G5) | Per service, in the GraphQL schema (doc S2) | n.c. | - | - |
| API with no token | n.c. An admin can require a login (doc F3) | Yes for public projects (archive, doc G3; list n.c.) | n.c. (we expect no) | n.c. | - | - |
| Limits | Not in the docs. Per instance, n.c. | No token: 60 requests an hour for each IP. Free user: 5,000 an hour. Archive: 5 a minute. `Retry-After` on 429, a block is 403 (doc G3, G6) | Query cost 200, 3 s (doc S2). Other limits n.c. | n.c. | - | - |
| Page size | 50 at most by default (doc F3) | n.c. | 25 (doc S2) | n.c. | - | - |
| Asset URL | `https://<host>/{o}/{r}/releases/download/{tag}/{file}` (n.c., same form as GitHub) | `https://gitlab.com/<path>/-/releases/{tag}/downloads/{file}`: a permanent link that redirects to the real place (doc G2) | `https://git.sr.ht/~u/r/refs/download/{tag}/{file}` (n.c.) | n.c. | - | `/uv/{file}` (doc O1) |
| Stable URL | n.c. (as GitHub: the owner can replace a file) | Yes by design (doc G2). The target can be another host | n.c. | n.c. | - | No version history (doc O1) |
| Published file hash | n.c. (we expect none) | None in the doc (doc G1) | n.c. | n.c. | - | n.c. |
| Git over HTTPS | n.c. (we expect yes) | Yes (doc G6) | n.c. (we expect yes) | n.c. (we expect yes) | Needs a local node (doc R1) | No, it is not git |

### 2.2 Documents

| Id | Page |
| --- | --- |
| F1, F2, F3 | `forgejo.org/docs/latest/user/api-usage/`, `.../user/token-scope/`, `.../admin/config-cheat-sheet/` |
| G1, G2 | `docs.gitlab.com/api/releases/`, `docs.gitlab.com/user/project/releases/release_fields/` |
| G3, G4 | `docs.gitlab.com/api/repositories/`, `docs.gitlab.com/api/repository_files/` |
| G5, G6 | `docs.gitlab.com/api/rest/authentication/`, `docs.gitlab.com/user/gitlab_com/rate_limits/` |
| S1, S2 | `man.sr.ht/git.sr.ht/`, `man.sr.ht/graphql.md` |
| R1 | `radicle.dev/guides/user` (redirect from `radicle.xyz`) |
| O1, O2 | `fossil-scm.org/home/doc/trunk/www/unvers.wiki`, `.../antibot.wiki` |
| Not read | `docs.tangled.org` redirects to `tangled.org`, which is a host of the issue: stopped. `man.sr.ht/git.sr.ht/api.md` and a Gitea API page: 404 |

### 2.3 Traps to check in the first slice

| Trap | Effect |
| --- | --- |
| A Forgejo time can have an offset (`+02:00`) in place of `Z` (n.c.) | `cli/lib/Clock.roc:11` `parse_utc` reads only `Z`, and one bad time makes the whole page a `BadPage` |
| A Forgejo release file can be an external link (n.c.) | Its `browser_download_url` is on another host. R-HO5 |
| Forgejo can hold SHA-256 repositories (n.c.) | A commit has 64 hex digits. `cli/lib/GitRef.roc` accepts 40 |
| GitLab `released_at` is set by the publisher and can be changed (doc G1) | A publisher can pass `min-release-age` with an old date. R-HO6 |
| In a Forgejo Actions job, `GITHUB_TOKEN` can hold the token of the Forgejo instance (n.c.) | Talon would send it to `api.github.com`. R-HO10 |

## 3. Names

### 3.1 Grammar

```text
ref       = name [ "@" selector ] | "@" selector | nightly-tag        (R-SL1)
name      = alias | short | [ prefix ":" ] repo-path [ "/" shown ] | host "/" path
prefix    = "github" | "codeberg" | "pubsolar" | "codefloe" | "gitlab" | "sourcehut" | "tangled"
```

| Typed | Means | Talon writes (`talon.toml`, `tools.json`, output) |
| --- | --- | --- |
| `acme/x`, `github:acme/x` | the package of `https://github.com/acme/x` | `acme/x` |
| `codeberg:acme/x` | the package of `https://codeberg.org/acme/x` (`codeberg.org/acme/x` is refused, Q757) | `codeberg:acme/x` |
| `codeberg:acme/x/engine` | the file prefix `engine-` (R-ID3) | the same |
| `gitlab:group/sub/x`, `gitlab:group/sub/x/-/engine` | GitLab groups can be nested, so the shown part comes after `/-/`, as in the URLs of GitLab | the same |
| `sourcehut:~user/x` | `git.sr.ht/~user/x` | the same |
| `tangled:user.example/x` | with no `@` before the user: the first `@` starts the selector | the same |
| `git.example.org/acme/x` | a host with no prefix | the same |

Clashes:

| Text | Why there is no clash |
| --- | --- |
| Alias in `talon.toml`, `json = "codeberg:acme/json@^1"` | The value is a TOML string. `--as` sets the alias on the command line. No `=` in a name |
| `@` | Not part of `prefix`. The first `@` stays the start of the selector |
| `C:\x`, `C:/x` | A prefix has 2 or more lower case letters. `\` is not in a name |
| `roc:` in a header, `<name>@<sel>` of channels | `roc`, `talon`, `http`, `https`, `file` and each channel word of R-CH3 are reserved and never a prefix |
| An unknown prefix (`foo:a/b`) | Exit 2 that lists the prefixes. Never a request to GitHub |
| An old `tln` that reads `codeberg:acme/x` | It asks GitHub for the owner `codeberg:acme`, gets 404 and stops. No wrong package |

### 3.2 What a branch, a commit or a subfolder can mean

roc reads the header URL. It must be a `.tar.zst` with the hash in its name. A source archive of a host is a `.tar.gz` with no such hash, and its bytes can change.

| Kind | Release | Branch, tag, commit | Subfolder |
| --- | --- | --- | --- |
| Package in a header | Yes | No. Exit 2 (as `Ref.check_scope` today). The hint: clone it and use a path entry | No. One repository gives many packages by file prefix (`/<shown>`) |
| Platform in a header | Yes | No, the same (Q353-6) | No |
| Tool (`tool install`, `x`) | Yes | `--git codeberg:a/x@main`, or `codeberg:a/x@dd03c09e` for a sha of 7 or more digits (R-SL10) | `--path apps/cli` (R-T23) |
| Project tool (`[tools]`) | `ref = "codeberg:a/x@^1"`, `url = "https://codeberg.org/..."` | No (R-PT1, as today) | No |
| Compiler | A channel (slice 353i) | `tln roc install --git codeberg:a/roc@main` (R-R10) | No |

The flags `--git` and `--path` stay as they are. No new `#branch` or `?dir=` syntax.

### 3.3 Proposed rule texts

| Id | Where | Text |
| --- | --- | --- |
| R-HO1 | Design 4.1 | The name of a package on a host of the host table is `<prefix>:<repo path>`, and `<prefix>:<repo path>/<shown>` for a prefixed package. For `github.com` it has no prefix. For a host with no prefix it is `host/path`. Talon accepts `github:` and `host/path` for each host of the table, and writes the first form |
| R-HO2 | CLI 2 | A stored name with no prefix means `github.com`, for ever. If Talon gets another default host later, the default changes only what a typed name means, and Talon writes the prefix from then on |
| R-HO3 | CLI 2 | A short name searches the registry index only (Registry R-SN3 stays). A failed search or a 404 never tries another host |
| R-HO4 | CLI 7.3 (changes R-DI11, R-DI14) | Each host has one index in a command. `github.com`: the registry, or GitHub with `direct`. Another host of the table with release files: its own API, in both modes. A host that is not in the table: an anchor, as before |
| R-HO5 | CLI 7.3 | The candidate URL of a Forgejo release is `https://<host>/<owner>/<repo>/releases/download/<tag>/<file>`. An asset whose `browser_download_url` is another URL is not a candidate |
| R-HO6 | CLI 7.3 (R-DI10) | The release time for `min-release-age` is a time that the host sets. For GitLab it is the later of `created_at` and `released_at` |

`--snapshot log:N` holds `github.com` groups only. With it, an entry of another host stays at its header value, with a note. `--snapshot <time>` works on each host. Patterns of `min-release-age-exclude` get the prefix (`codeberg:acme/*`), and `acme/*` matches GitHub only (Resolution R-C12).

## 4. Module shape

```text
Ref, Ident ──> Host (table, pure) <── Index, GitRef, Channel
                 │
 PickIndex, ToolFlow, GitInstall ──> HostApi (Fx: list, commit, hint)
                                       ├─ Github   (GitHub shape)
                                       ├─ Forgejo  (GitHub shape, other base URLs)
                                       ├─ Gitlab   (changes its page to the GitHub shape)
                                       └─ Git      (no list; program `git`)
```

`Host.roc` (new, pure) has one closed record for each host, and no function in it:

```roc
Host : {
	prefix : Try(Str, [None]),            # "codeberg"
	host : Str,                           # "codeberg.org"
	kind : [Github, Forgejo, Gitlab, Git],
	api : Str,                            # "https://codeberg.org/api/v1"
}
```

| Pure function | Answers |
| --- | --- |
| `Host.of_name`, `Host.of_url` | The host and the repository of a name or a URL |
| `Host.name_of` | The name to write (R-HO1) |
| `Host.releases_url`, `commit_url`, `archive_url`, `hint_url` | The requests. `Err(NoReleases)` for `Git` |
| `Host.auth_header` | The header of a token |
| `Host.release_page` | The page in the GitHub shape. Forgejo: the same text. GitLab: a small rewrite |

`Index`, `Nightlies` and `GitRef` keep their readers and get the base URL from `Host`. `Github.releases!` becomes `HostApi.releases!`, with the same steps. The cache dir is `talon/index/<host>/<repo path>/`. `github/` stays as it is. Each part of the path passes `Ident.safe_part`.

**A native artifact repository later** is one more tag of `kind` (`Native`), one table row and one `release_page`. The rest of Talon sees names, URLs with a hash and candidates. Do not build it now, and do not add a type for it.

Not in the shape: plug-ins, a host kind that a user writes, detection of the kind by a request.

Test hook: `TALON_HOST_API=<prefix>=<base URL>`, as `TALON_GITHUB_API` (R-EV19). When it is set, Talon reads no token of that host and sends none.

## 5. Login

Today `tln share login` is a login to the registry, with a GitHub account. It is another thing and it stays. For GitHub API limits, Talon reads 2 variables and `gh`.

| Command | Does |
| --- | --- |
| `tln login <host>` | Prints the page where the user makes a token and the scope to select. Asks for the token with no echo. Checks it with 1 request. Stores it |
| `tln login <host> --token-stdin` | Reads the token from stdin (CI, password managers). No flag takes the token itself, because it would be in the shell history and in `ps` |
| `tln login` | Lists the hosts, and for each the source of its token (`TALON_TOKEN_CODEBERG`, `stored`, `gh`, `none`). Never the token |
| `tln logout <host>` | Removes the token from the file. Prints that the token stays valid at the host until the user deletes it there |

`<host>` is a prefix or a host name.

| Id | Proposed rule (CLI 1) |
| --- | --- |
| R-HO7 | The order of the token sources of a host: `TALON_TOKEN_<PREFIX>`, then `hosts.json`. For GitHub: `GITHUB_TOKEN`, `GH_TOKEN`, `hosts.json`, `gh auth token`. Talon reads no file of another tool (`glab`, `berg`), because their forms can change |
| R-HO8 | `hosts.json` is in the data dir, next to `share.json`: `{"format":1,"hosts":{"codeberg.org":{"token":"..."}}}`. Mode 0600 on Unix. The temp file gets its mode before it gets the token. It has a lock (R-CC6). `tln tool remove talon` removes it with the data. On Windows it has the rights of the user profile, as `share.json` |
| R-HO9 | A token goes only in the auth header of an HTTPS request whose URL starts with the API base of its host. This includes the `next` link of a page: another base stops the command with exit code 15. Talon follows no redirect with a token. A download never has a token (R-DA3 stays) |
| R-HO10 | When `GITHUB_SERVER_URL` is set and is not `https://github.com`, Talon does not send `GITHUB_TOKEN` to GitHub |
| R-HO11 | No output, error, `--json`, log or `calls.log` has a token. A 401 says `codeberg.org refused the token from <source>`. Talon does not try again with no token |

A new effect is necessary: `ask_secret!` (basic-cli has `Tty.enable_raw_mode!`). With no terminal, `tln login` needs `--token-stdin`, else exit 2.

Why a pasted token and not a browser login: a token works on each Forgejo instance and on GitLab, and needs no OAuth app of Talon at each host.

## 6. Polite traffic

| Command | Requests to a host that is not GitHub |
| --- | --- |
| `tln install --frozen`, `list`, `run`, build | 0 to the API. 1 download for each package that is not in the cache |
| `tln add codeberg:a/x` | 1 for each 50 releases, and 1 download for each archive that the solver opens (usually 1 or 2) |
| `update`, `upgrade`, `outdated` | 1 for each repository in the header (and each 50 releases). None for transitive packages (R-DI1) |
| `.roc-version` hint | At most 1 for each tag, ever (R-DI8) |
| `tool install --git` | 1 for the commit, 1 archive |

| Id | Proposed rule (CLI 7.3) |
| --- | --- |
| R-HO12 | One request at a time for each host, downloads included. Different hosts can work at the same time. (GitHub keeps its 8 downloads, R-DA5) |
| R-HO13 | Cache: as R-DI2. A page with an `ETag` is read again after 60 s with `If-None-Match`. A page with no `ETag` is used for 10 minutes. (If Forgejo gives an `ETag` is n.c.) |
| R-HO14 | On 429, or on 403 with `Retry-After` or a remaining count of 0, Talon stops with exit code 15 and names the time and `tln login <host>`. It keeps the time in `talon/index/<host>/.wait` (60 s when the answer has no time). Until then, no `tln` sends a request to that host. No automatic second try, and no `--retry` for `curl` on these hosts |
| R-HO15 | `User-Agent: tln/<version>` on each request, also on downloads. No name of a user, a project or a machine. Never the text of a browser |
| R-HO16 | Bot check: an answer to an API request that is HTML or not JSON stops the command with exit code 15: `codeberg.org sent a web page in place of data (a bot check or a login page). Talon does not solve it. Try later, or run: tln login codeberg`. It counts as R-HO14 with 10 minutes. Nothing goes in the cache. A download that starts with `<` in place of the archive mark gets the same text, not `integrity` |

`tln` cannot control roc: when `roc build` downloads a missing package by itself, these rules do not apply. `tln install` before the build prevents it.

## 7. Registry

Nothing changes in the Worker, the bot, the database and the website.

| Question | Answer |
| --- | --- |
| Must the registry know these hosts? | No. The closure facts come from the archive (R-DI7, R-AP28 case 3) |
| What does the user lose? | No short name, no compatibility data, no yank, no log proof, no `--snapshot log:N`. `tln add` says it 1 time for each new entry: `codeberg.org is not in the registry: tln reads it directly` |
| Privacy | Talon sends no name, group or URL of another host to a registry (new sentence in R-RG4). It continues to send the hash of a header entry in the closure query, as today. The share filter R-SH3 row 4 drops results of a hash that the registry does not know |
| Trap | `cli/lib/IndexQuery.roc` `groups` takes each free variable that has a name, and does not look at the host. Today other hosts have no name, so nothing goes out. When 353a gives them a name, `tln install` of an entry outside its range would send their group. So 353a must add the host filter, with a test |
| `publish`, `move`, `yank` | GitHub only. Exit 2 with a text that says it |

## 8. Security

| Risk | Answer |
| --- | --- |
| `acme/x` on GitHub and `codeberg:acme/x` are different people | The prefix is always in the output, the prompts and `--json`. No fall back between hosts (R-HO3). No suggestion of the same name on another host. `tln add` prints a line for the first package of a host in a project |
| `codeberg.org.evil.com`, `c0deberg.org` | Compare the whole host name, lower case ASCII. A name with another character is not a host. A prefix cannot be redefined |
| Changed bytes of a package | The hash in the URL (R-SE1). A redirect to another host is safe for the same reason, and it can never go to `http://` |
| Changed file of a release | R-DI15: the same version with a new hash is not a candidate |
| Source build of a tool or a compiler | The same trust as today (R-SE12): TLS and the commit. A build with `git` is better: `git` checks the object ids up to the commit |
| The code of a compiler build runs on the machine (`zig build`) | As today (R-R3). The header line names the host before the build |
| Compiler with no published hash | R-CV4 stays: no hash, no install. See Q353-5 |
| `git` runs hooks, filters, submodules or other protocols | Bare repository, `git archive`, no checkout and no submodules. HTTPS only. No prompt (`GIT_TERMINAL_PROMPT=0`). A ref that starts with `-` is refused. The git credential helper of the user stays off |
| Prebuilt tool binaries | Attestations are GitHub only, so other hosts always build from source (R-PT20) |

## 9. Slices

Each slice is one cycle of tests, review and code. All tests use the fake server. Live facts come from the reads of section 11.

| # | Slice | Files in `cli/` |
| --- | --- | --- |
| 353a | Names: the host table, the prefix, the name of a URL, patterns, `github:`. An unknown prefix is exit 2. The host filter of `IndexQuery.groups` (section 7). No request | new `lib/Host.roc`; `lib/IndexQuery.roc`, `Ref.roc`, `Ident.roc`, `Lookup.roc`, `Age.roc`, `TomlKeys.roc`, `ToolsToml.roc` |
| 353b | Polite and safe transport: R-HO9 (the `next` link), R-HO12 to R-HO16, the wait file | new `lib/HostApi.roc` (from `Github.roc`); `lib/Net.roc`, `Download.roc`, `Fetch.roc` |
| 353c | Forgejo releases with `direct`: `add`, `update`, `upgrade`, `outdated`, `install`. Times with an offset, the hint | `lib/Index.roc`, `PickIndex.roc`, `Vars.roc`, `Outdated.roc`, `Clock.roc`, `HostApi.roc` |
| 353d | The same with a registry set (R-HO4) | `lib/ClosureIndex.roc`, `ClosureRequest.roc`, `PickIndex.roc`, `PickFlow.roc`, `FullName.roc`, `PrivacyGuard.roc` |
| 353e | Tools from Forgejo releases: `tool install`, `tool update`, `x`, `[tools]`, `add --tool` | `lib/ToolFlow.roc`, `ToolUpdate*.roc`, `XCmd.roc`, `AppName.roc`, `ToolsJson.roc` |
| 353f | `tln login`, `tln logout`, `hosts.json` | new `lib/Login.roc`, `HostsJson.roc`; `lib/Net.roc`, `Help.roc`, `Fx.roc`; `RealFx.roc`, `main.roc` |
| 353g | `--git` on Forgejo, for tools and compilers, with the archive of the host | `lib/GitRef.roc`, `GitInstall.roc`, `GitBuild.roc`, `GitDefault.roc`, `ToolGit.roc`, `ToolGitFlow.roc`, `Manage.roc` |
| 353h | `--git` with the program `git`: sourcehut, Tangled, and each `host/path` | the files of 353g, new `lib/GitFetch.roc` |
| 353i | Compiler channels: the shape `forgejo-release` (Q353-5) | `lib/Channel.roc`, `ChannelCmd.roc`, `Nightlies.roc`, `ConfigToml.roc` |
| 353j | GitLab: releases, `--git`, login | `lib/Host.roc`, `HostApi.roc`, `Index.roc` |
| 353k | Self-hosted Forgejo and GitLab: `[hosts."git.example.org"] kind = "forgejo"` in `config.toml` only. Names stay `host/path` | `lib/ConfigToml.roc`, `Host.roc` |

353a to 353d are the smallest useful release. 353g needs 353b. 353h needs `git` on `PATH` (exit 18 when it is not there), and only for these hosts.

353h, in `git` commands: `init --bare`, `fetch --depth=1 https://<host>/<path> <ref>`, `rev-parse FETCH_HEAD`, `archive --prefix=src/ -o source.tar.gz <sha>`. The `tar` step and all later steps stay as they are. A short sha does not work here: the user types the full sha (exit 2 with this text).

| Host | Recommendation | Why |
| --- | --- | --- |
| Codeberg, git.pub.solar, Codefloe | First | One implementation. The JSON and the URLs are near GitHub |
| sourcehut, Tangled | `--git` only (353h). A release URL that a person pastes works as an anchor, as today | An index needs a second API for each (GraphQL, and an API that we could not read), for few packages |
| GitLab | Later (353j) | Nested groups, another JSON, no hash, 60 requests an hour with no token. An owner must also add a release link with a fixed file path |
| Radicle | Refuse now | The guide says that a node must run on the machine. No release files, and no `owner/repo` name |
| Fossil | Refuse now | Not git. Archives can need a CAPTCHA. "Unversioned files" keep no old version, but a header URL must live for years. A pasted `/uv/` URL can still work as an anchor |

## 10. Questions for the user

| # | Question | Options and cost | Recommendation |
| --- | --- | --- | --- |
| Q353-1 | Which name does Talon write? | **A** `codeberg:a/x`, accept `codeberg.org/a/x` too. Cost: changes R-ID3 and R-SC7. **B** write `codeberg.org/a/x`, accept the prefix only when typed. Cost: the design stays, long names | A |
| Q353-2 | With a registry set, where do the versions of a Codeberg package come from? | **A** from Codeberg directly. Cost: changes "one command uses one index" (R-DI14), slice 353d. **B** only with `--registry direct`. Cost: the feature does not work in the default setup. **C** the registry indexes Codeberg. Cost: Worker work, and the issue excludes the bot | A |
| Q353-3 | The login command and the token store? | **A** `tln login <host>`, file with mode 0600. Cost: 2 new top-level words next to `tln share login`. **B** `tln host login <host>`. Cost: longer, no confusion. **C** the keyring of the system. Cost: 3 programs for 3 systems, and it fails on servers | A |
| Q353-4 | "Get access": must a token also open private repositories? | **A** no: a token lifts API limits only, Design N4 stays. **B** yes, for downloads and archives of the same host. Cost: a second download path that sends a header, a rule for redirects, and `roc build` still fails when the package is not in the cache | A now |
| Q353-5 | A Forgejo release has no file hash (n.c.). May a compiler channel use it? | **A** only when the release has `<asset>.sha256`. Cost: channel owners add 1 file. **B** trust the first download and remember its hash. Cost: weakens R-CV4. **C** no channels there, only `--git` builds. Cost: a compiler build on each machine | A |
| Q353-6 | "Build from source for platforms": Talon has no such function today. Add it? | **A** no: use a clone and a path entry. **B** later, in its own design. Cost: large. Each platform has its own build program (Zig, Rust, a script), which would run on the machine of the user, and roc has no pin for a path | A in this issue |

## 11. Reads that need a token or the approval of the user

One read for each row, in this order, with a pause between them. The answers go into fixtures of the fake server, with no token in them.

Example repository `removewingman/restricted-roc`:

1. What is it: a package, a platform, a tool, or a fork of the compiler? (the file list of the top dir, `main.roc`, the README)
2. Does it have releases? `GET /api/v1/repos/removewingman/restricted-roc/releases?limit=50`, with all response headers: names of the assets, a digest, the form of the times, `ETag`, `Link`, rate limit headers.
3. The headers of a `GET` for 1 release file (stop before the body): status, `Location`, the host of the redirect.
4. If it has no release: which branch, commit or subfolder must a user select, and what do they build with it?
5. Which files tell the compiler that it needs (`roc:` pin, `.roc-version`)?

Codeberg in general (any 1 public repository):

6. The commit of a branch: the endpoint and the JSON. The archive of a commit: its URL, its top dir.
7. `GET /api/v1/settings/api` (the page size) and the same request with a wrong token (401 or 200?). `tln login` needs a request that tells a good token from a bad one.
8. Does the API answer with no token? Does a bot check stop a request with `User-Agent: tln/<version>`?

Needed for these reads: a Codeberg token with the scope `read:repository`, limited to public repositories. For git.pub.solar and Codefloe, only reads 2 and 8 again. For GitLab and sourcehut, nothing before 353h and 353j.

## 12. Live facts of Codeberg (2026-12-26, 10 single reads)

These facts replace the `n.c.` marks for Codeberg. git.pub.solar and Codefloe are not read.

| Fact | Effect |
| --- | --- |
| `restricted-roc` is a platform with 2 releases (`v0.3.0`, `v0.2.1`), 1 asset in each: `<hash>.tar.zst`. No fork, no compiler | Slices 353c and 353d are sufficient for the example. No `--git` is necessary |
| The top dir has no `.roc-version`. The README example has no `roc:` pin | No compiler hint |
| Release JSON: the GitHub shape for `tag_name`, `draft`, `prerelease`, `published_at`, `assets[].name`, `size`, `browser_download_url` | One reader |
| An asset has no `digest`. It has `type: "attachment"` | Q353-5 applies. R-HO5 can also use `type` |
| Times have an offset: `2026-12-22T00:23:19+01:00` | `Clock.parse_utc` must read it (353c) |
| The repository has `object_format_name: "sha256"`: a commit has 64 hex digits | 353g must accept 40 and 64 |
| No `ETag` on the release list. `cache-control: max-age=0, private` | R-HO13: the page is used for 10 minutes |
| `Link` has `rel="next"` and `rel="last"` on the same API base | R-HO9 holds |
| `ratelimit-policy: "baseline";q=2000;w=600` and `ratelimit: "baseline";r=1962;t=600` | R-HO14 must read this form too, not only `x-ratelimit-*` |
| `settings/api`: `max_response_items` 50 | `limit=50` |
| With no token and `User-Agent: tln/0.0.8`: 200, JSON, no bot check | Login is optional |
| A wrong token on `/api/v1/user`: 401, JSON. The text contains the token | R-HO11: never print the body of a 401 |
| The release file: 206 for a range request, no redirect | A download needs no redirect on Codeberg |

## 13. Decided: Talon writes `github:` to files

User decision (2026-12-26): the next release reads the prefix `github:` and writes it to files. The user knows that `tln` 0.0.8 and older cannot read it in all places, and coordinates the update. It is a part of 353a. This replaces "Talon does not write it" in sections 0 and 3 for files.

The limits (user decisions, 2026-12-26, with the approval of the 353a tests and texts):

| Place | GitHub name |
| --- | --- |
| `talon.toml`, `config.toml`, each name that Talon writes, also when only the key gets a new name | `github:owner/repo` |
| A written `github.com/owner/repo` | becomes `github:owner/repo` |
| `--json` output | `github:owner/repo` |
| An entry that the command does not write | not changed |
| `tools.json`, `.talon.json`, the caches | `owner/repo` (R-TF2) |
| The screen | `owner/repo` |

One function of `Host.roc` turns a name with no prefix into a `github:` name. Each place that reads or writes such a name uses it, and a check refuses the text `github:` in other code. So the implicit default can be found and removed when Talon gets a native artifact host.

| Check with tln 0.0.8 (local fake server) | Result |
| --- | --- |
| `min-release-age-exclude = ["github:acme/*"]` | Exit 19, `must be owner/repo or owner/*` |
| `tln add github:acme/bar` | Exit 2, `no GitHub repository github:acme/bar` |
| The prefix in `[dependencies]` and `[tools]` | Not shown by the check: `outdated` and `update` read the name from the header |
