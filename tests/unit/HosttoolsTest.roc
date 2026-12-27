import lib.AppName
import lib.Host
import lib.Index
import lib.ToolBinCheck
import lib.ToolInstall
import lib.ToolsJson

HosttoolsTest :: [].{}

# Slice 353e (docs/slices/353e-tools-from-hosts.md, Design Q762): tools (apps with releases) of codeberg.org, git.pub.solar and codefloe.com. All pure.
# The texts are proposals (TW24). `Q762-<n>` names the question of that file that a row depends on. A comment `GUARD` marks an `expect` that is green before the code step.

h1 = "7vqcxRy8v7AeYcCSstUq6Pjx8PuvoVvxdmhXvUYjTa21"

h2 = "EUQ59oYxaBxvFpFSYhbkNUcMgDyiuG8TvXSTXttvA9jc"

h3 = "ETX49rRcEPgWszPhqs7vdTKdSKuJuCJHiWWzw8BF5QMt"

# The rows that are not as expected: (label, expected, got).
wrong = |rows| rows.keep_if(|(_, got, want)| got != want).map(|(label, got, want)| (label, want, got))

codeberg = match Host.of_name("codeberg:acme/foo") {
	Ok(got) => got.host
	Err(_) => crash "no host"
}

# One asset: (the file, the start of its URL, its type).
asset = |(file, root, kind)| "{\"id\":7,\"name\":\"${file}\",\"size\":100,\"browser_download_url\":\"${root}/${file}\",\"type\":\"${kind}\"}"

release = |tag, assets| "{\"id\":1,\"tag_name\":\"${tag}\",\"draft\":false,\"prerelease\":false,\"published_at\":\"2026-09-20T00:23:19+02:00\",\"assets\":[${Str.join_with(assets.map(asset), ",")}]}"

own = |tag| "https://codeberg.org/acme/foo/releases/download/${tag}"

# A bare file in 1.0.0, a file `foo-<hash>` in 1.1.0, and in 1.2.0 a link to another place.
page = "[${Str.join_with([release("1.2.0", [("foo-${h3}.tar.zst", "https://example.org/dl", "external")]), release("1.1.0", [("foo-${h2}.tar.zst", own("1.1.0"), "attachment")]), release("1.0.0", [("${h1}.tar.zst", own("1.0.0"), "attachment")])], ",")}]"

view = |r| match r {
	Ok(found) => Ok({ list: found.list.map(|c| (c.ident.version, c.url)), warnings: found.warnings.len() })
	Err(_) => Err(Bad)
}

# R-T10 R-HO4 R-HO5: the candidates of a tool of codeberg.org have URLs of that host. The derived name with the prefix of the host takes the file with the real prefix and the bare file. A link is no candidate (1 warning).
expect {
	list = |name| view(Index.tool_candidates({ host: codeberg, owner: "acme", repo: "foo", pages: [page], known: [], name }))
	both = Ok({ list: [("1.1.0", "${own("1.1.0")}/foo-${h2}.tar.zst"), ("1.0.0", "${own("1.0.0")}/${h1}.tar.zst")], warnings: 1 })
	wrong([
		("the repository", list("codeberg:acme/foo"), both),
		("the derived name", list("codeberg:acme/foo/foo"), both),
	]) == []
}

# GUARD. R-T10 (slice 353e): with no `host` the function reads a list of github.com, as before the slice.
expect {
	text = "[${release("1.0.0", [("${h1}.tar.zst", "https://github.com/acme/foo/releases/download/1.0.0", "attachment")])}]"
	view(Index.tool_candidates({ owner: "acme", repo: "foo", pages: [text], known: [], name: "acme/foo/foo" })) == Ok({ list: [("1.0.0", "https://github.com/acme/foo/releases/download/1.0.0/${h1}.tar.zst")], warnings: 0 })
}

# R-C12 R-HO3 (Q762-9): a pattern of `min-release-age-exclude` names a repository. The derived name of an app of a Forgejo host is compared as its repository, as for github.com.
expect wrong([
	("codeberg", AppName.repo_of("codeberg:acme/foo/foo"), "codeberg:acme/foo"),
	("pubsolar", AppName.repo_of("pubsolar:acme/foo/foo"), "pubsolar:acme/foo"),
	("another app", AppName.repo_of("codeberg:acme/foo/bar"), "codeberg:acme/foo/bar"),
	("the repository", AppName.repo_of("codeberg:acme/foo"), "codeberg:acme/foo"),
	("github", AppName.repo_of("acme/foo/foo"), "acme/foo"),
]) == []

# GUARD. R-T24 R-TF2 (Q762-10): the name that `tool update` reads for an installed tool of a Forgejo host with a bare file is the derived name with the prefix of the host. A name of github.com stays with no prefix.
expect wrong([
	("bare", AppName.update_name({ name: "codeberg:acme/foo", url: "${own("1.0.0")}/${h1}.tar.zst" }), "codeberg:acme/foo/foo"),
	("prefix", AppName.update_name({ name: "codeberg:acme/foo", url: "${own("1.1.0")}/foo-${h2}.tar.zst" }), "codeberg:acme/foo"),
	("github", AppName.update_name({ name: "acme/foo", url: "https://github.com/acme/foo/releases/download/1.0.0/${h1}.tar.zst" }), "acme/foo/foo"),
]) == []

# R-T10 R-EC1 (Q762-5, Q764-6): the failure when a Forgejo host has no build: the `--git` command with the prefix of the host (slice 353g), no default branch. The name of an app of a release (`owner/repo/<app>`) is no source: the command has the repository.
expect {
	text = |name, newest, branch| {
		fail = ToolInstall.no_candidate({ name, newest, branch })
		(fail.kind == Usage, fail.message)
	}
	wrong([
		("only a package", text("codeberg:acme/foo", Ok("1.0.0"), Err(None)), (Bool.True, "codeberg:acme/foo has no release with an app bundle. tln does not build from source by itself. Run: tln tool install --git codeberg:acme/foo@1.0.0")),
		("no release", text("pubsolar:acme/foo", Err(None), Err(None)), (Bool.True, "pubsolar:acme/foo has no release with a package. tln does not build from source by itself. Run: tln tool install --git pubsolar:acme/foo@<branch>")),
		("an app of a release", text("codeberg:acme/foo/bar", Ok("1.0.0"), Err(None)), (Bool.True, "codeberg:acme/foo/bar has no release with an app bundle. tln does not build from source by itself. Run: tln tool install --git codeberg:acme/foo@1.0.0")),
		("github", text("acme/foo", Ok("1.0.0"), Err(None)), (Bool.True, "acme/foo has no release with an app bundle. tln does not build from source by itself. Run: tln tool install --git acme/foo@1.0.0")),
	]) == []
}

# GUARD. R-T28 R-HO3 (Q762-4): `acme/foo` of 2 hosts are 2 tools: the key of the one is taken for the other, and with another key it is free.
expect {
	text = "{\"format\":1,\"tools\":{\"foo\":{\"name\":\"codeberg:acme/foo\",\"source\":{\"kind\":\"release\",\"version\":\"1.0.0\",\"url\":\"${own("1.0.0")}/${h1}.tar.zst\"},\"build\":{\"hashes\":[],\"nightly\":\"nightly-2026-10-14-38a3029\",\"target\":\"x64musl\"},\"sha256\":\"00\",\"libs\":[],\"installed_at\":\"2026-09-01T00:00:00Z\"}}}"
	entries = match ToolsJson.read({ path: "/h/tools.json", text: Ok(text) }) {
		Ok(found) => found
		Err(_) => []
	}
	clash = |key, name| match ToolsJson.clash({ entries, key, name }) {
		Same(_) => "same"
		Taken(_) => "taken"
		Elsewhere(_) => "elsewhere"
		Free => "free"
	}
	wrong([
		("the same", clash("foo", "codeberg:acme/foo/foo"), "same"),
		("pubsolar", clash("foo", "pubsolar:acme/foo"), "taken"),
		("github", clash("foo", "acme/foo"), "taken"),
		("another key", clash("foo2", "acme/foo"), "free"),
		("elsewhere", clash("foo2", "codeberg:acme/foo"), "elsewhere"),
	]) == []
}

# GUARD. R-PT20 R-HO3: no attestation is looked for when the file is not on github.com.
expect ToolBinCheck.source("${own("1.0.0")}/${h1}.tar.zst").is_err()
