import Clock
import Fail
import Fx
import Github
import GitlabPage
import Host
import HostToken
import Ident
import Item
import JsonDoc
import Login
import Net
import Registry
import Roots
import SrhtFeed
import Text

## Polite transport for the code hosts of the host table that are not GitHub (kinds `Forgejo` and `Gitlab`; slice 353b, docs/slices/353b-polite-transport.md, rules R-HO9, R-HO12 to R-HO16; slice 353j, docs/slices/353j-gitlab.md, rules R-HO31 and R-HO33).
## Slice 353l (docs/slices/353l-sourcehut-releases.md, R-HO17 to R-HO19): also for the kind `Sourcehut`. Its release list is the feed of the tags of a repository, with no token.
## The release list with its cache, the answers that stop a command, and the wait file. `PickIndex` (packages) and `ToolFlow` (tools) call `list!`, and `PickLoop` calls `hint!`, in each run, also with a registry (slices 353c to 353e, R-HO4). `Fetch.packages!` uses the wait file and `download_answer` for its downloads.
## `GitFetch` uses `commit!`, the wait file and `download_stop` for a source that Talon builds (slice 353g). `RocInstall` uses `before_download!` and `after_download!` for a compiler of a channel (slice 353i).
HostApi :: [].{

	## An answer that stops the requests to a host: `until` (seconds since the epoch) and the reason: `Limit` (R-HO14) or `Page` (R-HO16, a bot check or a login page).
	Stop : { until : U64, why : [Limit, Page] }

	## R-HO12: the first request of a repository: `<api>/repos/<owner>/<repo>/releases?limit=50`.
	## Slice 353j (R-HO31): for the kind `Gitlab`: `<api>/projects/<path>/releases?per_page=100`, with the path as one percent-encoded part (`Registry.encode`).
	## Slice 353l (R-HO17): for the kind `Sourcehut`: `<api>/~<user>/<repo>/refs/rss.xml`, the newest tags.
	list_url : { host : Host, owner : Str, repo : Str } -> Str
	list_url = |facts| match facts.host.kind {
		Gitlab => "${project_url(facts)}/releases?per_page=100"
		Sourcehut => "${facts.host.api}/${Host.path_of(facts)}/refs/rss.xml"
		Github | Forgejo | Git => "${facts.host.api}/repos/${facts.owner}/${facts.repo}/releases?limit=50"
	}

	## The dir of the cache pages: `<index>/<host name>/<owner>/<repo>`. `BadPart`: an owner or a repo that is not a safe path part (`Ident.safe_part`), as `Github.index_dir`.
	## Slice 353j: also an owner that starts with `.`: `<index>/<host name>/.wait` is the wait file (R-HO14).
	## R-HO31, Q767-11: for the kind `Gitlab` the dir is `<index>/<host name>/<path>/-`, so the files of `group/x` are never in the dir of a project `group/x/y`. A part that starts with `-` or `.` is `BadPart`: it is no part of a path (R-HO30).
	index_dir : { roots : Roots, host : Host, owner : Str, repo : Str } -> Try(Str, [BadPart])
	index_dir = |facts| {
		dir = Github.repo_dir({ roots: facts.roots, host: facts.host.host, owner: facts.owner, repo: facts.repo })?
		match facts.host.kind {
			_ if facts.owner.starts_with(".") => Err(BadPart)
			Gitlab => if (Host.path_of(facts).split_on("/").any(|part| part.starts_with("-") or part.starts_with("."))) Err(BadPart) else Ok(Text.join(dir, "-"))
			Github | Forgejo | Sourcehut | Git => if (Ident.safe_part(facts.owner)) Ok(dir) else Err(BadPart)
		}
	}

	## R-HO14: the wait file of a host: `<index>/<host name>/.wait`.
	wait_file : { roots : Roots, host : Host } -> Str
	wait_file = |facts| Text.join(Roots.item(facts.roots, Item.Index), "${facts.host.host}/.wait")

	## The text of a wait file: the line `until <seconds>`, then the line `why limit` or `why page`. Each line ends with a newline.
	wait_text : HostApi.Stop -> Str
	wait_text = |stopped| {
		why = match stopped.why {
			Limit => "limit"
			Page => "page"
		}
		"until ${stopped.until.to_str()}\nwhy ${why}\n"
	}

	## R-HO14: the stop of a wait file at the time `now` (`Fx.clock!`). `None`: no `until` line with a number, a time that is not after `now`, or a time more than 3600 s after `now`.
	## A line that is not known is ignored. No `why` line, or an unknown word: `Limit`.
	waiting : { text : Str, now : U64 } -> Try(HostApi.Stop, [None])
	waiting = |facts| {
		lines = facts.text.split_on("\n")
		until = lines.find_first(|line| line.starts_with("until ")).map_ok(|line| U64.from_str(line.drop_prefix("until ")))
		why = if (lines.contains("why page")) Page else Limit
		match until {
			Ok(Ok(at)) if at > facts.now and at - facts.now <= longest_wait => Ok({ until: at, why })
			_ => Err(None)
		}
	}

	## R-HO14, R-HO16: does an answer of the API stop the requests to its host? The rows and the order are in section 3 of the slice file.
	stop : { status : U16, headers : List((Str, Str)), body : Str, now : U64 } -> Try(HostApi.Stop, [None])
	stop = |facts| stop_with(facts, JsonDoc.parse(facts.body).is_ok())

	## Slice 353l (R-HO16): `stop` for the feed of a host of the kind `Sourcehut`. Only a text with the root `html` is a web page. A 404 is no stop: that server sends a web page with it.
	feed_stop : { status : U16, headers : List((Str, Str)), body : Str, now : U64 } -> Try(HostApi.Stop, [None])
	feed_stop = |facts| stop_with(facts, facts.status == 404 or SrhtFeed.to_page(facts.body) != Err(WebPage))

	## Slice 353l (R-HO18): the answer to a list request in the form that `Index` reads and that goes to the cache. For the kind `Sourcehut` a body with status 200 is changed (`SrhtFeed.to_page`) before it goes to the disk: the feed has the email of the author. A form that is not known: kind `Network` (exit 15). Each other answer stays.
	readable : { host : Host, name : Str, url : Str }, { status : U16, headers : List((Str, Str)), body : Str } -> Try({ status : U16, headers : List((Str, Str)), body : Str }, Fail)
	readable = |facts, answer| if facts.host.kind != Sourcehut or answer.status != 200 {
		Ok(answer)
	} else {
		no_form = |why| Err(Fail.new(Network, "${facts.host.host} sent a tag list for ${facts.name} that tln cannot read: ${why}. tln expects an RSS feed with one <item> for each tag (${facts.url})"))
		match SrhtFeed.to_page(answer.body) {
			Ok(body) => Ok({ ..answer, body })
			Err(Unknown(why)) => no_form(why)
			# `feed_stop` comes first, so this row has no use.
			Err(WebPage) => no_form("the answer is a web page")
		}
	}

	## R-HO14, R-HO16: the same for a download. `outcome` is `Download.outcome`. `text` is the archive as text (`NotText`: not UTF-8, as a real archive, or no file).
	download_stop : { outcome : [Done, Http(Try(U16, [Unknown])), Failed], text : Try(Str, [NotText]), now : U64 } -> Try(HostApi.Stop, [None])
	download_stop = |facts| match (facts.outcome, facts.text) {
		(Http(Ok(429)), _) => Ok({ until: facts.now + default_wait, why: Limit })
		(Done, Ok(text)) if text.trim().starts_with("<") => Ok({ until: facts.now + page_wait, why: Page })
		_ => Err(None)
	}

	## Slice 353j (R-HO16, R-HO33, Q767-16): what the answer to a download means for a host of this kind. `Stopped`: `download_stop`, the wait file is written. `WebPage`: a web page came with a good status from a GitLab host: this download fails (`web_page`), and there is no wait file. `Other`: the outcome of the download itself counts.
	download_answer : { kind : [Github, Forgejo, Gitlab, Sourcehut, Git], outcome : [Done, Http(Try(U16, [Unknown])), Failed], text : Try(Str, [NotText]), now : U64 } -> [Stopped(HostApi.Stop), WebPage, Other]
	download_answer = |facts| match HostApi.download_stop({ outcome: facts.outcome, text: facts.text, now: facts.now }) {
		Ok({ why: Page, .. }) if facts.kind == Gitlab => WebPage
		Ok(found) => Stopped(found)
		Err(None) => Other
	}

	## Slice 353j (R-HO33, TW24): the failure of a download with the answer `WebPage`: kind `Network` (exit 15).
	web_page : { what : Str, url : Str, host : Host } -> Fail
	web_page = |facts| Fail.new(Network, "download of ${facts.what} failed: ${facts.host.host} gave a web page in place of the file. The file is probably on another host, or the project is private (${facts.url})")

	## Slice 353c (R-DI8): the URL of the `.roc-version` file of a tag: `<api>/repos/<owner>/<repo>/raw/.roc-version?ref=<tag>` (question Q760-1). The tag is percent-encoded (`Registry.encode`).
	## Slice 353j: for the kind `Gitlab`: `<api>/projects/<path>/repository/files/%2Eroc-version/raw?ref=<tag>`. The dot of the file name is encoded too. `Registry.encode` keeps a dot, so the text is fixed.
	hint_url : { host : Host, owner : Str, repo : Str, tag : Str } -> Str
	hint_url = |facts| {
		ref = Registry.encode(facts.tag)
		match facts.host.kind {
			Gitlab => "${project_url(facts)}/repository/files/%2Eroc-version/raw?ref=${ref}"
			# Slice 353l: no request has the URL of the kind `Sourcehut` (`hint_ref`).
			Github | Forgejo | Sourcehut | Git => "${facts.host.api}/repos/${facts.owner}/${facts.repo}/raw/.roc-version?ref=${ref}"
		}
	}

	## Slice 353c (R-DI8): the cache file of the hint of a tag: `<tag>.roc-version` in `index_dir`. `BadPart`: an owner, a repository or a tag that is not a safe path part.
	hint_file : { roots : Roots, host : Host, owner : Str, repo : Str, tag : Str } -> Try(Str, [BadPart])
	hint_file = |facts| match HostApi.index_dir({ roots: facts.roots, host: facts.host, owner: facts.owner, repo: facts.repo }) {
		Ok(dir) if Ident.safe_part(facts.tag) => Ok(Text.join(dir, "${facts.tag}.roc-version"))
		_ => Err(BadPart)
	}

	## Slice 353c: the parts of a release URL of a host with an API that is not GitHub (`Host.api_host_of_url`) with a tag that can have a hint: `Host.release_of` with a file and with safe path parts, as `Github.hint_ref`. `NoRef`: GitHub, another host, another form. Slice 353l: also a host of the kind `Sourcehut`: it has only a web page for the file.
	hint_ref : Str -> Try({ host : Host, owner : Str, repo : Str, tag : Str }, [NoRef])
	hint_ref = |url| match Host.release_of(url) {
		Ok({ host, owner, repo, tag, file }) if host.kind != Sourcehut and Host.api_host_of_url(url).is_ok() and !file.is_empty() and Ident.safe_path(owner) and Ident.safe_part(repo) and Ident.safe_part(tag) => Ok({ host, owner, repo, tag })
		_ => Err(NoRef)
	}

	## Slice 353c (R-HO14, R-HO16): does the answer to a hint request stop the requests to the host? As `stop`, but the file is not JSON: only a body that starts with `<` (after white space) is a web page.
	hint_stop : { status : U16, headers : List((Str, Str)), body : Str, now : U64 } -> Try(HostApi.Stop, [None])
	hint_stop = |facts| stop_with(facts, !facts.body.trim().starts_with("<"))

	## R-HO13: `Github.plan` with another age for a page with no ETag: 600 s. A page with an ETag: 60 s.
	plan : { cached : Try({ etag : Try(Str, [None]), mtime : U64 }, [Missing]), now : U64, offline : Bool } -> [Use, Revalidate(Str), Fetch, Missing]
	plan = |facts| {
		young = match facts.cached {
			Ok({ etag: Err(None), .. }) => 600
			_ => 60
		}
		Github.plan_within({ cached: facts.cached, now: facts.now, offline: facts.offline, young })
	}

	## The text of a stop (TW24), with no `.` at the end. A download failure has it as its reason.
	stop_text : { host : Host, stop : HostApi.Stop } -> Str
	stop_text = |facts| {
		host = facts.host.host
		time = Clock.format_utc(facts.stop.until)
		match facts.stop.why {
			Limit => "${host} limits requests. tln sends it no request until ${time}"
			Page => "${host} sent a web page in place of data (a bot check or a login page). tln does not solve it, and sends it no request until ${time}"
		}
	}

	## Slice 353b (R-HO14, R-HO16): the failure of a download from a host that waits, or whose answer stops the requests to it: kind `Network` (exit 15), `download of <what> failed: <stop_text> (<url>)`.
	download_stopped : { what : Str, url : Str, host : Host, stop : HostApi.Stop } -> Fail
	download_stopped = |facts| Fail.new(Network, "download of ${facts.what} failed: ${HostApi.stop_text({ host: facts.host, stop: facts.stop })} (${facts.url})")

	## R-HO14: the hosts of `hosts` that wait: one `read_files!` of their wait files, then one `clock!`. `now` is that clock. The callers call it before each request to a host.
	waits! : Fx, { roots : Roots, hosts : List(Host) } => { now : U64, held : List({ host : Host, stop : HostApi.Stop }) }
	waits! = |fx, facts| {
		texts = fx.read_files!(facts.hosts.map(|host| HostApi.wait_file({ roots: facts.roots, host })))
		now = fx.clock!()
		held = facts.hosts.map2(
			texts,
			|host, read| match read {
				Ok(text) => HostApi.waiting({ text, now }).map_ok(|found| { host, stop: found })
				Err(_) => Err(None)
			},
		).keep_oks(|found| found)
		{ now, held }
	}

	## R-HO14: one `write_atomic!` of the wait files of the hosts that stopped. A file that cannot be written does not change the failure of the command: the text of the stop says more.
	keep_stops! : Fx, { roots : Roots, stops : List({ host : Host, stop : HostApi.Stop }) } => {}
	keep_stops! = |fx, facts| {
		_ = fx.write_atomic!(facts.stops.map(|s| { path: HostApi.wait_file({ roots: facts.roots, host: s.host }), content: HostApi.wait_text(s.stop) }))
		{}
	}

	## Slice 353i (R-HO14; it was in `GitFetch.archive!`): the check before a download from a host that is not github.com: `waits!`. A host that waits gives `download_stopped`. The download itself has no token (R-HO9).
	before_download! : Fx, { roots : Roots, host : Host, what : Str, url : Str } => Try({}, Fail)
	before_download! = |fx, facts| match HostApi.waits!(fx, { roots: facts.roots, hosts: [facts.host] }).held {
		[found, ..] => Err(HostApi.download_stopped({ what: facts.what, url: facts.url, host: facts.host, stop: found.stop }))
		[] => Ok({})
	}

	## Slice 353i (R-HO14, R-HO16; it was in `GitFetch.archive!`): the check after such a download: one `clock!`, one `read_files!` of `dest` when the file arrived (`Done`: a web page with status 200 is text), `download_answer`.
	## An answer that stops the host: the wait file, then `download_stopped`. A web page from a GitLab host: `web_page`, with no wait file (slice 353j). Else the text of the file (`NotText`: not UTF-8, or no file). The caller gives the failure of the download itself.
	after_download! : Fx, { roots : Roots, host : Host, what : Str, url : Str, dest : Str, outcome : [Done, Http(Try(U16, [Unknown])), Failed] } => Try(Try(Str, [NotText]), Fail)
	after_download! = |fx, facts| {
		now = fx.clock!()
		text = if facts.outcome == Done {
			match fx.read_files!([facts.dest]) {
				[Ok(found)] => Ok(found)
				_ => Err(NotText)
			}
		} else {
			Err(NotText)
		}
		match HostApi.download_answer({ kind: facts.host.kind, outcome: facts.outcome, text, now }) {
			Other => Ok(text)
			WebPage => Err(HostApi.web_page({ what: facts.what, url: facts.url, host: facts.host }))
			Stopped(found) => {
				HostApi.keep_stops!(fx, { roots: facts.roots, stops: [{ host: facts.host, stop: found }] })
				Err(HostApi.download_stopped({ what: facts.what, url: facts.url, host: facts.host, stop: found }))
			}
		}
	}

	## Slice 353e (R-HO4): the release list of a repository from its own host: `Github.releases!` for `github.com`, `releases!` for a Forgejo host, a GitLab host and sourcehut. The one place that selects the reader. A tool, a package and a compiler channel (slice 353i) use it.
	## `pages`: read no more than this number of pages. Left out: each page. `typed`: the name that the caller has for the repository, for the text of a 404 (slice 353j).
	## Slice 353j (R-HO31, Q767-12): each page of a GitLab host goes through `GitlabPage.to_page` here, after the read. The kept page is the body as it came.
	list! : Fx, { net : Net.Settings, host : Host, roots : Roots, owner : Str, repo : Str, now : U64, offline : Bool, pages ?: U64, typed ?: Str } => Try({ pages : List(Str), source : [Live, Cached(U64), Missing] }, Fail)
	list! = |fx, facts| match facts.host.kind {
		Github => Github.releases!(fx, { net: facts.net, roots: facts.roots, owner: facts.owner, repo: facts.repo, now: facts.now, offline: facts.offline, pages: facts.?pages ?? 0 })
		# Slice 353l: `releases!` changes the feed to a page before it keeps it.
		Forgejo | Sourcehut => HostApi.releases!(fx, { net: facts.net, host: facts.host, roots: facts.roots, owner: facts.owner, repo: facts.repo, now: facts.now, offline: facts.offline, pages: facts.?pages ?? 0 })
		Gitlab => {
			found = HostApi.releases!(fx, { net: facts.net, host: facts.host, roots: facts.roots, owner: facts.owner, repo: facts.repo, now: facts.now, offline: facts.offline, pages: facts.?pages ?? 0, typed: facts.?typed ?? "" })?
			Ok({ ..found, pages: found.pages.map(|text| GitlabPage.to_page({ host: facts.host, repo: Host.path_of(facts), text })) })
		}
		Git => Err(HostApi.no_list(facts))
	}

	## Slice 353h (R-HO24): a host of the kind `Git` has no release list that Talon reads. Kind `Usage`, with no request.
	no_list : { host : Host, owner : Str, repo : Str, .. } -> Fail
	no_list = |facts| {
		name = Host.name_of({ host: facts.host, repo: Host.path_of(facts), shown: Err(None) })
		Fail.new(Usage, "tln does not read the releases of ${facts.host.host}. It can build an app from source: tln tool install --git ${name}@<branch>")
	}

	## R-RG6, R-HO31 (TW24): the failure of a 404 to the release list of the repository `name`. Kind `Usage` (exit 2). `typed` is the name that a person or a file gave (`list!`), or empty.
	## Slice 353j (Q767-5): for a project of the kind `Gitlab` with 3 parts or more and no shown part, also the form of a package of the group: `gitlab:group/x/engine` is the form of github.com for `gitlab:group/x/-/engine`.
	no_repo : { name : Str, typed : Str } -> Fail
	no_repo = |facts| {
		more = match Host.repo_parts(facts.name) {
			Ok({ host, owner, repo }) if host.kind == Gitlab and owner.contains("/") and (facts.typed.is_empty() or Host.is_repo_name(facts.typed)) => {
				project = Host.name_of({ host, repo: owner, shown: Err(None) })
				". For the package ${repo} of ${project}, write ${Host.with_shown(project, repo)}"
			}
			_ => ""
		}
		Fail.new(Usage, "no repository ${facts.name} (or it is private)${more}")
	}

	## The release list of one repository. The arguments, the result and the steps are those of `Github.releases!`, with the changes of section 4 of the slice file. `now` is the real clock, for the age of a page.
	## Slice 353f: `net` has the variables for the token (`HostToken.find!`). With no `net` no token source is read, the requests have no token, and the text of a limit has no login hint. Each command calls `list!`, which always gives `net`.
	releases! : Fx, { net ?: Net.Settings, host : Host, roots : Roots, owner : Str, repo : Str, now : U64, offline : Bool, pages ?: U64, typed ?: Str } => Try({ pages : List(Str), source : [Live, Cached(U64), Missing] }, Fail)
	releases! = |fx, facts| {
		name = Host.name_of({ host: facts.host, repo: "${facts.owner}/${facts.repo}", shown: Err(None) })
		dir = match HostApi.index_dir({ roots: facts.roots, host: facts.host, owner: facts.owner, repo: facts.repo }) {
			Ok(d) => d
			Err(BadPart) => return Err(Fail.new(Usage, "'${name}' is not a ${facts.host.host} repository name"))
		}
		listing = match fx.list_dirs!([dir]) {
			[Ok(entries)] => entries
			_ => []
		}
		run = { net: facts.?net.map_err(|_| None), host: facts.host, roots: facts.roots, name, now: facts.now, offline: facts.offline, dir, listing, limit: facts.?pages ?? 0, typed: facts.?typed ?? "" }
		first = HostApi.list_url({ host: facts.host, owner: facts.owner, repo: facts.repo })
		state = pages_from!(fx, run, { pages: [], writes: [], oldest: Err(None) }, 1, first)?
		if !state.writes.is_empty() {
			match fx.write_atomic!(state.writes) {
				Ok(_) => {}
				Err(failed) => return Err(Fail.new(Environment, "cannot write ${failed.path}"))
			}
		}
		source = match (facts.offline, state.oldest) {
			(False, _) => Live
			(True, Ok(oldest)) => Cached(oldest)
			(True, Err(None)) => Missing
		}
		Ok({ pages: state.pages, source })
	}

	## Slice 353c (R-DI8, R-HO12 to R-HO16): the `.roc-version` hint of a tag. The steps, the cache file and the result are those of `Github.hint!`, with `hint_file` and `hint_url`. Before the request: `waits!`. A host that waits, and an answer that stops the host (`hint_stop`, with its wait file), are a failure of kind `Network`: nothing is kept.
	## The caller (`PickLoop.hints!`) takes a failure as no hint, so it does not stop the command.
	hint! : Fx, { net : Net.Settings, host : Host, roots : Roots, owner : Str, repo : Str, tag : Str, offline : Bool } => Try(Try(Str, [NoHint]), Fail)
	hint! = |fx, facts| Github.hint_with!(
		fx,
		{
			who: facts.host.host,
			file: HostApi.hint_file({ roots: facts.roots, host: facts.host, owner: facts.owner, repo: facts.repo, tag: facts.tag }),
			url: HostApi.hint_url({ host: facts.host, owner: facts.owner, repo: facts.repo, tag: facts.tag }),
			offline: facts.offline,
		},
		|url| ask!(fx, { net: Ok(facts.net), host: facts.host, roots: facts.roots }, { url, etag: Err(None), stop_of: HostApi.hint_stop }),
	)

	## Slice 353g (R-HO21, R-HO12 to R-HO16): the one request for the commit of a ref (`GitRef.commit_url`). The answer is for `GitRef.commit_of`. Slice 353f: `net` has the variables for the token.
	commit! : Fx, { net : Net.Settings, host : Host, roots : Roots, url : Str } => Try({ status : U16, headers : List((Str, Str)), body : Str }, Fail)
	commit! = |fx, facts| ask!(fx, { net: Ok(facts.net), host: facts.host, roots: facts.roots }, { url: facts.url, etag: Err(None), stop_of: HostApi.stop })
}

# An answer of a host and the time of the request.
Answer : { status : U16, headers : List((Str, Str)), body : Str, now : U64 }

# Slice 353j (R-HO31): the API URL of a project of the kind `Gitlab`: `<api>/projects/<path>`, with the path as one percent-encoded part.
project_url : { host : Host, owner : Str, repo : Str, .. } -> Str
project_url = |facts| "${facts.host.api}/projects/${Registry.encode(Host.path_of(facts))}"

# R-HO14, R-HO16: `HostApi.stop` and `HostApi.hint_stop`. `is_data`: the body can be the data that the request asked for (else it is a web page).
stop_with : Answer, Bool -> Try(HostApi.Stop, [None])
stop_with = |facts, is_data| {
	header = |name| Github.header_value(facts.headers, name)
	empty = empty_windows(facts.headers)
	none_left = header("x-ratelimit-remaining").map_ok(|text| text.trim()) == Ok("0")
	retry = header("retry-after")
	limited = match facts.status {
		429 => Bool.True
		403 => retry.is_ok() or none_left or !empty.is_empty()
		503 => retry.is_ok()
		_ => Bool.False
	}
	if limited {
		times = [
			retry.map_err(|_| None).map_ok(|text| retry_time(text.trim(), facts.now)),
			if (none_left) header("x-ratelimit-reset").map_err(|_| None).map_ok(|text| U64.from_str(text.trim()).map_err(|_| None)) else Err(None),
		].keep_oks(|time| time).keep_oks(|time| time)
		Ok({ until: until_of(times.concat(empty.keep_oks(|t| t).map(|t| facts.now.plus_saturated(t))), facts.now), why: Limit })
	} else if (facts.status >= 300 and facts.status < 400) or facts.status >= 500 or is_data {
		Err(None)
	} else {
		Ok({ until: facts.now + page_wait, why: Page })
	}
}

# R-HO14: the wait of a limit with no usable time, the longest wait, and the wait of a web page (R-HO16), in seconds.
default_wait : U64
default_wait = 60

longest_wait : U64
longest_wait = 3600

page_wait : U64
page_wait = 600

# The end of the wait of a limit: the latest time after `now`, at most `longest_wait`. No such time: `default_wait`.
until_of : List(U64), U64 -> U64
until_of = |times, now| {
	latest = times.fold(now, |top, time| if (time > top) time else top)
	if latest == now {
		now + default_wait
	} else if latest - now > longest_wait {
		now + longest_wait
	} else {
		latest
	}
}

# The time of a `Retry-After`: seconds from now, or a date.
retry_time : Str, U64 -> Try(U64, [None])
retry_time = |text, now| match U64.from_str(text) {
	Ok(seconds) => Ok(now.plus_saturated(seconds))
	Err(_) => Clock.parse_http(text).map_err(|_| None)
}

# The items with `r=0` of the `ratelimit` headers (`"baseline";r=0;t=540`, split by commas): the seconds `t` of each, `Err(None)` for an item with no `t`.
empty_windows : List((Str, Str)) -> List(Try(U64, [None]))
empty_windows = |headers| headers
	.keep_if(|(name, _)| name.with_ascii_lowercased() == "ratelimit")
	.join_map(|(_, value)| value.split_on(","))
	.keep_oks(
		|item| {
			parts = item.split_on(";").map(|part| part.trim())
			number = |key| match parts.find_first(|part| part.starts_with(key)) {
				Ok(part) => U64.from_str(part.drop_prefix(key)).map_err(|_| None)
				Err(NotFound) => Err(None)
			}
			if (number("r=") == Ok(0)) Ok(number("t=")) else Err(NotEmpty)
		},
	)

Run : { net : Try(Net.Settings, [None]), host : Host, roots : Roots, name : Str, now : U64, offline : Bool, dir : Str, listing : List({ name : Str, is_dir : Bool, mtime : U64 }), limit : U64, typed : Str }

State : { pages : List(Str), writes : List({ path : Str, content : Str }), oldest : Try(U64, [None]) }

# The pages from page `n` (at `url`) to the last one.
pages_from! : Fx, Run, State, U64, Str => Try(State, Fail)
pages_from! = |fx, run, state, n, url| {
	cached = Github.cached_page!(fx, { dir: run.dir, listing: run.listing, base: run.host.api, n })
	step = HostApi.plan({ cached: cached.map_ok(|c| { etag: c.etag, mtime: c.mtime }), now: run.now, offline: run.offline })
	match (step, cached) {
		(Missing, _) => Ok(state)
		(Use, Ok(c)) => next_page!(fx, run, { ..state, pages: state.pages.append(c.body), oldest: Ok(Github.older(state.oldest, c.mtime)) }, n, c.next)
		(Use, Err(Missing)) => Ok(state)
		_ => {
			etag = match step {
				Revalidate(e) => Ok(e)
				_ => Err(None)
			}
			got = ask!(fx, { net: run.net, host: run.host, roots: run.roots }, { url, etag, stop_of: if (run.host.kind == Sourcehut) HostApi.feed_stop else HostApi.stop })?
			answer = HostApi.readable({ host: run.host, name: run.name, url }, got)?
			files = Github.page_files({ dir: run.dir, n })
			match Github.page_answer({ base: run.host.api, files, cached, etag, answer }) {
				Ok(page) => next_page!(fx, run, { ..state, pages: state.pages.append(page.body), writes: state.writes.concat(page.writes) }, n, page.next)
				Err(Foreign(next)) => Err(Github.foreign_next({ who: run.host.host, base: run.host.api, next, url }))
				Err(Status(404)) => Err(HostApi.no_repo({ name: run.name, typed: run.typed }))
				# Slice 353j (R-HO31, TW24): a moved project. `Location` has only its number, and tln follows no redirect of an API request (R-HO9).
				# Slice 353l: sourcehut, for each kind of redirect.
				Err(Status(status)) if (status == 301 and run.host.kind == Gitlab) or ([301, 302, 307, 308].contains(status) and run.host.kind == Sourcehut) => Err(Fail.new(Network, "${run.host.host} says that the repository ${run.name} has moved. Use its new name"))
				Err(Status(status)) => Err(Github.answered({ who: run.host.host, url, status }))
			}
		}
	}
}

next_page! : Fx, Run, State, U64, Try(Str, [None]) => Try(State, Fail)
next_page! = |fx, run, state, n, next| match next {
	Ok(_) if run.limit > 0 and n >= run.limit => Ok(state)
	Ok(url) => pages_from!(fx, run, state, n + 1, url)
	Err(None) => Ok(state)
}

# One request, when the host does not wait (R-HO14). An answer that stops the host goes to the wait file. There is no second try.
# Slice 353f (R-HO7, R-HO11): first the token of the host (`HostToken.find!`), then the wait file. A 401 to a request with a token comes before `stop_of`: the token is the problem, also when the body is a web page. Slice 353j (R-HO34): a 403 in JSON to a request with a token that has too few rights (`Login.verdict`; slice 358: also a fine-grained token) comes after it: a limit can be a 403 too. The text of a limit has the login hint when there is no token and the host takes one (`Login.hosts`).
# `stop_of` is `HostApi.stop` for the release list (`HostApi.feed_stop` for the feed of sourcehut), `HostApi.hint_stop` for a hint.
ask! : Fx, { net : Try(Net.Settings, [None]), host : Host, roots : Roots }, { url : Str, etag : Try(Str, [None]), stop_of : (Answer -> Try(HostApi.Stop, [None])) } => Try({ status : U16, headers : List((Str, Str)), body : Str }, Fail)
ask! = |fx, at, asked| {
	url = asked.url
	stop_of = asked.stop_of
	used = match at.net {
		Ok(net) => HostToken.find!(fx, { host: at.host, net, roots: at.roots })?
		Err(None) => Err(None)
	}
	stopped = |stop| {
		hint = if (stop.why == Limit and at.net.is_ok() and used.is_err() and Login.hosts.contains(at.host)) Login.hint(at.host) else ""
		Fail.new(Network, "${HostApi.stop_text({ host: at.host, stop })}${hint}")
	}
	waits = HostApi.waits!(fx, { roots: at.roots, hosts: [at.host] })
	match waits.held {
		[{ stop, .. }, ..] => Err(stopped(stop))
		[] => match fx.http_get!({ url, headers: Net.headers({ token: HostToken.header(used), etag: asked.etag }) }) {
			Err(why) => Err(Github.network_failure({ url, why }))
			Ok(answer) => {
				HostToken.check_answer({ host: at.host, used, status: answer.status })?
				match stop_of({ status: answer.status, headers: answer.headers, body: answer.body, now: waits.now }) {
					Err(None) => match used {
						Ok(found) if answer.status == 403 => match Login.verdict({ host: at.host, status: 403, body: answer.body }) {
							NoScope => Err(Login.no_scope({ host: at.host, source: found.source }))
							FineGrained => Err(Login.no_permission({ host: at.host, source: found.source }))
							_ => Ok(answer)
						}
						_ => Ok(answer)
					}
					Ok(stop) => {
						HostApi.keep_stops!(fx, { roots: at.roots, stops: [{ host: at.host, stop }] })
						Err(stopped(stop))
					}
				}
			}
		}
	}
}
