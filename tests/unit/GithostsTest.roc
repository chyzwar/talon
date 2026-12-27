import lib.Args
import lib.GitBuild
import lib.GitRef
import lib.Host
import lib.Manage
import lib.ToolGit
import lib.ToolUpdate

GithostsTest :: [].{}

# Slice 353g (docs/slices/353g-git-on-hosts.md): a git source on codeberg.org, git.pub.solar and codefloe.com. The expected values are the text of the slice file, not the code. A wrong row prints with `dbg`.
# The form of a commit answer is that of the saved answer of codeberg.org (`GET /repos/<owner>/<repo>/commits?sha=main&limit=1&stat=false&verification=false&files=false`). The shas are made up.

s40 : Str
s40 = "3b9f7c1d5e8a2f4b6c0d9e1a7f3b5c8d2e4f6a1b"

s64 : Str
s64 = "3b9f7c1d5e8a2f4b6c0d9e1a7f3b5c8d2e4f6a1b00112233445566778899aabb"

codeberg : Host
codeberg = Host.of_name("codeberg:a/b").map_ok(|got| got.host) ?? Host.github

pubsolar : Host
pubsolar = Host.of_name("pubsolar:a/b").map_ok(|got| got.host) ?? Host.github

cb : Str -> GitRef.Source
cb = |ref| { host: codeberg, owner: "acme", repo: "roc", ref }

gh : Str -> GitRef.Source
gh = |ref| { host: Host.github, owner: "acme", repo: "roc", ref }

wrong : List((Str, a, a)) -> List(Str) where [a.is_eq : a, a -> Bool]
wrong = |rows| {
	bad = rows.keep_if(|(_, got, want)| got != want)
	dbg bad
	bad.map(|(name, _, _)| name)
}

show : GitRef.Source -> Str
show = |source| "${source.host.host} ${source.owner} ${source.repo} ${source.ref}"

# The source of a line of `tool install`.
tool : List(Str) -> Str
tool = |words| match Args.parse(["tool", "install"].concat(words)) {
	Ok(args) => match ToolGit.read(args) {
		Ok(Ok(plan)) => show(plan.source)
		Ok(Err(NotGit)) => "not git"
		Err(fail) => fail.message
	}
	Err(_) => "bad line"
}

# The source of a line of `roc install`.
roc : List(Str) -> Str
roc = |words| match Args.parse(["roc", "install"].concat(words)) {
	Ok(args) => match GitRef.read({ args, bare_sha: Bool.True }) {
		Ok(Ok(source)) => show(source)
		Ok(Err(NotGit)) => "not git"
		Err(fail) => fail.message
	}
	Err(_) => "bad line"
}

# R-T23 R-R3 R-R11 R-R14 R-SL10 R-SL13 R-HO1 R-HO3 R-HO21: what the user types. The host comes from the prefix, a sha of 7 to 64 digits needs no `--git`, and no text drops the prefix.
expect wrong([
	("tool ref", tool(["--git", "codeberg:acme/app@feat/ui"]), "codeberg.org acme app feat/ui"),
	("tool sha", tool(["pubsolar:acme/app@dd03c09e"]), "git.pub.solar acme app dd03c09e"),
	("tool sha 64", tool(["codeberg:acme/app@${s64}"]), "codeberg.org acme app ${s64}"),
	("tool version", tool(["codeberg:acme/app@1.2.0"]), "not git"),
	("roc ref", roc(["--git", "codefloe:acme/roc@main"]), "codefloe.com acme roc main"),
	("roc sha", roc(["codeberg:acme/roc@dd03c09e"]), "codeberg.org acme roc dd03c09e"),
	("tool no ref", tool(["--git", "codeberg:acme/app"]), "'codeberg:acme/app' has no ref: use codeberg:acme/app@ref"),
	("roc no ref", roc(["--git", "codeberg:acme/roc"]), "'codeberg:acme/roc' has no ref: use codeberg:acme/roc@ref"),
	("tool page", tool(["--git", "https://codeberg.org/acme/app.git@main"]), "'https://codeberg.org/acme/app.git' is not a package name. Write codeberg:acme/app."),
	("roc page", roc(["--git", "https://git.pub.solar/acme/roc@main"]), "'https://git.pub.solar/acme/roc' is not a package name. Write pubsolar:acme/roc."),
	("roc host", roc(["--git", "codeberg.org/acme/roc@main"]), "'codeberg.org/acme/roc' is not a package name. Write codeberg:acme/roc."),
	("a longer URL is no page", tool(["--git", "https://codeberg.org/acme/app/releases@main"]), "'https://codeberg.org/acme/app/releases' is not a package name: use a short name, owner/repo or host/path"),
	("an app of a release", tool(["--git", "codeberg:acme/app/app@main"]), "--git takes a repository as codeberg:owner/repo, not 'codeberg:acme/app/app'"),
]) == []

# R-R1 R-R3 R-R7 R-HO12 R-HO21 R-HO22 R-SE12: the texts, the 2 requests and the id of a source on a host. `api` is the base of the GitHub API: a host does not use it. Each character of the ref that has a meaning in a URL is encoded.
expect {
	api = "http://127.0.0.1:9/api"
	commit = |ref| GitRef.commit_url({ api, source: cb(ref) })
	base = "https://codeberg.org/api/v1/repos/acme/roc"
	rest = "&limit=1&stat=false&verification=false&files=false"
	wrong([
		("branch", commit("main"), "${base}/commits?sha=main${rest}"),
		("slash", commit("feat/ui"), "${base}/commits?sha=feat%2Fui${rest}"),
		("characters", commit("a#b&c=d%e+f"), "${base}/commits?sha=a%23b%26c%3Dd%25e%2Bf${rest}"),
		("archive", GitRef.archive_url({ api, source: cb("main"), sha: s64 }), "${base}/archive/${s64}.tar.gz"),
		("page", GitRef.repo_url(cb("main")), "https://codeberg.org/acme/roc"),
		("name", GitRef.name_text(cb("main")), "codeberg:acme/roc@main"),
		("id", GitRef.build_id({ source: cb("main"), sha: s64 }), "git-codeberg-3b9f7c1d"),
		("id of another host", GitRef.build_id({ source: { ..cb("main"), host: pubsolar }, sha: s40 }), "git-pubsolar-3b9f7c1d"),
	]) == []
}

# GUARD. R-R1 R-R3 R-R7 R-HO3: the same for github.com: nothing changes.
expect {
	api = "https://api.github.com"
	wrong([
		("commit", GitRef.commit_url({ api, source: gh("feat/ui") }), "https://api.github.com/repos/acme/roc/commits/feat/ui"),
		("archive", GitRef.archive_url({ api, source: gh("main"), sha: s40 }), "https://api.github.com/repos/acme/roc/tarball/${s40}"),
		("page", GitRef.repo_url(gh("main")), "https://github.com/acme/roc"),
		("name", GitRef.name_text(gh("main")), "acme/roc@main"),
		("id", GitRef.build_id({ source: gh("main"), sha: s40 }), "git-3b9f7c1d"),
	]) == []
}

# R-R3 R-SE12 R-HO21: the answer of a host to the commit request. The commit is the first item, with 40 or 64 lower case hex digits. A typed whole sha must be the answer. No other answer is a commit.
expect {
	item = |sha| "{\"url\":\"u\",\"sha\":\"${sha}\",\"commit\":{\"tree\":{\"sha\":\"${Str.repeat("9", 40)}\"}},\"parents\":[{\"sha\":\"${Str.repeat("1", 40)}\"}]}"
	read = |ref, status, body| match GitRef.commit_of({ source: cb(ref), url: "U", now: 0, status, headers: [], body }) {
		Ok(sha) => sha
		Err(fail) => "${if (fail.kind == Usage) "2" else if (fail.kind == Network) "15" else "?"} ${fail.message}"
	}
	none = |ref| "15 codeberg.org gave no commit sha for codeberg:acme/roc@${ref} at U"
	wrong([
		("40 digits", read("main", 200, "[${item(s40)}]"), s40),
		("64 digits", read("main", 200, "[${item(s64)}]"), s64),
		("the first item", read("main", 200, "[${item(s40)},${item(s64)}]"), s40),
		("the whole sha", read(s64, 200, "[${item(s64)}]"), s64),
		("the whole sha, typed in upper case", read(Str.with_ascii_uppercased(s40), 200, "[${item(s40)}]"), s40),
		("a short sha", read("3b9f7c1", 200, "[${item(s40)}]"), s40),
		("a tag of digits", read("20261015", 200, "[${item(s40)}]"), s40),
		("another commit", read(s40, 200, "[${item(s64)}]"), none(s40)),
		("empty list", read("main", 200, "[]"), none("main")),
		("41 digits", read("main", 200, "[${item("${s40}a")}]"), none("main")),
		("upper case", read("main", 200, "[${item(Str.repeat("A", 40))}]"), none("main")),
		("the text of github.com", read("main", 200, s40), none("main")),
		("404", read("x/y", 404, "{}"), "2 no commit x/y in codeberg:acme/roc"),
		("409, an empty repository", read("main", 409, "{}"), "2 no commit main in codeberg:acme/roc"),
		("422", read("main", 422, "{}"), "2 no commit main in codeberg:acme/roc"),
		("500", read("main", 500, "{}"), "15 codeberg.org answered 500 for U"),
	]) == []
}

# R-R5 R-R6 R-R15 R-HO3: the build that `roc default --git` finds, and the SOURCE of `roc list`. The same `owner/repo@ref` of 2 hosts are 2 sources. A typed sha has at most 64 digits.
expect {
	row = |id, url, sha, at| { id, text: Ok("{\"format\":1,\"id\":\"${id}\",\"repo\":\"${url}\",\"sha\":\"${sha}\",\"ref\":\"main\",\"installed_at\":\"${at}\"}\n") }
	rows = [
		row("git-3b9f7c1d", "https://github.com/acme/roc", s40, "2026-10-20T00:00:00Z"),
		row("git-codeberg-3b9f7c1d", "https://codeberg.org/acme/roc", s64, "2026-10-10T00:00:00Z"),
	]
	pick = |source| GitBuild.newest({ source, rows }) ?? "none"
	line = |repo| {
		got = Manage.ls_report({
			rows: [{ id: "git-x-3b9f7c1d", kind: Git, installed_at: Err(Unknown), last_use: Err(Unknown), is_default: Bool.True }],
			origins: [{ id: "git-x-3b9f7c1d", repo, ref: "main" }],
			default: Ok("git-x-3b9f7c1d"),
		})
		(got.stdout.last() ?? "").trim_end().split_on(" ").last() ?? ""
	}
	wrong([
		("codeberg", pick(cb("main")), "git-codeberg-3b9f7c1d"),
		("github", pick(gh("main")), "git-3b9f7c1d"),
		("64 digits", pick(cb(s64)), "git-codeberg-3b9f7c1d"),
		("8 digits", pick(cb("3b9f7c1d")), "git-codeberg-3b9f7c1d"),
		("no build of the host", pick({ ..cb("main"), host: pubsolar }), "none"),
		("list", line("https://codeberg.org/acme/roc"), "codeberg:acme/roc@main"),
		("list, github", line("https://github.com/acme/roc"), "acme/roc@main"),
		("list, no host of the table", line("https://codeberg.org.evil.example/acme/roc"), "https://codeberg.org.evil.example/acme/roc@main"),
	]) == []
}

# R-T7 R-T24 R-HO2 R-HO3: the archive of a git tool in `tools.json`. The host comes from the name, and a name with no prefix (a file of an older tln) is on github.com.
expect {
	entry = |name| {
		key: "app",
		name,
		source: Git({ commit: s64, ref: "main" }),
		path: Err(None),
		hashes: [],
		nightly: "nightly-2026-10-14-38a3029",
		target: "x64musl",
		sha256: "00",
		libs: [],
		installed_at: "2026-09-01T00:00:00Z",
	}
	read = |name| match ToolUpdate.origin(entry(name)) {
		Ok(Archive(arc)) => "${arc.host.host} ${arc.owner} ${arc.repo} ${arc.commit}"
		Ok(Bundle(_)) => "bundle"
		Err(fail) => fail.message
	}
	wrong([
		("codeberg", read("codeberg:acme/app"), "codeberg.org acme app ${s64}"),
		("no prefix", read("acme/app"), "github.com acme app ${s64}"),
		("no repository", read("codeberg:acme/app/x"), "app: the name codeberg:acme/app/x is not owner/repo, so the source archive is not known"),
		("a prefix that tln does not know", read("foo:acme/app"), "app: the name foo:acme/app is not owner/repo, so the source archive is not known"),
	]) == []
}
