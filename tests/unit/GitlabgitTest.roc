import lib.Args
import lib.GitBuild
import lib.GitProgram
import lib.GitRef
import lib.Host
import lib.HostApi
import lib.ToolGit
import lib.ToolInstall
import lib.ToolUpdate

GitlabgitTest :: [].{}

# Slice 353j2 (docs/slices/353j-gitlab.md section 8, Q767-7): a git source on gitlab.com, with the program `git`. The numbers T1 to T10 are the texts of section 10. The shas are made up. A wrong row prints with `dbg`.

s40 : Str
s40 = "3b9f7c1d5e8a2f4b6c0d9e1a7f3b5c8d2e4f6a1b"

at : Str, Str -> GitRef.Source
at = |name, ref| match Host.source_of(name) {
	Ok(got) => { host: got.host, owner: got.owner, repo: got.repo, ref }
	Err(_) => { host: Host.github, owner: "no", repo: "source", ref }
}

wrong : List((Str, a, a)) -> List(Str) where [a.is_eq : a, a -> Bool]
wrong = |rows| {
	bad = rows.keep_if(|(_, got, want)| got != want)
	dbg bad
	bad.map(|(name, _, _)| name)
}

# The source of a line of `tool install`, and the binary name that it gets.
tool : List(Str) -> Str
tool = |words| match Args.parse(["tool", "install"].concat(words)) {
	Ok(args) => match ToolGit.read(args) {
		Ok(Ok(plan)) => "${plan.source.host.host} ${plan.source.owner} ${plan.source.repo} ${plan.source.ref} ${plan.path ?? "-"} ${ToolGit.key({ plan, installed: Err(None) })}"
		Ok(Err(NotGit)) => "not git"
		Err(fail) => "${fail.kind.code().to_str()} ${fail.message}"
	}
	Err(_) => "bad line"
}

# The source of a line of `roc install`.
roc : List(Str) -> Str
roc = |words| match Args.parse(["roc", "install"].concat(words)) {
	Ok(args) => match GitRef.read({ args, bare_sha: Bool.True }) {
		Ok(Ok(source)) => "${source.host.host} ${source.owner} ${source.repo} ${source.ref}"
		Ok(Err(NotGit)) => "not git"
		Err(fail) => "${fail.kind.code().to_str()} ${fail.message}"
	}
	Err(_) => "bad line"
}

# R-HO30 R-HO24 R-T23 R-R3 R-R11 R-SL10: what the user types. The last part of the path is the repository, all parts before it are the owner. A sha needs no `--git`, as for each other host.
expect wrong([
	("tool", tool(["--git", "gitlab:acme/app@main"]), "gitlab.com acme app main - app"),
	("tool, nested", tool(["--git", "gitlab:acme/tools/sub/app@feat/ui"]), "gitlab.com acme/tools/sub app feat/ui - app"),
	("tool, nested, --path", tool(["--git", "gitlab:acme/tools/app@main", "--path", "apps/cli"]), "gitlab.com acme/tools app main apps/cli app"),
	("tool, a sha", tool(["gitlab:acme/tools/app@${s40}"]), "gitlab.com acme/tools app ${s40} - app"),
	("tool, a sha and --path", tool(["gitlab:acme/tools/app@${s40}", "--path", "apps/cli"]), "gitlab.com acme/tools app ${s40} apps/cli app"),
	("tool, 8 digits", tool(["gitlab:acme/app@3b9f7c1d"]), "gitlab.com acme app 3b9f7c1d - app"),
	("roc", roc(["--git", "gitlab:acme/roc@main"]), "gitlab.com acme roc main"),
	("roc, nested", roc(["--git", "gitlab:acme/tools/sub/roc@v1.0"]), "gitlab.com acme/tools/sub roc v1.0"),
	("roc, a sha", roc(["gitlab:acme/tools/roc@${s40}"]), "gitlab.com acme/tools roc ${s40}"),
	("roc, 8 digits", roc(["gitlab:acme/roc@3b9f7c1d"]), "gitlab.com acme roc 3b9f7c1d"),
	("a release is no git source", tool(["gitlab:acme/tools/app@1.0.0"]), "not git"),
	("no version is no git source", tool(["gitlab:acme/tools/app"]), "not git"),
]) == []

# R-HO30 R-HO24 (T8): a name that is no repository, no ref, and a ref that git cannot have: exit 2, before any process.
expect wrong([
	("T8", tool(["--git", "gitlab:acme/tools/-/app@main"]), "2 --git takes a repository as gitlab:group/repo, not 'gitlab:acme/tools/-/app'"),
	("a compiler has no shown part", roc(["--git", "gitlab:acme/tools/sub/-/roc@main"]), "2 'gitlab:acme/tools/sub/-/roc' is not a package name: use a short name, owner/repo or host/path"),
	("a compiler has no shown part, a sha", roc(["gitlab:acme/tools/-/roc@${s40}"]), "2 'gitlab:acme/tools/-/roc' is not a package name: use a short name, owner/repo or host/path"),
	("GUARD: the same for a Forgejo host", roc(["--git", "codeberg:acme/tools/roc@main"]), "2 'codeberg:acme/tools/roc' is not a package name: use a short name, owner/repo or host/path"),
	("the text of a Forgejo host stays", tool(["--git", "codeberg:acme/tools/app@main"]), "2 --git takes a repository as codeberg:owner/repo, not 'codeberg:acme/tools/app'"),
	("no ref", tool(["--git", "gitlab:acme/tools/app"]), "2 'gitlab:acme/tools/app' has no ref: use gitlab:acme/tools/app@ref"),
	("no ref, roc", roc(["--git", "gitlab:acme/roc"]), "2 'gitlab:acme/roc' has no ref: use gitlab:acme/roc@ref"),
	("an option as a ref", roc(["--git", "gitlab:acme/roc@--upload-pack=x"]), "2 '--upload-pack=x' is not the name of a branch or a tag"),
	("an option as a ref of a tool", tool(["--git", "gitlab:acme/tools/app@-x"]), "2 '-x' is not the name of a branch or a tag"),
	("the host in place of the prefix", tool(["--git", "gitlab.com/acme/tools/app@main"]), "2 'gitlab.com/acme/tools/app' is not a package name. Write gitlab:acme/tools/app."),
]) == []

# R-HO22 R-HO24 R-HO27 R-R7 R-T7 R-T24: the URL for git, the names, the id of a compiler, and the source of an installed tool: `name` of `tools.json` gives all groups again.
expect {
	nested = at("gitlab:acme/tools/sub/roc", "main")
	entry = {
		key: "app",
		name: "gitlab:acme/tools/app",
		source: Git({ commit: s40, ref: "main" }),
		path: Err(None),
		hashes: [],
		nightly: "nightly-2026-10-14-38a3029",
		target: "x64musl",
		sha256: "00",
		libs: [],
		installed_at: "2026-09-01T00:00:00Z",
	}
	origin = match ToolUpdate.origin(entry) {
		Ok(Archive(arc)) => "${arc.host.host} ${arc.owner} ${arc.repo}"
		Ok(Bundle(_)) => "bundle"
		Err(fail) => fail.message
	}
	wrong([
		("page", GitRef.repo_url(nested), "https://gitlab.com/acme/tools/sub/roc"),
		("name", GitRef.name_text(nested), "gitlab:acme/tools/sub/roc@main"),
		("id", GitRef.build_id({ source: nested, sha: s40 }), "git-gitlab-3b9f7c1d"),
		("origin", origin, "gitlab.com acme/tools app"),
		("URL of git", GitProgram.url({ base: Err(Unset), source: nested }), "https://gitlab.com/acme/tools/sub/roc"),
		("the test hook", GitProgram.url({ base: Ok("http://127.0.0.1:4711"), source: nested }), "http://127.0.0.1:4711/gitlab.com/acme/tools/sub/roc"),
	]) == []
}

# R-R5 R-R15 R-HO22: `roc default --git` finds the build of the project, not one of another group with the same last part.
expect {
	row = |id, url| { id, text: Ok("{\"format\":1,\"id\":\"${id}\",\"repo\":\"${url}\",\"sha\":\"${s40}\",\"ref\":\"main\",\"installed_at\":\"2026-10-20T00:00:00Z\"}\n") }
	rows = [row("git-gitlab-3b9f7c1d", "https://gitlab.com/acme/tools/roc")]
	pick = |name| GitBuild.newest({ source: at(name, "main"), rows }) ?? "none"
	wrong([
		("the project", pick("gitlab:acme/tools/roc"), "git-gitlab-3b9f7c1d"),
		("the group", pick("gitlab:acme/roc"), "none"),
		("a deeper project", pick("gitlab:acme/tools/roc/roc"), "none"),
	]) == []
}

# R-HO28 R-HO14: what git says about gitlab.com. A URL with no `.git` gives a first line `warning: redirecting to ...` (live read L3): it is not the reason. A private and a missing project have the same answer. A limit stops the host for 60 s.
expect {
	source = at("gitlab:acme/tools/app", "main")
	url = GitRef.repo_url(source)
	why = |lines| GitProgram.why({ output: { ended: Exited(128), stdout: "", stderr: "warning: redirecting to ${url}.git/\n${lines}\n" }, limit: 120 })
	text = |reason| GitProgram.failure({ step: Refs, why: reason, source, url, sha: s40 }).message
	asks = why("fatal: could not read Username for 'https://gitlab.com': terminal prompts disabled")
	limit = why("fatal: unable to access '${url}.git/': The requested URL returned error: 429")
	wrong([
		("private or missing", text(asks), "no repository gitlab:acme/tools/app (or it is private)"),
		("no git", text(NoGit), "tln needs the program git for gitlab.com, and it is not on PATH. Install git and run the command again."),
		("a short sha", GitProgram.no_ref({ ..source, ref: "3b9f7c1d" }).message, "no branch or tag 3b9f7c1d in gitlab:acme/tools/app. For a commit of gitlab.com, write the whole sha (40 digits)."),
	]) == [] and GitProgram.stop_of({ why: asks, now: 100 }) == Err(None) and GitProgram.stop_of({ why: limit, now: 100 }) == Ok({ until: 160, why: Limit })
}

# R-T10 R-T23: `tool install` of a project with no release names a command. With a branch in place of `<branch>` (or with the tag that it names) that command is a git source of the project.
expect {
	rows = [
		("gitlab:acme/app", "gitlab:acme/app"),
		("gitlab:acme/tools/app", "gitlab:acme/tools/app"),
		("gitlab:acme/tools/-/app", "gitlab:acme/tools"),
	]
	bad = rows.keep_if(
		|(name, repo)| {
			none = ToolInstall.no_candidate({ name, newest: Err(None), branch: Err(None) }).message
			tagged = ToolInstall.no_candidate({ name, newest: Ok("v1"), branch: Err(None) }).message
			# The words after `tln tool install`.
			line = |message, ref| message.replace_each("<branch>", ref).split_first("Run: tln tool install ").map_ok(|cut| cut.after.split_on(" ")) ?? []
			ends = |answer, ref| answer.starts_with("gitlab.com ") and answer.ends_with("${Host.source_of(repo).map_ok(|s| s.repo) ?? "?"} ${ref} - ${Host.source_of(repo).map_ok(|s| s.repo) ?? "?"}")
			none != "${name} has no release with a package. tln does not build from source by itself. Run: tln tool install --git ${repo}@<branch>"
				or !ends(tool(line(none, "main")), "main")
				or !ends(tool(line(tagged, "main")), "v1")
		},
	)
	dbg bad
	bad == []
}
