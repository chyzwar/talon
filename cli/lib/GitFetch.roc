import Download
import Fail
import Fx
import GitRef
import Github
import Host
import HostApi
import HostToken
import Net
import RocInstall
import Roots
import Toolchain

## The 2 requests of a source that Talon builds: the commit of a ref and the archive of the commit (slices 045, 048 and 353g; R-R3, R-T23, R-HO21). `GitInstall` (a compiler), `ToolGitFlow`, `ToolUpdateFlow` and `TalonUpdateFlow` (a tool) use it.
## `GitRef` makes the URLs and reads the commit answer. This module has the calls:
##
## | Request | github.com | A Forgejo host |
## | --- | --- | --- |
## | Commit | The token (`HostToken.find!`), one `http_get!`, `HostToken.check_answer` | `HostApi.commit!`: the token, `HostApi.waits!`, one `http_get!`, the 401 check, the wait file when the answer stops the host |
## | Archive | The curl job | `HostApi.waits!`, the curl job, `clock!`, one `read_files!` of the archive when the download did not fail, `HostApi.download_stop`, the wait file when the answer stops the host |
## The archive is a download: it never has a token, and the text of its limit has no login hint (R-HO9, R-HO14).
GitFetch :: [].{

	## R-R1, R-R3, R-T23, R-RG3: the commit of the ref now. `now` is the real clock, for the reset time of a limit of github.com.
	commit! : Fx, { net : Net.Settings, roots : Roots, source : GitRef.Source, now : U64 } => Try(Str, Fail)
	commit! = |fx, facts| {
		source = facts.source
		url = GitRef.commit_url({ api: facts.net.api, source })
		answer = match source.host.kind {
			Github => github_commit!(fx, { net: facts.net, roots: facts.roots, url })?
			Forgejo => HostApi.commit!(fx, { net: facts.net, host: source.host, roots: facts.roots, url })?
		}
		GitRef.commit_of({ source, url, now: facts.now, status: answer.status, headers: answer.headers, body: answer.body })
	}

	## R-R3, R-R7, R-HO21: the archive at `url` (`GitRef.archive_url`) to the file `dest`, with curl. `what` is the name in a failure (the id of the compiler, or the name of the source). The caller deletes the dir of `dest` after a failure (R-CC2).
	archive! : Fx, { roots : Roots, host : Host, what : Str, url : Str, dest : Str } => Try({}, Fail)
	archive! = |fx, facts| {
		polite = facts.host.kind != Github
		if polite {
			held = HostApi.waits!(fx, { roots: facts.roots, hosts: [facts.host] }).held
			match held {
				[{ stop, .. }, ..] => return Err(stopped(facts, stop))
				[] => {}
			}
		}
		done = RocInstall.spawn_one!(fx, { argv: Download.command({ program: Curl, url: facts.url, dest: facts.dest }), cwd: Err(Inherit) }, 8)
		outcome = Download.outcome({ program: Curl, ended: done.ended, last_line: done.stderr_last })
		if polite {
			match stop_after!(fx, facts.dest, outcome) {
				Ok(stop) => {
					HostApi.keep_stops!(fx, { roots: facts.roots, stops: [{ host: facts.host, stop }] })
					return Err(stopped(facts, stop))
				}
				Err(None) => {}
			}
		}
		failed = |why| Toolchain.download_failed({ id: facts.what, url: facts.url, program: Curl, ended: done.ended, outcome: why, last_line: done.stderr_last })
		match outcome {
			Done => Ok({})
			Http(status) => Err(failed(Http(status)))
			Failed => Err(failed(Failed))
		}
	}
}

# The commit request to the GitHub API. The token is resolved before the request, as `Github.releases!` does (R-HO7).
github_commit! : Fx, { net : Net.Settings, roots : Roots, url : Str } => Try({ status : U16, headers : List((Str, Str)), body : Str }, Fail)
github_commit! = |fx, { net, roots, url }| {
	used = HostToken.find!(fx, { host: Host.github, net, roots })?
	answer = fx.http_get!({ url, headers: GitRef.commit_headers({ token: HostToken.header(used) }) }) ? |why| Github.network_failure({ url, why })
	HostToken.check_answer({ host: Host.github, used, status: answer.status })?
	Ok(answer)
}

# R-HO14, R-HO16: does the end of the download stop the requests to the host? The archive is read only when it arrived: a web page with status 200 is text.
stop_after! : Fx, Str, [Done, Http(Try(U16, [Unknown])), Failed] => Try(HostApi.Stop, [None])
stop_after! = |fx, dest, outcome| {
	now = fx.clock!()
	text = if outcome == Done {
		match fx.read_files!([dest]) {
			[Ok(found)] => Ok(found)
			_ => Err(NotText)
		}
	} else {
		Err(NotText)
	}
	HostApi.download_stop({ outcome, text, now })
}

stopped : { roots : Roots, host : Host, what : Str, url : Str, dest : Str }, HostApi.Stop -> Fail
stopped = |facts, stop| HostApi.download_stopped({ what: facts.what, url: facts.url, host: facts.host, stop })
