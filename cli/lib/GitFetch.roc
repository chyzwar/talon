import Download
import Fail
import Fx
import GitRef
import GitProgram
import Github
import Host
import HostApi
import HostToken
import Net
import Probe
import RocInstall
import Roots
import Text
import Toolchain

## The 2 requests of a source that Talon builds: the commit of a ref and the archive of the commit (slices 045, 048 and 353g; R-R3, R-T23, R-HO21). `GitInstall` (a compiler), `ToolGitFlow`, `ToolUpdateFlow` and `TalonUpdateFlow` (a tool) use it.
## `GitRef` makes the URLs and reads the commit answer. This module has the calls:
##
## | Request | github.com | A Forgejo host |
## | --- | --- | --- |
## | Commit | The token (`HostToken.find!`), one `http_get!`, `HostToken.check_answer` | `HostApi.commit!`: the token, `HostApi.waits!`, one `http_get!`, the 401 check, the wait file when the answer stops the host |
## | Archive | The curl job | `HostApi.before_download!`, the curl job, `HostApi.after_download!` |
##
## A host of the kind `Git` (slice 353h, R-HO24 to R-HO28) has no such request. `GitProgram` gives the arguments and the environment of each process of `git` (`one!`), and reads what it says:
##
## | Step | Calls |
## | --- | --- |
## | Commit | `env_all!`. A typed whole sha: no more call. Else `HostApi.waits!`, one `probes!` (`Refs`), the wait file when the answer stops the host |
## | Archive | `env_all!`, `make_dirs!` of `<dest>.git`, one `probes!` for each of `Init`, `Fetch`, `Commit` and `Archive`. `HostApi.waits!` is before `Fetch`, and the wait file is after it when the answer stops the host |
##
## The archive is a download: it never has a token, and the text of its limit has no login hint (R-HO9, R-HO14).
GitFetch :: [].{

	## R-DA3, R-HO24: does the source need curl? A host of the kind `Git` does not: the program `git` gets its source.
	needs_curl : GitRef.Source -> Bool
	needs_curl = |source| match source.host.kind {
		Github | Forgejo => Bool.True
		Gitlab | Sourcehut | Git => Bool.False
	}

	## R-R1, R-R3, R-T23, R-RG3: the commit of the ref now. `now` is the real clock, for the reset time of a limit of github.com.
	commit! : Fx, { net : Net.Settings, roots : Roots, source : GitRef.Source, now : U64 } => Try(Str, Fail)
	commit! = |fx, facts| {
		source = facts.source
		url = GitRef.commit_url({ api: facts.net.api, source })
		answer = match source.host.kind {
			Github => github_commit!(fx, { net: facts.net, roots: facts.roots, url })?
			Forgejo => HostApi.commit!(fx, { net: facts.net, host: source.host, roots: facts.roots, url })?
			Gitlab | Sourcehut | Git => return git_commit!(fx, facts.roots, source)
		}
		GitRef.commit_of({ source, url, now: facts.now, status: answer.status, headers: answer.headers, body: answer.body })
	}

	## R-R3, R-R7, R-HO21, R-HO26: the archive of the commit `sha` of `source` to the file `dest`: from `url` (`GitRef.archive_url`) with curl, or with `git`. `what` is the name in a failure (the id of the compiler, or the name of the source). The caller deletes the dir of `dest` after a failure (R-CC2).
	archive! : Fx, { roots : Roots, source : GitRef.Source, sha : Str, what : Str, url : Str, dest : Str } => Try({}, Fail)
	archive! = |fx, facts| {
		host = facts.source.host
		polite = match host.kind {
			Github => Bool.False
			Forgejo => Bool.True
			Gitlab | Sourcehut | Git => return git_archive!(fx, facts)
		}
		if (polite) HostApi.before_download!(fx, { roots: facts.roots, host, what: facts.what, url: facts.url })?
		done = RocInstall.spawn_one!(fx, { argv: Download.command({ program: Curl, url: facts.url, dest: facts.dest }), cwd: Err(Inherit) }, 8)
		outcome = Download.outcome({ program: Curl, ended: done.ended, last_line: done.stderr_last })
		if polite {
			_ = HostApi.after_download!(fx, { roots: facts.roots, host, what: facts.what, url: facts.url, dest: facts.dest, outcome })?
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

# What each process of `git` of one step needs. `url` is the one that `git` gets (with the test hook, R-HO27).
Run : { roots : Roots, source : GitRef.Source, url : Str, dir : Str, sha : Str }

# R-HO24, R-HO25, R-HO27: the start of a step: the variables of `tln`, checked, and the URL. The source can come from `tools.json`, so its ref is checked here too.
git_url! : Fx, GitRef.Source => Try(Str, Fail)
git_url! = |fx, source| {
	_ = GitRef.checked(source)?
	vars = fx.env_all!()
	GitProgram.check_env(vars)?
	Ok(GitProgram.url({ base: GitProgram.base(vars)?, source }))
}

# R-HO26: the commit of the ref now.
git_commit! : Fx, Roots, GitRef.Source => Try(Str, Fail)
git_commit! = |fx, roots, source| {
	url = git_url!(fx, source)?
	match GitProgram.whole_sha(source.ref) {
		Ok(sha) => Ok(sha)
		Err(NotWhole) => {
			run = { roots, source, url, dir: Text.join(roots.cache, "no-git"), sha: "" }
			output = polite!(fx, run, Refs, GitProgram.refs_args({ url, ref: source.ref }))?
			match GitProgram.head_of({ ref: source.ref, stdout: output.stdout }) {
				Ok(sha) => Ok(sha)
				Err(NoRef) => Err(GitProgram.no_ref(source))
				Err(NoSha) => Err(Fail.new(Network, "${source.host.host} gave no commit sha for ${GitRef.name_text(source)} at ${url}"))
			}
		}
	}
}

# R-HO26: the archive of the commit. The bare repository is next to the archive, in the scratch dir of the caller.
git_archive! : Fx, { roots : Roots, source : GitRef.Source, sha : Str, dest : Str, .. } => Try({}, Fail)
git_archive! = |fx, facts| {
	source = facts.source
	# The commit of `tool rebuild` is a text of `tools.json`.
	sha = GitProgram.whole_sha(facts.sha) ? |_| Fail.new(Input, "'${GitProgram.clean(facts.sha)}' is not the whole sha of a commit of ${GitRef.repo_text(source)}")
	url = git_url!(fx, source)?
	run = { roots: facts.roots, source, url, dir: "${facts.dest}.git", sha }
	match fx.make_dirs!([run.dir]) {
		Ok(_) => {}
		Err(err) => return Err(Fail.new(Environment, "cannot make ${run.dir}: ${Str.inspect(err)}"))
	}
	_ = passed(run, Init, one!(fx, run, Init, GitProgram.init_args(sha)))?
	_ = polite!(fx, run, Fetch, GitProgram.fetch_args({ url, sha }))?
	# The commit that arrived must be the one that was asked. The sha of an annotated tag or of a file gives another commit, or an exit code.
	got = one!(fx, run, Commit, GitProgram.commit_args)
	match got.ended {
		Exited(0) if got.stdout.trim_end() == sha => {}
		Exited(_) => return Err(Fail.new(Usage, "${sha} is not a commit of ${GitRef.repo_text(source)}"))
		_ => return Err(failed(run, Commit, got))
	}
	_ = passed(run, Archive, one!(fx, run, Archive, GitProgram.archive_args({ sha, dest: facts.dest })))?
	Ok({})
}

# The one place that starts `git`: `GitProgram.spec` gives each process the environment of R-HO25 and the time limit.
one! : Fx, Run, GitProgram.Step, List(Str) => Probe.Output
one! = |fx, run, step, args| match fx.probes!({ pool: 1, specs: [GitProgram.spec({ step, args, dir: run.dir, url: run.url })], watch: Err(None) }) {
	[output, ..] => output
	[] => { ended: NotStarted("no result"), stdout: "", stderr: "" }
}

# R-HO12, R-HO14, R-HO16: a process with the network. A host that waits gets none. An answer that stops the host goes to the wait file.
polite! : Fx, Run, GitProgram.Step, List(Str) => Try(Probe.Output, Fail)
polite! = |fx, run, step, args| {
	host = run.source.host
	stop_fail = |stop| Fail.new(Network, "cannot read ${run.url}: ${HostApi.stop_text({ host, stop })}")
	waits = HostApi.waits!(fx, { roots: run.roots, hosts: [host] })
	match waits.held {
		[{ stop, .. }, ..] => return Err(stop_fail(stop))
		[] => {}
	}
	output = one!(fx, run, step, args)
	if (output.ended == Exited(0)) return Ok(output)
	match GitProgram.stop_of({ why: why_of(step, output), now: waits.now }) {
		Ok(stop) => {
			HostApi.keep_stops!(fx, { roots: run.roots, stops: [{ host, stop }] })
			Err(stop_fail(stop))
		}
		Err(None) => Err(failed(run, step, output))
	}
}

passed : Run, GitProgram.Step, Probe.Output -> Try(Probe.Output, Fail)
passed = |run, step, output| if (output.ended == Exited(0)) Ok(output) else Err(failed(run, step, output))

failed : Run, GitProgram.Step, Probe.Output -> Fail
failed = |run, step, output| GitProgram.failure({ step, why: why_of(step, output), source: run.source, url: run.url, sha: run.sha })

why_of : GitProgram.Step, Probe.Output -> GitProgram.Why
why_of = |step, output| GitProgram.why({ output, limit: GitProgram.time_limit(step) })
