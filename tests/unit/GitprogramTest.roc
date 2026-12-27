import lib.Args
import lib.GitBuild
import lib.GitProgram
import lib.GitRef
import lib.Host
import lib.HostApi
import lib.Index
import lib.ToolGit
import lib.ToolUpdate

GitprogramTest :: [].{}

# Slice 353h (docs/slices/353h-git-program.md): a git source on git.sr.ht, on tangled.org and on a host that is not in the table. The expected values are the text of the slice file, not the code. A wrong row prints with `dbg`.
# The texts of git are those of git 2.53.0 against a local server. The shas are made up.

s40 : Str
s40 = "3b9f7c1d5e8a2f4b6c0d9e1a7f3b5c8d2e4f6a1b"

t40 : Str
t40 = "77aa7c1d5e8a2f4b6c0d9e1a7f3b5c8d2e4f6a1b"

s64 : Str
s64 = "3b9f7c1d5e8a2f4b6c0d9e1a7f3b5c8d2e4f6a1b00112233445566778899aabb"

at : Str, Str -> GitRef.Source
at = |name, ref| match Host.source_of(name) {
	Ok(got) => { host: got.host, owner: got.owner, repo: got.repo, ref }
	Err(_) => { host: Host.github, owner: "no", repo: "source", ref }
}

own : Str -> GitRef.Source
own = |ref| at("git.example.org/a/b/c", ref)

wrong : List((Str, a, a)) -> List(Str) where [a.is_eq : a, a -> Bool]
wrong = |rows| {
	bad = rows.keep_if(|(_, got, want)| got != want)
	dbg bad
	bad.map(|(name, _, _)| name)
}

# The source of a line of `tool install`.
tool : List(Str) -> Str
tool = |words| match Args.parse(["tool", "install"].concat(words)) {
	Ok(args) => match ToolGit.read(args) {
		Ok(Ok(plan)) => "${plan.source.host.host} ${plan.source.owner} ${plan.source.repo} ${plan.source.ref}"
		Ok(Err(NotGit)) => "not git"
		Err(fail) => fail.message
	}
	Err(_) => "bad line"
}

# The source of a line of `roc install`.
roc : List(Str) -> Str
roc = |words| match Args.parse(["roc", "install"].concat(words)) {
	Ok(args) => match GitRef.read({ args, bare_sha: Bool.True }) {
		Ok(Ok(source)) => "${source.host.host} ${source.owner} ${source.repo} ${source.ref}"
		Ok(Err(NotGit)) => "not git"
		Err(fail) => fail.message
	}
	Err(_) => "bad line"
}

# R-HO24 R-HO1 R-T23 R-R3 R-R11 R-SL10: what the user types. The last part of a path is the repository. A wrong form gets the right form in the text.
expect wrong([
	("sourcehut", tool(["--git", "sourcehut:~acme/app@main"]), "git.sr.ht ~acme app main"),
	("sourcehut sha", tool(["sourcehut:~acme/app@${s40}"]), "git.sr.ht ~acme app ${s40}"),
	("tangled", tool(["--git", "tangled:acme.example/app@feat/ui"]), "tangled.org acme.example app feat/ui"),
	("host", tool(["--git", "git.example.org/a/b/app@main"]), "git.example.org a/b app main"),
	("host, one part", roc(["--git", "git.example.org/roc@main"]), "git.example.org  roc main"),
	("host sha", roc(["git.example.org/a/roc@${s40}"]), "git.example.org a roc ${s40}"),
	("no tilde", tool(["--git", "sourcehut:acme/app@main"]), "'sourcehut:acme/app' is not a package name. Write sourcehut:~acme/app."),
	("at sign", tool(["--git", "tangled:@acme.example/app@main"]), "'tangled:@acme.example/app' is not a package name. Write tangled:acme.example/app."),
	("sourcehut host", roc(["--git", "git.sr.ht/~acme/roc@main"]), "'git.sr.ht/~acme/roc' is not a package name. Write sourcehut:~acme/roc."),
	("tangled page", roc(["--git", "https://tangled.org/acme.example/roc@main"]), "'https://tangled.org/acme.example/roc' is not a package name. Write tangled:acme.example/roc."),
	("third part", tool(["--git", "sourcehut:~acme/roc/app@main"]), "--git takes a repository as sourcehut:~user/repo, not 'sourcehut:~acme/roc/app'"),
	("gitlab", roc(["--git", "gitlab.com/acme/roc@main"]), "'gitlab.com/acme/roc' is not a package name. Write gitlab:acme/roc."),
	("fossil", roc(["--git", "chiselapp.com/user/acme/repository/roc@main"]), "--git does not take a repository of chiselapp.com"),
	("no ref", roc(["--git", "git.example.org/a/roc"]), "'git.example.org/a/roc' has no ref: use git.example.org/a/roc@ref"),
	("option as a ref", roc(["--git", "git.example.org/a/roc@--upload-pack=x"]), "'--upload-pack=x' is not the name of a branch or a tag"),
	("option as a ref of a tool", tool(["--git", "sourcehut:~acme/app@-x"]), "'-x' is not the name of a branch or a tag"),
]) == []

# R-HO24: no text of a name is an option of git, a port, a user name, or a step out of the path.
expect {
	names = [
		"Git.example.org/a/b",
		"git.example.org:8443/a/b",
		"user@git.example.org/a/b",
		"-git.example.org/a/b",
		"localhost/a/b",
		"git.example.org/a/../b",
		"git.example.org/a//b",
		"git.example.org/-a/b",
		"git.example.org/a/b?x=1",
		"git.example.org/a/%2e%2e/b",
		"git.example.org/",
		"sourcehut:~acme/-x",
		"rad:z3gqcJUoA1n9HaHKufZs5FCSGazv5",
	]
	bad = names.keep_if(|name| Host.source_of(name) != Err(NoRepo))
	dbg bad
	bad == []
}

# R-HO24: a ref that is not the name of a branch or a tag never goes to git. For github.com nothing is checked here.
expect {
	ok = ["main", "feat/ui", "v1.0-rc.1", "refs/heads/main", "HEAD", "20261015", "a+b", "a@b", s40]
	bad_refs = ["-x", "+main", "a:b", "a..b", "a b", "a^", "a~1", "a?", "a*", "a[", "a\\b", "a\tb", "a\u(7f)", "a@{1}", "@", "/a", "a/", "a//b", "a.", ".a", "a/.b", "a.lock", "a.lock/b", ""]
	wrong_ok = ok.keep_if(|ref| GitRef.checked(own(ref)) != Ok(own(ref)))
	wrong_bad = bad_refs.keep_if(|ref| GitRef.checked(own(ref)).is_ok())
	dbg (wrong_ok, wrong_bad)
	wrong_ok == [] and wrong_bad == [] and GitRef.checked({ ..own("-x"), host: Host.github }).is_ok()
}

# R-HO24 R-HO22 R-HO27 R-R3 R-R7 R-T7 R-T24: the URL, the names, the id of a compiler, and the source of an installed tool. The name in `tools.json` gives the host again.
expect {
	name = |text| GitRef.name_text(at(text, "main"))
	page = |text| GitRef.repo_url(at(text, "main"))
	id = |text, sha| GitRef.build_id({ source: at(text, "main"), sha })
	entry = |text| {
		key: "app",
		name: text,
		source: Git({ commit: s40, ref: "main" }),
		path: Err(None),
		hashes: [],
		nightly: "nightly-2026-10-14-38a3029",
		target: "x64musl",
		sha256: "00",
		libs: [],
		installed_at: "2026-09-01T00:00:00Z",
	}
	origin = |text| match ToolUpdate.origin(entry(text)) {
		Ok(Archive(arc)) => "${arc.host.host} ${arc.owner} ${arc.repo}"
		Ok(Bundle(_)) => "bundle"
		Err(fail) => fail.message
	}
	wrong([
		("page", page("sourcehut:~acme/roc"), "https://git.sr.ht/~acme/roc"),
		("page, one part", page("git.example.org/roc"), "https://git.example.org/roc"),
		("page, 3 parts", page("git.example.org/a/b/c"), "https://git.example.org/a/b/c"),
		("name", name("tangled:acme.example/roc"), "tangled:acme.example/roc@main"),
		("name, host", name("git.example.org/a/b/c"), "git.example.org/a/b/c@main"),
		("name, one part", name("git.example.org/roc"), "git.example.org/roc@main"),
		("id", id("sourcehut:~acme/roc", s40), "git-sourcehut-3b9f7c1d"),
		("id, host", id("git.example.org/a/b/c", s64), "git-git.example.org-3b9f7c1d"),
		("origin", origin("sourcehut:~acme/app"), "git.sr.ht ~acme app"),
		("origin, host", origin("git.example.org/a/b/app"), "git.example.org a/b app"),
		("test hook", GitProgram.url({ base: Ok("http://127.0.0.1:4711"), source: own("main") }), "http://127.0.0.1:4711/git.example.org/a/b/c"),
		("no test hook", GitProgram.url({ base: Err(Unset), source: own("main") }), "https://git.example.org/a/b/c"),
	]) == []
}

# R-R5 R-R15: `roc default --git` finds the build of the repository, not one of another host with the same path.
expect {
	row = |id, url| { id, text: Ok("{\"format\":1,\"id\":\"${id}\",\"repo\":\"${url}\",\"sha\":\"${s40}\",\"ref\":\"main\",\"installed_at\":\"2026-10-20T00:00:00Z\"}\n") }
	rows = [row("git-git.example.org-3b9f7c1d", "https://git.example.org/a/b/c"), row("git-sourcehut-3b9f7c1d", "https://git.sr.ht/~acme/roc")]
	pick = |source| GitBuild.newest({ source, rows }) ?? "none"
	wrong([
		("host", pick(own("main")), "git-git.example.org-3b9f7c1d"),
		("sourcehut", pick(at("sourcehut:~acme/roc", s40)), "git-sourcehut-3b9f7c1d"),
		("another host", pick(at("git.example.com/a/b/c", "main")), "none"),
	]) == []
}

# R-HO27: the test hook takes only a port of 127.0.0.1. Another value stops the command: it never becomes the real host, and it never sends a name to another host.
expect {
	base = |text| match GitProgram.base([("A", "b"), ("TALON_GIT_BASE", text)]) {
		Ok(Ok(url)) => url
		Ok(Err(Unset)) => "unset"
		Err(fail) => "${fail.kind.code().to_str()} ${fail.message}"
	}
	refused = "2 TALON_GIT_BASE must be http://127.0.0.1:<port>: it is for tests only"
	wrong([
		("port", base("http://127.0.0.1:4711"), "http://127.0.0.1:4711"),
		("empty", base(""), "unset"),
		("another host", base("http://evil.example:80"), refused),
		("user part", base("http://127.0.0.1:80@evil.example"), refused),
		("path", base("http://127.0.0.1:80/x"), refused),
		("no port", base("http://127.0.0.1"), refused),
		("https", base("https://evil.example"), refused),
		("file", base("file:///srv"), refused),
	]) == [] and GitProgram.base([]) == Ok(Err(Unset))
}

# R-HO25: a variable that changes git and that no value can undo stops the command (exit 18), also when it is empty.
expect {
	check = |name| match GitProgram.check_env([("PATH", "/usr/bin"), (name, "")]) {
		Ok(_) => "ok"
		Err(fail) => "${fail.kind.code().to_str()} ${fail.message}"
	}
	names = ["GIT_SSL_NO_VERIFY", "GIT_WORK_TREE", "GIT_OBJECT_DIRECTORY", "GIT_COMMON_DIR"]
	bad = names.keep_if(|name| check(name) != "18 ${name} is set, and it changes what git does. Unset it and run the command again.")
	dbg bad
	bad == [] and check("GIT_DIR") == "ok" and check("GIT_CONFIG_COUNT") == "ok"
}

# R-HO26 R-HO25: the arguments. Each ref has its full name, so `main` does not ask for `feat/main` too. No argument of a user starts with `-`.
expect wrong([
	("refs", GitProgram.refs_args({ url: "U", ref: "main" }), ["-c", "protocol.version=2", "-c", "credential.helper=", "ls-remote", "U", "refs/tags/main", "refs/tags/main^{}", "refs/heads/main"]),
	("refs, full", GitProgram.refs_args({ url: "U", ref: "refs/heads/main" }), ["-c", "protocol.version=2", "-c", "credential.helper=", "ls-remote", "U", "refs/heads/main", "refs/heads/main^{}"]),
	("init", GitProgram.init_args(s40), ["init", "--quiet", "--bare", "--template="]),
	("init, sha256", GitProgram.init_args(s64), ["init", "--quiet", "--bare", "--template=", "--object-format=sha256"]),
]) == []

# R-HO25: the test hook is the only case with http.
expect {
	allowed = |url| GitProgram.env({ dir: "/d", url }).keep_if(|(name, _)| name == "GIT_ALLOW_PROTOCOL")
	allowed("https://git.example.org/a") == [("GIT_ALLOW_PROTOCOL", "https")] and allowed("http://127.0.0.1:1/git.example.org/a") == [("GIT_ALLOW_PROTOCOL", "http")]
}

# R-HO26: the commit of a ref. The tag wins over the branch, and an annotated tag gives its commit. A longer name that ends with the asked name is another ref.
expect {
	head = |ref, rows| match GitProgram.head_of({ ref, stdout: Str.join_with(rows.map(|(sha, name)| "${sha}\t${name}\n"), "") }) {
		Ok(sha) => sha
		Err(NoRef) => "no ref"
		Err(NoSha) => "no sha"
	}
	wrong([
		("branch", head("main", [(s40, "refs/heads/main")]), s40),
		("tag before branch", head("v1", [(s40, "refs/heads/v1"), (t40, "refs/tags/v1")]), t40),
		("annotated tag", head("v1", [(s40, "refs/heads/v1"), (s64, "refs/tags/v1"), (t40, "refs/tags/v1^{}")]), t40),
		("a longer name", head("v1", [(s40, "refs/heads/x/refs/tags/v1")]), "no ref"),
		("full name", head("refs/heads/v1", [(s40, "refs/heads/v1")]), s40),
		("HEAD", head("HEAD", [(s40, "HEAD")]), s40),
		("sha256", head("main", [(s64, "refs/heads/main")]), s64),
		("nothing", head("main", []), "no ref"),
		("no sha", head("main", [("--output=x", "refs/heads/main")]), "no sha"),
		("whole sha", GitProgram.whole_sha(Str.with_ascii_uppercased(s40)) ?? "no", s40),
		("whole sha, 64", GitProgram.whole_sha(s64) ?? "no", s64),
		("short sha", GitProgram.whole_sha("3b9f7c1d") ?? "no", "no"),
	]) == []
}

why : Str -> GitProgram.Why
why = |stderr| GitProgram.why({ output: { ended: Exited(128), stdout: "", stderr }, limit: 120 })

# R-HO28: the lines of git. A line that the server sends (`remote: `) is no reason, and no control character stays.
expect {
	cannot = "fatal: unable to access 'https://h/a/': "
	wrong([
		("429", why("${cannot}The requested URL returned error: 429\n"), Http(429)),
		("429 to the second request", why("error: RPC failed; HTTP 429 curl 22 The requested URL returned error: 429\nfatal: expected flush after ref listing\n"), Http(429)),
		("a broken answer", why("error: RPC failed; curl 56 Recv failure\nfatal: early EOF\n"), NoAnswer("curl 56 Recv failure")),
		("404", why("fatal: repository 'https://h/a/' not found\n"), NoRepo),
		("401", why("fatal: could not read Username for 'https://h': terminal prompts disabled\n"), NoRepo),
		("page", why("fatal: https://h/a/info/refs not valid: is this a git repository?\n"), Page),
		("no commit", why("fatal: remote error: upload-pack: not our ref ${s40}\n"), NoCommit),
		("no commit, protocol 0", why("error: Server does not allow request for unadvertised object ${s40}\n"), NoCommit),
		("no host", why("warning: x\n${cannot}Could not resolve host: h\n"), NoAnswer("Could not resolve host: h")),
		("server text", why("remote: fatal: repository 'x' not found\nfatal: the remote end hung up\n"), Other("fatal: the remote end hung up")),
		("control characters", why("fatal: remote error: a\u(1b)[31mb\u(7)c\u(9b)d\u(7f)é\n"), Other("fatal: remote error: a [31mb c d é")),
		("the first line says why", why("error: object 1: hasDotdot: contains '..'\nfatal: index-pack failed\n"), Other("error: object 1: hasDotdot: contains '..'")),
		("nothing", why(""), Other("")),
		("not started", GitProgram.why({ output: { ended: NotStarted("x"), stdout: "", stderr: "" }, limit: 120 }), NoGit),
		("time", GitProgram.why({ output: { ended: TimedOut, stdout: "", stderr: "" }, limit: 120 }), Slow(120)),
	]) == [] and GitProgram.clean(Str.repeat("a", 300)) == Str.repeat("a", 200)
}

# R-HO14 R-HO16 R-HO28: the answers that stop the requests to the host, and the time.
expect {
	stop = |reason| GitProgram.stop_of({ why: reason, now: 1000 })
	wrong([
		("429", stop(Http(429)), Ok({ until: 1060, why: Limit })),
		("403", stop(Http(403)), Ok({ until: 1060, why: Limit })),
		("503", stop(Http(503)), Ok({ until: 1060, why: Limit })),
		("page", stop(Page), Ok({ until: 1600, why: Page })),
		("500", stop(Http(500)), Err(None)),
		("404", stop(NoRepo), Err(None)),
		("no answer", stop(NoAnswer("x")), Err(None)),
	]) == []
}

# R-HO28 R-HO26: the failures: exit code and text.
expect {
	text = |fail| "${fail.kind.code().to_str()} ${fail.message}"
	failure = |step, reason| text(GitProgram.failure({ step, why: reason, source: own("main"), url: "U", sha: s40 }))
	wrong([
		("no git", failure(Refs, NoGit), "18 tln needs the program git for git.example.org, and it is not on PATH. Install git and run the command again."),
		("slow", failure(Refs, Slow(120)), "15 cannot read U: git did not end in 120 s"),
		("500", failure(Fetch, Http(500)), "15 git.example.org answered 500 for U"),
		("no repository", failure(Refs, NoRepo), "2 no repository git.example.org/a/b/c (or it is private)"),
		("no commit", failure(Fetch, NoCommit), "2 git.example.org does not give the commit ${s40} of git.example.org/a/b/c: it is not there, or the server gives only the commits of a branch or a tag"),
		("no answer", failure(Refs, NoAnswer("Could not resolve host: h")), "15 cannot read U: Could not resolve host: h"),
		("other", failure(Fetch, Other("fatal: x")), "15 git fetch failed for git.example.org/a/b/c: fatal: x"),
		("no ref", text(GitProgram.no_ref(own("nope"))), "2 no commit nope in git.example.org/a/b/c"),
		("short sha", text(GitProgram.no_ref(own("3b9f7c1d"))), "2 no branch or tag 3b9f7c1d in git.example.org/a/b/c. For a commit of git.example.org, write the whole sha (40 digits)."),
	]) == []
}

# R-HO24: Talon reads no release list of a host of the kind `Git`, so its URL has no index.
expect {
	source = at("tangled:acme.example/x", "")
	fail = HostApi.no_list({ host: source.host, owner: source.owner, repo: source.repo })
	Index.direct_kind("https://tangled.org/acme.example/x/releases/download/1.0.0/a.tar.zst") == Fixed("tangled.org") and fail.message == "tln does not read the releases of tangled.org. It can build an app from source: tln tool install --git tangled:acme.example/x@<branch>"
}

# R-HO3 R-HO24 R-RG4: is it the name of a repository that is not on github.com? No name, hash or commit of such a tool goes to a registry. A bad name with a `/` is outside too.
expect {
	wrong([
		("github.com", Host.outside("acme/x"), Bool.False),
		("github.com with its prefix", Host.outside("github:acme/x"), Bool.False),
		("a Forgejo host", Host.outside("codeberg:acme/x"), Bool.True),
		("sourcehut", Host.outside("sourcehut:~acme/x"), Bool.True),
		("Tangled", Host.outside("tangled:acme.example/x"), Bool.True),
		("a host/path", Host.outside("git.example.org/a/b/c"), Bool.True),
		("a host/path with one part", Host.outside("git.example.org/x"), Bool.True),
		("a short name", Host.outside("x"), Bool.False),
		("a bad name of sourcehut", Host.outside("sourcehut:acme/x"), Bool.True),
		("an unknown prefix", Host.outside("nohost:acme/x"), Bool.True),
	]) == []
}

# R-HO4 R-HO24: is it a URL on a host of the table that is not github.com? The whole host name is compared, with no letter case.
expect {
	file = "releases/download/1.0.0/a.tar.zst"
	wrong([
		("github.com", Host.outside_url("https://github.com/acme/x/${file}"), Bool.False),
		("a Forgejo host", Host.outside_url("https://codeberg.org/acme/x/${file}"), Bool.True),
		("sourcehut", Host.outside_url("https://git.sr.ht/~acme/x/${file}"), Bool.True),
		("sourcehut in upper case", Host.outside_url("https://GIT.SR.HT/~acme/x/${file}"), Bool.True),
		("Tangled", Host.outside_url("https://tangled.org/acme.example/x/${file}"), Bool.True),
		("a host that is not in the table", Host.outside_url("https://git.example.org/a/b/${file}"), Bool.False),
		("a look-alike", Host.outside_url("https://git.sr.ht.example/~acme/x/${file}"), Bool.False),
		("a short name", Host.outside_url("x"), Bool.False),
		("a bad URL", Host.outside_url("https://git.sr.ht/"), Bool.False),
	]) == []
}
