import Compiler
import Download
import Fail
import Fx
import Host
import HostApi
import Ident
import Item
import Launch
import NoRank
import OnPath
import Pin
import Roots
import Temp
import Text
import WaitFlow

## The package store and fetch (CLI 7.1, R-FE1 to R-FE10, R-DA4, R-DA7, R-HF4, R-HF5, R-CC11). The pure decisions are `plan` and
## the two failure texts. `packages!` is command code over `Fx` (TESTING.md 2.2, part C).
Fetch :: [].{

	## What `plan` decides for one URL. All paths are absolute.
	##
	## | Field | Value |
	## | --- | --- |
	## | `url` | The URL as given |
	## | `hash` | The hash of the URL (`Ident.of_url`) |
	## | `what` | The text that names the package in a message: `<owner>/<repo> <version>` for a GitHub release URL, else the URL form with the version in place of `{v}`, without the scheme and without the `/` at the end (question Q7) |
	## | `item` | `<pkgs>/<hash>` (`Roots.item`, `Item.Package`) |
	## | `temp` | `<pkgs>/<hash>.<hex>.tmp` (R-FE3, R-CC1) |
	## | `archive` | `<temp>/<hash>.tar.zst` (R-DA4: the temp file is in the target dir) |
	## | `extracted` | `<temp>/<hash>`: where `roc unbundle <hash>.tar.zst`, run in `temp`, puts the files (`research/roc-unbundle/`) |
	Plan : { url : Str, hash : Str, what : Str, item : Str, temp : Str, archive : Str, extracted : Str }

	## The plan for one URL. `hex` is 16 hex digits (`Temp.hex(Fx.random!())`, TW2). The URL must pass `Download.check_url`, and it must
	## have a hash and one version (`Ident.of_url`). A URL that does not is a failure of kind `Usage` (the text of `check_url`; for
	## a URL with no hash or no single version: `<url> is not a package release URL`, question Q8; a padded hash: the text P1 of `Ident.padded_message`, slice 279a).
	plan : { roots : Roots, url : Str, hex : Str } -> Try(Plan, Fail)
	plan = |facts| {
		Download.check_url(facts.url)?
		ident = match Ident.of_url(facts.url) {
			Ok(found) => found
			Err(Foreign) => return Err(Fail.new(Usage, Ident.padded_message(facts.url) ?? "${facts.url} is not a package release URL"))
		}
		temp = Text.join(facts.roots.pkgs, "${ident.hash}.${facts.hex}.tmp")
		Ok({
			url: facts.url,
			hash: ident.hash,
			what: name_of(ident),
			item: Roots.item(facts.roots, Item.Package(ident.hash)),
			temp,
			archive: "${temp}/${ident.hash}.tar.zst",
			extracted: "${temp}/${ident.hash}",
		})
	}

	## R-FE4: how `packages!` gets the program for `roc unbundle`. `Program` is a program that the command has already chosen. `Choose` makes `packages!` choose it (`Fetch.unbundler`), after the downloads, and only when a download ended with `Done`.
	## `selected` is the compiler that the run selects (Resolution 13), `""` for none (slice 060, question Q1). Slice 072b (R-SO14, R-LF1): `none` is what to do when no compiler is installed and none is on `PATH` (`Fetch.unbundler` gives `Err(NoCompiler)`):
	## `Stop` is the failure `Compiler.failure(NoCompiler)` (exit code 18: the flows of slice 072c), `Download` is `NoRank.ensure!` (the download and the default), then `Launch.program!` with the id and the installed list of its result.
	Unbundler : [Program(Str), Choose({ selected : Str, none : NoRank.Fallback })]

	## R-FE4, R-NS6 (slice 060, moved from `ProbeCmd.unbundler`, slice 037): the compiler that runs `roc unbundle`, as an id. The format of an archive does not depend on the nightly, so the rows, first match wins.
	## Only a nightly or a release counts as installed for row 2 (R-NS6: `git-`, `link-` and `copy-` builds are selected only by name).
	##
	## | # | Case | Id |
	## | --- | --- | --- |
	## | 1 | `selected` is in `installed` (any kind of id) | `selected` |
	## | 2 | `installed` has a nightly or a release | the newest one |
	## | 3 | `path` is `Ok` | the id of the `roc` on `PATH` (rank 7) |
	## | 4 | none | `Err(NoCompiler)`: `program_of!` applies `none` of `Choose` (R-SO14, slice 072b: R-DL2, a required download) |
	##
	## `selected` is `""` when the run selects no compiler. The program of the id is `Launch.program!` (a `link-` build reads its `.talon.json`, R-LK4).
	##
	## Slice 269c3 (B12, R-SO24, RQ1 (a), Q269c3-2 (a)): row 2 is the one choice of `Compiler.newest_installed` (releases first by version, a nightly only when no release is installed, never a prerelease, a version over the limits or a build),
	## with the line of `selected` first (`Pin.newest` with `held`). `times` are the `published_at` of the installed compilers (the order of 2 nightlies of one day, R-NS1); absent: `[]`.
	unbundler : { selected : Str, installed : List(Str), path : Try({ id : Str, path : Str }, [NoCompiler]), times ?: List({ id : Str, published_at : U64 }) } -> Try(Str, [NoCompiler])
	unbundler = |x| {
		held = if (x.selected.is_empty()) Err(None) else Ok(x.selected)
		newest = Pin.newest({ ids: x.installed.keep_if(Pin.selectable), held, times: x.?times ?? [] })
		if x.installed.contains(x.selected) {
			Ok(x.selected)
		} else {
			match (newest, x.path) {
				(Ok(id), _) => Ok(id)
				(Err(_), Ok(found)) => Ok(found.id)
				(Err(_), Err(NoCompiler)) => Err(NoCompiler)
			}
		}
	}

	## R-FE4, Resolution 13 (slice 060, question Q1): the compiler that a fetch calls "selected". `held` is the compiler that the command holds (`Pin.Decision.held`), `""` when the flow has no decision. `default` is `default-roc` of `config.toml`
	## (rank 6), `""` when it is not set or the flow does not know it. The held compiler wins. Else the default. Else `""`: no selected compiler.
	selected : { held : Str, default : Str } -> Str
	selected = |x| if (x.held.is_empty()) x.default else x.held

	## The failure of a download that ended with an error (R-DA7, R-FE6, R-FE10). `outcome` is `Download.outcome`. In P0 there is
	## no mirror (R-FE6), so an HTTP error answer is a failure of kind `Network` (exit 15):
	##
	## | Outcome | Text |
	## | --- | --- |
	## | `Http(Ok(status))` | `download of <what> failed: <status> (<url>). Run tln audit to see why.` (R-FE10, the text of the design) |
	## | `Http(Err(Unknown))` | `download of <what> failed: HTTP error (<url>). Run tln audit to see why.` (question Q3) |
	## | `Failed` | `download of <what> failed: <last line> (<url>)`. With an empty last line: `<program> exited with code <n>` in its place (`<program> was stopped by signal <n>` for a signal). `NotStarted(text)`: kind `Environment` (exit 18), `cannot run <program>: <text>` (R-HF12). |
	download_failed : { plan : Plan, program : Download.Program, ended : Download.Ended, outcome : [Http(Try(U16, [Unknown])), Failed], last_line : Str } -> Fail
	download_failed = |facts| {
		program = program_name(facts.program)
		p = facts.plan
		match (facts.outcome, facts.ended) {
			(Http(Ok(status)), _) => Fail.new(Network, "download of ${p.what} failed: ${status.to_str()} (${p.url}). Run tln audit to see why.")
			(Http(Err(Unknown)), _) => Fail.new(Network, "download of ${p.what} failed: HTTP error (${p.url}). Run tln audit to see why.")
			(Failed, NotStarted(text)) => Fail.new(Environment, "cannot run ${program}: ${text}")
			(Failed, ended) => {
				why = if (facts.last_line.is_empty()) ended_text(program, ended) else facts.last_line
				Fail.new(Network, "download of ${p.what} failed: ${why} (${p.url})")
			}
		}
	}

	## Slice 353b (R-HO14, R-HO16): the failure of a download from a host that waits, or whose answer stops the requests to it: kind `Network` (exit 15), `download of <what> failed: <HostApi.stop_text> (<url>)`.
	download_stopped : { plan : Plan, host : Host, stop : HostApi.Stop } -> Fail
	download_stopped = |facts| HostApi.download_stopped({ what: facts.plan.what, url: facts.plan.url, host: facts.host, stop: facts.stop })

	## Slice 244d: the URL of a download failure that is a 404 (the text of `download_failed`), else `Err(None)`. `tln audit` makes a leaf of such a package.
	gone_url : Fail -> Try(Str, [None])
	gone_url = |fail| match fail.message.split_first(" failed: 404 (") {
		Ok(found) if fail.kind == Network and fail.message.starts_with("download of ") => found.after.split_first(")").map_ok(|x| x.before).map_err(|_| None)
		_ => Err(None)
	}

	## The failure of `roc unbundle` (R-FE2): kind `Integrity` (exit 16), `roc unbundle rejected <what> (<url>): <last line>`. The last
	## line is the last line of the stderr of roc, and `exit code <n>` when it is empty. `NotStarted(text)` is kind `Environment` (exit 18),
	## `cannot run roc: <text>` (R-HF12).
	unbundle_failed : { plan : Plan, ended : Download.Ended, last_line : Str } -> Fail
	unbundle_failed = |facts| match facts.ended {
		NotStarted(text) => Fail.new(Environment, "cannot run roc: ${text}")
		ended => {
			why = if facts.last_line.is_empty() {
				match ended {
					Exited(code) => "exit code ${code.to_str()}"
					_ => ended_text("roc", ended)
				}
			} else {
				facts.last_line
			}
			Fail.new(Integrity, "roc unbundle rejected ${facts.plan.what} (${facts.plan.url}): ${why}")
		}
	}

	## The failure of an offline run for a package that is not in the cache (R-FE7): kind `Network` (exit 15),
	## `<what> is not in the package cache and --offline is set (<url>)` (question Q9).
	offline_missing : Plan -> Fail
	offline_missing = |p| { ..Fail.new(Network, "${p.what} is not in the package cache and --offline is set (${p.url})"), missing: Ok(p.url) }

	## Fetches the packages of the URLs into `<pkgs>/<hash>/` (R-FE1 to R-FE3). The result has one entry for each URL, in the order
	## of the list: `Present` (the item was there, no call but the listing), `Fetched` (this call put it there, also when another
	## process won the rename: R-FE3, R-CC11). `unbundler` gives the program for `roc unbundle` (R-FE4, slice 060). `downloader` is `Settings.downloader` of `Net` (R-EV12).
	##
	## The calls, in order (the L2 case `fetch/fe-flow` fixes them):
	##
	## | Step | Call |
	## | --- | --- |
	## | 1 | One `random!` call. For each URL: `plan` with `hex: Temp.hex(<the number>)`, the same `hex` for all URLs (the hashes make the temp names differ). A failure of `plan` is the result of that URL, and the URL goes no further. |
	## | 2 | One `list_dirs!` of `<pkgs>`. A URL whose `<hash>` is a directory there is `Present`. A missing `<pkgs>` is an empty list. |
	## | 3 | The URLs that are left, with `offline`: each is `offline_missing`, and nothing else runs. |
	## | 4 | One `programs!(["curl", "wget"])`, then `Download.choose` with `want: downloader`. A failure is the result of each URL that is left. |
	## | 5 | For each URL that is left: `make_dirs!` of `temp` (one call). Then one `spawn_all!` with `limit: 8` (R-DA5) and one job for each URL: `Download.command` with `dest: archive`, `cwd: Err(Inherit)`. |
	## | 5b | Slice 353b (R-HO12, R-HO14, R-HO16), only with a URL on a host of the table that is not GitHub: the one `spawn_all!` of step 5 is one for each round of `Download.rounds`. Before a round with such a host: `HostApi.waits!` of its hosts (one `read_files!`, one `clock!`); a URL of a host that waits does not start (`download_stopped`), and a round with no job has no more call. After it, when a URL of such a host started: `clock!`, one `read_files!` of the archives of these hosts that arrived (none: no call), `HostApi.download_stop`, and one `write_atomic!` of the wait files when a host stopped. |
	## | 6 | Only when a download ended with `Done` (a run with no download, or with all downloads failed, makes none of the calls of this row). The program (`program_of!`, R-FE4, slice 060): `Program(p)` is `p`, no call. `Choose`: one `list_dirs!` of `<cache>/toolchains` (`Launch.toolchains!`), then `OnPath.file!` (the calls of slice 022b) only when the list has no nightly or release, then `Fetch.unbundler` (the id), then `Launch.program!` (a `link-` id: one `read_files!` of its `.talon.json`). `Err(NoCompiler)` is `Compiler.failure(NoCompiler)` (kind `Environment`, exit 18) for each URL that was downloaded: nothing is spawned, step 8 still deletes the temp dirs. Then one `spawn_all!` with `limit: 8` and one job for each URL that was downloaded: `[<program>, "unbundle", "<hash>.tar.zst"]` with `cwd: Ok(temp)`. `Exited(0)` is a success. Slice 072b (R-SO14): when `Fetch.unbundler` gives `Err(NoCompiler)` and `none` is `Download`, the calls of `NoRank.ensure!` come after the calls above, then `Launch.program!` (no call for a nightly id) with the id of its result. |
	## | 7 | For each unbundled URL: `rename!({ from: extracted, to: item })`. `Ok` is `Fetched`. `Err(Exists)` is `Fetched`: another process won, Talon drops its copy (R-FE3). Any other error is a failure of kind `Environment`, `cannot move <extracted> to <item>: <err>`. |
	## | 8 | One `delete!` of the `temp` of each URL that got a `temp` (success or failure, question Q10). |
	##
	## An index page or a package needs no lock (R-CC11). There is no `ask!`. A failed URL does not stop the others.
	## Slice 294 (R-DA11, R-DA13, R-DA14): `wait` (`WaitFlow.Flags`) lets the downloads draw one display for all the packages (`WaitFlow.look_read!`, only when a download is pending). The final line comes after the downloads, before
	## `roc unbundle`; a failed download erases the row. Left out: no drawing. Slice 353b: each round of step 5b is one wait with its own display and final line.
	packages! : Fx, { roots : Roots, urls : List(Str), offline : Bool, unbundler : Fetch.Unbundler, downloader : [Auto, Curl, Wget, Bad(Str)], wait ?: { quiet : Bool, json : Bool, bird : Bool, env : List((Str, Str)) } } => List(Try([Present, Fetched], Fail))
	packages! = |fx, facts| Fetch.packages_with!(fx, facts).results

	## Slice 338 (R-FE4, R-SO24 case 3, Design Q742 item 1): `packages!` with the compiler that `NoRank.ensure!` downloaded for `roc unbundle` (`Choose` with `none: Download`). It became `default-roc` (R-SO14).
	## `Err(None)` when no compiler was downloaded. The calls are those of `packages!`.
	packages_with! : Fx, { roots : Roots, urls : List(Str), offline : Bool, unbundler : Fetch.Unbundler, downloader : [Auto, Curl, Wget, Bad(Str)], wait ?: { quiet : Bool, json : Bool, bird : Bool, env : List((Str, Str)) } } => { results : List(Try([Present, Fetched], Fail)), unpacked : Try(Str, [None]) }
	packages_with! = |fx, facts| {
		hex = Temp.hex(fx.random!())
		listing = match fx.list_dirs!([facts.roots.pkgs]) {
			[Ok(entries)] => entries
			_ => []
		}
		start = facts.urls.map(|url| start_state(Fetch.plan({ roots: facts.roots, url, hex }), listing, facts.offline))
		done = if pending_plans(start).is_empty() {
			{ states: start, unpacked: Err(None) }
		} else {
			look = match facts.?wait {
				Ok(given) => WaitFlow.look_read!(fx, given, facts.roots)
				Err(_) => Off
			}
			run!(fx, { roots: facts.roots, urls: facts.urls, offline: facts.offline, unbundler: facts.unbundler, downloader: facts.downloader }, start, look)
		}
		{ results: done.states.map(final_result), unpacked: done.unpacked }
	}
}

# The state of one URL while `packages!` runs. `Pending` has the plan of a URL that still needs work.
State : [Failed(Fail), Present, Fetched, Pending(Fetch.Plan)]

program_name : Download.Program -> Str
program_name = |program| match program {
	Curl => "curl"
	Wget => "wget"
}

# `<owner>/<repo> <version>` for GitHub (`<owner>/<repo>/<shown>` of a prefixed package), else the URL form with the version, no scheme, no `/` at the end (Q7). Q279b-2: the form keeps the prefix.
name_of : Ident -> Str
name_of = |ident| match ident.name {
	Ok(name) => "${name} ${ident.version}"
	Err(NoName) => ident.group.form.replace_each("{v}", ident.version).drop_suffix("/")
}

ended_text : Str, Download.Ended -> Str
ended_text = |program, ended| match ended {
	Exited(code) => "${program} exited with code ${code.to_str()}"
	Signaled(code) => "${program} was stopped by signal ${code.to_str()}"
	NotStarted(text) => "cannot run ${program}: ${text}"
}

start_state : Try(Fetch.Plan, Fail), List({ name : Str, is_dir : Bool, mtime : U64 }), Bool -> State
start_state = |planned, listing, offline| match planned {
	Err(fail) => Failed(fail)
	Ok(p) =>
		if listing.any(|e| e.is_dir and e.name == p.hash) {
			Present
		} else if offline {
			Failed(Fetch.offline_missing(p))
		} else {
			Pending(p)
		}
}

final_result : State -> Try([Present, Fetched], Fail)
final_result = |state| match state {
	Failed(fail) => Err(fail)
	Present => Ok(Present)
	Fetched => Ok(Fetched)
	Pending(_) => Ok(Fetched)
}

pending_plans : List(State) -> List(Fetch.Plan)
pending_plans = |states| states.keep_oks(
	|state| match state {
		Pending(p) => Ok(p)
		_ => Err(NotPending)
	},
)

# The new state of each `Pending` entry, in order. The other entries stay.
fill : List(State), List(State) -> List(State)
fill = |states, news| states.fold(
	{ out: [], rest: news },
	|acc, state| match state {
		Pending(_) => match acc.rest {
			[next, .. as later] => { out: acc.out.append(next), rest: later }
			[] => { out: acc.out.append(state), rest: [] }
		}
		_ => { out: acc.out.append(state), rest: acc.rest }
	},
).out

fail_pending : List(State), Fail -> List(State)
fail_pending = |states, fail| states.map(
	|state| match state {
		Pending(_) => Failed(fail)
		_ => state
	},
)

# Steps 4 to 8 of `packages!`: the program, the temp dirs, the downloads, the unbundles, the renames, the cleanup.
# Slice 338: `unpacked` is the compiler that `program_of!` downloaded.
run! : Fx, { roots : Roots, urls : List(Str), offline : Bool, unbundler : Fetch.Unbundler, downloader : [Auto, Curl, Wget, Bad(Str)] }, List(State), [Off, Line({ ascii : Bool, color : Bool, width : U64, strips : Bool })] => { states : List(State), unpacked : Try(Str, [None]) }
run! = |fx, facts, states, look| {
	found = match fx.programs!(["curl", "wget"]) {
		[curl, wget] => { curl, wget }
		_ => { curl: Bool.False, wget: Bool.False }
	}
	match Download.choose({ want: facts.downloader, curl: found.curl, wget: found.wget }) {
		Err(fail) => { states: fail_pending(states, fail), unpacked: Err(None) }
		Ok(program) => {
			plans = pending_plans(states)
			result = match fx.make_dirs!(plans.map(|p| p.temp)) {
				Err(err) => { states: fail_pending(states, Fail.new(Environment, "cannot make the temp dirs in ${facts.roots.pkgs}: ${Str.inspect(err)}")), unpacked: Err(None) }
				Ok(_) => {
					unbundled = states |> download!(fx, { program, roots: facts.roots, look }, plans) |> unbundle!(fx, { roots: facts.roots, unbundler: facts.unbundler })
					{ states: rename!(unbundled.states, fx), unpacked: unbundled.unpacked }
				}
			}
			_ = fx.delete!(plans.map(|p| p.temp))
			result
		}
	}
}

Look : [Off, Line({ ascii : Bool, color : Bool, width : U64, strips : Bool })]

# One pending URL: its place in the list, and its host when it is a host of the table with polite transport (`Host.api_host_of_url`, slice 353b).
Work : { at : U64, plan : Fetch.Plan, host : Try(Host, [NoApiHost]) }

Held : List({ host : Host, stop : HostApi.Stop })

# Step 5 and 5b: one `spawn_all!` for each round, with a job for each URL of the round. With no Forgejo host there is one round.
download! : List(State), Fx, { program : Download.Program, roots : Roots, look : Look }, List(Fetch.Plan) => List(State)
download! = |states, fx, facts, plans| {
	works = plans.map_with_index(|plan, at| { at, plan, host: Host.api_host_of_url(plan.url) })
	var $news = []
	for round in Download.rounds_of(works, |w| w.plan.url) {
		$news = $news.concat(round!(fx, facts, round))
	}
	fill(states, $news.sort_by(|n| n.at).map(|n| n.state))
}

# One round: the wait files, the downloads, the stops.
round! : Fx, { program : Download.Program, roots : Roots, look : Look }, List(Work) => List({ at : U64, state : State })
round! = |fx, facts, works| {
	hosts = works.keep_oks(|w| w.host)
	held = if (hosts.is_empty()) [] else HostApi.waits!(fx, { roots: facts.roots, hosts }).held
	waiting = works.keep_oks(|w| stop_of(held, w).map_ok(|stopped| { at: w.at, state: Failed(Fetch.download_stopped({ plan: w.plan, host: stopped.host, stop: stopped.stop })) }))
	started = works.keep_if(|w| stop_of(held, w).is_err())
	if started.is_empty() {
		waiting
	} else {
		waiting.concat(spawn!(fx, facts, started))
	}
}

# The stop of the host of a URL, when it is in the list.
stop_of : Held, Work -> Try({ host : Host, stop : HostApi.Stop }, [None])
stop_of = |held, work| match work.host {
	Ok(host) => held.find_first(|h| h.host.host == host.host).map_err(|_| None)
	Err(NoApiHost) => Err(None)
}

# The `spawn_all!` of a round and the results.
# Slice 294 (R-DA13, R-DA14): one display for the downloads, then the final line, or the erase when a download failed.
spawn! : Fx, { program : Download.Program, roots : Roots, look : Look }, List(Work) => List({ at : U64, state : State })
spawn! = |fx, facts, works| {
	program = facts.program
	jobs = works.map(|w| { argv: Download.command({ program, url: w.plan.url, dest: w.plan.archive }), cwd: Err(Inherit) })
	items = works.map(|w| { name: w.plan.what, total: Err(Unknown), path: w.plan.archive })
	results = WaitFlow.downloads!(fx, facts.look, { jobs, limit: 8, items })
	ended = works.map2(results, |work, result| { work, result, outcome: Download.outcome({ program, ended: result.ended, last_line: result.stderr_last }) })
	{ stops, pages } = stops!(fx, facts.roots, ended.map(|e| { work: e.work, outcome: e.outcome }))
	ms = results.fold(0, |top, r| if (r.ms > top) r.ms else top)
	if facts.look != Off {
		if stops.is_empty() and pages.is_empty() and ended.all(|e| e.outcome == Done) {
			name = match works {
				[one] => one.plan.what
				_ => "${works.len().to_str()} packages"
			}
			WaitFlow.ended!(fx, facts.look, Download({ name, done: WaitFlow.final_size!(fx, items.map(|i| { total: i.total, path: i.path })), total: Err(Unknown), ms }))
		} else {
			WaitFlow.erase!(fx, facts.look, ms)
		}
	}
	ended.map(
		|e| {
			plan = e.work.plan
			failed = |outcome| Failed(Fetch.download_failed({ plan, program, ended: e.result.ended, outcome, last_line: e.result.stderr_last }))
			page = pages.find_first(|p| p.at == e.work.at)
			state = match (stop_of(stops, e.work), e.outcome) {
				_ if page.is_ok() => page.map_ok(|p| Failed(p.fail)) ?? failed(Failed)
				(Ok(stopped), _) => Failed(Fetch.download_stopped({ plan, host: stopped.host, stop: stopped.stop }))
				(Err(None), Done) => Pending(plan)
				(Err(None), Http(status)) => failed(Http(status))
				(Err(None), Failed) => failed(Failed)
			}
			{ at: e.work.at, state }
		},
	)
}

# Slice 353b (R-HO14, R-HO16): the hosts that a round stopped, and their wait files. A round has one URL of each host with polite transport. No such URL: no call.
# Slice 353j (R-HO33, Q767-16): `pages`: the downloads that gave a web page from a GitLab host. Only they fail: no wait file, and the next round asks the host.
stops! : Fx, Roots, List({ work : Work, outcome : [Done, Http(Try(U16, [Unknown])), Failed] }) => { stops : Held, pages : List({ at : U64, fail : Fail }) }
stops! = |fx, roots, ended| {
	asked = ended.keep_oks(|e| e.work.host.map_ok(|host| { host, at: e.work.at, plan: e.work.plan, archive: e.work.plan.archive, outcome: e.outcome }))
	if asked.is_empty() {
		{ stops: [], pages: [] }
	} else {
		now = fx.clock!()
		arrived = asked.keep_if(|a| a.outcome == Done).map(|a| a.archive)
		texts = if (arrived.is_empty()) [] else arrived.map2(fx.read_files!(arrived), |archive, read| { archive, text: read.map_err(|_| NotText) })
		text_of = |archive| match texts.find_first(|t| t.archive == archive) {
			Ok(found) => found.text
			Err(NotFound) => Err(NotText)
		}
		answers = asked.map(|a| { asked: a, answer: HostApi.download_answer({ kind: a.host.kind, outcome: a.outcome, text: text_of(a.archive), now }) })
		stops = answers.keep_oks(
			|a| match a.answer {
				Stopped(stop) => Ok({ host: a.asked.host, stop })
				WebPage | Other => Err(NoStop)
			},
		)
		pages = answers.keep_if(|a| a.answer == WebPage).map(|a| { at: a.asked.at, fail: HostApi.web_page({ what: a.asked.plan.what, url: a.asked.plan.url, host: a.asked.host }) })
		if !stops.is_empty() {
			HostApi.keep_stops!(fx, { roots, stops })
		}
		{ stops, pages }
	}
}

# Step 6: the program (`Choose`: `Launch.toolchains!`, and only with no installed nightly or release `OnPath.file!`), then one `spawn_all!` with `roc unbundle` for each URL that was downloaded.
unbundle! : List(State), Fx, { roots : Roots, unbundler : Fetch.Unbundler } => { states : List(State), unpacked : Try(Str, [None]) }
unbundle! = |states, fx, facts| {
	plans = pending_plans(states)
	if plans.is_empty() {
		{ states, unpacked: Err(None) }
	} else {
		match program_of!(fx, facts) {
			Err(fail) => { states: fail_pending(states, fail), unpacked: Err(None) }
			Ok({ roc, unpacked }) => {
				jobs = plans.map(|p| { argv: [roc, "unbundle", "${p.hash}.tar.zst"], cwd: Ok(p.temp) })
				results = fx.spawn_all!({ jobs, limit: 8, watch: Err(None) })
				news = plans.map2(
					results,
					|p, r| match r.ended {
						Exited(0) => Pending(p)
						ended => Failed(Fetch.unbundle_failed({ plan: p, ended, last_line: r.stderr_last }))
					},
				)
				{ states: fill(states, news), unpacked }
			}
		}
	}
}

# R-FE4 (slice 060): the program for `roc unbundle`. `Program` is the program as it is. `Choose` lists the installed compilers, looks at `PATH` only when no nightly or release is installed,
# chooses the id (`Fetch.unbundler`) and gives its program (`Launch.program!`: a `link-` id reads its `.talon.json`). Slice 338: `unpacked` is the id that `NoRank.ensure!` downloaded.
program_of! : Fx, { roots : Roots, unbundler : Fetch.Unbundler } => Try({ roc : Str, unpacked : Try(Str, [None]) }, Fail)
program_of! = |fx, facts| match facts.unbundler {
	Program(roc) => Ok({ roc, unpacked: Err(None) })
	Choose({ selected, none }) => {
		installed = Launch.toolchains_all!(fx, facts.roots)
		# Slice 304 (R-FE4 row 1, R-SO7): an installed selected compiler (also a user-channel build) decides, so `PATH` is not read.
		path = if (installed.contains(selected) or installed.any(Pin.selectable)) Err(NoCompiler) else OnPath.file!(fx, facts.roots, { config: [], project: [] })
		# Slice 269c3 (B12, Q269c3-3 (a)): the times only for 2 installed nightlies of one day, and only when the selected compiler is not installed (row 1 needs no order).
		times = if (installed.contains(selected)) [] else Launch.newest_times!(fx, facts.roots, installed)
		match Fetch.unbundler({ selected, installed, path, times }) {
			Ok(id) => Launch.program!(fx, { roots: facts.roots, id, installed, path }).map_ok(|roc| { roc, unpacked: Err(None) })
			Err(NoCompiler) => match none {
				Stop => Err(Compiler.failure(NoCompiler))
				Download(run) => {
					got = NoRank.ensure!(fx, { roots: facts.roots, run, listed: installed })?
					roc = Launch.program!(fx, { roots: facts.roots, id: got.id, installed: got.installed, path })?
					Ok({ roc, unpacked: Ok(got.id) })
				}
			}
		}
	}
}

# Step 7: the unbundled dir goes to `<pkgs>/<hash>`. `Exists`: another process won, and its copy is as good (R-FE3).
rename! : List(State), Fx => List(State)
rename! = |states, fx| {
	var $news = []
	for p in pending_plans(states) {
		moved = match fx.rename!({ from: p.extracted, to: p.item }) {
			Ok(_) => Fetched
			Err(Exists) => Fetched
			Err(err) => Failed(Fail.new(Environment, "cannot move ${p.extracted} to ${p.item}: ${Str.inspect(err)}"))
		}
		$news = $news.append(moved)
	}
	fill(states, $news)
}
