# 353l Releases on sourcehut (git.sr.ht)

1. Status: **approved 2026-12-27, built 2026-12-27** (Q759; contract, texts and red tests). The user decided to build it "blindly", best-effort, and to correct it later if a user complains. **Nothing here is tested against the live site** (section 6.7).
2. A release on sourcehut is a file ("artifact") on an annotated tag. A public file downloads with no token and no redirect, from a stable URL.
3. **The official list of these files (GraphQL) needs an account and a token.** The file name of a Roc package is its hash, so nobody can guess it from the tag.
4. So, with no help from the author, Talon cannot list sourcehut releases for a user with no account.
5. **Recommendation: the author writes the file name on its own line in the tag message.** The RSS feed of the tags has the full message, and it needs no token.
6. One request then gives the version, the time and the file name of the 20 newest tags. No `tln login`, no GraphQL.
7. A tag with no such line is not listed. Its pasted release URL still works in a header, as today.
8. The name is `sourcehut:~user/repo`. It is for packages and for tools, with `direct` and with a registry.
9. Weak points: the author sets the time of a tag, only 20 tags are visible, and authors must know the rule.
10. No live check comes before the code (Q353l-2 = C). An AI agent must send no request to `*.sr.ht`: the robots rules of sourcehut refuse it.

Marks: `code` = read in the server source (mirror, commit f8c7b2d, 2026-12-22). `doc` = documentation. `local` = checked in this repository or on this computer. `n.c.` = not confirmed.

## 0. How the facts were read

`man.sr.ht/robots.txt` refuses "Anything used to feed a machine learning model" and names `ClaudeBot`. So this design read that one file and no other page on `*.sr.ht`. All other facts come from copies on other hosts.

| Id | Source |
| --- | --- |
| R | `https://man.sr.ht/robots.txt` (the only request to a sourcehut host) |
| M | GitHub `sourcehut-mirrors/git.sr.ht`: `gitsrht/blueprints/artifacts.py`, `gitsrht/blueprints/repo.py`, `gitsrht/rss.py`, `gitsrht/access.py`, `gitsrht/templates/ref.html`, `api/graph/schema.graphqls`, `api/graph/schema.resolvers.go`, `api/graph/model/artifact.go`, `cmd/api/main.go`, `cmd/http-clone/main.go`, `schema.sql`, `config.example.ini` |
| H | `sources.debian.org`, package `hut` 0.9.0-1: `git.go`, `client.go`, `srht/gitsrht/operations.graphql`, `srht/gitsrht/schema.graphqls`, `doc/hut.1.scd` |
| W | Web search summaries only (the pages were not opened): `status.sr.ht` 2025-03-17, `sourcehut.org` blog 2025-04-15 and 2025-12-01, `docs.sourcehut.org/git.sr.ht`, the billing FAQ |
| S1, S2 | `man.sr.ht/git.sr.ht/` and `man.sr.ht/graphql.md`, as cited in 353 section 2.2. Not read again |

The mirror is not official. The live site can run another version.

## 1. Facts

### 1.1 Files

| Fact | Mark |
| --- | --- |
| Three ways to attach: the form on the page of the tag; the GraphQL mutation `uploadArtifact(repoId, revspec, file)`; `hut git artifact upload <file> --rev <tag>` (`hut` uses the mutation, also in a build job) | code M, H |
| Only the owner of the repository can upload with the API. A person with write access cannot | code M |
| **The tag must be annotated.** With a lightweight tag the upload can succeed, but the list is empty and the download is 404 | code M |
| The server ties the file to the **commit** of the tag, not to the tag. Two annotated tags on one commit show the same files | code M |
| **A file name is unique in the repository**, not in the tag. Two tags on different commits cannot both have the same Roc bundle | code M (schema, `schema.sql`) |
| Download URL: `https://git.sr.ht/~<user>/<repo>/refs/download/<tag>/<file>` | code M |
| The server sends the bytes itself: no redirect, no token for a public or unlisted repository | code M; live n.c. |
| The `url` field of the API is another URL. It needs the token and is "not guaranteed to be consistent". Never put it in a header | code M |
| Each file has `id`, `created`, `filename`, `checksum` (`sha256:<hex>`), `size`, `url` | code M |
| The owner can delete a file, and then upload other bytes with the same name. There is no replace in one step | code M |
| If the tag moves to another commit, the old download URL gives 404 | code M |
| After a rename of the repository, an old download URL probably fails (the route does not use the redirect that the pages use) | code M; n.c. |
| A size limit for a file | n.c. |
| Draft or prerelease marks | None |

### 1.2 API and other lists

| Fact | Mark |
| --- | --- |
| GraphQL: `POST https://git.sr.ht/query`, `Authorization: Bearer <token>` | code H |
| `user`, `repository`, `references` need the scopes `PROFILE:RO`, `REPOSITORIES:RO`, `OBJECTS:RO`, also for a public repository | code M (schema) |
| A request with no token is refused | n.c. (the auth code was not in the mirror; each client sends a token) |
| Tokens: made by hand on `meta.sr.ht`. OAuth 2.0 needs a registered client | doc H, W |
| Pages: a cursor. 25 results (S2, cited in 353) | n.c. |
| The page code of `references` seems to skip 2 references at each page border (`Next` is the first reference of the next page, and the reader starts 2 after it). Then a list of more than 25 branches and tags is not complete | code M; n.c. |
| Limits: complexity 200 and 3 s for each query (defaults) | code M, S2 |
| Rate limit, and its headers | n.c. |
| Error form: JSON with `errors`. The status codes | n.c. |
| RSS of the tags: `GET /~<user>/<repo>/refs/rss.xml`. **Full tag message, tag name, time of the tagger. The 20 tags with the newest commits. No page 2. No file names** | code M |
| `GET /~<user>/<repo>/refs/<tag>` (HTML) shows the file names and checksums with no login | code M |
| Git over HTTPS works with no token for a public or unlisted repository | code M |

### 1.3 Access, names, other instances

| Fact | Mark |
| --- | --- |
| A private repository with no login: 403 for a download, 404 for the feed and for git. Unlisted: open to all | code M |
| Each owner is `~<user>`. An owner with no `~` is kept for groups, which do not exist yet ("TODO: organizations") | code M |
| Other instances have the same software and paths, on another host. File storage is optional there | code M |
| Bot check: since 2025-03 for the web pages. API and git "unaffected" | W |
| The same check for the feed and for downloads with `User-Agent: tln/<version>` | n.c. |
| A file tree page gave HTTP 418 to a plain client; a file page (`/blob/`) worked | local (`research/license-survey/README.md`) |
| The robots file refuses URLs with `?`, `*.tar.gz`, and the `blame`, `commit`, `log`, `tree`, `raw` pages for all robots. It does not name `/refs/` | R. This is the file of `man.sr.ht`; that of `git.sr.ht` was not read |
| Terms: a ban on collecting data to train models was proposed in 2025. No rule against a package tool was found | W; the present text n.c. |
| Price: maintainers pay, with a free choice for people who cannot | W; n.c. |

## 2. Can Talon list the releases with no token?

Not with the official API. The tag alone is not sufficient: the URL must end with `<hash>.tar.zst`, and the hash is known only from the file.

| Way | No account? | Requests for one repository | Problem |
| --- | --- | --- | --- |
| A. GraphQL with a token | **No** | 1 or more | Each user needs an account and `tln login`. JSON errors, complexity, the page question of 1.2 |
| B. `git ls-remote --tags` | Yes | 1 | Tags only, no file name, no time. Needs `git` |
| **C. RSS feed, file name in the tag message** | **Yes** | **1** | The author must write the line. 20 tags. Needs a small feed reader |
| D. HTML page of each tag | Yes | 1 for each tag | Reads web pages behind a bot check. This is what sourcehut does not want. Refused |
| E. Index file in the repository | Yes | 1 | One more commit after each release, easy to forget, and the web path can get the bot check |
| F. The Talon registry | Yes | 0 to sourcehut | The registry must read sourcehut, so it has the same problem. Issue 2 excludes the bot (Q754) |
| G. `git fetch` of all tags | Yes | 2 or more | All tags with their messages, but also a tree for each tag. Heavy |

**Recommendation: C, and only C.** It works for each user, has the lowest cost for sourcehut, uses a page made for programs, and has no secret. No Roc package is there today with releases that we know, so no author must change old tags.

The line cannot do harm: Talon makes the URL itself, and the hash in the name checks the bytes. A wrong line gives a 404 or an integrity error.

A can come later as an extra source, if authors do not write the line. It is not in this slice.

## 3. Names

| Place | Result |
| --- | --- |
| Name (R-HO1) | `sourcehut:~user/repo`, `sourcehut:~user/repo/<shown>`, with `@<selector>` at the end |
| Shell | `tln add sourcehut:~user/x` needs no quotes in `bash` and `dash` (local). `bash` changes `~` only at the start of a word, or in `x=sourcehut:~root/x`. `zsh`, `fish` and PowerShell: n.c. |
| TOML | `json = "sourcehut:~user/json@^1"`. `~` has no special meaning in a string |
| Cache path | `talon/index/git.sr.ht/~user/repo/`. `~user` passes `Ident.safe_part`. No shell reads the path |
| Header URL | `https://git.sr.ht/~user/repo/refs/download/1.2.0/<hash>.tar.zst`. The URL rules of roc and of `PackageUrl` name no host and accept `~` (local, from the code) |
| Group (R-ID2) | `git.sr.ht/~user/repo/refs/download/{v}/` and the series. Compared as exact text, as for each host that is not GitHub |
| `sourcehut:user/repo` | **Refused**, exit 2 (exit 19 in a file), with no request: `'sourcehut:user/x' is not a package name. Write sourcehut:~user/x.` |
| `git.sr.ht/~user/repo`, `sr.ht/~user/repo` | The first is refused with the right form, as Q757. The second is not in the table |

Why refuse the form with no `~`: one package has one name (Q757), and sourcehut keeps that form for groups.

## 4. What Talon needs

### 4.0 Scope

| In | Out |
| --- | --- |
| Packages: `add`, `update`, `upgrade`, `outdated`, `install`, `init --platform`, the keys and values of `talon.toml` | Compiler channels (353i): `tln roc channel add` refuses sourcehut, as today |
| Tools, built from the source bundle: `tool install`, `tool update`, `x`, `[tools]`, `add --tool` | `tln login sourcehut`, tokens, private repositories |
| `direct`, and a registry: no name, URL or group of sourcehut goes to it. The hash of a header entry stays in the closure query (R-HO36) | Self-hosted sourcehut, GraphQL, web pages, `tln publish` |
| | `--git sourcehut:~owner/app@ref` (353h, Q765): **no change**, it uses the program `git` |

### 4.1 Host table and module

| Item | Value |
| --- | --- |
| Row | `{ prefix: Ok("sourcehut"), host: "git.sr.ht", kind: Sourcehut, api: "https://git.sr.ht" }` |
| Kind | New: `Sourcehut` in `Host.kind`. It is not `Git`. For login, tokens, channels and `source_of` it acts as `Git` does today |
| `Host.api_host_of_url` | Gives `git.sr.ht` too, because R-HO12 to R-HO16 apply |
| `Host.asset_url`, `Host.release_of` | The form `refs/download/<tag>/<file>`. The owner starts with `~`. A tag has no `/` |
| `Index.direct_kind` | `Indexed` for a release URL. Each other URL of the host stays an anchor |
| `HostApi.list_url` | `Sourcehut`: `<api>/~<user>/<repo>/refs/rss.xml` |
| New `cli/lib/SrhtFeed.roc` (pure) | Changes the feed to the release JSON of GitHub. The index reader stays one reader |
| Cache | The changed page, not the feed: the feed has the email of the tagger, and Talon does not need it |
| `Ident.form_name`, `Index` | The path of a release URL comes from the kind: `releases/download` or `refs/download` |
| `Clock.parse_rfc822` | Reads `Thu, 15 Oct 2026 12:00:00 +0200` |
| `HostApi.stop` | For sourcehut, only a web page (root `html`) is a bot check. A 404 is not: the server sends a web page for it. Section 4.5 |

### 4.2 From the feed to candidates

| Feed | Release JSON | Rule |
| --- | --- | --- |
| `title` | `tag_name` | As R-DI5: one `X.Y.Z`. A tag with `/` is not a candidate |
| `pubDate` | `published_at` | R-DI10. The author sets it, and can write an old date |
| Each line of `description` that is only a package file name (R-DI4) | One item of `assets` | White space at the ends of the line is cut. A line with a space or a `/` in it is not a file. The same line twice counts once. Two files with one prefix: not candidates, one warning |
| - | `draft`, `prerelease`: false | A prerelease is only the text in the tag (`1.2.0-rc1`) |
| A lightweight tag (empty `description`) or a tag with no file line | No assets | Not a candidate, no warning |

URL: `https://git.sr.ht/~<user>/<repo>/refs/download/<tag>/<file>`.

### 4.3 Limits, token, cost

| Item | Answer |
| --- | --- |
| Token | None. `tln login sourcehut` does not exist, and Talon sends no token to sourcehut. No change to 353f |
| Politeness | R-HO12 to R-HO16 with no change. The feed has no `ETag` in the code, so a page is used for 10 minutes |
| `.roc-version` hint (R-DI8) | None. It is a web page path. The `roc:` pin in the archive stays the source |
| Private repository | Not supported (N4) |
| Self-hosted | Not here. 353k can add `kind = "sourcehut"` |

| Command | Requests to git.sr.ht |
| --- | --- |
| `tln add sourcehut:~u/x` | 1 feed, and 1 download for each archive that the solver opens (usually 1 or 2) |
| `update`, `upgrade`, `outdated` | 1 feed for each sourcehut repository in the header. `outdated` downloads nothing |
| `install` with the packages in the cache | 0 |
| `install --frozen` on a new computer | 0 feeds, 1 download for each package |

### 4.4 A pasted release URL

With no code of this slice, a URL of the form in section 3 is a release URL for Talon. The entry is an anchor (R-DI11): `install` downloads it and checks the hash, and `update` prints `fixed: git.sr.ht has no index without a registry`. With this slice, the entry moves if the tags have the file line.

When the feed fails, the pasted URL goes on working (Q353l-3):

| Command | The feed of a sourcehut entry of the header fails |
| --- | --- |
| `install`, the range of `talon.toml` permits the URL (or there is no range) | It does not read the feed. The entry works |
| `install`, the range does not permit the URL | Talon must find another release, so it reads the feed: the failure stops the command (exit 15). No file changes |
| `update`, `upgrade` with no name, `outdated` | One warning for each repository. The entry stays, the other entries move, exit 0 |
| `update <name>`, `update <name>@<selector>`, `upgrade <name>` (also a name picked with `-i`), and the failing entry is one of the names | The failure stops the command: exit 15 with its text, and no warning. No file changes, also when the other names are good |
| The same, and the failing entry is not one of the names | Talon does not read its feed. No warning |
| `update json@^9` or `install json@^9` matches nothing, and the failing entry is not one of the names. Also `install` with no name, when the range of `json` in `talon.toml` matches nothing | The second search (R-SP16, R-DI1) reads the lists of the entries that are not named. It takes the failing entry as held, with no warning. So the user sees the usual text and exit code of `json`: `no tuple works: json has no release that satisfies ^9 (...)`, exit 10. No file changes. A bot check writes the wait file, as always |

A command that names an entry never ends with exit code 0 when it did nothing for that entry. "Fails" is each row of the second table of 4.5 that is not the first one. The exit code is the one of that row: 15, and 2 for a 404, as for each other host.

### 4.5 How strict the reader is

`SrhtFeed.to_page : Str -> Try(Str, [WebPage, Unknown(Str)])`. The page is JSON with the form of a GitHub page. It has no email, no name and no message of the author.

| Tolerant (no effect) | Strict (`Unknown`, exit 15) |
| --- | --- |
| The order of the elements. Unknown and inner elements, attributes, comments, a doctype | The answer is not XML; the first element is not `<rss>`; no `<channel>` |
| No `author`, `link` or `guid`. Talon does not read them | The feed is cut off; an element closes that is not open |
| CDATA, `&lt; &gt; &amp; &quot; &apos;`, numbers for characters. An unknown entity stays as text | A tag with no `<title>` |
| CRLF, white space, a byte order mark | A tag **with a file line** and no date that Talon can read |
| A date with `GMT`, `UTC` or an offset, and with no day name. An unreadable date on a tag with no file line | |

| Answer to the feed request | Result | Wait file |
| --- | --- | --- |
| 200, the feed | The list. The changed page goes in the cache | No |
| 200, an unknown form | Exit 15. Nothing goes in the cache | No |
| A web page with a status that is not 404, a redirect or a 5xx | Exit 15 (R-HO16) | 10 minutes |
| 429, 503 | Exit 15 (R-HO14). The text names no `tln login` | As R-HO14 |
| 404 | Exit 2: `no repository sourcehut:~acme/x (or it is private)` | No |
| 301, 302, 307, 308 | Exit 15. Talon does not follow it | No |
| 500 | Exit 15, the status | No |

Texts (TW24):

| Case | Text |
| --- | --- |
| Unknown form | `git.sr.ht sent a tag list for sourcehut:~acme/x that tln cannot read: <why>. tln expects an RSS feed with one <item> for each tag (<url>)` |
| `<why>` | `the answer is not XML`, `the first element is <feed>, not <rss>`, `the feed has no <channel>`, `the feed is cut off`, `the element </a> is not open`, `a tag has no <title>`, `the tag 1.2.0 has no <pubDate> that tln can read` |
| Redirect | `git.sr.ht says that the repository sourcehut:~acme/x has moved. Use its new name` |
| A header entry whose feed fails, in `outdated`, and in `update` and `upgrade` with no name (Q353l-3) | `warning: tln cannot read the releases of sourcehut:~acme/x, so it does not change sourcehut:~acme/x: <text of the failure>` (stderr) |
| `outdated`, a member with no row, and one or more of its entries could not be read | `  all other packages are up to date` (stdout). A member with no such entry keeps `  all packages are up to date`. A member with a row keeps its table. The warning is on stderr as above |
| Two entries of one failing repository | One warning that names both: `warning: tln cannot read the releases of sourcehut:~acme/x, so it does not change sourcehut:~acme/x, sourcehut:~acme/x/engine: <text of the failure>` (stderr) |
| The same entry, named in `update <name>` or `upgrade <name>` | No warning. The text of the failure is the error (exit 15; a 404: exit 2) |

`outdated --json`: the present `data` has no place for this warning. `members[]` has only the rows that are behind and the hosts with no index. The member `notes` is there only after a fall back to `direct`, and `index_notes` has only the notes of a registry log. So this slice adds no field: the JSON does not show that an entry was not read. The warning goes to stderr, also with `--json`. This is a known limit against R-OUT4.

## 5. The author side

1. Build the package: `roc bundle` gives `<hash>.tar.zst`. Add a prefix (`engine-<hash>.tar.zst`) when the repository has two or more packages.
2. Make an **annotated** tag on the released commit. Put the file name on its own line:

```text
git tag -a 1.2.0 -m "json 1.2.0" -m "<hash>.tar.zst"
git push origin 1.2.0
```

3. Attach the file immediately: on the page of the tag (`Attach file to this ref`), or with `hut git artifact upload <hash>.tar.zst --rev 1.2.0`.
4. Test: `tln add sourcehut:~user/json@1.2.0`.

| The author must know | Why |
| --- | --- |
| No `git tag 1.2.0` with no `-a`, `-s` or `-m` | A lightweight tag has no message, and its files cannot be downloaded |
| Upload immediately after the push | Between the two steps, users see the version and get a 404 |
| Do not move or delete a released tag. Do not delete the file. Do not rename the repository | Each header of a user holds the URL |
| The same bytes cannot be a second version on another commit | The file name is unique in the repository |
| Only the 20 newest tags are visible to `tln` | The feed has no page 2. This counts all tags, also of other packages in the repository |
| The time is the time in the tag, not the time of the upload | `min-release-age` uses it |
| `hut` needs a token with `git.sr.ht/PROFILE:RO`, `REPOSITORIES:RO`, `OBJECTS:RW` | From the schema (n.c.). A secret in a build job must not go to the log |

`tln publish` stays GitHub only.

## 6. Rules, order, tests, risks

### 6.1 Rule texts

| Id | Where | Text |
| --- | --- | --- |
| R-HO17 | Design 4.1 | The prefix of `git.sr.ht` is `sourcehut`. The owner starts with `~`: `sourcehut:~user/repo`. A name with no `~` is refused with the right form, and no request |
| R-HO18 | CLI 7.3 | The release list of a sourcehut repository is its tag feed, `https://git.sr.ht/~<user>/<repo>/refs/rss.xml`, read with no token. A release is a tag whose message has one or more lines that are only a package file name (R-DI4). The cache has the changed page, with no text of the author. An unknown form stops with exit code 15, with nothing in the cache and no wait. Talon never reads an HTML page of sourcehut and never uses its GraphQL API. When the feed of an entry of the header fails, `outdated`, and `update` and `upgrade` with no name, print one warning, keep the entry and do the rest. `update <name>` and `upgrade <name>` of that entry stop with the failure, and no file changes |
| R-HO19 | CLI 7.3 | The candidate URL is `https://git.sr.ht/~<user>/<repo>/refs/download/<tag>/<file>`. The release time is the time of the tag, which the author sets. A time after now is not old enough for `min-release-age`, also when it is 0, because it is after the snapshot of the command |
| R-HO20 | CLI 7.3 | When the feed has 20 tags and no release matches the selector, the message says that `tln` sees only the 20 newest tags, and that a full release URL works (a tool: `--git`) |

R-ID3 and R-DI5 get the second path form. R-DI11 gets "a host with no list".

Texts (TW24), all exit 2, but the last table row is exit 10. `<head>` is `sourcehut:~acme/json has no release that tln can read. A tag must be annotated and have the package file name on its own line.`

| Case | `add`, `init` | `tool install`, `x` |
| --- | --- | --- |
| Nothing listed | `<head> You can also put the full release URL in the header.` | `<head> tln does not build from source by itself. Run: tln tool install --git sourcehut:~acme/json@<branch>` |
| Nothing listed, 20 tags | `<head> tln sees only the 20 newest tags of a sourcehut repository. You can also ...` | The same sentence in the same place |
| No match, 20 tags | Today's text, then ` tln sees only the 20 newest tags of a sourcehut repository. You can also put the full release URL in the header.` | `sourcehut:~acme/json has no release 0.1.0. tln sees only the 20 newest tags of a sourcehut repository. tln does not build from source by itself. Run: tln tool install --git sourcehut:~acme/json@<tag>` |
| No match, fewer than 20 tags | Today's text | Today's text |
| `update <name>@<selector>`, no match, 20 tags | Today's text (`no tuple works: json has no release that satisfies ^3 (...) Close versions: ...`), then the same two sentences as `add`. Exit 10, as today | Not applicable |

### 6.3 Tests (all with fake answers)

| Test | Checks |
| --- | --- |
| L0 `SourcehutTest` (l0-68) | Names; the refusal texts; look-alike hosts; name to URL and back; the kind of a header entry; the feed address; no `.roc-version` request |
| L0 `SrhtfeedTest` (l0-68) | Section 4.5, row by row; which line is a file; a message of about 1 MB; `Clock.parse_rfc822` |
| L2 `sh-add-direct`, `sh-add-registry` | `add`, `install`, `outdated`, `update`, `upgrade`, `audit`; no token; no text of sourcehut in a request to the registry; `--snapshot log:N` |
| L2 `sh-update-direct` | A tag with no file line, a tag older than the feed, `--offline`, the age of the kept page, a 304 |
| L2 `sh-stops`, `sh-limit-and-page` | Each row of the second table of 4.5, and that the next command does or does not send a request |
| L2 `sh-pasted-url`, `sh-download-stops` | The table of 4.4: the feed fails and the URL works; a named entry stops, alone and with a good name; `install` with a range that does not permit the URL; two entries of one repository; the text of `outdated` with no row, also in a workspace; a 404, a 429 and a web page in place of a file |
| L2 `sh-second-search` | `update json@^9`, `install json@^9` and `install` with no match, and another entry whose feed fails: the text of `json` |
| L2 `sh-age`, `sh-20-tags`, `sh-init` | The time of the tag; the texts of R-HO18 and R-HO20, also for `update <name>@<selector>`; a platform |
| L2 `sh-tool`, `sh-project-tools` | Tools and `[tools]`; `--git` has no change |
| Guards, in the calls and the files of all `sh-*` cases | No `Authorization`, no `/query`, no web page path. `hidden-tagger@mail.invalid` is in each feed, and in no file and no output |

### 6.4 Live checks

None (Q353l-2 = C). A person, and not an AI agent, can do them later, one at a time:

```text
curl -si -A 'tln/<version>' https://git.sr.ht/~U/R/refs/rss.xml
curl -s -A 'tln/<version>' -D - -o F https://git.sr.ht/~U/R/refs/download/T/F
```

### 6.5 Size

| Part | Lines of Roc (estimate) |
| --- | --- |
| `SrhtFeed.roc` | 120 to 160 |
| Changes in `Host`, `HostApi`, `Ident`, `Index`, `Clock` | 80 to 120 |
| Tests | 300 to 400, and about 10 L2 cases |

One slice.

### 6.6 Risks

| Risk | Answer |
| --- | --- |
| The live feed is behind the bot check, or is different from the mirror | R-HO16 and R-HO18 stop with a clear text. The pasted URL works. Section 6.7 |
| Authors do not write the line | The text of R-HO18 and the steps of section 5. The pasted URL works |
| An author writes an old date in a tag, to pass `min-release-age` | Known limit, in the documentation. A trusted time needs a login (`created` of the file) or the registry |
| 20 tags are not sufficient for a repository with many packages | R-HO20. Later: way G for old versions |
| A file is deleted and uploaded again with other bytes | The hash in the name stops it |
| The feed form changes | A strict reader. An unknown form stops with exit 15, and nothing goes in the cache |

### 6.7 If a user complains, look here first

Each fact is from the source mirror (commit f8c7b2d) and is **not checked live**.

| The user says | The fact that can be wrong | Look at |
| --- | --- | --- |
| "a web page in place of data" for each command | The feed or the download is behind the bot check, for the user agent `tln/<version>` | `HostApi.stop`, R-HO16. If it is so for all users, only pasted URLs can work |
| "a tag list that tln cannot read: ..." | The form of the feed. `<why>` says which part | `SrhtFeed.to_page` |
| "... has no `<pubDate>` that tln can read" | The form of the date | `Clock.parse_rfc822` |
| "has no release that tln can read", but the tag has the line | `<description>` has the full message, and its lines stay lines | `SrhtFeed`, the feed of that repository |
| A version is not found, but the tag is there | 20 tags for each feed. The order is by the commit, not by the tag | R-HO20 |
| "no repository", but it is there | A 404 is only for a missing or a private repository | `HostApi`, the 404 row |
| The download is 404 | The path `/refs/download/<tag>/<file>`. Or: a lightweight tag, or the file is not attached | `Host.asset_url` |
| "has moved" for a good name | A redirect is only for a renamed repository | `HostApi`, the redirect row |
| A new release is not there for 10 minutes | The feed has no `ETag` | R-HO13 |

## 7. Questions for the user

| # | Question | Options | Recommendation |
| --- | --- | --- | --- |
| Q353l-1 | How does Talon find the file of a tag? | **A** the file name in the tag message. **B** GraphQL with a token. **C** both | **Decided: A** |
| Q353l-2 | Who runs the live checks? | **A**, **B** a person. **C** no checks: ship it, and learn from the first user | **Decided: C** (the user, 2026-12-27) |
| Q353l-3 | The feed of a sourcehut entry of the header fails in `update`, `upgrade` or `outdated`. What then? | **A** exit 15, as for each other host. Then one bad feed stops the update of all packages. **B** one warning, the entry stays, the other entries move, exit 0. This is also so when the entry is named (`update text`) | **Decided: B, with a change** (2026-12-27): B when no entry is named. `update <name>` and `upgrade <name>` of an entry whose feed fails: exit 15, and no file changes. The table of 4.4. Only for sourcehut, because only its feed is not checked live |
| Q353l-4 | `update --tool` and `tool update` when the feed fails? | **A** exit 15, as today for each host. **B** as Q353l-3 | **Decided: A.** The tests have A for `update --tool`. The installed tool goes on working |
| Q353l-5 | A bot check of the feed also stops the downloads from git.sr.ht for 10 minutes, so also a pasted URL that is not in the cache (R-HO14) | **A** keep it: one wait for each host. **B** a wait for the feed only | **Decided: A.** The tests have A. The host asked for no requests |
| Q353l-6 | One tag with a file line has a date that Talon cannot read | **A** the list stops (exit 15), as R-DI10 for each host. **B** only this tag is not a candidate, with a warning | **Decided: A.** The tests have A. An unreadable date probably means that the form of the feed changed |
| Q353l-7 | The names of sourcehut differ with the letter case. Groups obey this. The compare of tool names (`AppName.same_name`) ignores the letter case for all hosts, also today for `--git` | **A** no change. **B** exact for sourcehut | **Decided: A.** Two users whose names differ only in the letter case are rare, and `--git` must not change |

Q353l-3 to Q353l-7: accepted by TalonRegistry on 2026-12-27, under the standing approval of the user for issue 2. The texts of 4.5 and 6.1 are approved in the same review (TW24).

Decided here:

| Item | Decision | Why |
| --- | --- | --- |
| `sourcehut:user/repo` | Refused | One name for each package (Q757) |
| Form of the line | Only the file name, with no key word | R-DI4 makes it clear, and it is easy to write |
| HTML pages | Never | Bot check, and the wish of the host |
| `.roc-version` hint | None | One more web request for little use |
| Time of the tag | Used, with a note in the documentation | The only time with no login |
| 353h | Stays as it is | `--git` for tools and compilers is another function |

## 8. Example repository (2026-12-27)

The user named `https://git.sr.ht/~jwoudenberg/roc` (commit `f5b6830`). It was read with one shallow `git clone`; no web page was opened.

| Fact | Result |
| --- | --- |
| Layout | A monorepo: `gregorian/`, `rvn/` (packages) and `jay/` (a platform in work), each with its own `main.roc` |
| `gregorian`, `rvn` | No dependencies and no build script. With roc 0.1.0, `roc check` and `roc test` pass, and `roc bundle` works |
| Hash of `gregorian` | Equal to the published one (`DZ1igA67...`, 1.0.0-rc.4) |
| Hash of `rvn` | Not equal to the published one (1.0.0-rc.5). Probably the source changed after the release (n.c.) |
| `jay` | Needs a Zig build, and has the path entry `../../rvn/main.roc`. Its folder alone is not sufficient |
| Releases today | On the site of the author (`cdn.jasperwoudenberg.com`), not on sourcehut. For Talon each URL is an anchor (R-DI11; not tested) |

| Point | Result for the design |
| --- | --- |
| Releases of this slice | The layout fits: one file prefix for each package (`gregorian-<hash>.tar.zst`). All packages share the 20 tags. A `-rc.4` version needs a pre-release selector |
| Package from source | Not in issue 2 (353, section 3.2). The header of an app can have only a URL or a path, and a path to a local build does not work on another computer. It needs a place that hosts the built file |
| Platform from source | Not supported (Q353-6). `jay` shows why |

## Verify results

The last run, 2026-12-27, in 3 parts one after the other: `check fmt l0 l2`, `l3`, `selftest w0`. No request went to a code host.

| Step | Result | Seconds | Count |
| --- | --- | --- | --- |
| check | pass | 1.9 | |
| fmt | pass | 1.2 | |
| l0 | pass | 43.0 | |
| l2 | pass | 153.7 | 1462 passed |
| l3 | pass | 45.9 | 162 passed, 29 skipped |
| selftest | pass | 55.1 | 90 passed, 1 skipped |
| w0 | pass | 22.9 | |

Mutants, each with a time limit, with `l0-68` and the 12 `sh-*` cases. The last one ran later, with the 13 `sh-*` cases only.

| Mutant | Result |
| --- | --- |
| The feed, with the email, stays in the page | Dies: 10 cases, for example `sh-add-direct` |
| The bot check comes before the 404 | Dies: `sh-pasted-url`, `sh-stops`, `sh-tool` |
| A tag with `/` is accepted | Dies: `l0-68`, `sh-add-direct` |
| A named entry only warns | Dies: `sh-pasted-url` |
| A form that is not known goes to the cache as an empty page | Dies: `sh-pasted-url`, `sh-project-tools`, `sh-stops`, `sh-tool` |
| The second search warns, or stops, for an entry that is not named (2 runs) | Dies in both: `sh-second-search` |

Checks by hand (temporary cases, deleted).

| Command | Result |
| --- | --- |
| `update text@^2`, `install text@1.1.0`, the feed fails | Exit 15, the text of the failure, no warning, no file changed |
| `update -i`, the entry with the failing feed is picked | The same |
| `install many@^3` on a header entry, no match, 20 tags | Exit 10, the text of `update many@^3` |
| `upgrade <name>@<selector>` | Exit 2 before any request: `upgrade` takes no selector |
| `update json@^9`, no match, and another entry has a failing feed | First seen: exit 15 with the failure of the other feed. Decided 2026-12-27: the entry is held with no warning, exit 10 with the text of `json` (section 4.4). The code does this now. Test: `sh-second-search` |

| Feed of about 5 MB (`to_page`, `roc test`) | Seconds |
| --- | --- |
| A long message; an open tag with no end; `<` or `<a` again and again; comments; a quote with no end | 0.2 to 0.9 |
| 700000 and 1700000 levels; 5 million `&` | 1.4 to 1.7 |
| 30000 tags with a file; 80000 different file names | 16; 28 (linear: half the size takes half the time) |
