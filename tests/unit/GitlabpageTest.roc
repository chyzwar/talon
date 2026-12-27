import lib.GitlabPage
import lib.Host
import lib.Index

GitlabpageTest :: [].{}

# Slice 353j1 (docs/slices/353j-gitlab.md, sections 3.2 and 3.3): a page of the release list of gitlab.com, changed to a page that `Index` reads. All pure.
# R-HO31 and R-HO32 are proposals of that slice file. The texts are proposals (TW24). `Q767-<n>` names the question that a row depends on.
# The pages have the members of a live page of gitlab.com (2026-12-27), with invented names. The tests look at the candidates and the warnings only, so the inner form of a changed page is free.

h1 = "7vqcxRy8v7AeYcCSstUq6Pjx8PuvoVvxdmhXvUYjTa21"

h2 = "EUQ59oYxaBxvFpFSYhbkNUcMgDyiuG8TvXSTXttvA9jc"

# 2026-10-01T10:00:00Z
time = 1790848800

gitlab : Host
gitlab = { prefix: Ok("gitlab"), host: "gitlab.com", kind: Gitlab, api: "https://gitlab.com/api/v4" }

wrong : List((Str, a, a)) -> List(Str) where [a.is_eq : a, a -> Bool]
wrong = |rows| {
	bad = rows.keep_if(|(_, got, want)| got != want)
	dbg bad
	bad.map(|(label, _, _)| label)
}

permanent : Str, Str -> Str
permanent = |tag, file| "https://gitlab.com/group/sub/x/-/releases/${tag}/downloads/${file}"

# The address of a file in the package registry of the project, in the form of gitlab.com.
stored : Str -> Str
stored = |file| "https://gitlab.com/api/v4/projects/group%2Fsub%2Fx/packages/generic/bundle/1%2E2%2E0/${file}"

link : { name : Str, url : Str, direct : Str } -> Str
link = |l| "{\"id\":15148631,\"name\":\"${l.name}\",\"url\":\"${l.url}\",\"direct_asset_url\":\"${l.direct}\",\"link_type\":\"other\"}"

# A link as an author makes it (section 3.4).
good : Str, Str -> Str
good = |tag, file| link({ name: file, url: stored(file), direct: permanent(tag, file) })

release : { tag : Str, created : Str, released : Str, upcoming : Bool, links : List(Str) } -> Str
release = |r| {
	source = "https://gitlab.com/group/sub/x/-/archive/${r.tag}/x-${r.tag}.tar.gz"
	up = if (r.upcoming) "true" else "false"
	"{\"name\":\"${r.tag}\",\"tag_name\":\"${r.tag}\",\"description\":\"text\",\"created_at\":\"${r.created}\",\"released_at\":\"${r.released}\",\"upcoming_release\":${up},\"author\":{\"id\":1,\"username\":\"someone\",\"public_email\":null},\"commit\":{\"id\":\"e8bd9673fbbb899b3d57382dde7dabf68e5d9d53\",\"created_at\":\"2026-09-01T06:37:37.000+00:00\"},\"assets\":{\"count\":5,\"sources\":[{\"format\":\"tar.gz\",\"url\":\"${source}\"}],\"links\":[${Str.join_with(r.links, ",")}]},\"evidences\":[{\"sha\":\"c0d0\",\"collected_at\":\"2026-12-16T11:20:36.209Z\"}]}"
}

at : Str, List(Str) -> Str
at = |tag, links| release({ tag, created: "2026-10-01T10:00:00.903Z", released: "2026-10-01T10:00:00.903Z", upcoming: Bool.False, links })

View : { list : List({ url : Str, name : Str, tag : Str, published_at : U64 }), warnings : List(Str) }

# What `Index` gives for a page of the project `group/sub/x`.
read : Str -> Try(View, [BadPage(U64)])
read = |text| Index.candidates({ host: gitlab, owner: "group/sub", repo: "x", pages: [GitlabPage.to_page({ host: gitlab, repo: "group/sub/x", text })], known: [] })
	.map_ok(|found| { list: found.list.map(|c| { url: c.url, name: c.ident.name ?? "no name", tag: c.tag, published_at: c.published_at }), warnings: found.warnings })

page : List(Str) -> Str
page = |releases| "[${Str.join_with(releases, ",")}]"

only : List({ url : Str, name : Str, tag : Str, published_at : U64 }) -> Try(View, [BadPage(U64)])
only = |list| Ok({ list, warnings: [] })

nothing : Try(View, [BadPage(U64)])
nothing = Ok({ list: [], warnings: [] })

warned : Str -> Try(View, [BadPage(U64)])
warned = |text| Ok({ list: [], warnings: [text] })

# R-HO31 R-HO32: a page with a bare and a prefixed package. The candidate URL is the permanent link. The other links and the source archives are no candidate, with no warning.
expect {
	bundle = "${h1}.tar.zst"
	engine = "engine-${h2}.tar.zst"
	text = page([
		at("v1.3.0", [link({ name: "docs", url: "https://docs.example.org/x", direct: permanent("v1.3.0", "docs") })]),
		at("1.2.0", [good("1.2.0", bundle), good("1.2.0", engine)]),
	])
	wrong([
		(
			"page",
			read(text),
			only([
				{ url: permanent("1.2.0", bundle), name: "gitlab:group/sub/x", tag: "1.2.0", published_at: time },
				{ url: permanent("1.2.0", engine), name: "gitlab:group/sub/x/-/engine", tag: "1.2.0", published_at: time },
			]),
		),
		("no release", read("[]"), nothing),
	]) == []
}

# R-HO6 R-HO31: the time of a release is the later one of `created_at` and `released_at`, in both orders. A fraction of a second is cut, before `Z` and before an offset.
expect {
	times : Str, Str -> List(U64)
	times = |created, released| match read(page([release({ tag: "1.2.0", created, released, upcoming: Bool.False, links: [good("1.2.0", "${h1}.tar.zst")] })])) {
		Ok(got) => got.list.map(|c| c.published_at)
		Err(_) => []
	}
	wrong([
		("released later", times("2026-09-01T10:00:00.000Z", "2026-10-01T10:00:00.539Z"), [time]),
		("created later", times("2026-10-01T10:00:00.539Z", "2020-01-01T00:00:00.000Z"), [time]),
		("no fraction", times("2026-09-01T10:00:00Z", "2026-10-01T10:00:00Z"), [time]),
		("an offset", times("2026-09-01T10:00:00.000+00:00", "2026-10-01T12:00:00.000+02:00"), [time]),
		("compared as times, not as texts", times("2026-10-01T10:00:00.000Z", "2026-10-01T11:00:00.000+02:00"), [time]),
	]) == []
}

# R-HO31 (Q767-3): `upcoming_release` is no candidate.
expect {
	soon = release({ tag: "2.0.0", created: "2026-10-01T10:00:00.000Z", released: "2027-10-01T10:00:00.000Z", upcoming: Bool.True, links: [good("2.0.0", "${h1}.tar.zst")] })
	wrong([("upcoming", read(page([soon])), nothing)]) == []
}

# R-HO32 (T1): a link that is not the permanent link of this project and this tag is no candidate. With the name of a package asset there is one warning.
expect {
	file = "${h1}.tar.zst"
	one = only([{ url: permanent("1.2.0", file), name: "gitlab:group/sub/x", tag: "1.2.0", published_at: time }])
	t1 = warned("gitlab:group/sub/x 1.2.0: the link ${file} has no permanent link in this release. It is not a package asset. The author can set direct_asset_path to /${file}.")
	with_direct = |direct| read(page([at("1.2.0", [link({ name: file, url: stored(file), direct })])]))
	no_member = "{\"id\":1,\"name\":\"${file}\",\"url\":\"${stored(file)}\",\"link_type\":\"other\"}"
	wrong(
		[
			("the address of the target", with_direct(stored(file)), t1),
			("no member direct_asset_url", read(page([at("1.2.0", [no_member])])), t1),
			("another tag", with_direct(permanent("1.1.0", file)), t1),
			("another project", with_direct("https://gitlab.com/group/sub/y/-/releases/1.2.0/downloads/${file}"), t1),
			("the group of the project", with_direct("https://gitlab.com/group/sub/-/releases/1.2.0/downloads/${file}"), t1),
			("another host", with_direct("https://gitlab.example.org/group/sub/x/-/releases/1.2.0/downloads/${file}"), t1),
			("2 segments (live: packages/rpm/x.rpm)", with_direct(permanent("1.2.0", "packages/${file}")), t1),
			("another letter case of the path is the same project", with_direct("https://gitlab.com/Group/sub/X/-/releases/1.2.0/downloads/${file}"), one),
		].map(|(label, got, want)| (label, Str.inspect(got), Str.inspect(want))),
	) == []
}

# R-HO32 (T2, Q767-2): the permanent link is good, but its target is on another host. gitlab.com answers a web page for it, so it cannot be downloaded.
expect {
	file = "${h1}.tar.zst"
	one = only([{ url: permanent("1.2.0", file), name: "gitlab:group/sub/x", tag: "1.2.0", published_at: time }])
	t2 = warned("gitlab:group/sub/x 1.2.0: the asset ${file} is a link to another place. It is not a package asset.")
	with_url = |url| read(page([at("1.2.0", [link({ name: file, url, direct: permanent("1.2.0", file) })])]))
	wrong(
		[
			("a store", with_url("https://x-downloads.s3.amazonaws.com/1.2.0/${file}"), t2),
			("a look-alike", with_url("https://gitlab.com.evil.com/${file}"), t2),
			("http", with_url("http://gitlab.com/${file}"), t2),
			("a file of the host", with_url("https://gitlab.com/group/sub/x/-/package_files/1/download"), one),
		].map(|(label, got, want)| (label, Str.inspect(got), Str.inspect(want))),
	) == []
}

# R-HO32 (Q767-1): the file name is the last part of the permanent link. The `name` of a link is free text.
expect {
	file = "${h1}.tar.zst"
	text = page([at("1.2.0", [link({ name: "The bundle", url: stored(file), direct: permanent("1.2.0", file) })])])
	other = page([at("1.2.0", [link({ name: file, url: stored(file), direct: permanent("1.2.0", "notes.txt") })])])
	wrong([
		("free text", read(text), only([{ url: permanent("1.2.0", file), name: "gitlab:group/sub/x", tag: "1.2.0", published_at: time }])),
		("the name of a bundle, another file", read(other), nothing),
	]) == []
}

# R-HO31 R-DI10: a text that is no list of releases, and a release with no tag or no time that Talon reads, are the failure of today, not an empty list.
expect {
	links = [good("1.2.0", "${h1}.tar.zst")]
	bad = Err(BadPage(1))
	wrong([
		("a web page", read("<html></html>"), bad),
		("an object", read("{\"message\":\"404 Project Not Found\"}"), bad),
		("a list of texts", read("[\"a\"]"), bad),
		("no tag", read("[{\"name\":\"x\",\"assets\":{\"links\":[]}}]"), bad),
		("no time", read(page([release({ tag: "1.2.0", created: "", released: "yesterday", upcoming: Bool.False, links })])), bad),
	]) == []
}
