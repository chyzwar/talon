import Fail
import GitRef
import Host
import HostApi
import Probe

## The program `git` for a source on a host with no archive API: git.sr.ht, tangled.org and each `host/path` (kind `Git` of `Host`; slice 353h, docs/slices/353h-git-program.md, rules R-HO24 to R-HO29). Pure: the arguments and the
## environment of each `git` process, and what its output means. `GitFetch` starts the processes with `Fx.probes!` (one at a time, with a time limit).
##
## | Step | Arguments | Network |
## | --- | --- | --- |
## | `Refs` | `ls-remote <url> <patterns>`: the commit of a ref now. Not for a typed whole sha | 2 small requests |
## | `Init` | `init --quiet --bare --template=` | - |
## | `Fetch` | `fetch --quiet --depth=1 --no-tags --no-recurse-submodules <url> <sha>` | 2 requests |
## | `Commit` | `rev-parse --verify --quiet FETCH_HEAD^{commit}`: it must be the sha | - |
## | `Archive` | `archive --format=tar.gz --prefix=src/ --output=<file> <sha>` | - |
##
## There is no checkout, no submodule, no hook and no filter program.
GitProgram :: [].{

	Step : [Refs, Init, Fetch, Commit, Archive]

	## What a `git` process that failed says (R-HO28).
	##
	## | Reason | Text of git |
	## | --- | --- |
	## | `NoGit` | The process did not start |
	## | `Slow(<seconds>)` | The time limit ended it |
	## | `Http(<status>)` | `fatal: unable to access ...: The requested URL returned error: <status>`, or for the second request of a step `error: RPC failed; HTTP <status> curl 22 ...` |
	## | `NoRepo` | `fatal: repository '...' not found` (404), and each question for a user name (401) |
	## | `Page` | `... not valid: is this a git repository?`, `... invalid server response`: the answer is not of git |
	## | `NoCommit` | `not our ref`, `unadvertised object`: the server does not have the commit, or does not give it |
	## | `NoAnswer(<why>)` | Any other `fatal: unable to access '...': <why>` or `error: RPC failed; <why>`: no network, no such host, TLS |
	## | `Other(<line>)` | The first `fatal:` or `error:` line, with no control character (`clean`) |
	Why : [NoGit, Slow(U64), Http(U16), NoRepo, Page, NoCommit, NoAnswer(Str), Other(Str)]

	## R-HO27: the test hook `TALON_GIT_BASE`: `Err(Unset)`, or the base in place of `https://`. Only `http://127.0.0.1:<port>` is a base, so the variable cannot take the TLS of a real host away. Any other value: kind `Usage`.
	base : List((Str, Str)) -> Try(Try(Str, [Unset]), Fail)
	base = |vars| match value(vars, "TALON_GIT_BASE") {
		Err(Unset) => Ok(Err(Unset))
		Ok(text) => {
			port = text.drop_prefix(loopback)
			if text.starts_with(loopback) and !port.is_empty() and port.to_utf8().all(|b| b >= '0' and b <= '9') {
				Ok(Ok(text))
			} else {
				Err(Fail.new(Usage, "TALON_GIT_BASE must be http://127.0.0.1:<port>: it is for tests only"))
			}
		}
	}

	## R-HO27: the URL that `git` gets: `https://<host>/<path>`, or `<base>/<host>/<path>` with the test hook.
	url : { base : Try(Str, [Unset]), source : GitRef.Source } -> Str
	url = |facts| {
		page = GitRef.repo_url(facts.source)
		match facts.base {
			Err(Unset) => page
			Ok(at) => "${at}/${page.drop_prefix("https://")}"
		}
	}

	## R-HO25: a variable of the environment of `tln` that changes what `git` does and that no value of `env` can undo. Kind `Environment` (exit 18). `GIT_SSL_NO_VERIFY` turns the check of the TLS certificate off when it is set, also with an empty value.
	check_env : List((Str, Str)) -> Try({}, Fail)
	check_env = |vars| match no_undo.find_first(|name| vars.any(|(key, _)| key.caseless_ascii_equals(name))) {
		Ok(name) => Err(Fail.new(Environment, "${name} is set, and it changes what git does. Unset it and run the command again."))
		Err(_) => Ok({})
	}

	## R-HO25: the variables of each `git` process. `dir` is the bare repository, or for `Refs` a dir that does not exist: `git` then reads no repository of the working dir.
	env : { dir : Str, url : Str } -> List((Str, Str))
	env = |facts| [
		("GIT_DIR", facts.dir),
		("HOME", facts.dir),
		("XDG_CONFIG_HOME", facts.dir),
		("GIT_CONFIG_NOSYSTEM", "1"),
		("GIT_CONFIG_GLOBAL", "${facts.dir}/no-config"),
		("GIT_CONFIG_COUNT", "0"),
		("GIT_CONFIG_PARAMETERS", ""),
		("GIT_ATTR_NOSYSTEM", "1"),
		("GIT_ALTERNATE_OBJECT_DIRECTORIES", ""),
		("GIT_ALLOW_PROTOCOL", if (facts.url.starts_with("${loopback}")) "http" else "https"),
		("GIT_TERMINAL_PROMPT", "0"),
		("GIT_ASKPASS", ""),
		("SSH_ASKPASS", ""),
		("LC_ALL", "C"),
	]

	## R-HO26: the arguments of `Refs`. A ref that is `HEAD` or starts with `refs/` is asked as it is. Any other ref is asked as a tag, as the commit of an annotated tag, and as a branch.
	refs_args : { url : Str, ref : Str } -> List(Str)
	refs_args = |{ url: at, ref }| {
		names = if (is_full(ref)) [ref, "${ref}^{}"] else ["refs/tags/${ref}", "refs/tags/${ref}^{}", "refs/heads/${ref}"]
		remote.concat(["ls-remote", at]).concat(names)
	}

	## The arguments of `Init`. A sha of 64 digits is of a sha256 repository: only then `--object-format=sha256` (it needs git 2.29).
	init_args : Str -> List(Str)
	init_args = |sha| {
		plain = ["init", "--quiet", "--bare", "--template="]
		if (sha.count_utf8_bytes() == 64) plain.append("--object-format=sha256") else plain
	}

	## The arguments of `Fetch`. `fetch.fsckObjects`: `git` refuses a tree with `..`, `.git` or one name for 2 entries.
	fetch_args : { url : Str, sha : Str } -> List(Str)
	fetch_args = |{ url: at, sha }| remote.concat(["-c", "fetch.fsckObjects=true", "-c", "gc.auto=0", "-c", "maintenance.auto=false", "fetch", "--quiet", "--depth=1", "--no-tags", "--no-recurse-submodules", at, sha])

	## The arguments of `Commit`.
	commit_args : List(Str)
	commit_args = ["rev-parse", "--verify", "--quiet", "FETCH_HEAD^{commit}"]

	## The arguments of `Archive`. The 2 options keep the line ends as the repository has them, on each system.
	archive_args : { sha : Str, dest : Str } -> List(Str)
	archive_args = |{ sha, dest }| ["-c", "core.autocrlf=false", "-c", "core.eol=lf", "archive", "--format=tar.gz", "--prefix=src/", "--output=${dest}", sha]

	## The time limit of a step in seconds.
	time_limit : Step -> U64
	time_limit = |step| match step {
		Refs => 120
		Fetch => 1800
		Init | Commit | Archive => 600
	}

	## One process for `Fx.probes!`. The working dir is that of `tln`: `GIT_DIR` says where the repository is. The time limit: `Refs` 120 s, `Fetch` 1800 s, the other steps 600 s.
	spec : { step : Step, args : List(Str), dir : Str, url : Str } -> Probe.Spec
	spec = |facts| { compiler: "git", program: "git", args: facts.args, dir: ".", env: GitProgram.env({ dir: facts.dir, url: facts.url }), timeout: GitProgram.time_limit(facts.step), weight: 1 }

	## R-HO26: a typed whole sha (40 or 64 hex digits, any letter case) in lower case. It is the commit, with no request.
	whole_sha : Str -> Try(Str, [NotWhole])
	whole_sha = |text| {
		sha = text.with_ascii_lowercased()
		if (is_sha(sha)) Ok(sha) else Err(NotWhole)
	}

	## R-HO26: the commit of the ref in the output of `ls-remote` (`<sha><tab><name>` for each line). The first name that is there wins: the ref as it is (only `HEAD` and `refs/...`), the commit of the annotated tag, the tag, the branch.
	## A full name of an annotated tag gives its commit too. So a tag wins over a branch with its name, as in `git fetch`. `git` also gives longer names that end with the pattern (`refs/heads/x/refs/tags/v1`): only an equal name counts. `NoSha`: the line of that name has no sha of 40 or 64 digits.
	head_of : { ref : Str, stdout : Str } -> Try(Str, [NoRef, NoSha])
	head_of = |{ ref, stdout }| {
		lines = stdout.split_on("\n").keep_oks(|line| line.trim_end().split_first("\t"))
		names = if (is_full(ref)) ["${ref}^{}", ref] else ["refs/tags/${ref}^{}", "refs/tags/${ref}", "refs/heads/${ref}"]
		match names.keep_oks(|name| lines.find_first(|line| line.after == name)).first() {
			Ok({ before, .. }) => if (is_sha(before)) Ok(before) else Err(NoSha)
			Err(_) => Err(NoRef)
		}
	}

	## R-HO28: why the process failed. `limit` is the time limit of its spec. Only the lines of `git` itself (`fatal: `, `error: `) are read: a line that the server sends (`remote: `) cannot be one.
	why : { output : Probe.Output, limit : U64 } -> Why
	why = |{ output, limit }| match output.ended {
		NotStarted(_) => NoGit
		TimedOut => Slow(limit)
		Exited(_) | Signaled(_) => match output.stderr.split_on("\n").find_first(|line| line.starts_with("fatal: ") or line.starts_with("error: ")) {
			Ok(line) => reason_of(line.trim_end())
			Err(_) => Other("")
		}
	}

	## R-HO14, R-HO16, R-HO28: does the failure stop the requests to the host? 403, 429 and 503: 60 s (`git` does not show `Retry-After`). `Page`: 10 minutes.
	stop_of : { why : Why, now : U64 } -> Try(HostApi.Stop, [None])
	stop_of = |facts| match facts.why {
		Http(403) | Http(429) | Http(503) => Ok({ until: facts.now + 60, why: Limit })
		Page => Ok({ until: facts.now + 600, why: Page })
		_ => Err(None)
	}

	## R-HO28: the failure of a step that does not stop the host. `sha` is the commit of `Fetch`.
	failure : { step : Step, why : Why, source : GitRef.Source, url : Str, sha : Str } -> Fail
	failure = |facts| {
		host = facts.source.host.host
		name = GitRef.repo_text(facts.source)
		unread = |text| Fail.new(Network, "cannot read ${facts.url}: ${text}")
		match facts.why {
			NoGit => Fail.new(Environment, "tln needs the program git for ${host}, and it is not on PATH. Install git and run the command again.")
			Slow(limit) => unread("git did not end in ${limit.to_str()} s")
			Http(status) => Fail.new(Network, "${host} answered ${status.to_str()} for ${facts.url}")
			NoRepo => Fail.new(Usage, "no repository ${name} (or it is private)")
			Page => unread("${host} sent a web page in place of data")
			NoCommit => Fail.new(Usage, "${host} does not give the commit ${facts.sha} of ${name}: it is not there, or the server gives only the commits of a branch or a tag")
			NoAnswer(text) => unread(text)
			Other(line) => {
				(word, kind) = match facts.step {
					Refs => ("ls-remote", Network)
					Fetch => ("fetch", Network)
					Init => ("init", Internal)
					Commit => ("rev-parse", Internal)
					Archive => ("archive", Internal)
				}
				end = if (line.is_empty()) "it gave no reason" else line
				Fail.new(kind, "git ${word} failed for ${name}: ${end}")
			}
		}
	}

	## R-HO26: no branch and no tag has the name. Kind `Usage`. A ref of hex digits that is no whole sha can be a short sha, which no git server finds.
	no_ref : GitRef.Source -> Fail
	no_ref = |source| {
		name = GitRef.repo_text(source)
		if source.ref.count_utf8_bytes() >= 7 and source.ref.with_ascii_lowercased().to_utf8().all(is_hex) {
			Fail.new(Usage, "no branch or tag ${source.ref} in ${name}. For a commit of ${source.host.host}, write the whole sha (40 digits).")
		} else {
			Fail.new(Usage, "no commit ${source.ref} in ${name}")
		}
	}

	## R-HO28: a text of a server for the screen: each control character (C0, DEL and C1) is a space, and at most 200 bytes.
	clean : Str -> Str
	clean = |text| {
		# At most 5 bytes give one byte of the result that counts, so the start of a long text is enough.
		start = { out: List.with_capacity(1024), c2: Bool.False }
		read = text.to_utf8().take_first(1000).fold(
			start,
			|acc, byte| if acc.c2 {
				# A C1 character is the byte C2 and a byte from 80 to 9F.
				{ out: if (byte >= 128 and byte <= 159) acc.out.append(32) else acc.out.append(194).append(byte), c2: Bool.False }
			} else if byte == 194 {
				{ ..acc, c2: Bool.True }
			} else {
				{ ..acc, out: acc.out.append(if (byte < 32 or byte == 127) 32 else byte) }
			},
		)
		Str.from_utf8_lossy(cut(read.out, 200))
	}
}

# The start of the only base that the test hook takes.
loopback : Str
loopback = "http://127.0.0.1:"

# R-HO25: `GIT_WORK_TREE`, `GIT_OBJECT_DIRECTORY` and `GIT_COMMON_DIR` break `init` when they are set, also with an empty value.
no_undo : List(Str)
no_undo = ["GIT_SSL_NO_VERIFY", "GIT_WORK_TREE", "GIT_OBJECT_DIRECTORY", "GIT_COMMON_DIR"]

# The options of a process with the network: the protocol that asks for the named refs only, and no credential helper.
remote : List(Str)
remote = ["-c", "protocol.version=2", "-c", "credential.helper="]

# An empty value is the same as no value.
value : List((Str, Str)), Str -> Try(Str, [Unset])
value = |vars, name| match vars.find_first(|(key, _)| key == name) {
	Ok((_, text)) if !text.is_empty() => Ok(text)
	_ => Err(Unset)
}

# A ref that is asked as it is.
is_full : Str -> Bool
is_full = |ref| ref == "HEAD" or ref.starts_with("refs/")

is_hex : U8 -> Bool
is_hex = |b| (b >= '0' and b <= '9') or (b >= 'a' and b <= 'f')

is_sha : Str -> Bool
is_sha = |text| (text.count_utf8_bytes() == 40 or text.count_utf8_bytes() == 64) and text.to_utf8().all(is_hex)

# R-HO28: the reason in the first line of `git` itself. The text after `remote error: ` is of the server: only the one form that says that the commit is not there is read.
reason_of : Str -> GitProgram.Why
reason_of = |line| {
	other = Other(GitProgram.clean(line))
	text = line.drop_prefix("fatal: ").drop_prefix("error: ")
	if text.starts_with("remote error: ") {
		if (text.starts_with("remote error: upload-pack: not our ref")) NoCommit else other
	} else if text.starts_with("Server does not allow request for unadvertised object") {
		NoCommit
	} else if text.starts_with("unable to access '") {
		match text.split_first("': ") {
			Ok({ after, .. }) => match status_after(after, "The requested URL returned error: ") {
				Ok(status) => Http(status)
				Err(None) => NoAnswer(GitProgram.clean(after))
			}
			Err(_) => other
		}
	} else if text.starts_with("RPC failed; ") {
		match status_after(text, "RPC failed; HTTP ") {
			Ok(status) => Http(status)
			Err(None) => NoAnswer(GitProgram.clean(text.drop_prefix("RPC failed; ")))
		}
	} else if (text.starts_with("repository '") and text.ends_with("' not found")) or text.starts_with("could not read Username for ") or text.starts_with("could not read Password for ") or text.starts_with("Authentication failed for ") {
		NoRepo
	} else if text.ends_with("is this a git repository?") or text.starts_with("invalid server response") {
		Page
	} else {
		other
	}
}

# The number after `front`, when the text starts with it.
status_after : Str, Str -> Try(U16, [None])
status_after = |text, front| if text.starts_with(front) {
	rest = text.drop_prefix(front)
	U16.from_str(rest.split_first(" ").map_ok(|parts| parts.before) ?? rest).map_err(|_| None)
} else {
	Err(None)
}

# At most `most` bytes, and no part of a character at the end.
cut : List(U8), U64 -> List(U8)
cut = |bytes, most| match bytes.get(most) {
	Ok(byte) if byte >= 128 and byte <= 191 and most > 0 => cut(bytes, most - 1)
	_ => bytes.take_first(most)
}
