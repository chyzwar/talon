# 353l Releases on sourcehut (git.sr.ht)

1. Status: design, on hold, 2026-12-27 (Q759): there is no binary release on sourcehut to test. Nothing here is tested against the live site.
2. A release on sourcehut is a file ("artifact") on an annotated tag. A public file downloads with no token and no redirect, from a stable URL.
3. **The official list of these files (GraphQL) needs an account and a token.** The file name of a Roc package is its hash, so nobody can guess it from the tag.
4. So, with no help from the author, Talon cannot list sourcehut releases for a user with no account.
5. **Recommendation: the author writes the file name on its own line in the tag message.** The RSS feed of the tags has the full message, and it needs no token.
6. One request then gives the version, the time and the file name of the 20 newest tags. No `tln login`, no GraphQL.
7. A tag with no such line is not listed. Its pasted release URL still works in a header, as today.
8. The name is `sourcehut:~user/repo`. Order: after 353c (and 353d for the registry setup). 353f is not necessary.
9. Weak points: the author sets the time of a tag, only 20 tags are visible, and authors must know the rule.
10. Before the code, a person must send 4 single requests (section 6.4). An AI agent must not: the robots rules of sourcehut refuse it.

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

### 4.1 Host table and module

| Item | Value |
| --- | --- |
| Row | `{ prefix: Ok("sourcehut"), host: "git.sr.ht", kind: Sourcehut, api: "https://git.sr.ht" }` |
| `forgejo_of_url` | Becomes "a host of the table that is not GitHub", because the rules of 353b apply to sourcehut too |
| `HostApi.list_url` | `Sourcehut`: `<api>/~<user>/<repo>/refs/rss.xml` |
| New `cli/lib/SrhtFeed.roc` (pure) | Changes the feed to the release JSON of GitHub. The index reader stays one reader |
| Cache | The changed page, not the feed: the feed has the email of the tagger, and Talon does not need it |
| `Ident.form_name`, `Index` | The path of a release URL comes from the kind: `releases/download` or `refs/download` |
| `Clock` | Reads `Thu, 15 Oct 2026 12:00:00 +0200` |
| `HostApi.stop` | "Not JSON" becomes "not the form of this kind". For sourcehut: a text that is not a feed is a bot check |

### 4.2 From the feed to candidates

| Feed | Release JSON | Rule |
| --- | --- | --- |
| `title` | `tag_name` | As R-DI5: one `X.Y.Z`. A tag with `/` is not a candidate |
| `pubDate` | `published_at` | R-DI10. The author sets it, and can write an old date |
| Each line of `description` that is only a package file name (R-DI4) | One item of `assets` | One name for each file prefix. Two with one prefix: not candidates, one warning |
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

### 6.1 Rule texts (proposal)

| Id | Where | Text |
| --- | --- | --- |
| R-HO17 | Design 4.1 | The prefix of `git.sr.ht` is `sourcehut`. The owner starts with `~`: `sourcehut:~user/repo`. A name with no `~` is refused with the right form, and no request |
| R-HO18 | CLI 7.3 | The release list of a sourcehut repository is its tag feed, `https://git.sr.ht/~<user>/<repo>/refs/rss.xml`, read with no token. A release is a tag whose message has one or more lines that are only a package file name (R-DI4). Talon never reads an HTML page of sourcehut and never uses its GraphQL API |
| R-HO19 | CLI 7.3 | The candidate URL is `https://git.sr.ht/~<user>/<repo>/refs/download/<tag>/<file>`. The release time is the time of the tag, which the author sets. A time after now is not old enough for `min-release-age` |
| R-HO20 | CLI 7.3 | When the feed has 20 tags and no release matches the selector, the message says that `tln` sees only the 20 newest tags, and that a full release URL works |

R-ID3 and R-DI5 get the second path form. R-DI11 gets "a host with no list".

Text of R-HO18 when nothing is listed (TW24), exit 2:

```text
sourcehut:~acme/json has no release that tln can read. A tag must be annotated and have the package file name on its own line. You can also put the full release URL in the header.
```

### 6.2 Order

```text
353b ──> 353c ──> 353l (direct) ──> 353l with a registry set needs 353d
353f (login): not necessary      353h (--git): independent, uses the same table row
```

### 6.3 Tests (all with fake answers)

| Test | Checks |
| --- | --- |
| L0 `Host` | The row; `~` required; the refusal texts; a look-alike host; name to URL and back |
| L0 `SrhtFeed` | 1 and 20 tags; a signed tag (PGP lines); `&lt;` and `&amp;`; CRLF; two packages in one tag; two files with one prefix; a lightweight tag; a tag with `/`; a bad date; a cut feed; an HTML page; a very long message |
| L0 `Clock`, `Ident` | The date with an offset; `refs/download` in the group and the name |
| L2 | `add`, `update`, `outdated`, `install`; `--offline`; 404; 429 and the wait file; a web page in place of the feed; a file that is not there; `min-release-age`; the text of R-HO20 |
| L2 guard | No request has `Authorization`, and no request goes to `/query` or an HTML page |
| L2 guard | The email of the tagger is in no file and in no output |

### 6.4 Live checks before the code

No token is necessary. **The user or another person runs them by hand**, one at a time with a pause. `~U/R` is a public repository with an annotated tag `T` and a file `F`. An own test repository is the best choice.

| # | Command | Answers |
| --- | --- | --- |
| 1 | `curl -si -A 'tln/0.0.8' https://git.sr.ht/robots.txt` | Is `/refs/` permitted? |
| 2 | `curl -si -A 'tln/0.0.8' https://git.sr.ht/~U/R/refs/rss.xml` | No bot check? The full message? The date form? `ETag`? |
| 3 | `curl -s -A 'tln/0.0.8' -D - -o F https://git.sr.ht/~U/R/refs/download/T/F` | 200 with no redirect and no token? `Content-Length`? |
| 4 | `roc build` of a small app with that URL | Does roc itself get the file? |

If check 1 or 2 fails, stop the slice: then only pasted URLs work with no account, and the choice is way A or nothing.

If way A is chosen later: a personal token of `meta.sr.ht` with `git.sr.ht/PROFILE:RO`, `git.sr.ht/REPOSITORIES:RO` and `git.sr.ht/OBJECTS:RO` (from the schema, n.c.). Requests: 1 list query for a repository with more than 25 references, 1 for its second page, 1 with a wrong token, and 1 with no token.

### 6.5 Size

| Part | Lines of Roc (estimate) |
| --- | --- |
| `SrhtFeed.roc` | 120 to 160 |
| Changes in `Host`, `HostApi`, `Ident`, `Index`, `Clock` | 80 to 120 |
| Tests | 300 to 400, and about 10 L2 cases |

One slice. If 353c does not put the URL path form behind `Host`, this slice grows.

### 6.6 Risks

| Risk | Answer |
| --- | --- |
| The live feed is behind the bot check, or is different from the mirror | Checks 1 and 2 come first. R-HO16 stops with a clear text |
| Authors do not write the line | The text of R-HO18 and the steps of section 5. The pasted URL works |
| An author writes an old date in a tag, to pass `min-release-age` | Known limit, in the documentation. A trusted time needs a login (`created` of the file) or the registry |
| 20 tags are not sufficient for a repository with many packages | R-HO20. Later: way G for old versions |
| A file is deleted and uploaded again with other bytes | The hash in the name stops it |
| The feed form changes | A strict reader. An unknown form stops with exit 15, and nothing goes in the cache |

## 7. Questions for the user

| # | Question | Options | Recommendation |
| --- | --- | --- | --- |
| Q353l-1 | How does Talon find the file of a tag? | **A** the author writes the file name in the tag message; each user can use it. **B** GraphQL; no rule for authors, but each user needs a sourcehut account and token. **C** both; about two times the work | A |
| Q353l-2 | Who runs the 4 checks of 6.4, and with which repository? | **A** you, with a test repository of yours (needs an account to upload). **B** you, with a public repository of another person that has a file on an annotated tag. **C** no checks: ship it, and learn from the first user | A, or B if you have no account |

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
