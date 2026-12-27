import lib.Clock
import lib.Host
import lib.HostApi
import lib.Index
import lib.PairOrder
import lib.Roots
import lib.Vars

ForgejoTest :: [].{}

# Slice 353c (docs/slices/353c-forgejo-releases.md): versions of the packages of codeberg.org, git.pub.solar and codefloe.com with `direct`. All pure.
# The texts are proposals (TW24). `Q760-<n>` names the question of that file that a row depends on. A comment `GUARD` marks an `expect` that is green before the code step.

roots = Roots.{ cache: "/c/roc", pkgs: "/c/roc/packages", build: "/c/roc", config: "/c/cfg/talon", data: "/c/data/talon" }

h1 = "7vqcxRy8v7AeYcCSstUq6Pjx8PuvoVvxdmhXvUYjTa21"

h2 = "EUQ59oYxaBxvFpFSYhbkNUcMgDyiuG8TvXSTXttvA9jc"

# The host record of a prefix. An unknown prefix is GitHub, so a wrong prefix in a test shows as a wrong URL.
host = |prefix| Host.of_name("${prefix}:acme/x").map_ok(|got| got.host) ?? Host.github

# The rows that are not as expected: (label, expected, got).
wrong = |rows| rows.keep_if(|(_, got, want)| got != want).map(|(label, got, want)| (label, want, got))

release = |on, repo, tag, file| "https://${on}/acme/${repo}/releases/download/${tag}/${file}"

# R-HO5 R-DI5: the one place that makes the URL of a release file. GitHub and the Forgejo hosts have the same path today.
expect {
	url = |prefix, tag| Host.asset_url({ host: host(prefix), repo: "acme/x", tag, file: "${h1}.tar.zst" })
	bad = wrong([
		("github", url("github", "1.0.0"), "https://github.com/acme/x/releases/download/1.0.0/${h1}.tar.zst"),
		("codeberg", url("codeberg", "v1.0.0"), "https://codeberg.org/acme/x/releases/download/v1.0.0/${h1}.tar.zst"),
		("pubsolar", url("pubsolar", "1.0.0"), "https://git.pub.solar/acme/x/releases/download/1.0.0/${h1}.tar.zst"),
		("codefloe", url("codefloe", "1.0.0"), "https://codefloe.com/acme/x/releases/download/1.0.0/${h1}.tar.zst"),
	])
	dbg bad
	bad == []
}

# R-ID2 R-ID3 R-HO1: the parts of a release URL, the opposite of `asset_url`. The host text is the exact text of the table: a look-alike, another letter case, a port and `http://` are no release of the host.
expect {
	view = |url| match Host.release_of(url) {
		Ok(got) => "${got.host.host} ${got.owner} ${got.repo} ${got.tag} [${got.file}]"
		Err(NoRelease) => "none"
	}
	bad = wrong([
		("github", view("https://github.com/acme/x/releases/download/1.0.0/a.tar.zst"), "github.com acme x 1.0.0 [a.tar.zst]"),
		("codeberg", view("https://codeberg.org/acme/x/releases/download/v1.0.0/a.tar.zst"), "codeberg.org acme x v1.0.0 [a.tar.zst]"),
		("no file: the form of a group", view("https://git.pub.solar/acme/x/releases/download/1.0.0/"), "git.pub.solar acme x 1.0.0 []"),
		("a repository with the name releases", view("https://codeberg.org/acme/releases/releases/download/1.0.0/a"), "codeberg.org acme releases 1.0.0 [a]"),
		("another host", view("https://example.org/acme/x/releases/download/1.0.0/a"), "none"),
		("a look-alike", view("https://codeberg.org.example.com/acme/x/releases/download/1.0.0/a"), "none"),
		("another letter case of the host", view("https://Codeberg.org/acme/x/releases/download/1.0.0/a"), "none"),
		("a port", view("https://codeberg.org:8443/acme/x/releases/download/1.0.0/a"), "none"),
		("http", view("http://codeberg.org/acme/x/releases/download/1.0.0/a"), "none"),
		("another path", view("https://codeberg.org/acme/x/archive/1.0.0.tar.gz"), "none"),
		("a tag of 2 segments", view("https://codeberg.org/acme/x/releases/download/v1/0/a"), "none"),
		("a group in the owner", view("https://codeberg.org/acme/sub/x/releases/download/1.0.0/a"), "none"),
		("no tag", view("https://codeberg.org/acme/x/releases/download//a"), "none"),
		("no owner", view("https://codeberg.org//x/releases/download/1.0.0/a"), "none"),
	])
	dbg bad
	bad == []
}

# R-DI10 (353 section 12): a release time with an offset. The value is the same second in UTC. The offset can move the day, the month and the year.
expect {
	at = |text| Clock.parse_offset(text) ?? 0
	z = |text| Clock.parse_utc(text) ?? 1
	bad = wrong([
		("the answer of Codeberg", at("2026-12-22T00:23:19+01:00"), z("2026-12-21T23:23:19Z")),
		("Z as before", at("2026-10-15T12:00:00Z"), z("2026-10-15T12:00:00Z")),
		("a zero offset", at("2026-10-15T12:00:00+00:00"), z("2026-10-15T12:00:00Z")),
		("a minus zero offset", at("2026-10-15T12:00:00-00:00"), z("2026-10-15T12:00:00Z")),
		("west of UTC: the next year", at("2026-12-31T23:30:00-05:00"), z("2027-01-01T04:30:00Z")),
		("an offset with minutes", at("2026-03-01T05:00:00+05:30"), z("2026-02-28T23:30:00Z")),
		("the largest offset", at("2026-10-15T12:00:00+23:59"), z("2026-10-14T12:01:00Z")),
	])
	dbg bad
	bad == []
}

# R-DI10: every other text is `BadTime`. A release with a time that tln cannot read is a bad page, never a release with no age.
expect {
	texts = ["", "2026-10-15T12:00:00", "2026-10-15T12:00:00+0100", "2026-10-15T12:00:00+01", "2026-10-15T12:00:00+01:0", "2026-10-15T12:00:00+24:00", "2026-10-15T12:00:00+01:60", "2026-10-15T12:00:00 01:00", "2026-10-15T12:00:00.5+01:00", "2026-13-15T12:00:00+01:00", "2026-10-15T12:00:00+a1:00", "2026-10-15T12:00:00+01:00Z", "1970-01-01T00:30:00+01:00"]
	read = texts.keep_if(|text| Clock.parse_offset(text) != Err(BadTime))
	dbg read
	read == []
}

# One asset, one release and one page in the form of the API of Forgejo (the members that tln reads, and some that it does not read).
asset = |facts| "{\"id\":71,\"name\":\"${facts.name}\",\"size\":1000,\"download_count\":0,\"created_at\":\"2026-12-22T00:23:19+01:00\",\"uuid\":\"00000000-0000-4000-8000-000000000071\",\"browser_download_url\":\"${facts.url}\",\"type\":\"${facts.kind}\"}"

own = |on, repo, tag, name| asset({ name, url: release(on, repo, tag, name), kind: "attachment" })

entry = |facts| "{\"id\":7,\"tag_name\":\"${facts.tag}\",\"target_commitish\":\"\",\"name\":\"${facts.tag}\",\"body\":\"\",\"draft\":${facts.draft},\"prerelease\":${facts.pre},\"created_at\":\"${facts.at}\",\"published_at\":\"${facts.at}\",\"author\":{\"id\":7,\"login\":\"acme\"},\"assets\":[${Str.join_with(facts.assets, ",")}],\"archive_download_count\":{\"zip\":0,\"tar_gz\":0}}"

plain = |tag, assets| entry({ tag, draft: "false", pre: "false", at: "2026-12-22T00:23:19+01:00", assets })

page = |entries| "[${Str.join_with(entries, ",")}]"

tar = |hash| "${hash}.tar.zst"

# The candidates (`<version> <url> <time>`) and the warnings of the pages of `acme/x`.
read = |prefix, pages, known| match Index.candidates({ host: host(prefix), owner: "acme", repo: "x", pages, known }) {
	Ok(got) => { list: got.list.map(|c| "${c.ident.version} ${c.url} ${c.published_at.to_str()}"), warnings: got.warnings }
	Err(BadPage(n)) => { list: [], warnings: ["bad page ${n.to_str()}"] }
}

# 2026-12-21T23:23:19Z
at_s = "1797895399"

# R-DI3 R-DI4 R-DI5 R-DI10 R-HO5: the candidates of a Forgejo host. The URL has the host of the name and the tag of the release. The version has no `v`. The time is in UTC.
expect {
	got = read("codeberg", [page([plain("v1.1.0", [own("codeberg.org", "x", "v1.1.0", tar(h1))])]), page([plain("1.0.0", [own("codeberg.org", "x", "1.0.0", tar(h2))])])], [])
	dbg got
	got == { list: ["1.1.0 ${release("codeberg.org", "x", "v1.1.0", tar(h1))} ${at_s}", "1.0.0 ${release("codeberg.org", "x", "1.0.0", tar(h2))} ${at_s}"], warnings: [] }
}

# R-DI3 R-DI4: the rules of GitHub for the releases that are no candidate: a draft, a tag that is no version, no package file. The rest of the page is read.
expect {
	got = read("pubsolar", [page([entry({ tag: "3.0.0", draft: "true", pre: "false", at: "2026-12-22T00:23:19+01:00", assets: [own("git.pub.solar", "x", "3.0.0", tar(h1))] }), plain("nightly", [own("git.pub.solar", "x", "nightly", tar(h1))]), plain("2.0.0", []), plain("1.5.0", [own("git.pub.solar", "x", "1.5.0", "docs.tar.gz")]), plain("1.0.0", [own("git.pub.solar", "x", "1.0.0", tar(h2))])])], [])
	dbg got
	got == { list: ["1.0.0 ${release("git.pub.solar", "x", "1.0.0", tar(h2))} ${at_s}"], warnings: [] }
}

# R-HO5: a file that is a link to another place is no package asset, with 1 warning. A link is an asset with another `type`, or with a URL that is not on the same host and in the same repository.
# The letter case of the owner in the URL does not matter. A link that is not a package file gives no warning.
expect {
	link = |url, kind| read("codeberg", [page([plain("1.0.0", [asset({ name: tar(h1), url, kind })])])], [])
	good = { list: ["1.0.0 ${release("codeberg.org", "x", "1.0.0", tar(h1))} ${at_s}"], warnings: [] }
	refused = { list: [], warnings: ["codeberg:acme/x 1.0.0: the asset ${tar(h1)} is a link to another place. It is not a package asset."] }
	bad = wrong([
		("a file of the release", link(release("codeberg.org", "x", "1.0.0", tar(h1)), "attachment"), good),
		("another letter case", link("https://codeberg.org/Acme/X/releases/download/1.0.0/${tar(h1)}", "attachment"), good),
		("the type of a link", link(release("codeberg.org", "x", "1.0.0", tar(h1)), "external"), refused),
		("another host", link("https://files.example.org/${tar(h1)}", "attachment"), refused),
		("a look-alike host", link("https://codeberg.org.example.org/acme/x/releases/download/1.0.0/${tar(h1)}", "attachment"), refused),
		("another repository", link(release("codeberg.org", "y", "1.0.0", tar(h1)), "attachment"), refused),
		("a link that is no package file", read("codeberg", [page([plain("1.0.0", [own("codeberg.org", "x", "1.0.0", tar(h1)), asset({ name: "docs.pdf", url: "https://files.example.org/docs.pdf", kind: "external" })])])], []), good),
		("a link and a file: the file is the package", read("codeberg", [page([plain("1.0.0", [own("codeberg.org", "x", "1.0.0", tar(h1)), asset({ name: tar(h2), url: "https://files.example.org/${tar(h2)}", kind: "external" })])])], []), { list: good.list, warnings: ["codeberg:acme/x 1.0.0: the asset ${tar(h2)} is a link to another place. It is not a package asset."] }),
	])
	dbg bad
	bad == []
}

# R-DI4 R-DI15 R-HO1: the warnings of today have the name with its prefix.
expect {
	two = read("codefloe", [page([plain("1.0.0", [own("codefloe.com", "x", "1.0.0", tar(h1)), own("codefloe.com", "x", "1.0.0", tar(h2))])])], [])
	again = read("codefloe", [page([plain("1.0.0", [own("codefloe.com", "x", "1.0.0", tar(h1))])])], [release("codefloe.com", "x", "1.0.0", tar(h2))])
	# The same version of the same name on another host is no re-release.
	elsewhere = read("codefloe", [page([plain("1.0.0", [own("codefloe.com", "x", "1.0.0", tar(h1))])])], [release("codeberg.org", "x", "1.0.0", tar(h2))])
	bad = wrong([
		("2 files", two, { list: [], warnings: ["codefloe:acme/x 1.0.0: the release has 2 package assets with no prefix (${h1}, ${h2}). They are not candidates.\n  Give each package asset its own file prefix, for example <name>-<hash>.tar.zst."] }),
		("a re-release", again, { list: [], warnings: ["codefloe:acme/x 1.0.0: the release has the hash ${h1}, but Talon knows ${release("codefloe.com", "x", "1.0.0", tar(h2))} with the hash ${h2}. It is not a candidate."] }),
		("another host", elsewhere, { list: ["1.0.0 ${release("codefloe.com", "x", "1.0.0", tar(h1))} ${at_s}"], warnings: [] }),
	])
	dbg bad
	bad == []
}

# GUARD R-DI10: a time that tln cannot read makes the page bad, with its number.
expect {
	got = read("codeberg", [page([]), page([entry({ tag: "1.0.0", draft: "false", pre: "false", at: "2026-12-22 00:23", assets: [own("codeberg.org", "x", "1.0.0", tar(h1))] })])], [])
	got == { list: [], warnings: ["bad page 2"] }
}

# GUARD R-DI4 R-DI5: with no `host` the candidates are those of github.com, and a GitHub asset with no `type` and with no `browser_download_url` stays a package asset.
expect {
	got = Index.candidates({ owner: "acme", repo: "x", pages: ["[{\"tag_name\":\"1.0.0\",\"draft\":false,\"prerelease\":false,\"published_at\":\"2026-10-15T12:00:00Z\",\"assets\":[{\"name\":\"${tar(h1)}\",\"size\":1}]}]"], known: [] })
	got.map_ok(|g| (g.list.map(|c| c.url), g.warnings)) == Ok(([release("github.com", "x", "1.0.0", tar(h1))], []))
}

kind_view = |kind| match kind {
	Indexed => "indexed"
	Fixed(text) => "fixed ${text}"
}

# R-HO4 R-DI11: which hosts have an index with `direct`. The other hosts, a look-alike and another letter case stay anchors. `host_kind` (with a registry) does not change (slice 353d).
expect {
	view = |url| "${kind_view(Index.direct_kind(url))}, ${kind_view(Index.host_kind(url))}"
	bad = wrong([
		("github", view(release("github.com", "x", "1.0.0", tar(h1))), "indexed, indexed"),
		("codeberg", view(release("codeberg.org", "x", "1.0.0", tar(h1))), "indexed, fixed codeberg.org"),
		("pubsolar", view(release("git.pub.solar", "x", "1.0.0", tar(h1))), "indexed, fixed git.pub.solar"),
		("codefloe", view(release("codefloe.com", "x", "1.0.0", tar(h1))), "indexed, fixed codefloe.com"),
		("another host", view(release("example.org", "x", "1.0.0", tar(h1))), "fixed example.org, fixed example.org"),
		("a look-alike", view(release("codeberg.org.example.org", "x", "1.0.0", tar(h1))), "fixed codeberg.org.example.org, fixed codeberg.org.example.org"),
	])
	dbg bad
	bad == []
}

# R-HO4 R-DI11: `Vars.in_direct` marks the variables again with `direct_kind` of their first use, and changes no other field. A variable with no use (a new name) stays.
expect {
	var_of = |url, host_mark| { group: { form: url, series: "1" }, name: Err(NoName), is_platform: Bool.False, host: host_mark, patched: Bool.False, uses: if (url.is_empty()) [] else [{ file: "a/main.roc", alias: "x", url, version: "1.0.0" }], ranges: [] }
	cb = release("codeberg.org", "x", "1.0.0", tar(h1))
	ex = release("example.org", "x", "1.0.0", tar(h1))
	Vars.in_direct([var_of(cb, Fixed("codeberg.org")), var_of(ex, Fixed("example.org")), var_of("", Fixed("none"))]) == [var_of(cb, Indexed), var_of(ex, Fixed("example.org")), var_of("", Fixed("none"))]
}

# R-DI8 (Q760-1): the request and the cache file of the `.roc-version` hint. The tag is percent-encoded in the URL. A part that is not a safe path part has no file.
expect {
	url = |prefix, tag| HostApi.hint_url({ host: host(prefix), owner: "acme", repo: "x", tag })
	file = |prefix, repo, tag| HostApi.hint_file({ roots, host: host(prefix), owner: "acme", repo, tag }) ?? "bad part"
	bad = wrong([
		("codeberg", url("codeberg", "v1.0.0"), "https://codeberg.org/api/v1/repos/acme/x/raw/.roc-version?ref=v1.0.0"),
		("pubsolar", url("pubsolar", "1.0.0"), "https://git.pub.solar/api/v1/repos/acme/x/raw/.roc-version?ref=1.0.0"),
		("a tag with a plus", url("codeberg", "1.0.0+a&b"), "https://codeberg.org/api/v1/repos/acme/x/raw/.roc-version?ref=1.0.0%2Ba%26b"),
		("the file", file("codeberg", "x", "v1.0.0"), "/c/roc/talon/index/codeberg.org/acme/x/v1.0.0.roc-version"),
		("a tag that goes up", file("codeberg", "x", ".."), "bad part"),
		("a repository that goes up", file("codeberg", "..", "1.0.0"), "bad part"),
	])
	dbg bad
	bad == []
}

# R-DI8: the releases that the loop asks a hint for: `PairOrder.host_asks` gives the Forgejo releases, each once, in the order of the pairs. GitHub (`asks`), another host and a path have none.
expect {
	cb = release("codeberg.org", "x", "v1.0.0", tar(h1))
	ps = release("git.pub.solar", "y", "2.0.0", tar(h2))
	pair = |id, compiler| { id, nightly: compiler, is_platform: Bool.False }
	view = |ids| PairOrder.host_asks(ids.map(|(id, n)| pair(id, n))).map(|a| "${a.id} ${a.host.host} ${a.owner} ${a.repo} ${a.tag}")
	bad = wrong([
		("none", view([]), []),
		("the order, each once", view([(ps, "n1"), (cb, "n1"), (ps, "n2")]), ["${ps} git.pub.solar acme y 2.0.0", "${cb} codeberg.org acme x v1.0.0"]),
		("no Forgejo release", view([(release("github.com", "x", "1.0.0", tar(h1)), "n1"), (release("example.org", "x", "1.0.0", tar(h1)), "n1"), ("lib/main.roc", "n1")]), []),
		("no file", view([(release("codeberg.org", "x", "1.0.0", ""), "n1")]), []),
		("a tag that goes up", view([(release("codeberg.org", "x", "..", tar(h1)), "n1")]), []),
	])
	dbg bad
	bad == []
}

# R-HO14 R-HO16 R-DI8: which answers to a hint request stop the host. The file is text, so a body that is not JSON is no web page. A body that starts with `<` is one. A limit is a limit.
expect {
	now = 1792065600
	view = |status, headers, body| match HostApi.hint_stop({ status, headers, body, now }) {
		Ok({ until, why: Limit }) => "limit +${(until - now).to_str()}"
		Ok({ until, why: Page }) => "page +${(until - now).to_str()}"
		Err(None) => "none"
	}
	bad = wrong([
		("a compiler", view(200, [], "nightly-2026-10-14-38a3029\n"), "none"),
		("an empty file", view(200, [], ""), "none"),
		("not there", view(404, [], "{\"message\":\"not found\"}"), "none"),
		("a web page", view(200, [], "\n<!DOCTYPE html><html></html>"), "page +600"),
		("a limit", view(429, [("retry-after", "120")], "slow down"), "limit +120"),
	])
	dbg bad
	bad == []
}
