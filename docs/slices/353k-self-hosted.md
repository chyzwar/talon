# 353k Self-hosted Forgejo and GitLab servers

Phase: P1. Status: design, on hold, 2026-12-27: the user decides if self-hosted servers are built, and when (Q768-7). Only Q768-9 A (no hash of an unknown host goes to a registry) is built, as part 353k0 (section 17). The other parts have no code and no tests. Decision row: Q768 (only Q768-9 and Q768-15 to Q768-20 are decided). New rules: R-HO36 to R-HO42 (proposal). **The ids of the rules move:** R-HO36 is now the rule of 353k0 (R-HO40 in this design). When the other parts are built, R-HO36 to R-HO39 of this design move by one, to R-HO37 to R-HO40. R-HO41 and R-HO42 stay. Base: 50144a21d (353j1) with the 353j2 working tree (the call counts are from there).

Source: `docs/slices/353-more-hosts.md` (row 353k), 353a (names), 353b to 353j, CLI 6.8 (trust of channels, R-CH10, R-CH11).

Marks: `code` = read in this repository. `doc <x>` = read in the public documentation of Forgejo or GitLab. `n.c.` = not confirmed. No code host was asked.

Words: "built-in host" = a row of the constant table in `Host.roc`. "Set host" = a host with a table in `config.toml`. "Unknown host" = each other host. "Host text" = `git.example.org`, with the port when it is not 443: `git.example.org:8443`. "Base" = the path of the server below its host: `gitlab` in `https://example.org/gitlab`.

## 1. Scope

| In | Out (section 8) |
| --- | --- |
| Releases that a person can download with no login, on a Forgejo or GitLab server of a company or a group | Projects that need a login for a download |
| Packages, platforms, tools, `init --platform`, `outdated`, `update`, `upgrade` | `http://` |
| `tln login <name>`, `tln logout <name>` | A certificate of a private CA, for the release lists (part 353k3) |
| `--git` with a port, `min-release-age` patterns, compiler channels | A `hosts` table in `talon.toml`; detection of the kind |

353 decided: a table in `config.toml` only, `kind` is written by the user, and names stay `host/path`. This design keeps all three. It changes the key of the table (Q768-1).

### What happens today (code)

| Input | Result |
| --- | --- |
| A release URL of an unknown host in a header | An anchor (R-DI11). `install` downloads it. `update` prints `fixed: <host> has no index without a registry` |
| `tln add git.example.org/acme/x` | Exit 2 before a request with its name: `FullName:232` finds no GitHub name. A key of `talon.toml` stops in `Vars.roc:123`. Read in the code, not run |
| `tln add git.example.org:8443/acme/x` | Exit 2, as the row before: `Host.prefix_of` takes no prefix with a `.` |
| `tool install --git git.example.org/acme/x@main` | Works, with the program `git` (R-HO24). A port is refused (Q765-7) |
| `[hosts.x]` in `config.toml` | The warning `unknown key hosts` |

**With no `[hosts]` table, each of these results stays the same**, except the hash of an entry (Q768-9) and the port of `--git`. This is the main invariant of the slice.

## 2. The table (R-HO36)

```toml
# config.toml
[hosts.work]
kind = "gitlab"                              # or "forgejo"
url = "https://git.example.org:8443/gitlab"
```

| Item | Rule |
| --- | --- |
| `<name>` | `[a-z][a-z0-9]*`, 2 to 24 characters. No `-`, so `TALON_TOKEN_<NAME>` has one meaning |
| `kind` | `forgejo` or `gitlab`. Gitea is not promised: its API is similar, but nobody tested it |
| `url` | The address of the front page. One key holds the host, the port and the base. A `/` at the end is dropped |
| API base | Talon makes it: `<url>/api/v1` or `<url>/api/v4`. There is no key for it |

Checks. Each failure is exit 19 in the form `<path>:<line>: <text>` (R-TF4). The check of all tables comes before any request.

| # | Case | Text |
| --- | --- | --- |
| C1 | Bad name | `hosts.My-Host: 'My-Host' is not a host name for tln: use 2 to 24 characters of a-z and 0-9, with a letter first` |
| C2 | A built-in prefix, or `roc`, `talon`, `http`, `https`, `file`, or a channel word of R-CH3 | `hosts.gitlab: 'gitlab' is a reserved host name` |
| C3 | A missing key | `hosts.work: missing key url` (no hint, as R-CH10) |
| C4 | Unknown kind | `hosts.work.kind: 'gitea' is not a kind of host: use forgejo or gitlab`, with the R-TF8 hint |
| C5 | Not a string; not a table | `hosts.work.url: must be a string`; `hosts.work: must be a table` |
| C6 | `http://` | `hosts.work.url: must start with https://` |
| C7 | User info, query, fragment, `:443`, port 0 or above 65535, an upper case host, an IPv6 address, a host with no `.`, a base part that is empty, `.`, `..`, starts with `-`, or has a character outside `A-Za-z0-9._~-` | `hosts.work.url: '<url>' is not the address of a server: use https://host[:port][/path]`. With user info the text shows `hosts.work.url: must not have a user name or a password`, and never the URL |
| C8 | A built-in host, one of its subdomains, or `api.github.com`, `*.githubusercontent.com`; with any port | `hosts.work.url: tln knows gitlab.com already: write gitlab:<path>` (for a subdomain: `hosts.work.url: 'x.gitlab.com' belongs to a host that tln knows already`) |
| C9 | The host of the registry of this run | `hosts.work.url: '<host>' is the registry` |
| C10 | Two tables with one host text | `hosts.work.url: hosts.other has the same host` |
| C11 | An unknown key | Warning `unknown key hosts.work.port` |

- C8 compares with no letter case and without a dot at the end. So `GitHub.com.` cannot pass.
- A host must have a `.`. Without it, `git/acme/x` is also the GitHub package `x` of `git/acme`. `localhost` is refused for the same reason.
- A later `tln` can add a built-in host with the word of a user table. C2 then stops with exit 19, and the user renames the table. The files of a project do not change, because the word is never in them (section 3).
- `read_lenient` (used by `tln tool update talon`) ignores a bad table with a warning, so a bad table never blocks the update of `tln`.

## 3. Names, and what Talon writes (R-HO37)

| Text | Read as | Written in files and output |
| --- | --- | --- |
| `work:acme/x` | A typed form. Only on the command line | `git.example.org:8443/gitlab/acme/x` |
| `git.example.org:8443/gitlab/acme/x` | The name | The same |
| `git.example.org/acme/x/-/engine` | Package `engine` of `acme/x`. `/-/` for both kinds | The same |
| `https://git.example.org/acme/x` | Refused: `Write git.example.org/acme/x.` | |

- `/-/` for Forgejo too: the reader of a file has no table, so the name must say itself where the project ends. For `codeberg:acme/x/engine` nothing changes.
- The first part of a name is a host when it has a `.`. A `:` after such a part starts a port. A prefix never has a `.`, so `work:8443/x` and `git.example.org:8443/x` cannot be confused.
- A prefix of `config.toml` in a file (`talon.toml`, a pattern, a channel `source`) is exit 19: `'work:acme/x': work is a name of your config.toml. Write git.example.org/acme/x.` With no such table, it is the unknown prefix of today.

| File | What it has | Another person with no table |
| --- | --- | --- |
| `main.roc` | The full release URL, as for each host | Builds and installs. `update` prints a `fixed:` line (T2) |
| `talon.toml` `[tools]` | The key `"git.example.org/acme/app"`, `ref`, `url` | `install` uses `url`. With no `url`, or for `update`: T1 |
| `talon.toml` patterns, `[channels]` | `git.example.org/acme/*`, `source = "git.example.org/acme/roc"` | The pattern works. The channel: section 7 |
| Lock data | URLs and hashes, no new member | Works |
| `tools.json` | The name and the URL. It is of this machine | After the table is gone: T1 for a named tool, T2 in `tool update` of all tools |

No file format changes. An older `tln` gives the warning `unknown key hosts` and treats the host as unknown.

## 4. Trust (R-HO38)

A project can name any host. Only `config.toml` makes Talon use it.

| Source of the request | Unknown host | Set host |
| --- | --- | --- |
| Release list, `.roc-version` hint | **Never** | Yes, below the API base |
| Token | **Never** | On the API base only |
| Download of a full URL in a header, or of a `url` in `[tools]` | As today | As today, with the request rules of R-HO12 to R-HO16 |
| `--git` | As today: the user types it, or a tool table has it | As today |

| | Channels (R-CH10, R-CH11) | Hosts |
| --- | --- | --- |
| Table in `talon.toml` | Allowed, but it gives no trust | Not used: a warning (T6) |
| Consent | `tln roc channel add <name>` | The user writes the table. T1 prints the lines |
| `--yes`, `TALON_AUTO_INSTALL` | No consent | No consent |
| Stop | Exit 19, before any request | Exit 2 for a typed name, 19 for a name in a file, before any request |

Attack cases:

| A cloned project has ... | Result |
| --- | --- |
| `[hosts.work]` with the address of an attacker | Ignored, warning T6 |
| `[tools]` key `10.0.0.1/admin/x` | T1, no request |
| A header URL `https://10.0.0.1/...` | **One GET, as today.** `tln install` and `roc` itself do this for each URL (R-FE8). The slice does not make it better or worse. It has no token and its bytes must match the hash |
| A name of another project on a set host | A GET of its release list, with the token. The answer stays on this machine. The parts are encoded and `..` is refused, so no other API path can be reached |
| A `next` link to another address | R-HO9: exit 15, no request |

The text of T1 names the exact host. The user must decide if the host is right, so T1 does not offer to write the table.

## 5. Tokens (R-HO39)

| Item | Rule |
| --- | --- |
| Command | `tln login work` or `tln login git.example.org:8443`. The host must be set |
| Variable | `TALON_TOKEN_WORK`, before `hosts.json` |
| Key in `hosts.json` | The host text, with the port: `"git.example.org:8443"`. The base is not in it. The format stays 1 |
| Never read | `GITLAB_TOKEN`, `CI_JOB_TOKEN`, `GITEA_TOKEN`, `.netrc` |
| Where it goes | Only to HTTPS URLs on `<url>/api/v1` or `<url>/api/v4`, with the same port and base (R-HO9). The compare ends at a `/`: `/api/v4x` is not on the base |
| Redirect | Never followed with a token. A 301 of the list: T4 of 353j |
| Check at login | As the kind: Forgejo `GET <api>/user`, GitLab `GET <api>/namespaces?per_page=1` |
| Other port or host in the table later | The stored token stays with the old key and is not sent to the new one. The variable follows the name of the table |
| `tln logout <host text>` | Works also when the table is gone. Else the token could not be deleted |
| `tln login` with no host | Shows each set host after the built-in ones |

A server can ask for a login for each page and for the API (Forgejo: `REQUIRE_SIGNIN_VIEW`, default `false`, doc config-cheat-sheet). With a token, Talon can read its list, but the download then gives a login page. Talon says so (T4) and does not send the token with the download (Q768-7).

## 6. Privacy (R-HO40)

The host text can be a secret, so the rule is simple: **no request to another host has any part of it.**

| Place | Rule |
| --- | --- |
| Registry: closure query | No group, name or URL (already so). **New:** no hash of an entry or a tool that is not on a built-in host, also with no table (Q768-9) |
| Registry: compat, probe results, log | None. R-SH3 filter 4 keeps the results out already: a hash that the registry does not know is not shared |
| `audit` | The entry is `not checked`, with the text of a built-in host (`tln audit does not read the releases of <host>`). Its hash is not in the query |
| `share` | Results with such a package stay on this machine |
| `publish` of a GitHub package with such a dependency | The URL is in the public archive, so the author has published it. A warning before the publish: T7 (Q768-10) |
| `User-Agent` to the set host | `tln/<version>`, as each host. No other data |
| Output, `--json`, `setup --check`, failure texts | They show the host: they stay on this machine. A CI log can be public. No text shows a token |

Today the hash of a header entry of an unknown host goes to the registry (`ClosureRequest.request` takes each release URL). A hash alone does not name the host, but it tells the registry that a private archive exists, and who else uses it.

## 7. How the table goes through the code

### 7.1 Where the constant table is read (code)

| Function of `Host` | Callers |
| --- | --- |
| `of_name` | `Age:139`, `AppName`, `AuditCheck:248`, `AuditReport:80`, `Channel:49`, `GitRef:83`, `Ident:126`, `Index:21`, `Init:240,484`, `InstallPlan:80`, `Ref:148`, `ToolFlow:209`, `ToolInstall:385`, `XCmd:145` |
| `read_name` | `Init:466`, `MoveCheck:52`, `Ref`, `ToolManage:228`, `ToolsToml:122` |
| `repo_parts` | `Channel:76`, `HostApi:228`, `PickIndex:84`, `ToolFlow:397` |
| `source_of` | `GitRef`, `ToolUpdate:82` |
| `is_repo_name` | `AppName`, `HostApi`, `Ident`, `Index`, `Init`, `PickIndex` |
| `with_shown` | `AppName`, `Ident`, `Index` |
| `other_host` | `FullName:232`, `IndexQuery:79,120`, `InstallPlan:80`, `Lookup:328`, `PickFlow:143,282`, `PickIndex:67,314` |
| `outside`, `outside_url` | `ToolFlow:195,206,212`, `AuditFlow:81`, `ToolsStep:352` |
| `of_url`, `host_of_url`, `release_of` | `AuditReport:83`, `Ident`, `Index:236,411`, `Manage:511`, `Nightlies:808`, `Channel`, `GitlabPage`, `HostApi` |
| `api_host_of_url` | `Channel:415`, `Download:49,70`, `Fetch:309`, `HostApi:118`, `InstallPlan:79`, `ToolBinUse:68`, `Toolchain:350` |
| `is_host` | `Ident:261` |
| `hosts` | `Channel:1036`, `Login:17` |
| `names_host`, `refused`, `refused_text`, `unknown_text` | `Age:144`, `AuditCheck:247`, `Ref`, `Vars:127` |

About 116 calls in about 40 modules. `Ident.of_url` stands on this table and has about 125 calls in 60 modules.

### 7.2 Options

| | Way | For | Against |
| --- | --- | --- | --- |
| A | An argument `hosts` in each function | Nothing is hidden | More than 240 calls change, most for a caller that does not need the table |
| B | The kind is a part of the name inside Talon (`gitlab!git.example.org/a/b`) | Few arguments | It can leak into a file or the output. The compiler finds no mistake |
| C | Names and URLs of all hosts are read with no table | Small | The names and `--json` of unknown hosts change today. A caller that takes "no name" for "no request" becomes wrong with no error |
| **D** | **The table is only at the places that decide on a request. `Ident` gets one more field, `place`, for a URL that is not on a built-in host. Its `name` stays `NoName`** | A caller that is forgotten sees an anchor: no request, no leak | Two fields to know |

Recommendation: D. A mistake then gives today's behavior, not a request.

```mermaid
flowchart LR
  C[config.toml] --> L[one load function]
  L --> S[Net.Settings.hosts]
  T["typed work:acme/x"] --> N[Hosts.typed] --> H["host/path"]
  S --> N
  S --> G["gates: may Talon ask this host?"]
  H --> G
  U["header URL: Ident.place"] --> G
  G -->|set host| R[HostApi]
  G -->|unknown| A[anchor or T1]
```

| New (pure, module `Hosts`) | Does |
| --- | --- |
| `Hosts.read` | The table of `config.toml`: checks C1 to C11 |
| `Hosts.typed : hosts, text` | `work:acme/x` to `git.example.org/acme/x`. Called once for each operand, before `Ref.parse` |
| `Hosts.repo : hosts, name` | The `Host` record, `owner` and `repo` for a built-in or a set host. Else `NotSet(host)` |
| `Hosts.of_url : hosts, url` | The `Host` record for a URL. The host text must be equal, with the port and the base |
| `Host.place_of_url` | No table. `<host>/<path>` from `/-/releases/<tag>/downloads/` or `/releases/download/<tag>/`. Else none |

The record `Host` stays as it is. For a set host, `host` is `git.example.org:8443/gitlab` (with the base) and `api` has the full base. `https://${host.host}/<path>` is then right in each place that makes a URL. Two places need the host text with no base: the key of `hosts.json` and the wait file. They call `Host.authority`.

### 7.3 The gates

These places change from `Host.x` to `Hosts.x`. All others stay.

| Place | Decides |
| --- | --- |
| `Index.host_kind`, `direct_kind`, `from_host`, `fixed_line` | Anchor or index |
| `PickIndex:67,84`, `PickFlow:143,282`, `IndexQuery:79,120` | The index of a name. In `IndexQuery`, each name with a host is out |
| `FullName:232`, `Vars:123` | T1 in place of the texts of today |
| `ToolFlow:195` to `212`, `:397`, `ToolUpdate:82`, `ToolsToml:122`, `XCmd:145` | Tools (353k2) |
| `Init:240,466,484` | `init --platform` |
| `HostApi:118,228` | The hint and the list |
| `Download:49,70`, `Fetch:309`, `InstallPlan:79`, `ToolBinUse:68`, `Toolchain:350` | One request at a time, the wait file |
| `Channel:49,76,415,1036` | Channels (353k3) |
| `Login:17`, `HostToken.find!` | Tokens |
| `Age:139` | Patterns with a host text (353k2) |
| `ClosureRequest.request`, `AuditFlow:81`, `ToolsStep:352` | The hash: only URLs of a built-in host. No table is needed |

`Net.from_env` has about 36 calls and `config.toml` is read in 7 places. The first step of the code gives them one function, `Net.load!`, with no change of behavior. A command that does not read `config.toml` today and asks no host keeps `from_env`, with an empty list.

### 7.4 Other parts

| Part | Rule |
| --- | --- |
| Compiler channels | `source = "git.example.org/acme/roc"`, shape `forgejo-release` or `gitlab-release` by the kind of the set host. `<asset>.sha256` is necessary (R-CH19). Two consents: the channel table **and** the host table in `config.toml`. With no host table: T1, exit 19. `tln roc channel add <name> work:acme/roc` |
| `--git` | Stays the program `git` for each host that is not built in, set or not. So the id (`git-<host>-<sha8>`) does not change when a person adds a table. New: a port and a base are allowed. No token goes to git |
| Tools | As 353e: list, then build from the bundle. Never a prebuilt binary |
| Patterns | `git.example.org:8443/acme/*`. It needs no table: a pattern makes no request. A `*` covers one level (Q767-4) |
| Cache dir | `talon/index/<host>[+<port>]/<base>/<path>/-/`, for both kinds. `:` is not possible in a Windows name. The host text is lower case. The path keeps its letter case in the cache |
| Windows names | A part such as `con`, `nul`, `aux` or `com1`, or a part with a `.` at its end, is no dir name on Windows. On Windows, `index_dir` puts `+` after it. This is also a fault for the built-in hosts today (section 15) |
| Letter case | Does not count in the host. In the path: as the built-in hosts, only for a set host (`Ident.same_form`). For an unknown host it counts, as today |
| One request at a time, wait file | For each host with its port: `talon/index/<host>[+<port>]/.wait`. The list, the hint, the downloads and git use it |
| Web page in place of a download | Only this download fails (R-HO33), for both kinds. A wait of 600 s for the full server because of one project with a login is wrong here |
| Limits | GitLab: 429 with `Retry-After`, and the limits for no login are off by default (doc administration/settings/user_and_ip_rate_limits). R-HO14 applies |
| Page size | Forgejo: a server gives at most `MAX_RESPONSE_ITEMS`, default 50, and an admin can make it smaller (doc config-cheat-sheet). Talon follows the `Link` header and does not count, so a smaller page is right |
| Proxies | As today: curl uses the proxy of the system for downloads. For the API, n.c. |

### 7.5 Private certificates

**This is the largest limit.** Many servers in a company have a certificate of a private CA.

| Request | Certificates | Mark |
| --- | --- | --- |
| Downloads, git | curl and git use the store of the system | code (R-DA3) |
| Release lists, login | basic-cli 0.28.1 uses its own list of public CAs (`src/http.rs:207`, `with_webpki_roots`). It does not read the store of the system | code |

So with a private CA, a full URL installs, and `add`, `update` and `login` fail with a TLS failure. basic-cli 0.29.0 can take more CAs (`Tls.Trust`, `AddPem`). Q768-8 has the options.

## 8. Limits, and the split

| Refused or not there | Text or result |
| --- | --- |
| `http://`, also for `localhost` | C6. roc itself takes `http://` for loopback only (R-FE8), so a package of such a server could not be used |
| Projects that need a login for a download | T4 |
| Private CA (until 353k3) | T5 |
| IPv6 address, a host with no `.` | C7 |
| Two servers on one host and port with two bases | C10 |
| Detection of the kind | T3 names `kind` |
| `sourcehut`, Tangled, Gitea, cgit | C4 |
| `yank`, `move`, `publish` to such a host | As the built-in hosts: refused |

The slice must be split:

| Part | Content | Risk |
| --- | --- | --- |
| **353k1** | Step 1: `Net.load!`, `Hosts`, `Ident.place`, with an empty table; all old tests stay green. Step 2: the table, names, packages, `init`, login, the hash rule | High: the gates and the trust |
| **353k2** | Tools, `x`, `[tools]`, patterns, `--git` with a port and a base | Medium |
| **353k3** | Compiler channels; the private CA (needs basic-cli 0.29.0 or later) | Low for channels. The upgrade of basic-cli is a risk of its own |

Between the parts, a tool or a channel of a set host stops with exit 2, as today.

## 9. Files

| File | Change | Part |
| --- | --- | --- |
| `lib/Hosts.roc` (new) | 7.2 | k1 |
| `lib/ConfigToml.roc` | Key `hosts` | k1 |
| `lib/Host.roc` | `place_of_url`, `authority`; a port and a base in `path_source` | k1, k2 |
| `lib/Net.roc` | `Settings.hosts`, `load!` | k1 |
| `lib/Ident.roc`, `Index.roc`, `ClosureRequest.roc` and the gates of 7.3 | One call each | k1, k2, k3 |
| `lib/HostApi.roc` | `index_dir`, `wait_file` | k1 |
| `lib/Login.roc`, `LoginFlow.roc`, `HostToken.roc` | The list of hosts is an argument | k1 |

## 10. Texts (TW24)

| # | When | Exit | Text |
| --- | --- | --- | --- |
| T1 | A name on an unknown host needs a release list | 2 typed, 19 from a file | 4 lines, below |
| T2 | `update`, `outdated` of an entry on an unknown host | - | With `direct` and with a registry, as today: `fixed: git.example.org has no index without a registry` |
| T3 | 404 of the list of a set host | 2 | `no repository git.example.org/acme/x (or it is private). hosts.work in config.toml says kind = "forgejo"` |
| T4 | A web page in place of a download | 15 | `download of <what> failed: git.example.org gave a web page in place of the file. The project probably needs a login, and tln downloads with no token (<url>)` |
| T5 | A TLS failure at a set host | 15 | The text of today, then `. tln does not read the certificates of the system for release lists` |
| T6 | `[hosts]` in a `talon.toml` | Warning | `talon.toml:3: hosts: a host is set in config.toml only. This table is not used` |
| T7 | `publish` with a dependency on a host that is not built in | Warning | `the package uses https://git.example.org/...: persons with no access to git.example.org cannot use it` |
| T8 | `login` of an unknown host | 2 | The text of today (it does not show the word, which can be a token), with the set names in the list, then `Another server needs a [hosts.<name>] table in config.toml` |

T1:

```text
tln does not know the kind of server of git.example.org, so it cannot read the releases of git.example.org/acme/x.
If you trust this server, add these lines to /home/me/.config/talon/config.toml:
  [hosts.<name>]
  kind = "forgejo"   # or "gitlab"
  url = "https://git.example.org"
```

T1 cannot know the base. The last line then has only the host, and the user completes it.

## 11. Rule texts (proposal)

| Id | Text |
| --- | --- |
| R-HO36 | A `[hosts.<name>]` table in `config.toml` sets a Forgejo or GitLab server: `kind` and `url` (`https://host[:port][/path]`). Both are necessary. A name or a host of the host table, and a subdomain of such a host, are refused. One table for each host and port. A bad table is exit code 19 before any request |
| R-HO37 | The name of a repository of a set host is `<host>[:<port>][/<base>]/<path>`, with `/-/<shown>` for a prefixed package, for both kinds. `<name>:<path>` is only for the command line. Talon writes the first form |
| R-HO38 | Only a table in `config.toml` lets Talon read a release list or send a token to a host that is not in the host table. A project cannot give this trust, and `--yes` and `TALON_AUTO_INSTALL` do not. A name on another host stops before any request, with the lines to add. A full URL needs no table |
| R-HO39 | The token of a set host: `TALON_TOKEN_<NAME>`, then `hosts.json` with the key `<host>[:<port>]`. R-HO9 applies, with the port and the base. `tln logout` also takes a key that has no table |
| R-HO40 | No name, URL, group or hash of an entry, a tool or a compiler that is not on a host of the host table goes to a registry or to another host. `tln audit` reports it as not checked |
| R-HO41 | The cache dir of a set host is `talon/index/<host>[+<port>]/<base>/<path>/-/`. Its wait file is in `talon/index/<host>[+<port>]/`. A web page in place of a download fails that download only |
| R-HO42 | A compiler channel on a set host needs its channel table and its host table in `config.toml`. The shape is that of the kind |
| R-HO22, R-HO24 | A Git host can have a port and a base. In the id, `:` is `+` and `/` is `+`. A set host is a Git host for `--git` |
| R-DI11 | "Host table" becomes "host table or a `[hosts]` table" |
| R-HO3, R-HO4, R-HO7, R-HO12 to R-HO16, R-HO31 to R-HO33 | They apply to a set host of the kind |
| R-ID2 | The letter case of the path does not count for a set host |

## 12. Questions (row Q768)

| # | Question | Options | Recommendation |
| --- | --- | --- | --- |
| Q768-1 | The form of the table | A: `[hosts.<name>]` with `kind` and `url`. B: `[hosts."git.example.org"]` with `kind` (353), then `port`, `path`, `prefix` | A: one address to copy from the browser, and a name for `login` and the variable |
| Q768-2 | A command that writes the table (`tln host add`) | A: no, T1 prints the lines. B: yes | A. The user rejected `tln host login` (Q353-3), and the table is written once |
| Q768-3 | The written name | A: `host/path`; `work:` only on the command line. B: `host/path` only, no `work:`. C: `work:path` in files too | A. C gives another person a word with no meaning, or with another host |
| Q768-4 | The shown part on a set Forgejo host | A: `/-/`. B: `/`, as `codeberg:` | A: a reader with no table cannot know the kind |
| Q768-5 | `[hosts]` in `talon.toml` | A: warning, not used. B: exit 19. C: allowed, with consent as a channel | A. C asks a person to accept a server that a cloned project selected |
| Q768-6 | `http://` | A: refuse. B: loopback only | A: roc cannot use the packages of another `http` host, and no test needs it |
| Q768-7 | Projects that need a login for a download | A: not supported. B: send the token with a download of a set host | A: R-HO9, and `roc` with no `tln` cannot get such a package. **But this decides how useful the slice is: a company server with a login for each page works with `--git` only when git itself needs no login. The user must know this** |
| Q768-8 | Private CA | A: T5 now, `ca-file` in the host table with basic-cli 0.29.0 in 353k3. B: read the lists of set hosts with curl, the token through stdin. C: never | A. B makes a second way for a token |
| Q768-9 | The hash of a header entry on an unknown host | A: not sent, also with no table. B: not sent for a set host only. C: as today | A: the server is private before the user writes a table. Cost: Talon reads the archive itself when the registry knows the same bytes |
| Q768-10 | `publish` with such a dependency | A: warning T7. B: refuse. C: nothing | A |
| Q768-11 | How the table goes through the code | A, B, C, D of 7.2 | D |
| Q768-12 | Subdomains of a built-in host | A: refuse. B: accept | A: a name such as `x.gitlab.com` looks like the built-in host |
| Q768-13 | `tln tool update` (all) with a tool on an unknown host | A: the line T2, the other tools go on. B: stop | A |
| Q768-14 | The split | A: 3 parts. B: 2 parts (channels in k2, no private CA) | A |

If only one part is built, 353k1 is useful alone. If Q768-7 A makes the slice too small in use, the alternative is to stop here: full URLs and `--git` work today with no table.

## 13. Live reads (by the lead, before the code)

| # | Read | Why |
| --- | --- | --- |
| K1 | A Forgejo server below a path: the `Link` header and `browser_download_url` | Do they have the base and the port? They come from `ROOT_URL` (doc). A wrong `ROOT_URL` gives assets on another address, and Talon then refuses them |
| K2 | A GitLab server below a path: `direct_asset_url`, `Link` | The same. A relative URL is Beta (doc install/relative_url) |
| K3 | `tln` against a server with a private CA | The text of the TLS failure (T5) |
| K4 | A Forgejo server with `REQUIRE_SIGNIN_VIEW`: a download with no token | 200 with a page, 303, or 404 |

A local server in a container is enough for all four. No public host is necessary.

## 14. Tests

### L0

| Function | Cases |
| --- | --- |
| `Hosts.read` | C1 to C11, one each; `GitHub.com.`, `github.com:8443`, `x.codeberg.org`; a `/` at the end; two good tables |
| `Hosts.typed` | `work:acme/x`, `work:g/s/x/-/e`, `other:acme/x`, `github:a/b`, a host text with a port, a selector `@1.2` |
| `Host.place_of_url` | Both forms; port; base; a URL with `/releases/download/` twice; no release URL |
| `Hosts.of_url` | Other port, other base, `/gitlabx`, other letter case: all none |
| `Ident.of_url` | An unknown host: `NoName` as today, `place` is set |
| `Index.host_kind`, `direct_kind` | Empty table: each old row. Set host: `Indexed` |
| `ClosureRequest.request` | Built-in hash stays; unknown and set host: no hash |
| `HostApi.index_dir`, `wait_file` | Port, base, `con` on Windows, `..` |
| `Login.plan`, `host_of` | `TALON_TOKEN_WORK`; host text; a key with no table for logout only |
| API base compare | `/api/v4x`, other port, `%2e%2e` |

### L2 (`hosts/sh-*`, each with a check that no other request has the host text)

| Case | Shows |
| --- | --- |
| `sh-add-forgejo`, `sh-add-gitlab-base` | List, pick, download. The header has the full URL, port and base |
| `sh-add-registry` | With a registry: no name, URL or hash in its requests |
| `sh-no-table-add`, `sh-no-table-tool` | T1, exit 2 and 19, **no request** |
| `sh-no-table-install`, `sh-no-table-update` | A full URL installs; `fixed:` line |
| `sh-project-table` | `[hosts]` in `talon.toml`: T6, no request to it, also with `--yes` |
| `sh-config-bad` | C2, C8, exit 19, no request |
| `sh-token`, `sh-token-next-outside` | The token goes to the API only, not to the download or another port |
| `sh-login`, `sh-logout-gone` | Section 5 |
| `sh-download-page` | T4, and no wait file |
| `sh-limit` | 429: the wait file has the port. A second server goes on |
| `sh-audit`, `sh-publish-note` | Section 6 |
| `sh-tool`, `sh-pattern`, `sh-git-port` (k2) | 7.4 |
| `sh-channel`, `sh-channel-no-host` (k3) | Two consents |

L3: no new test in 353k1. A fake server needs a certificate that basic-cli accepts, and that is part of 353k3.

### Mutants (only the most difficult)

| # | Change | Found by |
| --- | --- | --- |
| M1 | `[hosts]` of `talon.toml` is used | `sh-project-table` |
| M2 | The token compare ignores the port | `sh-token-next-outside` |
| M3 | The base compare has no `/` at its end | L0 `Hosts.of_url` |
| M4 | The hash of a set host is in the query | `sh-add-registry` |
| M5 | C8 with an exact compare | L0 `Hosts.read` |
| M6 | T1 comes after the first request | `sh-no-table-add` |
| M7 | `place` is given as `name` | L0 `Ident.of_url`, `sh-no-table-update` |
| M8 | The wait file has no port | `sh-limit` |

### Old tests that change

| Test | Why |
| --- | --- |
| L2 cases with a closure query and an entry on `example.org`, `example.com` or `127.0.0.1` | Q768-9: the hash is no longer in the query. 8 old L2 cases change (section 17.6) |
| Tests of a refused port for `--git` (Q765-7): L0 of `Host.source_of`, `GitRef` | A port is good (k2) |

## 15. Found in the present code

1. The hash of a header entry of an unknown host goes to the registry (section 6).
2. basic-cli 0.28.1 does not read the certificates of the system. This is also true for GitHub behind a proxy of a company that opens TLS (R-DA3 is about downloads only).
3. `Ident.safe_part` accepts `con`, `nul` and a `.` at the end. On Windows, the cache dir of `codeberg:con/x` cannot be made (n.c., not run).
4. `Host.other_host` is `False` for a name on an unknown host (`git.example.org/a/b`), so it does not keep such a name out of a query. Today a later check stops the name. In 353k1 it must be `True` for each name with a host, or a set host can get through `IndexQuery:79,120`. L0 test and `sh-add-registry`.

## 16. Not tested

- Servers with an old version of the API. Talon says T3 or the text of a page that does not parse.
- A server behind a login proxy (Cloudflare Access and similar): it gives a web page, R-HO16.
- Two set hosts that are one server with two names: two indexes, two tokens.
- A host whose DNS name points to an internal address: the user set it, so it is trusted.

## 17. Part 353k0

Status: red tests accepted, 2026-12-27, base a3a2c09fe. Code: 2026-12-27 (17.8). Rule: R-HO36 (`DESIGN-CLI.md` 7.3). It is R-HO40 of section 6, only for unknown hosts and with no `[hosts]` table. The tests say R-HO40.

**The rule: the hash of a file that is not on a host of the table never goes to a registry.** A host of the table is a row of `Host.roc`, with `https://` and no port.

### 17.1 The requests

| Place | Request | Before, for an unknown host | Now |
| --- | --- | --- | --- |
| `ClosureRequest.request`: `install`, `add`, `update`, `upgrade`, `verify`, `outdated`, `why`, `init`, `audit`, the second query of `UnknownValues.settle!`, `SuccessorFlow` | `POST /v1/closure`, `hashes` | The hash of each URL of the header | Not sent |
| `IndexQuery.sources` (decides on the guard and the query) | the same | A header with only such URLs makes a query | No query |
| `AuditFlow`, the URLs of `[tools]` | the same | Sent | Not sent (`request` has the filter) |
| `ToolsStep.ensure!`: a `[tools]` entry with a `url` | `GET /v1/artifacts/<hash>/compat` | Sent when the `ref` is a github.com name | No request |
| `tln probe <alias> --share` | `POST /v1/closure`, then `POST /v1/compat` | Both sent | No request |
| The share queue | `POST /v1/compat` | A row goes only when its hash is in an answer of the registry (R-SH3) | As before (Q768-18) |
| Ingest | `POST /v1/releases` | Never: only github.com (R-PU40) | As before |
| `tool install`, `tool update`, `x` | `GET /v1/artifacts/<hash>/compat` | Never: the name decides the host | As before |
| `tool rebuild` | none: it has no evidence step | Never | As before |
| `publish`, `login`, yank and move checks, short names, compiler list, log | no hash of an entry | Never | As before |

The hash of a dependency that Talon reads from an archive (a dep of a dep) is in no request, before and now.

### 17.2 The hosts

| Host of the URL | Hash of a header entry | Hash of a tool |
| --- | --- | --- |
| github.com | Sent, after the privacy guard (R-RG4). As before | Sent (`audit`, compat read). As before |
| codeberg.org, git.pub.solar, codefloe.com, gitlab.com, git.sr.ht, tangled.org | Sent, with no group and no name. As before (353d) | Not sent. As before (353e) |
| Each other host; localhost; an IP address; a host of the table with a port, a user part or `http://` | **Never** | **Never** |

### 17.3 What changes for the user

| Part | Result |
| --- | --- |
| Deps of the entry | Read from its archive, as before for a hash that the registry does not know |
| `<alias>: fixed: not in the registry index` | The same line, also when there was no query (Q768-15) |
| Exit codes, `--offline`, `--frozen`, `--snapshot`, a lock | The same. No command that worked before fails |
| `audit`, text | `note: not checked: <name> <version>: tln audit does not read the releases of <host>` (Q768-16). Before: `the registry has no release of it`. With `direct` the text stays: `no index without a registry`. `--json` stays: `not-indexed` |
| `[tools]` with a `url` on an unknown host | No compat results of the registry. The local results and the installed compilers are used |
| `probe <alias> --share` | The probe runs. Then `nothing to share` and `  not shared: <compiler> any: the package is on a host that Talon does not know, so nothing about it goes to a registry`; `--json`: `"reason":"other-host"`; exit 0 (Q768-17) |
| The same bytes are also a release of github.com that the registry knows | Before: facts, yanks and compat results of that release. Now: none (Q768-19) |

### 17.4 The code (proposal; a trial copy with it was green)

| Function | Change |
| --- | --- |
| `Host.known_url` (new, stub) | `Host.host_of_url(url).is_ok()`. `Host.outside_url` does not change: old tests want `False` for an unknown host |
| `ClosureRequest.request`, `IndexQuery.sources` | Only entries with `known_url` |
| `UnknownValues.unasked` (new, stub) | The hashes that were not sent. `settle!` adds them after `unknown` of the answer: case 3 of R-AP28 |
| `PickFlow.query!` with no source | The notes and the anchors of these entries, with no request |
| `ToolsStep.ensure!` | No `origin` when the URL is not `known_url` |
| `AuditReport.text` | The host in the note |
| `ProbeShareFlow.send!` | Not `known_url`: stop before the first request, reason `OtherHost` (`ShareQueue.Why`; stub: tag and 2 texts) |

### 17.5 Tests

L0: `tests/unit/UnknownhostTest.roc`, driver `l0-65`: 6 `expect`s (`Host.known_url`, `ClosureRequest.request`, `IndexQuery.sources`, `UnknownValues.unasked`, the text of `audit`, the text of `probe --share`).

| L2 case (`hosts/`) | Shows |
| --- | --- |
| `k0-header` | `verify`, `outdated`, `why`, `install`, `update --snapshot`, `upgrade`, `update`: the 3 hashes of github.com are sent, `other` and its dep `deep` are not. `--frozen`, `--offline`: guards |
| `k0-unknown-only` | git.example.org and `http://127.0.0.1:8000`: 9 commands, no closure query |
| `k0-add` | `add` of a github.com package |
| `k0-audit` | A header entry, its dep, and tools on git.example.org and `localhost:8443`; `fmt` of github.com is still sent |
| `k0-tool-url` | The compat read is only for the github.com tool |
| `k0-probe-share` | Text and `--json`; `json` of github.com is still shared |
| `k0-share-queue` | `verify` with `share = true`: no row of the unknown host |
| `registry/k0-settle-no-indexed` (after the code) | `settle!`, the one ingest gets 422: the value that was not asked still ends as `archive` |
| `k0-mirror` (after the code) | `mirror` of git.example.org has the hash of `json` of github.com and is before it: it has the facts of the answer, and no `fixed:` line |
| `probe/k0-share-reasons` (after the code) | 4 facts: `compiler`, `kind` and `result` stay; only the good fact has `other-host` |
| `k0-http-github` (after the code) | Guard: `http://github.com/acme/parser/...`: no hash in the query, the group after the privacy guard. A repository with 404: exit 2, no query |

Red run (stubs), without the 4 cases that were written after the code: L0 6 of 6 red. L2 15 red (the 7 new cases and the 8 old ones of 17.6), 1419 green. With the trial copy: L0 green, L2 1434 of 1434 green. In several of these cases the line `fixed: not in the registry index` is also missing in the red run: the fake answers do not list the hash in `unknown`, because a registry lists only hashes of the request.

| # | Mutant | Found by |
| --- | --- | --- |
| M1 | `request` keeps each host | L0; `k0-add`, `k0-audit`, `k0-header`, `k0-share-queue` |
| M2 | `ToolsStep` has the old check | `k0-tool-url` |
| M3 | `probe --share` sends | `k0-probe-share`, `ps3-share-guard` |
| M4 | Only github.com is a known host | L0; 22 old cases of `hosts/` |
| M5 | `sources` keeps each host | L0; `k0-unknown-only` |
| M6 | No note and no anchor when there is no query | `k0-unknown-only` |

### 17.6 Old tests that change

| Case | Change |
| --- | --- |
| `registry/al2-verify-query`, `ap28-update-unknown`, `sf23-verify-closure-twin`, `sf40-twin-row-over-plain-local`, `share/sh51-send-verify` | The hash of the example.org entry is gone from the body and from `unknown` of the fake answer. The output is the same |
| `registry/ap28-unknown-values` | The same. The `archive` line of that value comes last, and the print of `unknown` does not have it |
| `hosts/sp14-picker-registry` | The hash is gone. New line `far: fixed: not in the registry index`: a real registry gave it before too |
| `probe/ps3-share-guard`, run 3 | Was `shared 1 fact of HQ: ...` with 2 requests. Now `nothing to share` with the reason, and `share.json` counts 1 sent fact, not 2 |

### 17.7 Questions

Decided: A for each. Accepted by TalonRegistry under the standing approval of the user for issue 2, 2026-12-27.

| Id | Question | Options | Recommendation |
| --- | --- | --- | --- |
| Q768-15 | The line for an entry that was not asked | A: `not in the registry index`, as today. B: a new text with the host | A: the result is the same for the user, and no output changes |
| Q768-16 | The text of `audit` | A: `tln audit does not read the releases of <host>` (as codeberg.org). B: as today | A: today's text says that the registry was asked |
| Q768-17 | `probe --share` of such a package | A: the probe runs, `nothing to share` with the reason, exit 0. B: exit 2 before the probe | A: as each other fact that is not shared |
| Q768-18 | A hash that the registry gave in its answer (the user has the same bytes from an unknown host) | A: the queue can send its row, as today. B: never | A: the registry knows the hash, and the row has no URL. But the row says that somebody uses this file |
| Q768-19 | A mirror of a github.com release on an unknown host has no yank and compat data now | A: accept. B: a flag | A: it is the cost of Q768-9 A |
| Q768-20 | `http://github.com/...`, and github.com with a port | A: unknown host. B: as github.com | A: the text is not a release URL of github.com |

### 17.8 The code

Differences from 17.4:

| Place | Difference |
| --- | --- |
| `UnknownValues.unasked` | A hash that a URL of a known host in the same headers has too is left out: the query carries it, so the answer has its facts |
| `UnknownValues.unasked_values` (new) | The values of these hashes with the end `Archive`. `settle!` and `PickFlow.query!` use it. They do not go through `classify`: no ingest, and no label check (case 1 of R-AP28) |
| `PickFlow.anchor_notes!` (new) | The loop that prints the notes and gives the anchors, for the run with a query and the run with none |
| `ProbeShareFlow.send!` | The two reads of `compat.db` stay, so the output names each compiler. The privacy guard has no call. A fact that fails filter 2, 3 or 6 keeps that reason (`ProbeShare.unknown_host`) |
| `ProbeShareFlow.send!` with no source URL | As before. The command never does this: `--share` always has a header entry |

Not in 17.1, found when all requests of `cli/` were read:

| Request | What goes | State |
| --- | --- | --- |
| `groups` of `POST /v1/closure`, for a header entry `http://github.com/<owner>/<repo>/...` that the command can move | The group `github.com/<owner>/<repo>/...`, after the privacy guard (`Index.host_kind` does not read the scheme) | As before. It is no hash, and the name is public. But Q768-20 says that such a URL is on an unknown host. `tln audit` also says `the registry has no release of it` for this entry, because its name is `<owner>/<repo>`. Decided by TalonRegistry, 2026-12-27: no change, the name is public. Guard: `k0-http-github` |

Mutants (in a copy; `l0-65`, `l0-7`, and L2 `hosts/ registry/ share/ probe/`):

| Mutant | Found by |
| --- | --- |
| `settle!` drops the values after an ingest | `ap28-unknown-values`, `ap28-update-unknown` |
| `ToolsStep` checks only `known_url` | `rg4-tool-url-host` |
| The `audit` text also with `direct` | L0; `k0-audit` |
| `settle!` drops the values when no ingest gave 200 or 201 | `registry/k0-settle-no-indexed` |
| `unasked` keeps a hash that a known URL has too | `k0-mirror`. Only when the unknown URL is before the known one: else `unasked_values` takes the known URL, and no output shows it |
| `probe --share` gives `other-host` also for a fact that fails filter 2, 3 or 6 | `probe/k0-share-reasons` |
| `known_url` accepts `http://` | L0; `k0-http-github` |
| `query!` with no source prints the notes and gives no anchors | Nothing. A `Fixed` host is never free or movable, so no output shows it |

Not tested: the anchors of `query!` with no source; the `audit` text of an `http://github.com/...` entry.
