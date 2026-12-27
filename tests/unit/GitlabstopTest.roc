import lib.Args
import lib.Github
import lib.GitRef
import lib.Host
import lib.HostApi
import lib.ToolGit

GitlabstopTest :: [].{}

# Slice 353j1 (docs/slices/353j-gitlab.md, section 14): 3 stops of gitlab.com that the mutants of the code step found with no test. All pure.
# The texts are proposals of that slice file (TW24, T3).

url = "https://gitlab.com/api/v4/projects/acme%2Fx/releases?per_page=100"

# The answer to page 1 of gitlab.com whose `Link` names `next`: `next <url>`, `foreign <url>` or `status <n>`.
page : Str -> Str
page = |next| {
	base = Host.api_host_of_url(url).map_ok(|h| h.api) ?? "no host"
	answer = { status: 200, headers: [("Link", "<${next}>; rel=\"next\"")], body: "[]" }
	match Github.page_answer({ base, files: { body: "/i/1.json", meta: "/i/1.meta" }, cached: Err(Missing), etag: Err(None), answer }) {
		Ok({ next: Ok(there), .. }) => "next ${there}"
		Ok(_) => "no next"
		Err(Foreign(there)) => "foreign ${there}"
		Err(Status(n)) => "status ${n.to_str()}"
	}
}

# R-HO9 R-HO34 R-HO31: the token goes to `https://gitlab.com/api/v4` and the paths below it only, so a next page elsewhere on gitlab.com is foreign too. The host alone, and the start of the text with no `/`, do not decide.
expect {
	good = "https://gitlab.com/api/v4/projects/acme%2Fx/releases?page=2&per_page=100"
	foreign = [
		"https://gitlab.com/x",
		"https://gitlab.com/",
		"https://gitlab.com",
		"https://gitlab.com/api/v4evil/projects/acme%2Fx/releases?page=2&per_page=100",
		"https://gitlab.com/api/v41/projects/acme%2Fx/releases?page=2&per_page=100",
		"https://gitlab.com/api/v3/projects/acme%2Fx/releases?page=2&per_page=100",
		"https://gitlab.com/api/graphql",
		"https://gitlab.com/x?u=https://gitlab.com/api/v4/",
		"http://gitlab.com/api/v4/projects/acme%2Fx/releases?page=2&per_page=100",
		"https://gitlab.com:8443/api/v4/projects/acme%2Fx/releases?page=2&per_page=100",
	]
	bad = foreign.keep_if(|next| page(next) != "foreign ${next}")
	dbg bad
	bad == [] and page(good) == "next ${good}"
}

# R-HO31 R-HO9 (T4): the text for a next page on gitlab.com outside the API.
expect {
	fail = Github.foreign_next({ who: "gitlab.com", base: "https://gitlab.com/api/v4", next: "https://gitlab.com/x", url })
	fail.message == "gitlab.com gave a next page outside https://gitlab.com/api/v4 (host gitlab.com) for ${url}" and fail.kind == Network
}

# R-HO30 (T3, Q767-5): the 404 text has the form with `/-/` only when the typed name has no shown part. `name` is the project that was asked for, `typed` the name of the person or of the file (empty: not known).
expect {
	rows = [
		("a project of 3 parts", "gitlab:a/b/c", "gitlab:a/b/c", "no repository gitlab:a/b/c (or it is private). For the package c of gitlab:a/b, write gitlab:a/b/-/c"),
		("not known", "gitlab:a/b/c", "", "no repository gitlab:a/b/c (or it is private). For the package c of gitlab:a/b, write gitlab:a/b/-/c"),
		("a shown part", "gitlab:a/b/c", "gitlab:a/b/c/-/x", "no repository gitlab:a/b/c (or it is private)"),
		("a shown part, 4 parts", "gitlab:a/b/c/d", "gitlab:a/b/c/d/-/x", "no repository gitlab:a/b/c/d (or it is private)"),
		("2 parts", "gitlab:a/b", "gitlab:a/b", "no repository gitlab:a/b (or it is private)"),
		("2 parts and a shown part", "gitlab:a/b", "gitlab:a/b/-/x", "no repository gitlab:a/b (or it is private)"),
		("a Forgejo host with a shown part", "codeberg:a/b", "codeberg:a/b/x", "no repository codeberg:a/b (or it is private)"),
	]
	fails = rows.map(|(label, name, typed, want)| (label, want, HostApi.no_repo({ name, typed })))
	bad = fails.keep_if(|(_, want, got)| got.message != want or got.kind != Usage).map(|(label, want, got)| (label, want, got.message))
	dbg bad
	bad == []
}

# The source of `roc install <operand>`.
roc : Str -> Str
roc = |operand| match Args.parse(["roc", "install", operand]) {
	Ok(args) => match GitRef.read({ args, bare_sha: Bool.True }) {
		Ok(Ok(s)) => "source ${s.host.host} ${s.owner}/${s.repo} ${s.ref}"
		Ok(Err(NotGit)) => "not git"
		Err(fail) => fail.message
	}
	Err(_) => "bad line"
}

# The source of `tool install <operand>`.
tool : Str -> Str
tool = |operand| match Args.parse(["tool", "install", operand]) {
	Ok(args) => match ToolGit.read(args) {
		Ok(Ok({ source, .. })) => "source ${source.host.host} ${source.owner}/${source.repo} ${source.ref}"
		Ok(Err(NotGit)) => "not git"
		Err(fail) => fail.message
	}
	Err(_) => "bad line"
}

# R-HO30 R-R11 R-T23 R-SL10: a sha of a project of gitlab.com with no `--git` is a git source, as for each other host (slice 353j2; in 353j1 it was a usage failure). `not git` sends the operand to the list of the registry.
expect {
	sha = "3b9f7c1d5e8a2f4b6c0d9e1a7f3b5c8d2e4f6a1b"
	rows = [("gitlab:acme/roc@${sha}", "gitlab.com acme/roc ${sha}"), ("gitlab:acme/tools/roc@${sha}", "gitlab.com acme/tools/roc ${sha}"), ("gitlab:acme/roc@3b9f7c1d", "gitlab.com acme/roc 3b9f7c1d"), ("codeberg:acme/roc@${sha}", "codeberg.org acme/roc ${sha}")]
	bad = rows.map(|(n, want)| (n, "source ${want}", roc(n), tool(n))).keep_if(|(_, want, r, t)| r != want or t != want)
	dbg bad
	bad == []
}
