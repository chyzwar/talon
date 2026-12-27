import Clock
import Fail
import Fx
import Host
import HostToken
import Ident
import Item
import JsonDoc
import Net
import Roots
import Text

## The GitHub API as the index (CLI 7.3, R-DI2, R-DI8, R-DI9, R-DI12, R-DI13): the list request, the cache pages in `talon/index/`
## (R-CC11: no lock), the answers that stop a command, and the `.roc-version` hint. `releases!` and `hint!` are command code over `Fx`.
Github :: [].{

	## What the cache knows about one page: the ETag of its last answer and the time of that answer (the modification time of its
	## `meta` file, seconds).
	Cached : { etag : Try(Str, [None]), mtime : U64 }

	## The first request of a repository (R-DI2): `<api>/repos/<owner>/<repo>/releases?per_page=100`. `api` is `Settings.api` of `Net`.
	list_url : { api : Str, owner : Str, repo : Str } -> Str
	list_url = |facts| "${facts.api}/repos/${facts.owner}/${facts.repo}/releases?per_page=100"

	## The URL of the `.roc-version` hint (R-DI8): `<raw>/<owner>/<repo>/<tag>/.roc-version`. `raw` is `Settings.raw` of `Net`.
	hint_url : { raw : Str, owner : Str, repo : Str, tag : Str } -> Str
	hint_url = |facts| "${facts.raw}/${facts.owner}/${facts.repo}/${facts.tag}/.roc-version"

	## The hint in the answer (R-DI8): status 200 gives the first line that is not empty, with the white space cut off (a nightly id, for example
	## `nightly-2026-10-09-258ab27`). A 200 with no such line, and a 404, give `Err(NoHint)`. Any other status is `Err(Failed(status))`.
	hint : { status : U16, body : Str } -> Try(Str, [NoHint, Failed(U16)])
	hint = |facts| match facts.status {
		200 => match facts.body.split_on("\n").map(|line| line.trim()).find_first(|line| !line.is_empty()) {
			Ok(line) => Ok(line)
			Err(NotFound) => Err(NoHint)
		}
		404 => Err(NoHint)
		other => Err(Failed(other))
	}

	## Slice 068, R-DI8: the cache file of the hint of one tag: `<index>/github/<owner>/<repo>/<tag>.roc-version` (the dir of `index_dir`, so the same dir as the pages of the release list). `tln cache clean` removes it
	## with the rest of `talon/index/` (R-GC12). It has no end of life: a tag is fixed.
	## Manager answer (2026-10-25): `owner`, `repo` and `tag` come from a URL in a header that anyone can write, so a part that is not a safe path part gives no path: `Err(BadPart)`. An unsafe part is the empty text, `.`, `..`, a text with
	## `/`, `\` or a NUL byte. A tag such as `v1..2` or `a.b` is safe (only the whole text `.` or `..` is not).
	hint_file : { roots : Roots, owner : Str, repo : Str, tag : Str } -> Try(Str, [BadPart])
	hint_file = |facts| match Github.index_dir({ roots: facts.roots, owner: facts.owner, repo: facts.repo }) {
		Ok(dir) => if (Ident.safe_part(facts.tag)) Ok(Text.join(dir, "${facts.tag}.roc-version")) else Err(BadPart)
		Err(BadPart) => Err(BadPart)
	}

	## Slice 068, R-DI8, R-ID3: the repository and the tag of a release URL, for the cache file of the hint of a header entry. The form is `https://github.com/<owner>/<repo>/releases/download/<tag>/<asset>`: one tag
	## segment and one asset segment, no empty part, and `owner`, `repo` and `tag` are safe path parts (see `hint_file`: `Err(NoRef)` for an unsafe one). Any other URL (another host, a path, a foreign form, `http://`) is `Err(NoRef)`: it has no hint (the raw base of R-DI8 is the host of GitHub).
	hint_ref : Str -> Try({ owner : Str, repo : Str, tag : Str }, [NoRef])
	hint_ref = |url| match url.drop_prefix("https://github.com/").split_on("/") {
		[owner, repo, "releases", "download", tag, asset] if url.starts_with("https://github.com/") and !asset.is_empty() and Ident.safe_part(owner) and Ident.safe_part(repo) and Ident.safe_part(tag) => Ok({ owner, repo, tag })
		_ => Err(NoRef)
	}

	## Slice 068, R-DI8: the text that `hint!` writes to the cache file for an answer. Status 200: the body as it came (the first line that is not empty is the hint, `hint` reads it back). Status 404: the empty text
	## (an empty file is the cached `404`). Any other status is `Err(NotKept)`: it is a failure of the request, not an answer about the tag, so nothing is written and the next run asks again.
	hint_keep : { status : U16, body : Str } -> Try(Str, [NotKept])
	hint_keep = |facts| match facts.status {
		200 => Ok(facts.body)
		404 => Ok("")
		_ => Err(NotKept)
	}

	## The directory of the cache pages of a repository: `<index>/github/<owner>/<repo>` (R-DI2, CLI 6.1), with `<index>` the path of `Item.Index`. It is the only way to make this dir.
	## `owner` and `repo` come from a URL in a header or from a typed name, so a part that is not a safe path part (`Ident.safe_part`) gives no path: `Err(BadPart)` (slice 076, R-ID3).
	index_dir : { roots : Roots, owner : Str, repo : Str } -> Try(Str, [BadPart])
	index_dir = |facts| if (Ident.safe_part(facts.owner)) Github.repo_dir({ roots: facts.roots, host: "github", owner: facts.owner, repo: facts.repo }) else Err(BadPart)

	## Slice 076, R-EC2 (bad ref), R-RG6: the failure of `releases!` for an `owner` or a `repo` that `index_dir` refuses (an owner `..`, a repo with `/`, an empty part). No call is made before it. Kind `Usage` (exit 2), the text is a proposal (TW24):
	## `'<owner>/<repo>' is not a GitHub repository name`.
	bad_repo : { owner : Str, repo : Str } -> Fail
	bad_repo = |facts| Fail.new(Usage, "'${facts.owner}/${facts.repo}' is not a GitHub repository name")

	## Slice 353b: `index_dir` for the dir `host` of the index: `<index>/<host>/<owner>/<repo>`. `github.com` has the dir `github`, another host has its name (`HostApi.index_dir`). An owner can have more than one part (slice 353j, `Ident.safe_path`).
	repo_dir : { roots : Roots, host : Str, owner : Str, repo : Str } -> Try(Str, [BadPart])
	repo_dir = |facts| if Ident.safe_path(facts.owner) and Ident.safe_part(facts.repo) {
		Ok(Text.join(Roots.item(facts.roots, Item.Index), "${facts.host}/${facts.owner}/${facts.repo}"))
	} else {
		Err(BadPart)
	}

	## The two files of page `n` (1-based) in `dir` (a proposal for the form of the cache, R-OUT2): `<dir>/<n>.json` holds the body of the answer as it came,
	## `<dir>/<n>.meta` holds `meta_text`. Talon writes the body first, then the meta, so a page has an ETag only with its body.
	page_files : { dir : Str, n : U64 } -> { body : Str, meta : Str }
	page_files = |facts| { body: Text.join(facts.dir, "${facts.n.to_str()}.json"), meta: Text.join(facts.dir, "${facts.n.to_str()}.meta") }

	## The text of a `meta` file: the line `etag <ETag>` when there is an ETag, then the line `next <URL>` when the page has a next page (the
	## `rel="next"` link, below). Each line ends with a newline. No ETag and no next page: the empty text.
	meta_text : { etag : Try(Str, [None]), next : Try(Str, [None]) } -> Str
	meta_text = |facts| {
		etag = match facts.etag {
			Ok(e) => "etag ${e}\n"
			Err(None) => ""
		}
		next = match facts.next {
			Ok(url) => "next ${url}\n"
			Err(None) => ""
		}
		"${etag}${next}"
	}

	## The reverse of `meta_text`. A line that is not `etag ...` or `next ...` is ignored.
	parse_meta : Str -> { etag : Try(Str, [None]), next : Try(Str, [None]) }
	parse_meta = |text| text.split_on("\n").fold(
		{ etag: Err(None), next: Err(None) },
		|found, line|
			if line.starts_with("etag ") {
				{ ..found, etag: Ok(line.drop_prefix("etag ")) }
			} else if line.starts_with("next ") {
				{ ..found, next: Ok(line.drop_prefix("next ")) }
			} else {
				found
			},
	)

	## The value of a header, with the name in any case (`name` is lower case).
	header_value : List((Str, Str)), Str -> Try(Str, [NotFound])
	header_value = |headers, name| match headers.find_first(|(n, _)| n.with_ascii_lowercased() == name) {
		Ok((_, value)) => Ok(value)
		Err(NotFound) => Err(NotFound)
	}

	## The URL of the next page (R-DI2) from the response headers: the `Link` header (the name in any case) holds links `<url>; rel="next"`, split by commas.
	## The `rel="next"` link gives `Ok(url)`. No `Link` header, or no `rel="next"` link: `Err(None)`.
	next_link : List((Str, Str)) -> Try(Str, [None])
	next_link = |headers| match Github.header_value(headers, "link") {
		Err(NotFound) => Err(None)
		Ok(value) => match value.split_on(",").keep_oks(next_target).first() {
			Ok(url) => Ok(url)
			Err(ListWasEmpty) => Err(None)
		}
	}

	## Slice 355: is `url` on the API base `base` (`Settings.api` of `Net`)? Talon sends a request of the release list, with its token, only to such a URL:
	## the `next` of a page (from an answer or from a cache file) and the `Location` of a moved repository.
	## True when `url` is equal to `base`, or starts with `base` followed by `/`. A `/` at the end of `base` does not count (`TALON_GITHUB_API` can have it).
	## The compare is byte for byte: no case folding, no default port.
	## Slice 353j2 (R-HO9): false when a part of the path is `.` or `..`, also with `%2e` or `%2E` for a dot: curl resolves such a part before it sends the request, so the request goes out of the base. An encoded `/` (`%2F`) makes no part (Q767-20).
	on_base : { base : Str, url : Str } -> Bool
	on_base = |facts| {
		base = facts.base.drop_suffix("/")
		facts.url == base or (facts.url.starts_with("${base}/") and !has_dot_part(facts.url.drop_prefix(base)))
	}

	## What to do for a page (R-DI2, R-DI12). `now` is the real clock and `mtime` is the time of the last answer (seconds). A time in the future counts as age 0.
	##
	## | Cache | `offline` | Result |
	## | --- | --- | --- |
	## | A page | yes | `Use`: no request |
	## | No page | yes | `Missing` |
	## | A page that is younger than 60 s (`now - mtime < 60`) | no | `Use`: no request |
	## | An older page with an ETag | no | `Revalidate(etag)`: the request has `If-None-Match` |
	## | An older page with no ETag | no | `Fetch` |
	## | No page | no | `Fetch` |
	plan : { cached : Try(Cached, [Missing]), now : U64, offline : Bool } -> [Use, Revalidate(Str), Fetch, Missing]
	plan = |facts| Github.plan_within({ cached: facts.cached, now: facts.now, offline: facts.offline, young: 60 })

	## Slice 353b: `plan` with another age: a page is young for `young` seconds.
	plan_within : { cached : Try(Cached, [Missing]), now : U64, offline : Bool, young : U64 } -> [Use, Revalidate(Str), Fetch, Missing]
	plan_within = |facts| match facts.cached {
		Err(Missing) => if (facts.offline) Missing else Fetch
		Ok(page) => {
			age = if (page.mtime >= facts.now) 0 else facts.now - page.mtime
			if facts.offline or age < facts.young {
				Use
			} else {
				match page.etag {
					Ok(etag) => Revalidate(etag)
					Err(None) => Fetch
				}
			}
		}
	}

	## A rate limit answer (R-DI13). It is one when the status is 403 or 429 and the headers (names in any case) have `x-ratelimit-remaining` with the value `0`, or `retry-after`.
	## The reset time is `x-ratelimit-reset` (seconds since the epoch) when it is a number, else `now + retry-after` when that is a number, else `Err(Unknown)`.
	## Any other answer is `Err(NotLimited)`.
	rate_limit : { status : U16, headers : List((Str, Str)), now : U64 } -> Try({ reset : Try(U64, [Unknown]) }, [NotLimited])
	rate_limit = |facts| {
		remaining = Github.header_value(facts.headers, "x-ratelimit-remaining")
		retry = Github.header_value(facts.headers, "retry-after")
		limited = (facts.status == 403 or facts.status == 429) and (remaining == Ok("0") or retry != Err(NotFound))
		if limited {
			reset = match Github.header_value(facts.headers, "x-ratelimit-reset").map_err(|_| Unknown).map_ok(|t| U64.from_str(t.trim())) {
				Ok(Ok(at)) => Ok(at)
				_ => match retry.map_err(|_| Unknown).map_ok(|t| U64.from_str(t.trim())) {
					Ok(Ok(seconds)) => Ok(facts.now + seconds)
					_ => Err(Unknown)
				}
			}
			Ok({ reset: reset })
		} else {
			Err(NotLimited)
		}
	}

	## The failure for a rate limit (R-DI13): kind `Network` (exit 15), with the reset time and the three token sources (R-RG3):
	## `GitHub API rate limit reached. It resets at <time>. Set GITHUB_TOKEN or GH_TOKEN, or log in with gh (gh auth login).`
	## `<time>` is `Clock.format_utc`. With `Err(Unknown)`: `GitHub API rate limit reached. Set GITHUB_TOKEN or GH_TOKEN, or log in with gh (gh auth login).`
	rate_limit_failure : { reset : Try(U64, [Unknown]) } -> Fail
	rate_limit_failure = |facts| {
		when = match facts.reset {
			Ok(at) => " It resets at ${Clock.format_utc(at)}."
			Err(Unknown) => ""
		}
		Fail.new(Network, "GitHub API rate limit reached.${when} Set GITHUB_TOKEN or GH_TOKEN, or log in with gh (gh auth login).")
	}

	## The failure for a request that got no answer (R-DI12): kind `Network` (exit 15), and the message names `--offline`:
	## `cannot reach <url>: <why>. Use --offline to work with the cached index.` `why` is `no answer in 20 s` for `Timeout` and the text for `Failed(text)`.
	network_failure : { url : Str, why : [Timeout, Failed(Str)] } -> Fail
	network_failure = |facts| {
		why = match facts.why {
			Timeout => "no answer in 20 s"
			Failed(text) => text
		}
		Fail.new(Network, "cannot reach ${facts.url}: ${why}. Use --offline to work with the cached index.")
	}

	## The failure for a new group with no cached page and `--offline` (R-DI12, R-AD37): kind `Network` (exit 15).
	no_page_failure : Str -> Fail
	no_page_failure = |name| Fail.new(Network, "the index of ${name} has no cached page and --offline is set. Run the command without --offline.")

	## The failure for an answer that is not 200, 304 or a rate limit (question Q2): kind `Network` (exit 15), `GitHub answered <status> for <url>`.
	status_failure : { url : Str, status : U16 } -> Fail
	status_failure = |facts| Github.answered({ who: "GitHub", url: facts.url, status: facts.status })

	## Slice 353b: `status_failure` with the name of the host. The body of the answer is never in the text (a 401 body of Codeberg has the token).
	answered : { who : Str, url : Str, status : U16 } -> Fail
	answered = |facts| Fail.new(Network, "${facts.who} answered ${facts.status.to_str()} for ${facts.url}")

	## Slice 355: the failure for a `next` URL of an answer that is not on the API base (`on_base`): kind `Network` (exit 15),
	## `GitHub gave a next page outside <base> (host <host>) for <url>`. `url` is the URL of the request whose answer had the link.
	## `<host>` is the host and port of `next`, with no name before `@`, no path and no query (empty for a `next` with no `://`).
	foreign_next_failure : { base : Str, next : Str, url : Str } -> Fail
	foreign_next_failure = |facts| Github.foreign_next({ who: "GitHub", base: facts.base, next: facts.next, url: facts.url })

	## Slice 353b: `foreign_next_failure` with the name of the host.
	foreign_next : { who : Str, base : Str, next : Str, url : Str } -> Fail
	foreign_next = |facts| {
		host = match facts.next.split_first("://") {
			Ok(parts) => {
				path_cut = parts.after.split_on("/").first() ?? ""
				query_cut = path_cut.split_on("?").first() ?? ""
				authority = query_cut.split_on("#").first() ?? ""
				authority.split_on("@").last() ?? ""
			}
			Err(NotFound) => ""
		}
		Fail.new(Network, "${facts.who} gave a next page outside ${facts.base} (host ${host}) for ${facts.url}")
	}

	## The line that a command prints once when it works offline (R-DI12): `index: cached at <time>`, with `<time>` from `Clock.format_utc`.
	offline_line : U64 -> Str
	offline_line = |time| "index: cached at ${Clock.format_utc(time)}"

	## A page of the cache: its meta, the time of its last answer and its body.
	Page : { etag : Try(Str, [None]), next : Try(Str, [None]), mtime : U64, body : Str }

	## Page `n` from the cache (one `read_files!`): its meta and its body. A page with no meta entry in `listing` (no call), with no body, or with a `next` that is not on the API base `base`
	## (slice 355) is not cached.
	cached_page! : Fx, { dir : Str, listing : List({ name : Str, is_dir : Bool, mtime : U64 }), base : Str, n : U64 } => Try(Page, [Missing])
	cached_page! = |fx, facts| {
		files = Github.page_files({ dir: facts.dir, n: facts.n })
		match facts.listing.find_first(|e| e.name == Text.last_segment(files.meta)) {
			Err(NotFound) => Err(Missing)
			Ok(entry) => match fx.read_files!([files.meta, files.body]) {
				[Ok(text), Ok(body)] => {
					meta = Github.parse_meta(text)
					damaged = match meta.next {
						Ok(there) => !Github.on_base({ base: facts.base, url: there })
						Err(None) => Bool.False
					}
					if (damaged) Err(Missing) else Ok({ etag: meta.etag, next: meta.next, mtime: entry.mtime, body })
				}
				_ => Err(Missing)
			}
		}
	}

	## Slice 353b: what an answer that is no limit gives for a page (step 3 of `releases!`). `etag` is the one of the request. `writes` are the cache files of the page.
	## A 200: the new body and the next page; its files only for a JSON array (G3: another body is not cached, so the next call asks again). A 304 to a request with an ETag: the cached page, with a new meta file.
	## `Foreign(next)`: a 200 whose next page is not on the API base (slice 355). `Status`: each other status.
	page_answer : { base : Str, files : { body : Str, meta : Str }, cached : Try(Page, [Missing]), etag : Try(Str, [None]), answer : { status : U16, headers : List((Str, Str)), body : Str } } -> Try({ body : Str, next : Try(Str, [None]), writes : List({ path : Str, content : Str }) }, [Foreign(Str), Status(U16)])
	page_answer = |facts| match (facts.answer.status, facts.cached) {
		(200, _) => {
			etag = Github.header_value(facts.answer.headers, "etag").map_err(|_| None)
			next = Github.next_link(facts.answer.headers)
			body = facts.answer.body
			match next {
				Ok(there) if !Github.on_base({ base: facts.base, url: there }) => Err(Foreign(there))
				_ => {
					writes = if (is_list(body)) [{ path: facts.files.body, content: body }, { path: facts.files.meta, content: Github.meta_text({ etag, next }) }] else []
					Ok({ body, next, writes })
				}
			}
		}
		(304, Ok(c)) if facts.etag != Err(None) => Ok({ body: c.body, next: c.next, writes: [{ path: facts.files.meta, content: Github.meta_text({ etag: c.etag, next: c.next }) }] })
		(status, _) => Err(Status(status))
	}

	## The older of the time of the pages before and the time of one more page (`oldest` of an offline run).
	older : Try(U64, [None]), U64 -> U64
	older = |before, mtime| match before {
		Ok(t) if t < mtime => t
		_ => mtime
	}

	## The pages of the release list of one repository (R-DI2, R-DI12, R-DI13). `now` is the real clock (`Fx.clock!`). The result:
	##
	## | Field | Value |
	## | --- | --- |
	## | `pages` | The page texts, in order. Empty when the source is `Missing`. |
	## | `source` | `Live`: not offline. `Cached(t)`: offline, with the oldest `mtime` of the pages (the command prints `offline_line(t)` once). `Missing`: offline and no page 1 (the command decides: R-DI11 or R-DI12, exit 15). |
	##
	## The calls, in order (the L2 case `index/di-list-flow` fixes them):
	##
	## | Step | Call |
	## | --- | --- |
	## | 1 | One `list_dirs!` of `index_dir`. `NotFound` is an empty list. The `mtime` of page `n` is that of the entry `<n>.meta`. |
	## | 2 | Page 1 has the URL `list_url`. A later page has the `next` of the meta of the page before it. For each page: when the listing has its `meta` entry, one `read_files!` of `[meta, body]` (a `body` that is missing is a page that is not cached). Then `plan`. |
	## | 3 | `Use`: the cached body. `Fetch` and `Revalidate`: one `http_get!` with `Net.headers` (the token is resolved before the first request, below) and the `ETag` of the cache for `Revalidate`. 200: the new body, `meta_text` with the new ETag (the header `ETag`, any case) and the `Link` next. 304 (only after `Revalidate`): the cached body and its `next`. A rate limit (`rate_limit`): `rate_limit_failure`. An error of the call: `network_failure`. Any other status: `status_failure`. |
	## | 4 | After the last page (no `next`), with no failure: one `write_atomic!` for all pages that changed: for each page the body (200 only, and only when the body is a JSON array: G3) and then the meta (200 with such a body, and 304: the same text, to renew the time of the page). No call when no page changed. A failure at any step writes nothing (R-DI13). |
	##
	## The token (R-RG3, R-HO7): before the first `http_get!`, and only then, one `HostToken.find!` (its doc has the calls). A 401 to a request with it is `HostToken.check_answer`. The token is for the list requests only (R-DI9: not for `.roc-version`, not for an archive).
	releases! : Fx, { net : Net.Settings, roots : Roots, owner : Str, repo : Str, now : U64, offline : Bool, pages ?: U64 } => Try({ pages : List(Str), source : [Live, Cached(U64), Missing] }, Fail)
	releases! = |fx, facts| {
		state = fetch!(fx, { net: facts.net, roots: facts.roots, owner: facts.owner, repo: facts.repo, now: facts.now, offline: facts.offline, limit: facts.?pages ?? 0, audit: Bool.False })?
		source = match (facts.offline, state.oldest) {
			(False, _) => Live
			(True, Ok(oldest)) => Cached(oldest)
			(True, Err(None)) => Missing
		}
		Ok({ pages: state.pages, source })
	}

	## Slice 244b (R-AU2, Q-244b-1, Q-244b-4): the release list for `tln audit` with `direct`. The same calls as `releases!` (not offline), with two differences for page 1 only. A 404 is `NotFound`, not a failure.
	## A 301, 302, 307 or 308 with a `Location` on the same API base is followed once: `redirected` is true, and the pages of the redirected list are not read from the cache and not written. Other commands keep their failure on these statuses.
	audit_list! : Fx, { net : Net.Settings, roots : Roots, owner : Str, repo : Str, now : U64 } => Try([NotFound, Pages({ pages : List(Str), redirected : Bool })], Fail)
	audit_list! = |fx, facts| {
		state = fetch!(fx, { net: facts.net, roots: facts.roots, owner: facts.owner, repo: facts.repo, now: facts.now, offline: Bool.False, limit: 0, audit: Bool.True })?
		if (state.gone) Ok(NotFound) else Ok(Pages({ pages: state.pages, redirected: state.moved }))
	}

	## The `.roc-version` hint of a tag (R-DI8, slice 068). It keeps each answer in the cache file `hint_file` and never asks again for a tag that has one. The calls, in order (the L2 case `index/di-list-flow` fixes them):
	##
	## | Step | Call |
	## | --- | --- |
	## | 0 | `hint_file` is `Err(BadPart)`: `Ok(Err(NoHint))`, no call at all (no read, no request, no write) |
	## | 1 | One `read_files!` of `[hint_file]`. The file is there (any text, also the empty text; an unreadable file is no file): the answer is `hint` of status 200 and that text, and there is no more call. `Ok(Err(NoHint))` for an empty text |
	## | 2 | No file and `offline`: `Ok(Err(NoHint))`, no more call (R-DI8: with no file there is no hint, R-DI12) |
	## | 3 | No file and not offline: one `http_get!` of `hint_url` with `Net.headers` and no token and no ETag (R-DI9). A transport error is `network_failure`, a status that `hint_keep` does not keep is `status_failure`, and nothing is written |
	## | 4 | Status 200 or 404: one `write_atomic!` of `[{ path: hint_file, content: hint_keep }]`, then the answer of `hint` (`Err(NoHint)` for a 404). A failed write is a failure of kind `Environment`, `cannot write <path>`, as in `releases!` |
	##
	## `roots` has the index dir. `offline` is `--offline` (R-DI12).
	hint! : Fx, { net : Net.Settings, roots : Roots, owner : Str, repo : Str, tag : Str, offline : Bool } => Try(Try(Str, [NoHint]), Fail)
	hint! = |fx, facts| Github.hint_with!(
		fx,
		{
			who: "GitHub",
			file: Github.hint_file({ roots: facts.roots, owner: facts.owner, repo: facts.repo, tag: facts.tag }),
			url: Github.hint_url({ raw: facts.net.raw, owner: facts.owner, repo: facts.repo, tag: facts.tag }),
			offline: facts.offline,
		},
		|url| fx.http_get!({ url, headers: Net.headers({ token: Err(None), etag: Err(None) }) }).map_err(|why| Github.network_failure({ url, why })),
	)

	## Slice 353c: the steps of `hint!` for any host. `ask!` is the request of step 3 with its failures (`HostApi.hint!` has another one). `who` is the host in the text of a status that is not kept (`answered`).
	hint_with! : Fx, { who : Str, file : Try(Str, [BadPart]), url : Str, offline : Bool }, (Str => Try({ status : U16, headers : List((Str, Str)), body : Str }, Fail)) => Try(Try(Str, [NoHint]), Fail)
	hint_with! = |fx, facts, ask!| match facts.file {
		Err(BadPart) => Ok(Err(NoHint))
		Ok(path) => match fx.read_files!([path]) {
			[Ok(text)] => Ok(Github.kept_hint(text))
			_ if facts.offline => Ok(Err(NoHint))
			_ => {
				answer = ask!(facts.url)?
				content = match Github.hint_keep({ status: answer.status, body: answer.body }) {
					Ok(text) => text
					Err(NotKept) => return Err(Github.answered({ who: facts.who, url: facts.url, status: answer.status }))
				}
				match fx.write_atomic!([{ path, content }]) {
					Ok(_) => Ok(Github.kept_hint(content))
					Err(failed) => Err(Fail.new(Environment, "cannot write ${failed.path}"))
				}
			}
		}
	}

	## The answer of a cache file: the text is the body of a 200.
	kept_hint : Str -> Try(Str, [NoHint])
	kept_hint = |text| match Github.hint({ status: 200, body: text }) {
		Ok(id) => Ok(id)
		Err(_) => Err(NoHint)
	}

	## Slice 269b (RQ9 (a), Q647, B7): the answer of one named tag: `GET <api>/repos/<owner>/<repo>/releases/tags/<tag>`. No cache page, no ETag. The token is that of the list requests (R-RG3, R-HO7: `HostToken.find!`).
	## 200 gives `Ok(Ok(body))`, 404 gives `Ok(Err(NotFound))`. A rate limit: `rate_limit_failure`. No answer: `network_failure`. Any other status: `status_failure`.
	tag! : Fx, { net : Net.Settings, roots : Roots, owner : Str, repo : Str, tag : Str, now : U64 } => Try(Try(Str, [NotFound]), Fail)
	tag! = |fx, facts| {
		url = "${facts.net.api}/repos/${facts.owner}/${facts.repo}/releases/tags/${facts.tag}"
		used = HostToken.find!(fx, { host: Host.github, net: facts.net, roots: facts.roots })?
		answer = match fx.http_get!({ url, headers: Net.headers({ token: HostToken.header(used), etag: Err(None) }) }) {
			Ok(a) => a
			Err(why) => return Err(Github.network_failure({ url, why }))
		}
		HostToken.check_answer({ host: Host.github, used, status: answer.status })?
		match Github.rate_limit({ status: answer.status, headers: answer.headers, now: facts.now }) {
			Ok({ reset }) => Err(Github.rate_limit_failure({ reset: reset }))
			Err(NotLimited) => match answer.status {
				200 => Ok(Ok(answer.body))
				404 => Ok(Err(NotFound))
				status => Err(Github.status_failure({ url, status }))
			}
		}
	}

	## The failure for a 404 of the release list (question Q2): kind `Usage` (exit 2), `no GitHub repository <owner>/<repo> (a private repository needs a token)`.
	missing_repo : { owner : Str, repo : Str } -> Fail
	missing_repo = |facts| Fail.new(Usage, "no GitHub repository ${facts.owner}/${facts.repo} (a private repository needs a token)")
}

Entry : { name : Str, is_dir : Bool, mtime : U64 }

Run : { net : Net.Settings, roots : Roots, owner : Str, repo : Str, now : U64, offline : Bool, dir : Str, listing : List(Entry), limit : U64, audit : Bool }

Token : [Unresolved, Resolved(HostToken.Used)]

State : { pages : List(Str), writes : List({ path : Str, content : Str }), oldest : Try(U64, [None]), token : Token, gone : Bool, moved : Bool }

# The steps 1 to 4 of `releases!` (the list, the pages, the write). `audit` is the form of `audit_list!`.
fetch! : Fx, { net : Net.Settings, roots : Roots, owner : Str, repo : Str, now : U64, offline : Bool, limit : U64, audit : Bool } => Try(State, Fail)
fetch! = |fx, facts| {
	dir = match Github.index_dir({ roots: facts.roots, owner: facts.owner, repo: facts.repo }) {
		Ok(d) => d
		Err(BadPart) => return Err(Github.bad_repo({ owner: facts.owner, repo: facts.repo }))
	}
	listing = match fx.list_dirs!([dir]) {
		[Ok(entries)] => entries
		_ => []
	}
	run = { net: facts.net, roots: facts.roots, owner: facts.owner, repo: facts.repo, now: facts.now, offline: facts.offline, dir, listing, limit: facts.limit, audit: facts.audit }
	first = Github.list_url({ api: facts.net.api, owner: facts.owner, repo: facts.repo })
	state = pages_from!(fx, run, { pages: [], writes: [], oldest: Err(None), token: Unresolved, gone: Bool.False, moved: Bool.False }, 1, first)?
	if !state.writes.is_empty() {
		match fx.write_atomic!(state.writes) {
			Ok(_) => {}
			Err(failed) => return Err(Fail.new(Environment, "cannot write ${failed.path}"))
		}
	}
	Ok(state)
}

# Does the body of a page parse as a JSON array (a list of releases)?
is_list : Str -> Bool
is_list = |body| match JsonDoc.parse(body) {
	Ok(Arr(_)) => Bool.True
	_ => Bool.False
}

# The URL of one link of a `Link` header, when it is `<url>; rel="next"`.
next_target : Str -> Try(Str, [NotFound])
next_target = |part| {
	link = part.trim()
	match link.split_first(">") {
		Ok(found) => if (link.starts_with("<") and found.after.contains("rel=\"next\"")) Ok(found.before.drop_prefix("<")) else Err(NotFound)
		Err(NotFound) => Err(NotFound)
	}
}

# The token of the list requests (R-RG3, R-HO7), asked for once, at the first request.
token_of! : Fx, Run, Token => Try(HostToken.Used, Fail)
token_of! = |fx, run, state| match state {
	Resolved(used) => Ok(used)
	Unresolved => HostToken.find!(fx, { host: Host.github, net: run.net, roots: run.roots })
}

# The pages from page `n` (at `url`) to the last one.
pages_from! : Fx, Run, State, U64, Str => Try(State, Fail)
pages_from! = |fx, run, state, n, url| {
	cached = Github.cached_page!(fx, { dir: run.dir, listing: run.listing, base: run.net.api, n })
	step = Github.plan({ cached: cached.map_ok(|c| { etag: c.etag, mtime: c.mtime }), now: run.now, offline: run.offline })
	match (step, cached) {
		(Missing, _) => Ok(state)
		(Use, Ok(c)) => {
			next_page!(fx, run, { ..state, pages: state.pages.append(c.body), oldest: Ok(Github.older(state.oldest, c.mtime)) }, n, c.next)
		}
		(Use, Err(Missing)) => Ok(state)
		_ => {
			etag = match step {
				Revalidate(e) => Ok(e)
				_ => Err(None)
			}
			used = token_of!(fx, run, state.token)?
			asked = { ..state, token: Resolved(used) }
			files = Github.page_files({ dir: run.dir, n })
			answer = match fx.http_get!({ url, headers: Net.headers({ token: HostToken.header(used), etag }) }) {
				Ok(a) => a
				Err(why) => return Err(Github.network_failure({ url, why }))
			}
			HostToken.check_answer({ host: Host.github, used, status: answer.status })?
			match Github.rate_limit({ status: answer.status, headers: answer.headers, now: run.now }) {
				Ok({ reset }) => Err(Github.rate_limit_failure({ reset: reset }))
				# Slice 355: a foreign next page stops before a write and before `limit` stops the paging (`next_page!`).
				Err(NotLimited) => match Github.page_answer({ base: run.net.api, files, cached, etag, answer }) {
					Ok(got) => {
						writes = if (state.moved) [] else got.writes
						next_page!(fx, run, { ..asked, pages: asked.pages.append(got.body), writes: asked.writes.concat(writes) }, n, got.next)
					}
					Err(Foreign(next)) => Err(Github.foreign_next_failure({ base: run.net.api, next, url }))
					Err(Status(404)) if run.audit and n == 1 => Ok({ ..asked, gone: Bool.True })
					Err(Status(status)) if run.audit and n == 1 and !state.moved and [301, 302, 307, 308].contains(status) => match Github.header_value(answer.headers, "location") {
						Ok(there) if Github.on_base({ base: run.net.api, url: there }) => pages_from!(fx, { ..run, listing: [] }, { ..asked, moved: Bool.True }, 1, there)
						_ => Err(Github.status_failure({ url, status }))
					}
					Err(Status(404)) => Err(Github.missing_repo({ owner: run.owner, repo: run.repo }))
					Err(Status(status)) => Err(Github.status_failure({ url, status }))
				}
			}
		}
	}
}

next_page! : Fx, Run, State, U64, Try(Str, [None]) => Try(State, Fail)
next_page! = |fx, run, state, n, next| match next {
	# Slice 242: `pages` limits the number of pages (0: no limit). `add` reads page 1 only.
	Ok(_) if run.limit > 0 and n >= run.limit => Ok(state)
	Ok(url) => pages_from!(fx, run, state, n + 1, url)
	Err(None) => Ok(state)
}

# R-HO9: has the path of a URL a part `.` or `..`? The query and the fragment are not in the path.
has_dot_part : Str -> Bool
has_dot_part = |rest| {
	path = rest.split_on("?").first() ?? ""
	parts = (path.split_on("#").first() ?? "").split_on("/")
	parts.any(
		|part| {
			plain = Str.join_with(Str.join_with(part.split_on("%2e"), ".").split_on("%2E"), ".")
			plain == "." or plain == ".."
		},
	)
}
