# 353j GitLab (gitlab.com)

Phase: P1. Status: contract accepted, 2026-12-27, with all 15 recommendations of Q767. The live reads L1 to L5 are done (section 13). The red tests of 353j1 are written (section 14, "Red run") and accepted. The code of 353j1 is written (section 17). Q767-16 came later and is decided too (A). The red tests of 353j2 are written (section 14, "Red run of 353j2") and accepted. Q767-17 to Q767-20: A for each. The code of 353j2 is written (section 18). Decision row: Q767 (section 12). New rules: R-HO30 to R-HO35. Base: d1016eafa (353a to 353i are in it; `cli/` is the same as at c3b96b845, so the line numbers hold).

Source: `docs/slices/353-more-hosts.md` (row 353j), 353b (request rules), 353c and 353d (release lists), 353e (tools), 353f (tokens), 353h (program `git`), 353i (channels). The facts come from `docs.gitlab.com` and from the live reads of the lead (section 13).

Marks: `doc <x>` = read on the page `https://docs.gitlab.com/<x>/`. `live <n>` = seen in the live read L<n> of 2026-12-27 (section 13). `n.c.` = not confirmed. `code` = read in this repository.

Words: "project" = a repository of GitLab. "Path" = all groups and the name of the project: `group/sub/x`. "Permanent link" = `https://gitlab.com/<path>/-/releases/<tag>/downloads/<file>`.

## 1. Scope

| In | Out |
| --- | --- |
| Packages, platforms and tools from the releases of public projects of gitlab.com | Self-hosted GitLab (353k). Section 9 says what helps it |
| `--git` of a tool and of a compiler | Private projects |
| `tln login gitlab`, `tln logout gitlab` | Browser login, OAuth |
| Compiler channels, shape `gitlab-release` | Prebuilt tool binaries (Q762-12: there is no attestation) |
| | A platform from source, `tln publish`, the registry |

Decided before (not asked again): the names; `gitlab.com/...` is not a name; versions come from the host, also with a registry; no name or URL of a package goes to a registry (the hash of a header entry stays in the closure query, as decided in 353d), and of a tool not the hash either; a token only lifts limits; a channel needs `<asset>.sha256`; `--json` stays at schema 1.

### What happens today (code)

| Input | Result |
| --- | --- |
| `gitlab:acme/x` | Exit 2: unknown prefix |
| `--git gitlab.com/acme/x@main` | Exit 2: `--git does not take a repository of gitlab.com` |
| A key `gitlab.com/acme/x` in `talon.toml` | Exit 2: `tln does not read releases on gitlab.com` |
| A release URL of gitlab.com in a header | An anchor: its host has no index. Such a header still builds after this slice |

### Behavior for each command

| Command | GitLab project |
| --- | --- |
| `add`, `update`, `upgrade`, `outdated`, `install`, `init --platform` | As a Forgejo host (353c, 353d): the list of the host, the line `gitlab.com is not in the registry: tln reads it directly`, anchors with `--snapshot log:N` |
| `tool install`, `tool update`, `x`, `[tools]` | As a Forgejo host (353e). Always built from the bundle, never a prebuilt binary |
| `--git` | The program `git`, as sourcehut (353h, Q767-7) |
| `audit` | `not checked: ... tln audit does not read the releases of gitlab.com` |
| `move`, `yank`, `publish` | Refused as today |
| `login`, `logout` | Section 6 |
| `roc channel add <name> gitlab:<path>` | Section 7 |

## 2. Names (R-HO30)

| Text | Meaning |
| --- | --- |
| `gitlab:group/x` | Project `x` |
| `gitlab:group/sub/x` | Project `x` in the subgroup `group/sub`. **Never** the package `x` of `group/sub` |
| `gitlab:group/sub/x/-/engine` | Package `engine` of that project |
| `gitlab:x`, `gitlab:group/x/-/`, `gitlab:group/x/-/a/b`, `gitlab:group/-/x` | No name: exit 2 |
| `gitlab.com/<path>`, `https://gitlab.com/<path>[.git]` | Refused with the right form (R-HO1): `Write gitlab:<path>.` |

- `/-/` cannot be in a path: `-` is a reserved name, and a slug starts and ends with a letter or a digit (doc user/reserved_names).
- A part must not be empty and must not start with `-` or `.`. There is no other check of the characters in `Host`: `*` of an age pattern must pass.
- Groups can nest up to 20 levels (doc user/group/subgroups). Talon has no limit of its own.
- In code: `owner` = all groups (`group/sub`), `repo` = the last part. `Host.path_of` joins them. `owner` can thus have a `/`.
- The letter case of the full path does not count (R-ID2, as the other hosts). GitLab gives 200 for another letter case, with no redirect (live 4, Q767-13).

A user who knows the GitHub form writes `gitlab:group/x/engine`. That is another project, so the answer is 404. The text helps (T3).

## 3. Release list (R-HO31)

### 3.1 Requests

| Item | Value | Mark |
| --- | --- | --- |
| First page | `GET https://gitlab.com/api/v4/projects/<path, percent-encoded>/releases?per_page=100` | doc api/releases, api/rest |
| The path | `Registry.encode`: `group%2Fsub%2Fx`. It keeps a dot | doc api/rest (namespaced paths) |
| Headers | `User-Agent: tln/<version>`; `Authorization: Bearer <token>` when there is a token; `If-None-Match` when the page has an ETag. No cookie | code |
| No token | The list of a public project is readable | live 1: 200 |
| Page size | Default 20, at most 100. We use 100, for few requests | doc api/rest |
| Order | `released_at`, newest first | doc api/releases |
| Next page | The `Link` header, `rel="next"`: `<api>/projects/group%2Fx/releases?id=group%2Fx&order_by=released_at&page=2&per_page=100&sort=desc`. It has the path as it was typed, not the number of the project. It is on the same API base, so R-HO9 accepts it. A URL with a number is good too | live 1, live 4 |
| ETag | Weak: `W/"..."`. Talon sends it back as it came | live 1 |
| Whether a 304 costs a request | R-HO13 works in both cases | n.c. |

Cache: `talon/index/gitlab.com/<path>/-/<n>.json`, `<n>.meta`, `<tag>.roc-version` (Q767-11). The dir `-` keeps the files of `group/x` apart from a dir `group/x/y`. The body is kept as it came, and is changed at each read (Q767-12).

### 3.2 From a GitLab page to the page that Talon reads

One new pure module `GitlabPage`. It gives the text of a page in the form of a Forgejo host, so `Index` and `Nightlies` keep one reader. `HostApi.list!` calls it for each page.

| Field for Talon | From GitLab |
| --- | --- |
| `tag_name` | `tag_name` |
| `published_at` | The later of `created_at` and `released_at` (R-HO6), with no fraction of a second |
| `draft` | `upcoming_release` is `true` (Q767-3) |
| `prerelease` | `false`. GitLab has no such mark. A semver pre-release in the tag works as on each host (R-DI5) |
| `assets` | One item for each item of `assets.links` (3.3) |
| `assets[].size` | 0: GitLab gives no size |
| Not read | `assets.sources`, `commit`, `author`, `description`, `evidences`, `link_type` |

A page that is not a JSON array of objects goes through with no change: the reader then gives today's failure (exit 15). The same for a release with no `tag_name`, or with a time that Talon cannot read.

**`Clock` needs this step:** GitLab writes `2026-12-16T11:20:35.903Z` (live 1). `Clock.parse_offset` refuses a fraction, and then the whole page is bad. `GitlabPage` cuts the fraction before the `Z` or the offset. `Clock` does not change.

### 3.3 Which links are files of the project (R-HO32)

A GitLab release has no uploaded files. It has links: `name`, `url` (any address), `link_type`, and an optional permanent link (doc api/releases/links).

| # | Test | Else |
| --- | --- | --- |
| 1 | `direct_asset_url` is exactly the permanent link of this project and this tag, with one file segment (no letter case of the path) | A link to another place |
| 2 | `url` starts with `https://gitlab.com/` (Q767-2) | A link to another place |

| Result | Item for Talon |
| --- | --- |
| 1 and 2 pass | `type: "attachment"`, `name` = the file segment of the permanent link, `browser_download_url` = the permanent link |
| 1 fails | `type: "unlinked"`, `name` = the `name` of the link. It is no candidate. With the name of a package asset: one warning (T1) |
| 1 passes, 2 fails | `type: "external"`, `name` = the file segment of the permanent link. It is no candidate. With the name of a package asset: one warning (T2) |

- `name` of a link is free text, so the file name comes from the permanent link (Q767-1).
- `assets.sources` never count: GitLab makes these archives from the source, and they are no bundle.
- The list has `direct_asset_url` for each link (live 1). The fields of a link are `id`, `name`, `url`, `direct_asset_url`, `link_type`.
- **Why test 2 is necessary:** for a permanent link with a target on another host, gitlab.com sends no redirect. It sends an HTML page (status 206 to a range request, `text/html`, no `Location`), probably the notice that you leave GitLab (live 2a). So such a file cannot be downloaded at all.
- A file name can have more than one segment (`.../downloads/packages/rpm/x.rpm`, live 1). Such a link fails test 1.
- n.c.: the value of `direct_asset_url` for a link with no `direct_asset_path`. Each value that is not the permanent link of 3.3 fails test 1.

The candidate URL, which goes in the header, is made by `Host.asset_url`: `https://gitlab.com/group/sub/x/-/releases/1.2.0/downloads/<prefix><hash>.tar.zst`. The URL rules of roc and `PackageUrl` name no host: one `X.Y.Z` and the hash at the end (code). The group (R-ID2) is `gitlab.com/group/sub/x/-/releases/{v}/downloads/<prefix>`.

A URL of gitlab.com with another form (`/api/v4/projects/1/packages/...`) is still an anchor, as today (`fixed`). It has no name.

### 3.4 How an author makes a release that installs

For the documentation of Talon. All steps: doc user/packages/generic_packages, api/releases, user/project/releases/release_fields.

1. Keep the package registry of the project public.
2. In a job for the tag, upload the bundle: `curl --fail --header "JOB-TOKEN: $CI_JOB_TOKEN" --upload-file "$FILE" "$CI_API_V4_URL/projects/$CI_PROJECT_ID/packages/generic/bundle/$CI_COMMIT_TAG/$FILE"`.
3. Make the release with a link: `name` = `$FILE`, `url` = the upload URL, **`direct_asset_path` = `/$FILE`**.
4. The tag has the version: `1.2.0` or `v1.2.0`.

| Rule | Why |
| --- | --- |
| `direct_asset_path` is `/` and the file name, with no other `/` | Tag and file are one segment each |
| Do not link a job artifact | GitLab deletes artifacts after some time |
| Never change the file of a version | The hash in the name no longer fits (exit 16) |

### 3.5 The `.roc-version` hint (R-DI8)

`GET <api>/projects/<path>/repository/files/%2Eroc-version/raw?ref=<tag>` (doc api/repository_files: `lib%2Fclass%2Erb`, so the dot is encoded too. `Registry.encode` keeps a dot: the text `%2Eroc-version` is fixed in the code). The encoded dot works, 200 `text/plain` (live 5). It costs 1 request. As on the other hosts, a failure of a hint never stops a command.

## 4. Downloads (R-HO33)

| Fact | Mark |
| --- | --- |
| A permanent link of a file in the package registry gives **one** 302 to `https://gitlab.com/api/v4/projects/<path>/packages/generic/...`, and that URL gives the bytes (`application/gzip`). No login page, no host of an object store | live 2b |
| GitLab can redirect the registry to an object store | doc user/packages/generic_packages. Not seen. Talon has no list of hosts and needs none |
| A permanent link with a target on another host gives an HTML page, not a redirect | live 2a; section 3.3 |
| No token for a public project | live 2b |

The present code fits (code): `curl --location --proto-redir =https`, no token and no header of Talon but the user agent. So each redirect is HTTPS, and no secret can go to the store. The hash checks the bytes of a package.

`wget` (used when there is no curl) has no such check of a redirect. That is so today for each host.

gitlab.com gets the polite transport: one request at a time, `tln/<version>`, no second try, wait file. For this, `Host.forgejo_of_url` becomes `Host.api_host_of_url` (kinds `Forgejo` and `Gitlab`).

A permanent link is a web request. It counts in a limit of its own, `throttle_unauthenticated_web`, and not in the limit of the API (live 2b). Only packages that are not in the cache are downloaded. So Q767-10 has no practical cost.

**A web page in place of a download (Q767-16, A).** The answer has a good status and the text starts with `<` (the detection of R-HO16).

| Answer to a download | GitLab host | Forgejo host |
| --- | --- | --- |
| Good status, a web page | This download fails: exit 15, T10. **No wait file**, and the next request goes out | R-HO16: a wait of 600 s |
| 429 | A wait of 60 s | The same |
| 403, 503, another failure | The failure of that download, no wait file | The same |

`HostApi.download_answer` has the difference. It takes the kind of the host, so a self-hosted GitLab (353k) gets it too. Two places call it: `Fetch` (packages, platforms, tools) and `HostApi.after_download!` (compilers, 353j2).

## 5. Limits (R-HO14)

The documentation and the live answers do not agree. **No text of tln and no README names a number.**

| Traffic | Documented (doc user/gitlab_com/rate_limits) | Seen on 2026-12-27 with no token |
| --- | --- | --- |
| API | 60 for an hour and an IP address, API and web together | `ratelimit-limit: 500`, `ratelimit-name: throttle_unauthenticated_api`, `ratelimit-reset` about 60 s later: 500 for a **minute** (live 1) |
| Web, permanent links | The same 60 | 500, `throttle_unauthenticated_web`: another counter (live 2) |
| Free user with a token | 5,000 for an hour, 100 for a minute | Not read |
| Git over HTTPS with no token | 15,000 for a minute, not in the 60 | Not read |
| Source archive | 5 for a minute (doc api/repositories) | Not read |

The design must work with the small limit: it can come back.

| Answer | What the present code does (code) | Change |
| --- | --- | --- |
| 429 with `Retry-After` (seconds) | Waits that time, at most 3600 s | None |
| 429 with no header (Projects API) | 60 s | None |
| `RateLimit-Remaining`, `RateLimit-Reset` | Not read: the names are not those of R-HO14. `Retry-After` is sufficient | None |
| 403 for all requests (IP block) | In JSON: exit 15, `gitlab.com answered 403`, no wait file. Not JSON: a web page, 600 s | None |
| 403 in JSON with a token | The same text. The real reason is the scope | T5 |
| 503 with `Retry-After` | Waits | None |
| A Cloudflare challenge page (form n.c.) | HTML, so R-HO16: 600 s. It is never solved | None |
| 429 to a download | 60 s: curl does not show `Retry-After` | None |
| 301: the project moved (doc api/rest) | Exit 15, `gitlab.com answered 301`. `Location` has only the number of the project, and Talon does not follow it (R-HO9) | T4 |

CI jobs share IP addresses. So the text of a limit with no token names the login, as on the other hosts, and `TALON_TOKEN_GITLAB` is the way for CI.

## 6. Login (R-HO34)

| Item | Value | Mark |
| --- | --- | --- |
| Token | A personal access token ("Legacy token" in the menu) with the scope `read_api` only | doc user/profile/personal_access_tokens, security/tokens/access_token_scopes |
| Why not less | `read_user` and `read_repository` do not open the releases API: 403 `insufficient_scope` | doc api/rest/authentication |
| Lifetime | At most 365 days by default. An old token gives 401: today's text of a refused token | doc user/profile/personal_access_tokens |
| Page | `https://gitlab.com/-/user_settings/personal_access_tokens?name=tln&scopes=read_api` (it fills the form) | doc, the same page |
| Header | `Authorization: Bearer <token>`: accepted for these tokens. `PRIVATE-TOKEN` is the recommended one (Q767-8) | doc api/rest/authentication |
| Check request | `GET <api>/namespaces?per_page=1`. The page says that it needs `api` or `read_api` and refuses `read_user` (Q767-9) | doc api/rest/authentication; live n.c. (L6) |
| Good | 200 | |
| Refused | 401; 403 in JSON (T5). Not as Forgejo, where 403 in JSON is good: here such a token would make a public list fail | |
| Place | `hosts.json`, key `gitlab.com` | |

| Variable | Used? |
| --- | --- |
| `TALON_TOKEN_GITLAB` | Yes, before `hosts.json` (R-HO7) |
| `GITLAB_TOKEN` | **Never read.** GitLab does not define it. Other tools use it, often for another instance and with write rights |
| `CI_JOB_TOKEN` | **Never read, never sent.** GitLab sets it in each job, also on a self-hosted instance. It can upload packages. It needs another header (`JOB-TOKEN`) |
| `GITHUB_TOKEN`, `GH_TOKEN`, `gh auth token` | Never sent to gitlab.com (R-HO9) |

A fine-grained token can have too few rights, and then GitLab answers 403. `tln login` refuses it at the check when the check itself gives 403. No more help for it in this slice.

## 7. Compiler channels (R-HO35)

Recommendation: **do it**. After `GitlabPage` the page has the form that 353i reads, so the cost is about 60 lines.

| Item | Value |
| --- | --- |
| `source` | `gitlab:<path>`, nested too. A shown part is refused |
| `shape` | `gitlab-release` (the name is in CLI 6.8). `Channel.shape_of` gives it from the host |
| URL forms of `channel add` | `https://gitlab.com/<path>`, with `/`, `/-/releases` or `/-/releases/<tag>` at its end |
| Asset | A link that passes 3.3. The name is the file segment: `<tag-prefix><os>-...tar.gz` |
| Hash | The link `<asset>.sha256` of the same release, also with a permanent link. None: exit 16, no install |
| Size | Not known: T6 in place of `0 B`. The size of the hash file is checked after its download (code: `RocInstall.roc:1018`) |
| A web page with status 200 | R-HO33 applies to the archive and to the hash file: T10, exit 15, no wait file, no compiler dir. The next command asks gitlab.com again |
| 429 for a download | As for each host: the wait file, exit 15 |
| Requests | 1 for the list, 1 for the hash file, 1 for the archive |
| `release_tag_of` | Must read `/-/releases/<tag>/downloads/<asset>` too, else no tag is found in a stored URL |

## 8. `--git`

| | A. The program `git` (353h) | B. The GitLab API |
| --- | --- | --- |
| Requests | `ls-remote` + `fetch` | 1 commit + 1 archive |
| Cost in the API limit | **0** (doc) | 2 (the archive: also 5 for a minute) |
| Integrity | git checks each object against the commit | None: the archive has no hash |
| Token | None, none needed. Never sent, also when `TALON_TOKEN_GITLAB` or `hosts.json` has one, and `hosts.json` is not read | Needed for much use |
| LFS files | Pointers only | In the archive by default |
| Nested groups | Work: `Host.path_of` (code) | Work, encoded |
| New code | About 15 lines | About 60 lines, one more archive layout |
| Needs | `git` on PATH (exit 18 without it) | curl |
| A sha that is no head | Works, also with `fsckObjects` (live 3) | Works |

Recommendation: **A** (Q767-7). The id of a compiler is `git-gitlab-<sha8>` (R-HO22). A private or missing project gives `no repository <name> (or it is private)`. Both cases are `could not read Username`, and 353h has that row. A URL with no `.git` works; git then writes `warning: redirecting to https://gitlab.com/<path>.git/` on stderr (live 3).

The rules of 353h stay for gitlab.com:

| Item | Rule |
| --- | --- |
| Wait file (R-HO14) | git and the API have one file, `talon/index/gitlab.com/.wait`. A 429 of the API stops `--git`, and a 429 of git stops the API (60 s) |
| `<name>@<sha>` with no `--git` | A git source, for `roc install` and `tool install`, as for each other host. The usage failure of 353j1 goes away |
| A short sha | git cannot find it: `no branch or tag <sha> in <name>. For a commit of gitlab.com, write the whole sha (40 digits).` |
| A project with no release | `Run: tln tool install --git gitlab:<path>@<branch>`: this command works now |
| A shown part (T8) | `tool install --git`: T8. `roc install --git`: `'<name>' is not a package name: ...`, as for a third part of `codeberg:` today |

`Host.source_of` must give `owner` = all groups. Today it splits at the first `/`: the joined path is right, but `repo` is wrong.

## 9. Code

### 9.1 Host table

`{ prefix: Ok("gitlab"), host: "gitlab.com", kind: Gitlab, api: "https://gitlab.com/api/v4" }`, after `codefloe`. `Host.kind` gets the tag `Gitlab`. `refused_hosts` loses `gitlab.com`.

For 353k: each URL is made from `host.host`, `host.api` and `host.kind`. No function names `gitlab.com` or the prefix `gitlab`, with 2 exceptions: the table, and the form in texts (`path_form`).

### 9.2 Functions

| Function | New or changed | What |
| --- | --- | --- |
| `Host.cut_path : Str -> Try({ owner : Str, repo : Str }, [NoRepo])` | New | Splits a repository path at its **last** `/` |
| `Host.is_repo_name : Str -> Bool` | New | A name with no shown part. In place of `split_on("/").len() == 2` |
| `Host.host_of_url : Str -> Try(Host, [NoHost])` | New | Only the host of an `https://` URL. For `outside_url` and `api_host_of_url` |
| `Host.api_host_of_url : Str -> Try(Host, [NoApiHost])` | Renamed from `forgejo_of_url` | Kinds `Forgejo` and `Gitlab` |
| `Host.with_shown : Str, Str -> Str` | New | A repository name and a shown part, in the form of its host: `<name>/<shown>` or `<name>/-/<shown>` |
| `GitlabPage.to_page : { host : Host, repo : Str, text : Str } -> Str` | New module | 3.2 and 3.3 |
| `HostApi.list_url`, `hint_url`, `index_dir`, `hint_ref` | Changed | A form for each kind |
| `HostApi.download_answer : { kind, outcome, text, now } -> [Stopped(Stop), WebPage, Other]` | New | Section 4. `download_stop` does not change and is the first step of it |
| `HostApi.web_page : { what : Str, url : Str, host : Host } -> Fail` | New | T10 |
| `Fetch.stops!`, `HostApi.after_download!` | Changed | They call `download_answer` in place of `download_stop` |
| `Login.*`, `HostToken.pick!`, `LoginFlow.*` | Changed | Section 6 |
| `GitRef.*`, `GitFetch.*` | Changed | `Gitlab` as `Git` |
| `Channel.*`, `Nightlies.read_release`, `RocInstall.source_of` | Changed | Section 7 |

### 9.3 Each place that assumes 2 parts

All lines of `cli/lib` and `cli/*.roc` with `split_on("/")`, `split_first("/")`, `split_last("/")`, `contains("/")`, `safe_part`, and each text `${owner}/${repo}`, were read. Lines are those of d1016eafa.

**Must change: 30 places.**

| # | Place | Today | With a nested project |
| --- | --- | --- | --- |
| 1 | `Host.roc:38` `repo_parts` | Exactly `[owner, repo]` | `NoRepo`: no list at all |
| 2 | `Host.roc:50` `source_of` | First `/` | Wrong `repo` |
| 3 | `Host.roc:63` `of_url` | First 2 parts | **Names another project** (`group/sub`), with no error |
| 4 | `Host.roc:80`, `:232` `asset_url`, `download_path` | `releases/download/<tag>` | Wrong URL |
| 5 | `Host.roc:88` `release_of` | Exactly 7 parts | No release |
| 6 | `Host.roc:126` `name_of` | `<repo>/<shown>` | **Prints another project** |
| 7 | `Host.roc:281` `page_of` | Exactly 3 parts | No hint for a pasted page |
| 8 | `Host.roc:340` `parts_of` | Part 3 is the shown part | **Reads `group/sub/x` as package `x`** |
| 9 | `Ident.roc:76` `form_name` | `safe_part(owner)` | No name |
| 10 | `Ident.roc:82` `app_name` | `[owner, repo]`, adds `/<shown>` | No tool name; wrong form |
| 11 | `Ident.roc:141` `same_form` | Parts 1 and 2 with no letter case | Part 3 with letter case |
| 12 | `AppName.roc:69` `same_name` | The same | The same |
| 13 | `AppName.roc:95` `local_choice` | `len() != 2` | No choice |
| 14 | `AppName.roc:98` `local_choice` | `starts_with("<name>/")` | **`gitlab:a/b` finds the tool `gitlab:a/b/c` of another project** |
| 15 | `Age.roc:131` `parse` | `len() == 2` | A good pattern is refused |
| 16 | `Age.roc:145` `two_parts` | `[owner, repo]` | The pattern matches nothing |
| 17 | `Index.roc:20` `of_name` | `len() == 3` is a prefixed package | **Drops all candidates of `group/sub/x`** |
| 18 | `Index.roc:171` `want_prefixed` | `len() != 2` | The stop is lost |
| 19 | `Init.roc:117` `start_stop` | `len() == 2` | The stop is lost |
| 20 | `Init.roc:144` `only_prefixed` | `len() == 2` | The stop is lost |
| 21 | `Init.roc:305` `host_list!` | `[first, second]` | Not a platform name |
| 22 | `PickIndex.roc:231` `want_checked` | `len() == 2` | The stop is lost |
| 23 | `PickIndex.roc:309` (new name) | `len() == 2` | The stop is lost |
| 24 | `Github.roc:80` `repo_dir` | `safe_part(owner)` | `BadPart`: exit 2 |
| 25 | `HostApi.roc:26` `list_url` | `/repos/<owner>/<repo>` | Wrong URL |
| 26 | `HostApi.roc:73` `hint_url` | The same | Wrong URL |
| 27 | `HostApi.roc:85` `hint_ref` | `kind == Forgejo`, `safe_part(owner)` | No hint, with no error |
| 28 | `Channel.roc:39` `source_check` | `[owner, repo]` | `BadSource` |
| 29 | `Channel.roc:407`, `:1034` `source_of_url`, `repo_of_path` | `[owner, repo]`, `releases/tag/<tag>` | `BadUrl` |
| 30 | `Channel.roc:1123` `release_tag_of` | `/releases/download/` | `NoTag` |

Rows 3, 6, 8, 14 and 17 give a wrong result with no error. Each needs a test of its own.

**Read, no change:**

| Reason | Places |
| --- | --- |
| GitHub or a registry only: another host is refused or left out before | `Github.roc:54`, `Ident.roc:126`, `ClosureIndex.roc:43`, `:289`, `FullName.roc:232`, `:361`, `Lookup.roc:327`, `ToolKind.roc:61`, `:123`, `ToolFlow.roc:231`, `:430`, `PrivacyGuard.roc:50`, `:161`, `:169`, `:186`, `AuditDirect.roc:129`, `AuditResolve.roc:53`, `ToolBinCheck.roc:173`, `RocInstall.roc:1181`, `OwnerNote.roc:49`, `Publish.roc:61`, `:272`, `YankCheck.roc:64`, `MoveCheck.roc:52`, `:77`, `GitRef.roc:84`, `Index.roc:87` |
| They take the last part, or all parts | `Alias.roc:41`, `Ident.roc:67`, `:103`, `ToolBin.roc:31`, `ToolBinFlow.roc:367`, `Nightlies.roc:812`, `AuditCheck.roc:252`, `Ref.roc:138`, `Init.roc:470`, `:487`, `LogProof.roc:283`, `Index.roc:245`, `Vars.roc:124`, `:368` |
| They call a function of the first table | `PickIndex.roc:84`, `ToolFlow.roc:397`, `Channel.roc:48`, `:71`, `Manage.roc:511`, `ToolUpdate.roc:83`, `AuditReport.roc:82`, `ToolsToml.roc:122`, `IntentEdit.roc:164` |
| They join `owner` and `repo` again: right with a `/` in `owner` | `Index.roc:69`, `:312`, `:387`, `PickIndex.roc:89`, `HostApi.roc:181`, `:189`, `GitRef.roc:109` |
| Split at the first `/` for the prefix or the host only | `Host.roc:144`, `:206`, `:251`, `:327`, `Index.roc:216`, `ToolFlow.roc:212` |
| `cli/flowprobe.roc:118`, `:219`: a probe for one GitHub name | |
| File paths, not names | `Bird`, `Gc`, `Ladder`, `Members`, `Patched`, `Probe`, `Project`, `Projects`, `Rebase`, `RunFind`, `RunPlan`, `Text`, `Uses` |

**Files:** no format changes. `tools.json`, `talon.toml`, `config.toml` and `.talon.json` hold a name as one text. GC does not read the depth of the dirs of a code host: it lists only `talon/index/registry` (code: `Gc.index_dirs`).

### 9.4 Places that know the kind

The compiler finds each `match` with no wildcard when the tag `Gitlab` is there. **It does not find these 13:**

| Place | Why |
| --- | --- |
| `Host.roc:111`, `HostApi.roc:85` | `== Forgejo` |
| `Fetch.roc:309`, `Download.roc:49`, `:70`, `InstallPlan.roc:79`, `ToolBinUse.roc:68`, `Toolchain.roc:350`, `Channel.roc:409` | Callers of `forgejo_of_url`. The new name finds them |
| `Login.roc:170` | A wildcard: 403 becomes `Unknown` |
| `Index.roc:229` `direct_kind` | It says `Indexed` for each URL of the host. For `Gitlab` only when `release_of` reads the URL |
| `Index.roc:369` `without_links` | A wildcard: links would count as files |
| `RocInstall.roc:1000` | An internal text names Forgejo |

## 10. Texts (TW24)

| # | When | Exit | Text |
| --- | --- | --- | --- |
| T1 | A link with the name of a package asset and no permanent link of this project | Warning | `<name> <tag>: the link <file> has no permanent link in this release. It is not a package asset. The author can set direct_asset_path to /<file>.` `<file>` is the `name` of the link |
| T2 | The permanent link is good, `url` is on another host | Warning | `<name> <tag>: the asset <file> is a link to another place. It is not a package asset.` (as today). `<file>` is the file segment of the permanent link |
| T3 | 404 of a path with 3 parts or more and no shown part | 2 | `no repository gitlab:group/x/engine (or it is private). For the package engine of gitlab:group/x, write gitlab:group/x/-/engine` |
| T4 | 301 to the list | 15 | `gitlab.com says that the repository <name> has moved. Use its new name` |
| T5 | 403 in JSON to a request with a token | 15 | `gitlab.com refused the token from <source>: it does not have the scope read_api. <next>`. `<next>` for the token of `hosts.json`: `Run: tln login gitlab`. For a variable: `Set another token, or unset <NAME>`. At the login: `gitlab.com refused the token: it does not have the scope read_api. No token was stored` |
| T6 (353j2, for each host) | A compiler with no known size | - | Question: `Download 1 compiler (size not known): <id>?`. The other texts have `size not known` in the place of the size: table below |
| T7 | `login` | - | `Make a token at <page>` and `It needs the scope read_api only.` |
| T8 | `--git` with a shown part | 2 | `--git takes a repository as gitlab:group/repo, not '<name>'` |
| T9 | Lists of hosts | - | `gitlab:` is added to: unknown prefix, `The hosts are ...`, help of `<host>`, known channel sources (`gitlab:<group>/<repo>`), README |
| T10 | A web page with a good status in place of a download from a GitLab host | 15 | `download of <what> failed: <host> gave a web page in place of the file. The file is probably on another host, or the project is private (<url>)` |

T6 in each text. With a known size, no text changes.

| Text | With no known size |
| --- | --- |
| Answer line (`roc install`, `roc use`, ...) | `downloading <id> (size not known)`. More than one: `downloading 2 compilers (size not known)` |
| Stop with no person (exit 13) | `1 compiler download (size not known) needs consent. Pass ...` |
| `command_download`, `proxy_download` | `... is not installed. Download 1 compiler (size not known)?` |
| `use_download` | `Download 2 compilers (size not known): <id>, <id>?` |
| Choice of `tool install` | `1) Download <id> (size not known)` |
| Skipped optional downloads | `skipped 1 compiler download (size not known), pass --probe-downloads` |

`roc install`, `roc use` and `roc default` have no question (R-NI6, Q694), and the tool commands do not offer a build of a channel. So today a user sees the answer line and the stop. The questions have L0 tests only.

`<source>` in T5 follows `Login.refused`: a variable, or `hosts.json`.

## 11. Rule texts (proposal)

| Id | Text |
| --- | --- |
| R-HO30 (new) | The name of a project of gitlab.com is `gitlab:<path>`, with 2 parts or more. The shown part of a prefixed package comes after `/-/`: `gitlab:<path>/-/<shown>`. A third part with no `/-/` is a part of the path. A part does not start with `-` or `.` |
| R-HO31 (new) | The index of a project is `GET <api>/projects/<path>/releases?per_page=100` (the path is percent-encoded), with the pages in `talon/index/gitlab.com/<path>/-/`. Talon changes each page to the form of R-HO4 when it reads it. An `upcoming_release` is no candidate |
| R-HO32 (new) | The candidate URL is the permanent link `https://<host>/<path>/-/releases/<tag>/downloads/<file>`. A link of a release is an asset only when its `direct_asset_url` is that URL and its `url` is on the same host. The archives in `assets.sources` are never assets |
| R-HO33 (new) | Talon follows the HTTPS redirects of a permanent link to each host, with no token. The hash in the file name, or the hash file of a compiler, checks the bytes. A web page with a good status in place of the file fails that download only (exit 15): no wait file |
| R-HO34 (new) | The token of gitlab.com: `TALON_TOKEN_GITLAB`, then `hosts.json`. `GITLAB_TOKEN` and `CI_JOB_TOKEN` are never read. `tln login` checks it with `GET <api>/namespaces?per_page=1`: only 200 is good |
| R-HO35 (new) | A channel with a source on gitlab.com has the shape `gitlab-release`. R-CH18 to R-CH20 apply |
| R-HO1, R-HO3, R-HO4, R-HO7, R-HO12 to R-HO16 | "A Forgejo host" becomes "a Forgejo host or gitlab.com". R-HO16 has 1 exception: a download from a GitLab host (R-HO33) |
| R-HO6 | It moves from 353 to CLI 7.3: the later of `created_at` and `released_at` |
| R-HO9 (353j2) | A next page of a list with a part `.` or `..` in its path (also `%2e`, both letter cases) is not on the API of the host: exit 15, no request. For each host with an API |
| R-DL1, R-NR2 (353j2) | A size that the host does not give is `size not known` (T6) |
| R-HO22, R-HO24 to R-HO28 | `gitlab.com` is a source for the program `git`. It is no longer refused. It has a release list, so it is not a "Git host" |
| R-ID2, R-ID3 | The path of a project of gitlab.com is all its parts. Letter case does not count in the path |
| R-C12 | A pattern of gitlab.com is `gitlab:<path>` or `gitlab:<group path>/*` (Q767-4) |
| R-CH4, R-CH12 | The forms of section 7 |
| CLI 6.8 | `gitlab-release` moves from the later shapes to the shapes of now |

## 12. Questions (row Q767)

Q767-1 to Q767-16 are decided (2026-12-27): the recommendation of each.

| # | Question | Options | Recommendation |
| --- | --- | --- | --- |
| Q767-1 | Which name does a file have? | A: the file segment of the permanent link. B: the `name` of the link; both must be equal | A: `name` is free text, and the URL is what Talon uses |
| Q767-2 | The permanent link is good, but its target (`url`) is on another host | A: refuse, with a warning. B: accept, because the hash checks the bytes | A: the same rule as Forgejo (R-HO5). It is also necessary: gitlab.com gives an HTML page for such a link, not the file (live 2a) |
| Q767-3 | `upcoming_release` | A: no candidate. B: a candidate with a time in the future | A: the author says that it is not released |
| Q767-4 | Does `gitlab:group/*` in `min-release-age-exclude` cover `group/sub/x`? | A: no, only projects directly in `group`. B: yes | A: an exception must be narrow. Write `gitlab:group/sub/*` too |
| Q767-5 | 404 of a name with 3 parts or more | A: T3. B: today's text only | A: it costs no request |
| Q767-6 | Compiler channels | A: in this slice. B: leave out | A, as a part of 353j2: about 60 lines |
| Q767-7 | `--git` | A: the program `git`. B: the API | A: section 8 |
| Q767-8 | Header of the token | A: `Authorization: Bearer`. B: `PRIVATE-TOKEN` | A: one code path. curl sends a custom header also to another host after a redirect (doc) |
| Q767-9 | Check of a token | A: `GET /namespaces?per_page=1`. B: `GET /user`: also good for `read_user`, which then fails at the list. C: `GET /personal_access_tokens/self`: it has the scopes and the end date, but the scope that it needs is not in the documentation | A |
| Q767-10 | Downloads count in the web limit of an IP address, also after a login | A: accept it. B: download from `url`: only possible when the list was read just now, not from a header. C: a token on the download: against R-HO9 | A. L2 shows no practical cost: a limit of its own, and large |
| Q767-11 | Cache dir | A: `gitlab.com/<path>/-/`. B: `gitlab.com/<path>/`: the files of a project and the dir of a subgroup can be in one dir. C: one dir with the encoded path: can be longer than 255 bytes | A |
| Q767-12 | What is in the cache? | A: the body as it came. B: the changed page: smaller, and no email of a committer. After a correction of `GitlabPage`, a 304 then keeps the wrong page | A: the data is public |
| Q767-13 | Letter case of the path | A: does not count, as for each host. B: counts | A. L4 agrees |
| Q767-14 | A 403 for a token with too few rights | A: stop, T5. B: ask again with no token | A: R-HO11 has no second try |
| Q767-15 | The slice | A: 2 parts, below. B: 3 parts (packages and tools; `--git` and login; channels). C: one | A |
| Q767-16 | A download from gitlab.com gives a web page with status 200 (the target of the link is on another host now, or the project is private). `HostApi.download_stop` (R-HO16) then writes a wait of 600 s for **all** of gitlab.com, because of one bad URL in a header | A: for gitlab.com a web page with a good status is a failure of that download only, with no wait file. B: keep R-HO16 as it is | A. A bot check comes with 403 or 503, and `curl --fail` stops on it, so A loses no protection. |

Decided (353j2): A for each. Accepted by TalonRegistry under the standing approval of the user for issue 2, 2026-12-27. Q767-17 and Q767-19 are in 353j2, with their own tests.

| # | Question | Options | Recommendation |
| --- | --- | --- | --- |
| Q767-17 | One text has the sum of 2 compilers, and only one has a known size | A: `size not known`. B: the sum of the known sizes: too small. C: `at least <size>` | A: true and short. Not tested: the present code gives B (the sum adds 0) |
| Q767-18 | `channel add https://gitlab.com/a/b/releases` (an old form, no `/-/`) | A: it is the project `a/b/releases`, and the list gives 404. B: refuse, or read it as `a/b` | A: a project can have the name `releases` |
| Q767-19 | `tool install codeberg:a/b/c@<sha>` (a shown part, no `--git`), also `gitlab:a/b/-/c@<sha>`, says `a git ref needs --git (not built yet)`. `--git` is built | A: T8 for each host. B: leave it | A, in the code step or later. Not tested |
| Q767-20 | `%2F..%2F` in one part of a next page: one part with an encoded `/` | A: no refusal: a server does not make a path of it, and the request stays on the host. B: refuse each encoded `/` with dots | A. The path of a GitLab project has a `%2F` always |

### The split (Q767-15)

| Part | Content | Code, about | Risk |
| --- | --- | --- | --- |
| **353j1** | Names, packages, tools, login | 400 lines | High: 27 of the 30 places |
| **353j2** | `--git`, compiler channels | 130 lines | Low: 353h and 353i exist. Places 28 to 30 |

- Login goes in the first part: the documented limit is small, and the text of a limit names `tln login gitlab`. It is about 40 lines.
- `--git` and login alone (B) are about 55 lines: too small for a review of their own.
- Both parts are in one release. Between them, `--git gitlab:...` and a channel of gitlab.com stop with exit 2, but the text `Run: tln tool install --git ...` already names `--git`.
- First step of 353j1: the functions of 9.2 with no GitLab in the table. All old tests stay green. Then the row of the table.

## 13. Live reads

L1 to L5 were done by the lead on 2026-12-27, with no token. L6 stays for the end of the slice.

| # | Read | Result |
| --- | --- | --- |
| L1 | The list of `gitlab-org/gitlab-runner`, `per_page=1` | 200. `direct_asset_url` is in each item of `assets.links`. Times with 3 digits of a second and `Z`. Weak ETag. `Link` with the path and `id=`, `order_by=`, `page=`, `per_page=`, `sort=`. `ratelimit-limit: 500`, reset after about 60 s. File names with more than one segment exist |
| L2a | A permanent link with `url` on `s3.amazonaws.com` | 206 `text/html`, no `Location`: a page, no file |
| L2b | A permanent link of `gitlab-org/cli` with `url` in the package registry | One 302 to that URL on gitlab.com, then 206 `application/gzip`. Limit `throttle_unauthenticated_web`, 500 |
| L3 | `git ls-remote https://gitlab.com/gitlab-org/cli refs/heads/main`; a fetch of a commit that is no head | Both work. `warning: redirecting to https://gitlab.com/gitlab-org/cli.git/` on stderr. The fetch works with `fsckObjects` |
| L4 | L1 with `GitLab-Org%2FCLI` | 200, not 301. `Link` keeps the typed letter case |
| L5 | `/repository/files/%2Egitignore/raw?ref=v1.141.0` | 200 `text/plain` |
| L6 | `tln login gitlab` with the new binary: once with a token with `read_api`, once with `read_user` only | Open. Expected: 200, and 403 in JSON |

Not documented, and seen only if it happens: the form of a Cloudflare page.

## 14. Tests

### L0

| File | Tests |
| --- | --- |
| `GitlabnameTest` (new) | Section 2: each row, for `of_name`, `name_of`, `read_name`, `repo_parts`, `source_of`, `refused_text`. `asset_url` and `release_of` are opposites, 2 and 4 parts. `of_url` of a nested project. `same_form`, `same_name`. `app_name`. `local_choice` with `a/b` and `a/b/c`. Age patterns |
| `GitlabpageTest` (new) | 3.2 and 3.3: a page of the documentation. Later time wins, both orders. Fraction with `Z` and with an offset. `upcoming_release`. No `direct_asset_url`; that of another tag, another project, a file with 2 segments; `url` on another host and on `gitlab.com.evil.com`. `sources` only. Text that is no list |
| `GitlabdownloadTest` (new, driver `l0-61`) | `download_answer` for GitLab and Forgejo: a web page, an archive, 403, 429, 503. T10 |
| `GitlabstopTest` (new, driver `l0-62`) | After the code step. A next page on gitlab.com that is not below `/api/v4` is foreign (10 URLs), and its text. `no_repo` with and without a shown part in `typed`. A sha with no `--git` is a usage failure of `roc install` and `tool install` |
| `HostapiTest` | URLs with an encoded path. Cache files. 429 with `Retry-After: 1800` |
| `LoginTest` (or its present place) | Variables: `GITLAB_TOKEN` and `CI_JOB_TOKEN` alone give no token. 403 in JSON is refused for GitLab and good for Forgejo |
| `GitlabchannelTest` (353j2, new, driver `l0-63`) | Table and shapes of `config.toml`, URL forms of `channel add`, T9, the asset and the hash file from a GitLab page, `release_tag_of` in old dirs, T6 in each prompt |
| `GitlabgitTest` (353j2, new, driver `l0-63`) | `--git` of a nested project: URL, name, id `git-gitlab-<sha8>`, refs. T8, no ref, a bad ref. The failures of git with a `warning: redirecting` line before them. The command in the text "no release" |
| `GithubTest` (353j2) | `on_base` with `.`, `..` and `%2e` parts, for 4 hosts |
| `TotalsizeTest` (353j2, new, driver `l0-64`) | Q767-17. `Consent.total_size : List(U64) -> U64`: the sum, or 0 when one size is 0. The plan and the line of the optional downloads: only the ids of `fetch` count |
| `ToolTest`, `XCmdTest` (353j2) | Q767-19. A sha with a shown part and no `--git`, for each host of the table |

### L2 (`tests/commands/cases/hosts/`)

| Case | Checks |
| --- | --- |
| `gl-add-registry` | `add gitlab:acme/tools/json` with a registry: the header URL, the note, no text of the name in a request to the registry. Then `outdated` and `update` |
| `gl-add-direct` | Page 2 by a `Link` in the live form (L1). A prefixed package `/-/engine`. The stop "has only prefixed packages" |
| `gl-same-names` | The projects `a/b` and `a/b/c`: their lists and cache files do not mix, also with `--offline` |
| `gl-links` | T1 and T2, and no candidate |
| `gl-download-page` | A web page in place of a package: T10, no wait file, the next command and the next package of the same header are asked for |
| `gl-stops` | 404 with T3, 301, 403 with a token, 429 with the wait file, a web page, a `next` on another host |
| `gl-next-outside` | After the code step. With a token: a `next` of `https://gitlab.com/x`, `/api/v4evil/...` and `/api/v41/...`: exit 15, no request to it, nothing in the cache. `add` and `tool install` |
| `gl-no-hint` | After the code step. A 404 for `gitlab:acme/tools/text/-/engine` has no form with `/-/`: `add`, `outdated`, `update`, `init --platform`, `tool install`, `x`, `add --tool`. With no shown part, `init` and `tool install` have it |
| `gl-sha-no-git` | Changed in 353j2: `roc install` and `tool install` of `gitlab:<path>@<sha>` with no `--git` are git sources. The server has no such commit, and a short sha cannot be found: exit 2. No request to the API |
| `gl-token` | The token goes to the API only, never to a permanent link or the registry. `CI_JOB_TOKEN` and `GITLAB_TOKEN` are set and appear in no request |
| `gl-tool` | `tool install`, `update`, `x --offline`, `[tools]` of a nested project. Run 10 (353j2): `--git` takes the place of the release |
| `gl-init` | `init --platform gitlab:g/s/pf` |
| `gl-login`, `gl-login-prompt` | Good, 401, 403, a web page, the list, logout. The page and the scope before the prompt |
| `gl-audit` | No request to gitlab.com. A URL of the package registry stays an anchor |
| `gl-git` (353j2) | A tool: "no release" and its command, a branch with `/`, a whole sha with `--path`, `update`, `rebuild`. The token goes to the release list only |
| `gl-git-roc` (353j2) | A compiler: `git-gitlab-<sha8>` next to `git-<sha8>`, install, the sha form, `roc list`, `roc default` of the project and of another project |
| `gl-git-stops` (353j2) | T8, no ref, private, no program git, `--offline`, the wait file in both directions |
| `gl-channel` (353j2) | Add by URL and by name, list, install, an older build, remove. An `upcoming_release` is no build |
| `gl-channel-refusals` (353j2) | No hash file, a hash link to another host, no permanent link, 65537 bytes, a web page for the hash file and for the archive, 429 |
| `gl-channel-size` (353j2) | T6 for gitlab.com and codeberg.org: the stop for 1 and for 2 compilers, the answer line |
| `gl-channel-sum` (353j2) | Q767-17. `roc use` with 2 downloads: both sizes known, only the pin known, only the new one known |
| `t23-sha-shown` (353j2) | Q767-19. `tool install` and `x` of a shown part and a sha: exit 2, no request |

Fixtures: the URL has `%2F`, and the file name rule (TESTING 3.1) writes `%` as `%25`: `projects/acme%252Ftools%252Fjson/releases%3Fper_page=100`. No case may write two letter cases of one cache dir (macOS).

L3: no new case. The host table is fixed to `https://gitlab.com`, so the fake server cannot take its place. L6 and one `add` with the real binary are the check.

### Mutants worth a test

| Mutant | Must die in |
| --- | --- |
| `of_url` keeps only 2 parts | `GitlabnameTest`, `gl-same-names` |
| `name_of` writes `/<shown>` with no `/-/` | `GitlabnameTest` |
| `local_choice` tests `"<name>/"` | `GitlabnameTest`, `gl-tool` |
| `released_at` only | `GitlabpageTest` |
| `direct_asset_url` is not compared with the tag | `GitlabpageTest` |
| The host of `url` is compared as a start of text with no `/` | `GitlabpageTest` (`gitlab.com.evil.com`) |
| `api_host_of_url` without `Gitlab` | `gl-stops` (user agent, wait file) |
| 403 at the login is good | `gl-login` |
| `CI_JOB_TOKEN` is a source | `gl-token` |

Mutants of the code of 353j1 (2026-12-27), each in a copy. All 9 die. They close the 2 rows "Not found, missing test" of section 17.

| Mutant | Dies in |
| --- | --- |
| The next page is compared with `https://gitlab.com` only | `gl-next-outside` |
| The next page is compared as a start of text with no `/` (`on_base`) | `GitlabstopTest`, `gl-next-outside` |
| `PickIndex.host_list!` does not pass `typed` | `gl-no-hint` |
| `ToolFlow` does not pass `typed` | `gl-no-hint` |
| `no_repo` ignores `typed` | `GitlabstopTest`, `gl-no-hint` |
| `PickIndex` passes the project in place of the typed name | `gl-no-hint` |
| `Init` passes the project in place of the typed name | `gl-no-hint` |
| `GitRef` does not refuse a sha of gitlab.com | `GitlabstopTest`, `gl-sha-no-git` |
| `ToolInstall.read` does not refuse a sha | `GitlabstopTest`, `gl-sha-no-git` |

Mutants of 353j2 (2026-12-27), each in the throwaway copy. 9 of 10 die.

| Mutant | Dies in |
| --- | --- |
| `on_base` does not read `%2e` | `GithubTest` |
| `channel add` takes the URL of an asset | `GitlabchannelTest` |
| `release_tag_of` does not read a permanent link | `GitlabchannelTest` |
| The shape of gitlab.com is `forgejo-release` | `GitlabchannelTest`, 3 L2 cases |
| A size of 0 is `0 B` | `GitlabchannelTest`, 3 L2 cases |
| A web page of a download stops gitlab.com | `gl-channel-refusals`, `gl-download-page` |
| git does not read the wait file for gitlab.com | `gl-git-stops`, 4 more |
| No check of the size of the hash file after its download | `gl-channel-refusals` |
| T8 says `owner/repo` | `GitlabgitTest`, `gl-git-stops` |
| A source of one part passes `host_source_check` | Lives: the same result. The reader of the name refuses one part before it (`GitlabchannelTest` has the row) |

Mutants for Q767-17 and Q767-19 (2026-12-27), each in the throwaway copy. All 7 die.

| Mutant | Dies in |
| --- | --- |
| The sum adds 0 | `ConsentTest`, `TotalsizeTest`, `gl-channel-sum` |
| Only the first size is looked at | `TotalsizeTest`, `gl-channel-sum` |
| The sum of all sizes of the list, not of `fetch` | `ConsentTest`, `TotalsizeTest` |
| `DownloadAsk.totals` adds the sizes itself | `gl-channel-sum` only |
| `--git` takes a shown part of github.com | `ToolTest`, `t23-sha-shown` |
| `ToolGit.read` gives `NotGit` for a shown part and a sha | `ToolTest`, `t23-sha-shown` |
| The command of `tln x` keeps the shown part | `XCmdTest`, `t23-sha-shown` |

### Old tests that change

| Test | Why |
| --- | --- |
| `HostTest` (68, 176, 417, 431 and each list of prefixes), `LoginTest`, `login/lg1-login`, `lg2-refused-input`, `lg4-sources` | The prefix is known. The list of the hosts has one more row |
| `RunscriptTest:619` | `gitlab.com/...` as a host that is not in the table. Now `git.example.org` |
| `GitprogramTest:76` | `gitlab.com/...` gets the text of R-HO1 |
| `ChanneladdTest:38`, `:57`, `channels/ch12-add-errors`, `ch12-add-order` (353j2, done) | gitlab.com is a source. Use a host that is not in the table (`git.example.org`). The hint has `gitlab:<group>/<repo>` |
| `GitlabstopTest` (last expect), `gl-sha-no-git` (353j2, done) | A sha with no `--git` is a git source |
| `gl-tool`, run 10 (353j2, done) | `--git` works |
| `ConsentTest`, `optional_round`, row "an id with no size" (353j2, Q767-17, done) | The size of the round is 0 (not known), not 100 |
| `ToolTest`, 3 rows (353j2, Q767-19, done) | `--git`, `--path` and a sha "not built yet" are removed. The new expect reads the line as the command does (`ToolGit.read`, then `ToolInstall.read`) |
| `XCmdTest`, the row of `acme/foo@dd03c09e` (353j2, Q767-19, done) | The new text. 8 more rows |
| `tests/scenarios` (L3), `GitprogramTest`, `HostchannelsTest`, `CacheviewTest` | Searched for 353j2: no change |
| `hosts/i2-key-other-host` | `gitlab.com/acme/x` gets the text of R-HO1. Keep today's text with another host |
| `registry/hn-other-host-stops` (p7) | `gitlab:acme/*` is a good pattern. Use `rad:acme/*` |
| `PickTest:199`, `HeaderspellingTest`, `PrivacyTest`, `ToolbincheckTest`, `MovecheckTest:63`, `move/mv4-usage-stops`, `registry/hs5-refuses-other-groups` | gitlab.com as "another host", with URLs in the form of GitHub. No change: green with the throwaway code too |

### Red run of 353j1 (2026-12-27)

`cli/` has stubs only: `check` and `fmt` pass. The same tests were green with a throwaway implementation (all L0 drivers; L2: 1415 passed; then `gl-download-page` with the L2 groups `hosts`, `fetch` and `channels`), so each test can pass.

| Test | Red | Reason |
| --- | --- | --- |
| `l0-60` (`GitlabnameTest`, `GitlabpageTest`) | 25 of 26 | No row in the host table, and the stubs |
| `l0-61` (`GitlabdownloadTest`) | 2 of 3 | A web page is still a stop of the host; the text T10 |
| `l0-50` (`HostapiTest`) | 4 | The URLs, the cache dir, the owner `.wait`, the downloads |
| `l0-55` (`LoginTest`) | 4 | The token plan, the check, the texts, the host list |
| `l0-49` (`HostTest`) | 2 | The prefix list |
| `l0-58` (`GitprogramTest`) | 1 | The text of `gitlab.com/...` |
| L2, 12 new cases `hosts/gl-*` | 12 | `gitlab:` is an unknown prefix; in `gl-audit` the URL has no name; in the login cases the host is not known |
| L2, 5 old cases | 5 | The lists and the text of `gitlab.com/...` |
| All other tests | 0 | L2: 1399 passed |

Green from the start (guards): 1 expect of `l0-60`, 1 of `l0-61`, and the limit row of `HostapiTest` (429 with 1800 s).

Mutants of the throwaway code: the 9 of the table above and "cache dir with no `/-`". Each died in L0. `/<shown>` with no `/-/` and "tag not compared" did not build for L2, so only L0 shows them. `released_at` only is not seen in L2.

### Red run of 353j2 (2026-12-27)

`cli/` has no change and needs no stub: `check` and `fmt` pass. With a throwaway implementation, all of L0 of the files of this part and all of L2 are green.

| Test | Red | Reason |
| --- | --- | --- |
| `l0-63` (`GitlabgitTest`, `GitlabchannelTest`) | 8 of 14 | `--git` refuses gitlab.com, a channel does not take it, `0 B`. The 6 others are guards |
| `l0-2` (`GithubTest`) | 1 | `on_base` takes `..` |
| `l0-9` (`ChanneladdTest`) | 1 | The hint has no `gitlab:` |
| `l0-62` (`GitlabstopTest`) | 1 | A sha is a usage failure |
| L2, 6 new cases | 6 | The same reasons |
| L2, 4 old cases | 4 | `ch12-add-errors`, `ch12-add-order`: the hint. `gl-sha-no-git`, `gl-tool`: the refusal of 353j1 |
| All other tests | 0 | L2: 1415 passed |

Second part, for Q767-17 and Q767-19 (against `cli/` of fe4aea4c1). `Consent.total_size` is not in the code, so `l0-64` does not compile. No stub: the code step adds it.

| Test | Red | Reason |
| --- | --- | --- |
| `l0-64` (`TotalsizeTest`) | does not compile | `Consent.total_size` does not exist |
| `l0-4` (`ConsentTest`) | 1 | The sum adds 0 |
| `l0-1` (`ToolTest`) | 1 | `not built yet`; a shown part of github.com is taken as a repository |
| `l0-7` (`XCmdTest`) | 1 | The old text |
| `gl-channel-sum` | 1 | Runs 2 and 3: `73.4 MB` and `70.1 MB`. Run 1 is a guard |
| `t23-sha-shown` | 1 | The old texts. Run 1 sends `GET https://api.github.com/repos/acme/tools/foo/commits/dd03c09e` |

The texts (proposal, TW24):

| Line | Text |
| --- | --- |
| `tool install <name>@<sha>`, github.com or a short name | `--git takes a GitHub repository as owner/repo, not '<name>'` |
| `tool install <name>@<sha>`, another host | `--git takes a repository as <form>, not '<name>'`, with the form of the host (`codeberg:owner/repo`, `gitlab:group/repo`) |
| `tln x <name>@<sha>` | `'<sha>' in '<name>@<sha>' is a git ref, and tln x does not build git refs. To build the app, run: tln tool install --git <repository>@<sha> (with --path <dir> for an app in a subdirectory)`. For a short name: `--git <owner/app@<sha>>` |

## 15. Found in the present code

| Place | What | Proposal |
| --- | --- | --- |
| `Clock.parse_offset` | One fraction of a second in a release time makes the whole page bad | `GitlabPage` cuts it. `Clock` stays |
| `HostApi.stop_with` | It does not read `RateLimit-Remaining` and `RateLimit-Reset` | Decided: leave it. GitLab sends `Retry-After` |
| `HostApi.download_stop` | A 429 of curl always waits 60 s, also when the host said 1 hour | Decided: leave it |
| `HostApi.index_dir` for a Forgejo host | An owner `.wait` (`codeberg:.wait/x`) makes a dir with the name of the wait file. Then no wait is kept for that host | Decided: in 353j1. Refuse an **owner** with a `.` at its start (a repository `.profile` is legal). One L0 row for a Forgejo host |
| `Consent.roc_install` | A size of 0 shows `0 B`. A Forgejo asset with no `size` too | Decided: T6 for each host, in 353j2 |
| `Host.source_of` | It splits at the first `/`; `path_source` puts all but the last part in `owner` | `Host.cut_path` in both |

## 16. Not tested

- The line counts of the split are estimates.
- 353j2: the real program git with gitlab.com and a real compiler archive. L2 has fake processes. L3 cannot take the place of `https://gitlab.com`.
- 353j2: the questions of T6 in a command (section 10): no command shows them today for a build of a channel.
- 353j2: Q767-18 and Q767-20 (17 and 19 have tests, section 18).
- The real `403` of a token with too few rights (L6).
- An object store after the redirect: it was not seen.
- Section 9.3 was made by reading and by text search. A split in another form (a byte search for `/`) was not found, but no tool proves that there is none.
- Whether roc itself (with no Talon) follows the 2 redirects of a permanent link.
- Windows: long paths of the cache with many groups.

## 17. Code step of 353j1 (2026-12-27)

Final run on the final code: `check`, `fmt`, `l0`, `l2`, `selftest` and `w0` pass. `l3` has 160 passed and 1 failed: `login/lo1-hosts-json`, a test that is not up to date (below). With its correction in a copy, it passes. The code step did not change a test (sha256 list, 512 files). The lead corrected `lo1-hosts-json` in the review.

### Differences from the contract

| Place | Difference |
| --- | --- |
| `Host.host_of_url` | It needs a path that is not empty: `GitprogramTest:314` has `outside_url("https://git.sr.ht/")` = `False` |
| `Github.index_dir`, `HostApi.index_dir` | `repo_dir` accepts an owner with more parts, so `Github.index_dir` has its own guard for one part. `HostApi.index_dir` refuses an owner that starts with `.` on each host: `.wait` is there |
| `HostApi.list!` | New optional field `typed`: the name of the caller. `releases!` knows only the repository, and a typed name with `/-/` must not get the second half of T3 |
| `Fetch.stops!` | It gives `{ stops, pages }`. A web page fails only its own download |
| A sha with no `--git` (`tln roc install gitlab:a/b@<sha>`) | The text of `--git` (exit 2), before any request. With no change, the command read the compiler list of the registry. `tln tool install gitlab:a/b@<sha>` has the old text `a git ref needs --git` (exit 2). Both until 353j2 |
| Rule texts | R-HO30 to R-HO33 also have the text T3, the hint, the warnings T1 and T2 (short). R-HO33 has no word about the hash file of a compiler: that comes with 353j2 |

### Places that the tables of section 9 do not have

| Place | Change |
| --- | --- |
| `Github.index_dir` | Above |
| `AuditReport` (the host of a name that is no name of the table) | `Host.host_of_url`: a URL of gitlab.com that is no permanent link has a host |
| `AppName.local_choice` for `<host>/<path>` | It had the same fault as row 14. `Host.is_repo_name` corrects it |
| `GitRef.sha_source` | Above |

### New mutants (not in section 14)

| Mutant | Dies in |
| --- | --- |
| `same_name` does not compare the host | L0 (`GitlabnameTest`), L2 (`t10-tool-install`, `t23-tool-git`) |
| A 301 has the general text | L2 (`gl-stops`) |
| `Fetch` treats a web page of gitlab.com as a stop of the host | L2 (`gl-download-page`) |
| `gitlab:group/*` covers subgroups | L0 (`GitlabnameTest`) |
| `audit` finds the host only for a permanent link | L2 (`gl-audit`, `au1-git-tool-not-sent`) |
| An owner that starts with `.` has a cache dir | L0 (`HostapiTest`) |
| The offset of a time with a fraction is dropped | L0 (`GitlabpageTest`) |
| A URL of the package registry has an index | L0 (`GitlabnameTest`), L2 (`gl-audit`) |
| A 403 with a web page is a scope failure | Not found: no change of behavior. `stop_of` reads the page first |
| `PickIndex` does not pass `typed` | Not found at first. Now L2 `gl-no-hint` (section 14) |
| A `next` page on `https://gitlab.com/` but not on `/api/v4` is followed | Not found at first. Now L0 `GitlabstopTest` and L2 `gl-next-outside` (section 14) |

### A test that is not up to date

`tests/scenarios/login/lo1-hosts-json` (L3) has the list of `tln login` with no line for gitlab.com. The table "Old tests that change" does not name it. The code step does not edit tests. The correction is one line after `codefloe.com   stored` in `expect/stdout`: `gitlab.com     none`.

## 18. Code step of 353j2 (2026-12-27)

Final run on the final code: `check`, `fmt`, `l0`, `l2` (1427 passed), `l3` (161 passed, 29 skipped), `selftest` and `w0` pass. The code step did not change a test (sha256 list, 199 files).

### Differences from the contract

| Place | Difference |
| --- | --- |
| `Channel` | `source_check` keeps its form for 2 parts. A project of gitlab.com has its own check, `project_check`: 2 parts or more, each with the same rule |
| `release_tag_of` | The form `/releases/download/` is read as before, with no check of the host. The permanent link is read with `Host.release_of`, so only on a host of the kind `Gitlab` |
| T6 | 2 functions in `Consent` give the text: `size_known` (in brackets) and `size_after` (after the count in a question). The prompts of the tools and of `NoRankPure` use them too |
| `on_base` | The query and the fragment are not in the path: `?after=..` is good. A URL that is refused has the present text of a foreign `next` (exit 15) |
| Q767-17 | `Consent.total_size` is used by `DownloadAsk.totals` (`roc use`, the plan of a nightly, `tool update`) and by `optional_round`. An id with no row in the list of sizes has size 0, so the sum of its round is not known |
| Q767-19 | `ToolInstall.read` no longer has a text for `--git`, `--path` and a sha: `ToolGit.read` reads them first. A sha that comes there is a failure of kind `Internal` (no command gives it) |
| Rule texts | R-SL10, R-T23, R-CH11, R-CV3 and R-CV6 have gitlab.com or Q767-19 too. Section 11 does not name them |

### Places that the tables of section 9 do not have

| Place | Change |
| --- | --- |
| `Channel.shapes` | `gitlab-release`. Without it each table is `is not a channel shape`. The table of `config.toml` that `channel add` wrote was then a fault for each command |
| `GitRef.repo_of` for github.com | `acme/tools/foo` was the owner `acme` and the repository `tools/foo`, also in 353h. Then `--git acme/tools/foo@main` sent a request. Now it is the usage failure (found by the test agent) |
| `GitFetch`, `HostApi.after_download!`, `Nightlies.host_asset` | No change: 353j1 has the kind `Gitlab` there. The archive and the hash file of a compiler follow R-HO33 with no new code |

### New mutants (not in section 14)

Each in a copy, with L0 (8 drivers) and L2 (`hosts/`, `channels/`, `tool/t23-tool-git`). All 10 die.

| Mutant | Dies in |
| --- | --- |
| `on_base` reads the query as a part of the path | L0 (`GithubTest`) |
| `on_base` refuses only `..`, not `.` | L0 (`GithubTest`) |
| A sha of a name with a shown part is not a failure of `ToolGit.read` | L0 (`ToolTest`), L2 (`t23-sha-shown`) |
| The command in the text of `tln x` keeps the shown part | L0 (`XCmdTest`), L2 (`t23-sha-shown`) |
| `release_tag_of` takes a permanent link with no file | L0 (`GitlabchannelTest`) |
| `DownloadAsk.totals` adds the known sizes | L2 (`gl-channel-sum`) only |
| A shown part of github.com is a part of the repository | L0 (`ToolTest`), L2 (`t23-sha-shown`) |
| The ref of a git source of gitlab.com is not checked | L0 (`GitlabgitTest`) |
| A web page in place of the archive has the text of the hash check | L2 (`gl-channel-refusals`) only |
| A project with `.git` at its end is a channel source | L0 (`GitlabchannelTest`) |

### Not tested

- A real compiler archive of gitlab.com, and a full build of an app from it.
- Seen live by the lead, 2026-12-27, with the real program and no token: `tool install --git` of `gitlab:gitlab-org/api/client-go@main` (the source came; no `main.roc`: exit 2), of a branch that is not there, and of a project that is not there (exit 2 for each).
- The failure of kind `Internal` in `ToolInstall.read`: no command gives it.
- A `next` page with a part `..` in a command: only L0 (`GithubTest`) has it.
