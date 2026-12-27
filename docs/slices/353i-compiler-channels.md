# 353i Compiler channels from the Forgejo hosts

Phase: P1. Status: code green, 2026-12-27 (sections 14 to 16); not committed; waits for the review of the lead. Contract, red tests and Q766-1 to Q766-12 (each the recommendation) accepted by TalonRegistry under the standing approval of the user for issue 2, 2026-12-27. One change in the review: T3 names `github:<owner>/<repo>`, because `github.com/owner/repo` is not a name (user, Q757). Decision row: Q766. Base: b7605e0e7 (353a to 353g are in it).

Source: `docs/slices/353-more-hosts.md` (row 353i, Q353-5), 353b (request rules), 353e (release lists), 353f (tokens), 353g (downloads). No request to a code host was made: all network in the tests is fake.

"Forgejo host": codeberg.org, git.pub.solar, codefloe.com (`Host.roc`, kind `Forgejo`). "Hash file": the file `<asset>.sha256` in the release of the asset.

## 1. Scope

| In | Out |
| --- | --- |
| `[channels.<name>]` with the shape `forgejo-release`, in `config.toml` and `talon.toml` | The shapes `gitlab-release`, `url-index`, `git-build`, `stable` |
| `tln roc channel add`, `list`, `remove` | Compilers that Talon builds with `--git` (353g) |
| Each command that lists or installs a build of such a channel | Signatures of a release (`.asc`, `.minisig`) |
| The hash file: read, checked, recorded | An option to install with no hash (R-CV4: there is no override) |

Decided before (not asked again): a hash file or no install (Q353-5, R-CV4). Names are `<prefix>:<owner>/<repo>`. No name, URL or hash of such a channel goes to a registry or to another host. For github.com the requests, files and output do not change.

### What happens today

| Place | Today |
| --- | --- |
| `Channel.source_of_url` | `tln roc channel add acme codeberg:acme/roc`: exit 2, `known channel sources: github.com/<owner>/<repo>` |
| `Channel.shapes` | `forgejo-release` in a file: exit 19, unknown shape |
| `Channel.source_of` | `source = "codeberg:acme/roc"` in a file: exit 19 |
| `Nightlies.list_channel!`, `ChannelCmd.roc` | The source is split at `/` and the request goes to the GitHub API |
| `Nightlies.asset_of` | The hash is the `digest` of the asset. A Forgejo release has none |

### Behavior for each command

| Command | Result with a channel `acme` of a Forgejo host | Requests to the host |
| --- | --- | --- |
| `tln roc channel add acme <URL or name>` | Reads page 1 of the list, writes the table | 1 |
| `tln roc channel add acme` | Copies the table of `talon.toml`. Stops when installed builds of the tag-prefix are from another source (R-CH20) | 0 |
| `tln roc channel list`, `remove` | SHAPE is `forgejo-release`, SOURCE is `codeberg:acme/roc` | 0 |
| `tln roc install acme`, `acme@latest`, `acme@-1`, `<id>` | As for github.com, but the hash comes from the hash file | The list, then 2 |
| The same, when it is installed | A bare name or a step reads the list. An id does not | The list, or 0 |
| `tln roc update acme`, or no name | As `install`. The default moves only inside the channel | The list, then 2 |
| `tln upgrade roc` | An `=<id>` pin moves to the newest allowed build of its channel | The list, then 2 for each build that is tried and not installed |
| `tln install`, `check`, `build`, `run`, `roc +<id>`: a pin that is not installed | The normal consent, then the install | The list, then 2 |
| `tln outdated` | It reads only the list of the official nightlies, as today | 0 |
| `tln roc use`, `roc default <id>`, `roc list`, `roc remove` | No new code. The table that `use` writes has the shape of its host | As today: 0 for an installed build |
| `tln setup`, `setup --check` | Never pick or list a user channel (R-CH15). `--check` does not read `config.toml` (R-IS6), and `compat.db` keeps its format | 0 |
| Any of them with `--offline` | The cached list is used. A download, and `channel add <name> <URL>`: exit 15 | 0 |
| A project table that `config.toml` does not have | Exit 19 before any request, T2 (R-CH11) | 0 |

"The list" is 1 request for each 50 releases, and 0 when it is not older than 600 s (R-HO9). There is no `tln roc list --remote`.

## 2. Requests

| Request | Token | Limits |
| --- | --- | --- |
| `GET <host api>/repos/<o>/<r>/releases?limit=50` and its next pages (`HostApi.releases!`, 353b) | The token of that host (R-HO7) | R-HO12 to R-HO16 |
| `GET` hash file, with `Download.command` | Never | One at a time, user agent, wait file, no second try |
| `GET` archive, the same | Never | The same |

`channel add` asks for page 1 only, also when the host has a next page. The hash file is asked for only for a build that will be installed, never for a list or for `channel add`.

### Steps of an install

| # | Step | Stop |
| --- | --- | --- |
| 1 | The list, and the selection of the build (no change) | |
| 2 | `Toolchain.hash_of`: the release has no hash file, or the size in the list is too large | 16, T5, T6. No request |
| 3 | `--offline`: exit 15. Then the consent (R-NS2 and others, no change) | |
| 4 | The lock, the temp dir | |
| 5 | `HostApi.waits!`: the host waits | 15, no request |
| 6 | Curl for the hash file, into the temp dir | 15 (also a 404) |
| 7 | `clock!`, one read of the file, `HostApi.download_stop`: a limit or a web page writes the wait file | 15 |
| 8 | The hash file is deleted. `ShaFile.read` | 16, T6, T7 |
| 9 | First seen (R-CV6): another hash for this tag and target | 16, T8 |
| 10 | Steps 5 to 7 for the archive. The archive is read as text only when its sha256 is wrong or the download failed: a compiler has about 80 MB. A web page is R-HO16, not a wrong hash | 15 |
| 11 | The sha256 of the archive (R-CV4) | 16 |
| 12 | The first-seen row, then `tar` and all later steps as today | |

Each stop deletes the temp dir.

### What is known

| Question | Answer | From |
| --- | --- | --- |
| A release asset has no digest. It has `type: "attachment"` or `"external"` | Yes | 353, table of the live answers |
| `browser_download_url` is `https://<host>/<o>/<r>/releases/download/<tag>/<name>` | Yes for codeberg.org | 353e. L1 confirms it for a `.sha256` file |
| The download of an asset has no redirect to another host | Memory. An object store can give a redirect; curl follows it | L2 |
| `published_at` has an offset (`+02:00`) | Yes | 353b |
| The content type of a `.sha256` file | Not used by Talon | - |
| Can an owner upload another file with the name of an old one to the same release | Yes | Memory. Step 9 stops it on a machine that installed the build before |

## 3. Forms in files

| File | Form |
| --- | --- |
| `config.toml`, `talon.toml` | `[channels.acme]`, `shape = "forgejo-release"`, `source = "codeberg:acme/roc"`, `tag-prefix = "acme-"` |
| `.talon.json` | `"sha256_source":"sha256-file"`, and `"channel":"acme","source":"codeberg:acme/roc"` at the end, as for each user channel |
| `compat.db`, `pinned` | `source` is `sha256-file`, with `channel` and `channel_source`. `PRAGMA user_version` stays 1 |
| Id, dir, `default-roc`, pins | The release tag (R-CH5, Q712). No change |
| Lists | `talon/index/<host>/<owner>/<repo>/<page>.json` (R-HO9) |

| Point | Rule |
| --- | --- |
| Shape and source | The source gives the shape. A pair that does not fit is exit 19, T1. For github.com only `github-release` is right |
| Spelling of the source | `codeberg.org/acme/roc` in a file: exit 19, as today |
| An older `tln` (0.0.8 and before) | `forgejo-release` and the source are a fault: exit 19, no request. It drops a first-seen row with `sha256-file`, which does no harm |

### One tag on 2 hosts

The id is the tag, so 2 hosts with one tag would share a dir. Talon does not let it happen: one tag-prefix has one source.

| Moment | Check |
| --- | --- |
| `add <name> <URL>` | A table with this tag-prefix: exit 2. Installed builds of another source: exit 19 (both exist today) |
| `add <name>` (copy) | New: installed builds of another source, when one of the 2 sources is on a Forgejo host: exit 19 |
| 2 tables with one tag-prefix in the files | Exit 19 today |
| A `source` changed by hand in `config.toml` while a build is installed | Not found. See Q766-1 |

### Which asset fits the machine

No change: the name is `roc_<tag-prefix><target>-<date>-<sha>.<tar.gz or zip>` (R-CV2, R-CH4). For a Forgejo host an item of `assets` counts only when all of these are true:

| Condition | If not |
| --- | --- |
| `type` is `attachment` | A link: no asset and no hash file |
| The URL is on the host of the channel, in its repository (letter case ignored) | The same |
| The last part of the URL is the `name` | The same |

A release with no asset for the machine can be listed, and it is no candidate (as today). A `digest`, when a host adds it later, does not count (Q766-9). Drafts and prereleases are no builds (R-DI3).

## 4. The hash file

`ShaFile.read` gives 64 hex digits in lower case, or `NoHash`. Lines end with `\n` or `\r\n`. Empty lines do not count.

| Text | Result |
| --- | --- |
| One line with 64 hex digits | That hash |
| `<hex>  <asset>` (sha256sum), 1 or more spaces | That hash |
| `<hex> *<asset>` | That hash |
| `<hex>  ./dist/<asset>` | That hash: the last part of the path is compared |
| Upper case or mixed digits | That hash, in lower case |
| More lines | The line of the asset |
| The line of the asset 2 times, the same hash | That hash |
| 2 different hashes for the asset | T7 |
| Only other names, also `my-<asset>` | T7 |
| 2 or more lines with digits only | T7 |
| 63 or 65 digits, not hex, no space before the name | T7 |
| `SHA256 (<asset>) = <hex>` (BSD) | T7 (Q766-4) |
| Empty, or not UTF-8 | T7 |
| More than 65536 bytes | T6: before the request when the list has the size, else after it |
| A web page | R-HO16: exit 15, the wait file, not T7 |
| 404 | Exit 15, the text of a failed download with the name of the hash file |

## 5. Texts (TW24)

| # | Text | Exit |
| --- | --- | --- |
| T1 | `channels.acme.shape: 'github-release' is not the shape of codeberg:acme/roc (it is forgejo-release)`, with the file and the line of the key | 19 |
| T2 | `talon.toml uses compiler channel acme (codeberg:acme/roc).` and the line `Run: tln roc channel add acme` | 19 |
| T3 | `known channel sources: github:<owner>/<repo>, codeberg:<owner>/<repo>, pubsolar:<owner>/<repo>, codefloe:<owner>/<repo>` (the hint after a wrong URL) | 2 |
| T4 | All other texts of a channel have `codeberg:acme/roc` where they have `github.com/acme/roc`: `read 6 releases of codeberg:acme/roc`, `channel acme is already added (codeberg:acme/roc)`, `codeberg:acme/roc has no build on page 1 ...`, `--offline is set and tln roc channel add needs the release list of codeberg:acme/roc` | As today |
| T5 | `the release <id> has no file <asset>.sha256, so Talon cannot check the compiler. Talon does not install it.` | 16 |
| T6 | `<url> has <n> bytes, too many for a hash file (at most 65536). Talon does not install <id>.` | 16 |
| T7 | `<url> has no sha256 of <asset>. Talon does not install <id>.` | 16 |
| T8 | The text of R-CV6 with the word `sha256-file`: `the sha256 of <id> for <target> changed: first seen <hex> (sha256-file), now <hex> (sha256-file). Talon does not use this compiler. Select another compiler.` | 16 |
| T9 | `download of <asset>.sha256 failed: 404 (<url>)`, and the texts of R-HO14 and R-HO16 in the same place | 15 |

`downloading <id> (<size>)` comes before the hash file, one time. The hash file has no progress line.

## 6. Functions and stubs

| Function | Contract | Stub in this branch |
| --- | --- | --- |
| `Channel.shape_of : Str -> Str` | The shape of a source | `github-release` |
| `Channel.place : Str -> Str` | The source in a text | `github.com/<source>` |
| `Channel.copy_conflict` | The conflict check of `add <name>`: only when one of the sources is on a Forgejo host | `Ok({})` |
| `ShaFile.max_size`, `read`, `no_hash`, `too_large` | Section 4, T6, T7 | `NoHash`, an empty text |
| `Nightlies.Asset.sha256 : Try(Str, [None, File({ url, size })])` | `File`: the hash file of the release | The type |
| `Toolchain.hash_of : { id, asset } -> Try([Known(Str), File({ url, size })], Fail)` | Step 2 | `require_digest` |
| `Db.Source` has `HostFile({ name, source })` | The word is `sha256-file` | The type, the word `github-digest` |

New results with no new signature: `Channel.source_of_url`, `source_of`, `shapes`, `parse`, `table_text`, `list_text`, `list_data`, `trust_text`, `given_text`, `already_text`, `taken_text`, `no_build_text`, `added_text`; `Nightlies.releases_of`; `RocInstall.source_of`; `Db.source_of`, `parse_line`, `pinned_line`; `Toolchain.meta_from`.

### Changes for each file (code step)

| File | Change |
| --- | --- |
| `Channel.roc` | The functions above. The forms of `add`: `https://<forgejo host>/<o>/<r>` with an optional `/`, `/releases` or `/releases/tag/<tag>` (the host has no letter case), and `<prefix>:<o>/<r>`. Other forms get T3: `codeberg.org/o/r`, `.git`, `http://` |
| `ChannelCmd.roc` | `HostApi.list!` for page 1, `place`, `copy_conflict` with the installed builds (one more `list_dirs!` of `toolchains`) |
| `HostApi.roc` | `list!` gets `pages`, as `releases!` has |
| `Nightlies.roc` | `list_channel!` asks the host of the source. `releases_of` takes the rules of the assets, the hash file and the time (`Clock.parse_offset`) from the source. For github.com the time stays `parse_utc` |
| `RocInstall.roc` | Section 2, steps 2 to 12, and `source_of` |
| `Toolchain.roc`, `Db.roc`, `ShaFile.roc` | The functions above |
| `RealDb.roc` | The branch `HostFile` is written already. `pinned_values` has a wildcard, so do not remove that branch: the channel of the row would be lost with no error |
| `DESIGN.md`, `DESIGN-CLI.md` | Section 7 |

## 7. Rule texts (proposal)

| Rule | Text |
| --- | --- |
| R-CH18 (new) | Shape `forgejo-release`: a channel of codeberg.org, git.pub.solar or codefloe.com. `source` is `<prefix>:<owner>/<repo>`. The host gives the shape; a shape that is not the one of the source is exit code 19. Name, tag-prefix, build tag, asset name, ids, order and trust are those of `github-release` (R-CH3 to R-CH17). The list request is R-HO4 to R-HO16. No name, URL or hash of the channel goes to a registry or to another host |
| R-CH19 (new) | The sha256 of an asset of a `forgejo-release` build is in the file `<asset>.sha256` of the same release. Talon asks for it after the consent and before the archive, with no token, one time for each install. A link is no asset and no hash file. The accepted forms are 64 hex digits only, or lines `<hex>  <name>` with a line of the asset. No file, a file of more than 65536 bytes, or no single hash for the asset: exit code 16, and the archive is not asked for. The hash is compared with the first-seen row (R-CV6) before the archive. The row is written after the archive has that hash |
| R-CH20 (new) | One tag-prefix has one source on a machine, because the id is the tag (R-CH5). `tln roc channel add`, with a URL or as a copy, is exit code 19 when installed builds with the tag-prefix record another source. For a copy, 2 sources of github.com are not compared |
| R-CH4 (add) | For a Forgejo host: R-CH18 |
| R-CH10 (add) | A shape that does not fit the source: exit code 19, with no R-TF8 hint |
| R-CH12 (change) | The forms are also the URL of a repository page of a Forgejo host and `<prefix>:<owner>/<repo>`. The text of the known sources is T3 |
| R-CH13 (add) | The copy has the check of R-CH20 |
| R-CV3 (add) | A channel of a Forgejo host uses the hash file (R-CH19) |
| R-CV5, R-CV6 (add) | The source word of such a hash is `sha256-file` |
| CLI 6.8, "Shape now" | `github-release` and `forgejo-release`. Remove `forgejo-release` from the later shapes |

## 8. Tests

L0: driver `tests/unit/l0-59.roc`, module `HostchannelsTest.roc` (9 tests: 8 red, 1 guard). L2: 5 new cases in `channels/`. The expected files come from a throwaway implementation in `.tmp/proto353i/`, and each was read. Each mutant was run on that implementation, with `l0-59` and all cases of `channels/`.

| Test | Checks | Mutant that it stops |
| --- | --- | --- |
| L0 table | Shape, source, T1 | The shape is not compared with the source |
| L0 forms of `add` | URLs, names, T3 | The code of today |
| L0 texts | `table_text`, `list`, T2, T4 | The code of today |
| L0 release list | Asset, hash file, links, digest, time, draft, prerelease | A link counts. The time is read with `parse_utc` |
| L0 hash text | The table of section 4 | The name is not compared |
| L0 `hash_of` | T5, T6, T7, github.com | The limit is 10 bytes larger |
| L0 source word | `.talon.json`, `compat.db`, T8 | The code of today |
| L0 two hosts | `copy_conflict` | A copy has no conflict |
| L0 GUARD github.com | The same functions for github.com | Green today, must stay green |
| `channels/ch18-host-channel` | From `add` to `remove`: the token goes to the list only, the order, the files, young builds, a link, a registry gets nothing | The hash file stays. The row is written before the check of the archive. No wait check before the archive |
| `channels/ch19-hash-refusals` | T5 to T9, a wrong archive, `--offline`, an empty list | No first-seen check. The row is written before the check of the archive |
| `channels/ch19-host-limits` | 429 and a web page for the list, the hash file and the archive; a wait file that comes between the 2 downloads | A web page is a wrong hash. No wait check before the archive |
| `channels/ch20-two-hosts` | One tag on 2 hosts, and `add` reads 1 page | A copy has no conflict. `add` reads all pages |
| `channels/ch15-host-update` | `upgrade roc`, `roc update`, `min-release-age-exclude = ["codefloe:acme/*"]` | The time is read with `parse_utc` |

### Mutants (13, one at a time, all stopped)

| Mutant | Stopped by |
| --- | --- |
| The time is read with `parse_utc` | `l0-59`, `ch15-host-update`, `ch18`, both `ch19` |
| A link counts as a file | `l0-59` |
| The first-seen row is written before the check of the archive | `ch15-host-update`, `ch18`, both `ch19` |
| No wait check before the archive | `ch15-host-update`, `ch18`, both `ch19` |
| A web page as the archive is a wrong hash | `ch19-host-limits` |
| The shape is not compared with the source | `l0-59` |
| A copy has no conflict | `l0-59`, `ch20` |
| `add` reads all pages of github.com | `ch12-add-page1` (old) |
| `add` reads all pages of a Forgejo host | `ch20` |
| The hash file stays in the dir | `ch15-host-update`, `ch18`, both `ch19` |
| No first-seen check | `ch19-hash-refusals` |
| The name in the hash file is not compared | `l0-59`, `ch18`, `ch19-hash-refusals` |
| The size limit is 10 bytes larger | `l0-59`, `ch19-hash-refusals` |

`add` reads all pages of a Forgejo host was not stopped at first. `ch20-two-hosts` got a `Link` header for it.

### Old tests that change

| Test | Change | Why |
| --- | --- | --- |
| `channels/ch12-add-errors`, `ch12-add-order` | The hint line is T3 | Q766-8 |
| `channels/ch13-add-copy` | `calls.log` has 1 more line, `list_dirs $HOME/.cache/roc/toolchains`. No request and no output change | R-CH20 |
| `ChanneladdTest.roc`, `ChannelreadTest.roc` | `codeberg:a/b` is no longer a bad source. T3 | R-CH18 |
| `PinsTest.roc` | The type of the helper `asset_of`. No value changes | The type `Asset` |
| `tests/commands/L2Registry.roc` | One `match` gets `Err(_)` | The type `Asset` |

GitHub is unchanged when these stay green: all other cases of `channels/` (mainly `ch06` to `ch17`), the groups `roc/`, `install/` and `registry/`, and `Channel*Test`, `NightliesTest`, `ToolchainTest`, `FactsTest`, `DbTest`, `PinsTest`. With the throwaway implementation all L2 cases were green.

## 9. Red run

In the worktree with the stubs, 2026-12-27.

| Step | Result | Reason |
| --- | --- | --- |
| `check`, `fmt` | Pass | |
| `l0` | 9 tests fail: 8 of 9 in `l0-59`, 1 of 235 in `l0-9` (`ChanneladdTest`). All other drivers pass | The stubs, and the functions that know only github.com. `ChanneladdTest` wants T3 |
| `l2` | 1392 passed, 8 failed: the 5 new cases, `ch12-add-errors`, `ch12-add-order`, `ch13-add-copy` | The new cases stop with the unknown shape or the unknown source. The 3 old ones want T3 or the new `list_dirs` |
| `l3` | Pass | No case has such a channel |

With the throwaway implementation all L0 drivers and all L2 cases pass.

## 10. Questions

| # | Question | Options | Recommendation |
| --- | --- | --- | --- |
| Q766-1 | One tag on 2 hosts | A: the id stays the tag (Q712), and a second source of a tag-prefix is refused, now also for a copy. A `source` that a user changes by hand is not found. B: `<prefix>` in the id: a header pin (R-CH6) cannot have it, because the compiler reports its tag. C: as A, and the copy check also for 2 repositories of github.com: this changes github.com | A |
| Q766-2 | When is the hash file asked for? | A: after the consent, before the archive. B: before the consent, so that a bad hash stops before the question: 1 request also for a user who says no | A |
| Q766-3 | A shape that does not fit the source | A: exit 19, T1. B: ignore the word and use the host | A: an older or later `tln` must read the same thing |
| Q766-4 | Which forms of the hash file? | A: section 4. B: digits only, or one exact `sha256sum` line. C: A and the BSD form | A. BSD form later, if a channel has it |
| Q766-5 | The first-seen row | A: written after the archive has the hash, so an owner can correct a wrong hash file. B: written when the hash file is read: a wrong file blocks the tag on that machine for ever | A |
| Q766-6 | The source word | A: `sha256-file`. B: `github-digest` for all: not true | A |
| Q766-7 | A tag with a changed hash and `<name>@latest` | For github.com the list has the digest, so Talon can drop that build. Here the hash is not in the list. A: exit 16, and the user names another build. B: try the next build: more downloads, and the user does not see the change | A |
| Q766-8 | T3 also after a wrong URL of github.com | A: one text for all: 2 old expected files change. B: the old text when the URL has `github.com` | A |
| Q766-9 | A `digest` in an answer of a Forgejo host | A: it does not count: the hosts do not have it today. B: use it when it is there | A. Look again when Forgejo adds it |
| Q766-10 | The first-seen key is (tag, target), with no source. After the user removes all builds of host 1, the same tag of host 2 with another file gives T8 | A: keep the key: a stop is safe, and no format changes. B: the source in the key: a new table | A |
| Q766-11 | Limit of the hash file: 65536 bytes | A file with the lines of 500 assets is about 60 KB | Keep it |
| Q766-12 | A repository with many releases: 1 request for each 50 of them, each time the list is older than 600 s | A: as for tools (353e) and github.com. B: stop after some pages for a channel: `<id>` of an old build is then not found | A. A nightly channel for 1 year is about 8 requests |

## 11. Live reads that are needed (the lead)

One request each, with a wait between them. None stops the code step. Use the user agent of `tln`. `<o>/<r>` is a small public repository of codeberg.org that has a release with a `.sha256` asset (or a test repository of the user).

| # | Read | Decides |
| --- | --- | --- |
| L1 | `curl -sS -D - -A 'tln/0.0.8' 'https://codeberg.org/api/v1/repos/<o>/<r>/releases?limit=1'` | `type`, `size` and `browser_download_url` of a `.sha256` asset. The last part of the URL is the `name` |
| L2 | `curl -sS -L -D - -A 'tln/0.0.8' -o .tmp/x.sha256 '<browser_download_url of the .sha256>'` | 200, the redirects and their host, no web page, no token |
| L3 | Before the release, with the new binary and a test channel: `tln roc channel add <name> codeberg:<o>/<r>`, then `tln roc install <name>` | All together: 1 list, 1 hash file, 1 archive |

Results of L1 and L2, 2026-12-27, `forgejo/forgejo` `v17.0.5` on codeberg.org:

| # | Result |
| --- | --- |
| L1 | 200. A `.sha256` asset has `type: "attachment"`, `size: 93`, no digest, and `browser_download_url` = `https://codeberg.org/forgejo/forgejo/releases/download/v17.0.5/<name>`. `published_at` has `+01:00` |
| L2 | 200, no redirect, `text/plain`. The text is `<64 hex>  <asset>`: the `sha256sum` form |

L1 for git.pub.solar and codefloe.com only if L1 of codeberg.org is not as expected.

## 12. Found in the present code

| Place | What | Proposal |
| --- | --- | --- |
| `ChannelCmd.roc`, `add <name>` | A copy does not look at installed builds. 2 repositories of github.com with one tag-prefix can share a dir | Q766-1, C |
| `RealDb.pinned_values` | The wildcard `_ => ("", "")`: a new source word loses its channel with no error | Name all tags, so that the compiler finds it |
| `Clock.parse_utc` | It refuses a time with an offset. If GitHub sends one, the whole page is bad | Leave it |
| `GitFetch.archive!` (353g) | It reads each whole archive as text to find a web page. For a compiler this is about 80 MB | As step 10: only after a failure. `git` archives have no hash, so there it needs another test (the first bytes) |
| `Nightlies.asset_of` for github.com | The host of the asset URL is not checked (decided, Q614 item 8) | Leave it |
| DESIGN-CLI 6.8 | `forgejo-release` is in the list of later shapes | Section 7 |

## 13. Not tested

| What | Why |
| --- | --- |
| Real hosts | Section 11 |
| A redirect of a download | Curl follows it, only with https (353b). A fake `curl` has no redirect |
| A size in the list that is not the size of the file | The second check (T6 after the download) is in L0 as a text only |
| A hash file that is not UTF-8 | The flow gives an empty text, which is T7. No L2 case |
| An older `tln` with the new files | The failures of section 3 are from reading the code of 0.0.8 |
| `roc use` with such a channel | No new code. It uses `table_text`, which L0 checks |

## 14. Final run

2026-12-27, on the final code. No test file was changed (`sha256sum -c` of the accepted tests passes).

| Step | Result |
| --- | --- |
| `check`, `fmt` | Pass (again after the last text change) |
| `l0`, `l2` | Pass |
| `l3`, `selftest` | Pass |
| `w0` | Pass. Mutant runs worked at the same time in another slot |

## 15. Mutants

8 new ones, not those of the contract, in a copy. Each run: `l0-59` and the 41 cases `ch12`, `ch13`, `ch15`, `ch18`, `ch19`, `ch20`. The copy with no mutant passes all.

| # | Mutant | Result |
| --- | --- | --- |
| A | A channel of a Forgejo host sets the default compiler | Found: `ch15-host-update`, `ch18-host-channel` |
| B | A 429 for the archive writes no wait file | Found: `ch19-host-limits` |
| C | The archive is not compared with the hash of the hash file | Found: `ch19-hash-refusals`, `ch19-host-limits` |
| D | No wait check before the hash file | Found: 4 cases |
| E | A failed download of the hash file names the compiler | Found: `ch19-hash-refusals` |
| F | A copy: no conflict when only one of the 2 sources is on github.com | Found: `l0-59`, `ch20-two-hosts` |
| G | A file of another repository on the same host counts | Found: `l0-59` |
| H | The first-seen row is written again when it is there with the same hash | Not found at first. Found now: `ch18-host-channel` has an equal first-seen row for run 6 (added in the review) |

## 16. Differences from the contract

| Place | Difference |
| --- | --- |
| Shared download code | 2 functions, not 1: `HostApi.before_download!` (wait file) and `HostApi.after_download!` (web page, limit, wait file). The download between them is different: a compiler archive shows progress, and its text is read only after a failure or a wrong hash. `GitFetch.archive!` uses both; its local `stop_after!` and `stopped` are gone |
| New names | `Channel.repo_of`, `Channel.on_github`. The channel of `Nightlies.releases_of` has the field `source` |
| `<asset>.sha256` two times in one release | The contract does not say. The code uses the first one |
| Size of the hash file | The limit is checked with the size of the list before the download, and with the real size after it. A server that sends a much larger file than the list says is read whole into memory first (curl gets no size limit). A large file that is not UTF-8 gives T7, not T6 |
| URL of a file | Host, repository and last part are checked, as section 4 says. The part `/releases/download/<tag>/` is not checked |
