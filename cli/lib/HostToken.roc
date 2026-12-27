import Fail
import Fx
import Host
import HostsJson
import Item
import Login
import Net
import Roots
import SetupIo

## The token of a request to a code host (slice 353f, docs/slices/353f-login.md section 5; R-HO7, R-HO9, R-HO10, R-HO11).
## `find!` is the one place that selects the token and its source, and `check_answer` the one place that makes the failure of a 401. Each API request to a host of the host table uses both.
## A token goes only to the API base of its host (`Net.Settings.api` for GitHub, `Host.api` for another host): the caller gives it to no other URL.
HostToken :: [].{

	Found : { token : Str, source : Login.Source }

	## The token that a request sends. `Err(None)`: the request has no token.
	Used : Try(HostToken.Found, [None])

	## R-HO7, R-HO11: the token of the next request to `host`. `net` is the plan of the environment, `roots` has the data dir. The calls, in order:
	##
	## | Step | Source | Calls |
	## | --- | --- | --- |
	## | 1 | `TALON_GITHUB_API` for GitHub: no token. A variable (`Login.plan`) | None |
	## | 2 | `hosts.json`, the entry with exactly this host name | One `read_files!`. A bad or a newer file: kind `Input` (exit 19) |
	## | 3 | GitHub only: `gh auth token` | One `programs!(["gh"])`, and when `gh` is there one `spawn_all!` |
	##
	## A later step runs only when the earlier ones gave no token. A text that is no token (`Login.check_token`) is kind `Usage` (exit 2), before the request, from each source.
	find! : Fx, { host : Host, net : Net.Settings, roots : Roots } => Try(HostToken.Used, Fail)
	find! = |fx, facts| {
		path = Roots.item(facts.roots, Item.HostsJson)
		match HostToken.pick!(fx, { host: facts.host, env: facts.net.env }, || HostToken.stored!(fx, path))? {
			Err(None) => Ok(Err(None))
			Ok(found) => match Login.check_token(found.token) {
				Ok(token) => Ok(Ok({ token, source: found.source }))
				Err(problem) => Err(Login.bad_token({ what: Login.what({ host: facts.host, source: found.source, path }), problem }))
			}
		}
	}

	## The selection of `find!`, with the text as the source has it (not checked). `doc!` gives the content of `hosts.json`: it is called only when no variable has a token. `tln login` with no host uses it to name the source.
	pick! : Fx, { host : Host, env : List((Str, Str)) }, (() => Try(HostsJson.Doc, Fail)) => Try(HostToken.Used, Fail)
	pick! = |fx, facts, doc!| match Login.plan({ host: facts.host, env: facts.env }) {
		Off => Ok(Err(None))
		Use({ name, token }) => Ok(Ok({ token, source: Var(name) }))
		Look => match (HostsJson.token(doc!()?, facts.host.host), facts.host.kind) {
			(Ok(token), _) => Ok(Ok({ token, source: Stored }))
			(Err(None), Github) => Ok(ask_gh!(fx).map_ok(|token| { token, source: Gh }))
			(Err(None), Forgejo) | (Err(None), Gitlab) | (Err(None), Sourcehut) | (Err(None), Git) => Ok(Err(None))
		}
	}

	## The content of `hosts.json`. A file that does not exist is `HostsJson.empty`. A file that cannot be read is a failure (kind `Environment`): it is never taken as empty, so a write does not destroy it.
	stored! : Fx, Str => Try(HostsJson.Doc, Fail)
	stored! = |fx, path| match SetupIo.read_text!(fx, path)? {
		Ok(text) => HostsJson.read({ path, text })
		Err(NotFound) => Ok(HostsJson.empty)
	}

	## The token for `Net.headers` and `GitRef.commit_headers`.
	header : HostToken.Used -> Try(Str, [None])
	header = |used| used.map_ok(|found| found.token)

	## R-HO11: the failure of a 401 to a request that had a token (`Login.refused`). The caller looks at it before anything else of the answer, so no other text comes from this answer. There is no second try with no token.
	check_answer : { host : Host, used : HostToken.Used, status : U16 } -> Try({}, Fail)
	check_answer = |facts| match (facts.used, facts.status) {
		(Ok(found), 401) => Err(Login.refused({ host: facts.host, source: found.source }))
		_ => Ok({})
	}
}

# R-RG3: the token of `gh auth token`. One `programs!(["gh"])`, and when `gh` is there one `spawn_all!` of `gh auth token`.
ask_gh! : Fx => Try(Str, [None])
ask_gh! = |fx| match fx.programs!(["gh"]) {
	[Bool.True] => match fx.spawn_all!({ jobs: [{ argv: ["gh", "auth", "token"], cwd: Err(Inherit) }], limit: 1, watch: Err(None) }) {
		[result] => Net.token_from_gh({ code: result.ended, stdout: result.stdout })
		_ => Err(None)
	}
	_ => Err(None)
}
