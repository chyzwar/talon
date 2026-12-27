import lib.Age
import lib.AppName
import lib.Host
import lib.Ident
import lib.Index
import lib.Ref

GitlabnameTest :: [].{}

# Slice 353j1 (docs/slices/353j-gitlab.md): projects of gitlab.com. A path can have more than 2 parts, and the shown part of a prefixed package comes after `/-/`. All pure.
# R-HO30 to R-HO34 are proposals of that slice file. The expected values are the text of the file, not the code. The texts are proposals (TW24). `Q767-<n>` names the question that a row depends on.
# `silent row <n>` names a row of the table of section 9.3: the place gives a wrong result with no error when it takes 2 parts only.
# A comment `GUARD` marks an `expect` that is green before the code step.

h1 = "7vqcxRy8v7AeYcCSstUq6Pjx8PuvoVvxdmhXvUYjTa21"

h2 = "EUQ59oYxaBxvFpFSYhbkNUcMgDyiuG8TvXSTXttvA9jc"

# The rows that are not as expected: (label, got, expected).
wrong : List((Str, a, a)) -> List(Str) where [a.is_eq : a, a -> Bool]
wrong = |rows| {
	bad = rows.keep_if(|(_, got, want)| got != want)
	dbg bad
	bad.map(|(label, _, _)| label)
}

# `<host> <repo> <shown>`, `none` or `unknown <prefix>`.
name_view : Str -> Str
name_view = |name| match Host.of_name(name) {
	Ok(got) => "${got.host.host} ${got.repo} ${got.shown ?? "-"}"
	Err(UnknownPrefix(prefix)) => "unknown ${prefix}"
	Err(NoHost) => "none"
}

# R-HO30: `<owner> | <repo>` of a name: all groups are the owner.
parts_view : Str -> Str
parts_view = |name| match Host.repo_parts(name) {
	Ok(got) => "${got.host.host}: ${got.owner} | ${got.repo}"
	Err(NoRepo) => "none"
}

# The host and the repository of a URL.
url_view : Str -> Str
url_view = |url| match Host.of_url(url) {
	Ok(got) => "${got.host.host} ${got.repo}"
	Err(NoHost) => "none"
}

release_view : Str -> Str
release_view = |url| match Host.release_of(url) {
	Ok(got) => "${got.host.host}: ${got.owner} | ${got.repo} | ${got.tag} | ${got.file}"
	Err(NoRelease) => "none"
}

ident_name : Str -> Str
ident_name = |url| match Ident.of_url(url) {
	Ok(ident) => ident.name ?? "no name"
	Err(Foreign) => "foreign"
}

permanent : Str, Str, Str -> Str
permanent = |path, tag, file| "https://gitlab.com/${path}/-/releases/${tag}/downloads/${file}"

group_form : Str, Str -> Str
group_form = |path, prefix| "gitlab.com/${path}/-/releases/{v}/downloads/${prefix}"

# R-HO30 (silent row 8, `parts_of`): a part more is a part of the path, never the shown part. The shown part comes after `/-/`.
expect wrong([
	("2 parts", name_view("gitlab:group/x"), "gitlab.com group/x -"),
	("3 parts", name_view("gitlab:group/sub/x"), "gitlab.com group/sub/x -"),
	("5 parts", name_view("gitlab:a/b/c/d/x"), "gitlab.com a/b/c/d/x -"),
	("shown", name_view("gitlab:group/x/-/engine"), "gitlab.com group/x engine"),
	("shown, nested", name_view("gitlab:group/sub/x/-/engine"), "gitlab.com group/sub/x engine"),
	("the letter case stays", name_view("gitlab:Group/Sub/X"), "gitlab.com Group/Sub/X -"),
	("another host keeps its form", name_view("codeberg:acme/x/engine"), "codeberg.org acme/x engine"),
]) == []

# R-HO30: these texts are no name.
expect {
	names = [
		"gitlab:x",
		"gitlab:",
		"gitlab:/x",
		"gitlab:group/",
		"gitlab:group//x",
		"gitlab:group/x/",
		"gitlab:group/x/-",
		"gitlab:group/x/-/",
		"gitlab:group/x/-/a/b",
		"gitlab:group/x/-/a/-/b",
		"gitlab:group/-/x",
		"gitlab:group/-/x/y",
		"gitlab:-group/x",
		"gitlab:group/-x",
		"gitlab:.group/x",
		"gitlab:group/../x",
		"gitlab:group/.x",
		"gitlab:.wait/x",
		"gitlab.com/group/x",
	]
	bad = names.keep_if(|name| name_view(name) != "none")
	dbg bad
	bad == []
}

# R-HO30 R-HO1 (silent row 6, `name_of`): the name that Talon prints and writes is the name that it reads. With `/engine` in place of `/-/engine` it is another project.
expect {
	names = ["gitlab:group/x", "gitlab:group/sub/x", "gitlab:group/x/-/engine", "gitlab:group/sub/x/-/engine"]
	bad = names.keep_if(|name| Host.read_name(name) != Ok(name))
	dbg bad
	bad == []
}

# R-HO30: the owner is all the groups, the repository is the last part.
expect wrong([
	("2 parts", parts_view("gitlab:group/x"), "gitlab.com: group | x"),
	("4 parts", parts_view("gitlab:a/b/c/x"), "gitlab.com: a/b/c | x"),
	("shown", parts_view("gitlab:group/sub/x/-/engine"), "gitlab.com: group/sub | x"),
]) == []

# R-HO30: a path is split at its last `/`, and a name with a shown part is no repository name.
expect wrong([
	("cut 2", Host.cut_path("group/x"), Ok({ owner: "group", repo: "x" })),
	("cut 4", Host.cut_path("a/b/c/x"), Ok({ owner: "a/b/c", repo: "x" })),
	("cut 1", Host.cut_path("x"), Err(NoRepo)),
	("cut, no owner", Host.cut_path("/x"), Err(NoRepo)),
	("cut, no repo", Host.cut_path("group/"), Err(NoRepo)),
]) == []

expect wrong([
	("github", Host.is_repo_name("acme/x"), Bool.True),
	("github, shown", Host.is_repo_name("acme/x/engine"), Bool.False),
	("codeberg", Host.is_repo_name("codeberg:acme/x"), Bool.True),
	("codeberg, shown", Host.is_repo_name("codeberg:acme/x/engine"), Bool.False),
	("gitlab", Host.is_repo_name("gitlab:group/x"), Bool.True),
	("gitlab, nested", Host.is_repo_name("gitlab:group/sub/x"), Bool.True),
	("gitlab, shown", Host.is_repo_name("gitlab:group/x/-/engine"), Bool.False),
	("a short name", Host.is_repo_name("x"), Bool.False),
]) == []

expect wrong([
	("github", Host.with_shown("acme/x", "engine"), "acme/x/engine"),
	("codeberg", Host.with_shown("codeberg:acme/x", "engine"), "codeberg:acme/x/engine"),
	("gitlab", Host.with_shown("gitlab:group/x", "engine"), "gitlab:group/x/-/engine"),
	("gitlab, nested", Host.with_shown("gitlab:group/sub/x", "engine"), "gitlab:group/sub/x/-/engine"),
]) == []

# R-HO1 R-HO30: `gitlab.com/<path>` is refused with the right form. A path of 1 part has no right form.
expect {
	text = |name| match Ref.parse(name, Install, Bool.False) {
		Ok(ref) => ref.name
		Err(fail) => "${fail.kind.code().to_str()} ${fail.message}"
	}
	refused = |name, right| "2 '${name}' is not a package name. Write ${right}."
	wrong([
		("2 parts", text("gitlab.com/group/x@^1"), refused("gitlab.com/group/x", "gitlab:group/x")),
		("3 parts", text("gitlab.com/group/sub/x"), refused("gitlab.com/group/sub/x", "gitlab:group/sub/x")),
		("shown", text("GitLab.com/group/sub/x/-/engine"), refused("GitLab.com/group/sub/x/-/engine", "gitlab:group/sub/x/-/engine")),
		("1 part", text("gitlab.com/x"), "2 'gitlab.com/x' is not a package name: use a short name, owner/repo or host/path"),
		("a good name", text("gitlab:group/sub/x@^1"), "gitlab:group/sub/x"),
		("a short name after the prefix", text("gitlab:x"), "2 'gitlab:x' is not a package name: use a short name, owner/repo or host/path"),
	]) == []
}

# R-HO30 R-ID3 (silent row 3, `of_url`): the project of a URL is the whole path up to `/-/`. With the first 2 parts only it is another project.
expect wrong([
	("2 parts", url_view(permanent("group/x", "1.2.0", "${h1}.tar.zst")), "gitlab.com group/x"),
	("3 parts", url_view(permanent("group/sub/x", "1.2.0", "${h1}.tar.zst")), "gitlab.com group/sub/x"),
	("a page of the project", url_view("https://gitlab.com/group/sub/x/-/issues"), "gitlab.com group/sub/x"),
	("another letter case of the host", url_view("https://GitLab.com/group/sub/x/-/issues"), "gitlab.com group/sub/x"),
	("no project", url_view("https://gitlab.com/group/-/x"), "none"),
	("a look-alike", url_view(permanent("group/x", "1.2.0", "a").replace_each("gitlab.com", "gitlab.com.evil.com")), "none"),
]) == []

# R-HO32: the release URL is the permanent link. `release_of` is the opposite of `asset_url`.
expect {
	file = "engine-${h1}.tar.zst"
	facts = |repo| Host.of_name("gitlab:${repo}").map_ok(|got| Host.asset_url({ host: got.host, repo: got.repo, tag: "v1.2.0", file })) ?? "no host"
	wrong([
		("make, 2 parts", facts("group/x"), "https://gitlab.com/group/x/-/releases/v1.2.0/downloads/${file}"),
		("make, 4 parts", facts("a/b/c/x"), "https://gitlab.com/a/b/c/x/-/releases/v1.2.0/downloads/${file}"),
		("read, 2 parts", release_view(permanent("group/x", "v1.2.0", file)), "gitlab.com: group | x | v1.2.0 | ${file}"),
		("read, 4 parts", release_view(permanent("a/b/c/x", "v1.2.0", file)), "gitlab.com: a/b/c | x | v1.2.0 | ${file}"),
		("read, no file", release_view(permanent("group/x", "1.2.0", "")), "gitlab.com: group | x | 1.2.0 | "),
		("the form of github.com", release_view("https://gitlab.com/group/x/releases/download/1.2.0/${file}"), "none"),
		("this form on codeberg.org", release_view("https://codeberg.org/group/x/-/releases/1.2.0/downloads/${file}"), "none"),
		("a file of 2 segments", release_view(permanent("group/x", "1.2.0", "rpm/${file}")), "none"),
		("1 part", release_view(permanent("x", "1.2.0", file)), "none"),
		("an empty part", release_view(permanent("group//x", "1.2.0", file)), "none"),
		("no tag", release_view(permanent("group/x", "", file)), "none"),
		("another letter case of the host", release_view("https://GitLab.com/group/x/-/releases/1.2.0/downloads/${file}"), "none"),
		("http", release_view("http://gitlab.com/group/x/-/releases/1.2.0/downloads/${file}"), "none"),
		("the package registry", release_view("https://gitlab.com/api/v4/projects/1/packages/generic/x/1.2.0/${file}"), "none"),
	]) == []
}

# R-HO30 R-ID3: the name of a release URL. A URL of gitlab.com with another form has no name.
expect wrong([
	("bare", ident_name(permanent("group/sub/x", "1.2.0", "${h1}.tar.zst")), "gitlab:group/sub/x"),
	("prefixed", ident_name(permanent("group/sub/x", "1.2.0", "engine-${h1}.tar.zst")), "gitlab:group/sub/x/-/engine"),
	("a part ..", ident_name(permanent("group/../x", "1.2.0", "${h1}.tar.zst")), "no name"),
	("the package registry", ident_name("https://gitlab.com/api/v4/projects/1/packages/generic/x/1.2.0/${h1}.tar.zst"), "no name"),
]) == []

# R-HO30 R-T10: the derived name of an app.
expect wrong([
	("2 parts", Ident.app_name("gitlab:group/x") ?? "none", "gitlab:group/x/-/x"),
	("nested", Ident.app_name("gitlab:group/sub/roc-x") ?? "none", "gitlab:group/sub/roc-x/-/x"),
	("a name with a shown part has none", Ident.app_name("gitlab:group/x/-/x") ?? "none", "none"),
]) == []

# R-ID2 (Q767-13): the letter case of the whole path has no effect. The rest is exact text.
expect {
	same = |a, b| Ident.same_form(a, b) and Ident.same_form(b, a)
	form = group_form("group/sub/x", "")
	wrong([
		("part 1", same(form, group_form("Group/sub/x", "")), Bool.True),
		("part 3", same(form, group_form("group/sub/X", "")), Bool.True),
		("the file prefix", same(group_form("group/sub/x", "engine-"), group_form("group/sub/x", "Engine-")), Bool.False),
		("another project", same(form, group_form("group/sub/y", "")), Bool.False),
		("a project of the group", same(group_form("group/sub", ""), form), Bool.False),
		("the tag form", same(form, form.replace_each("{v}", "v{v}")), Bool.False),
	]) == []
}

expect {
	same = |a, b| AppName.same_name(a, b) and AppName.same_name(b, a)
	wrong([
		("part 1", same("gitlab:group/sub/x", "gitlab:Group/sub/x"), Bool.True),
		("part 3", same("gitlab:group/sub/x", "gitlab:group/sub/X"), Bool.True),
		("with a shown part", same("gitlab:group/sub/x/-/engine", "gitlab:group/SUB/x/-/engine"), Bool.True),
		("the shown part", same("gitlab:group/sub/x/-/engine", "gitlab:group/sub/x/-/Engine"), Bool.False),
		("the shown part is no part of the path", same("gitlab:group/x/-/engine", "gitlab:group/x/engine"), Bool.False),
		("another host", same("gitlab:group/x", "codeberg:group/x"), Bool.False),
	]) == []
}

# R-HO30 (silent row 14, `local_choice`): the tool `gitlab:a/b/c` is of another project than `gitlab:a/b`, so `tln x gitlab:a/b --offline` never runs it.
expect {
	choice = |name, names| match AppName.local_choice({ name, names }) {
		Found(found) => "found ${found}"
		Several(found) => "several ${Str.join_with(found, " ")}"
		None => "none"
	}
	wrong([
		("a project of the group", choice("gitlab:a/b", ["gitlab:a/b/c"]), "none"),
		("the derived name of a project of the group", choice("gitlab:a/b", ["gitlab:a/b/c/-/c"]), "none"),
		("the exact name", choice("gitlab:a/b/c", ["gitlab:a/b", "gitlab:a/b/c"]), "found gitlab:a/b/c"),
		("the derived name", choice("gitlab:a/b", ["gitlab:a/b/-/z", "gitlab:a/b/-/b"]), "found gitlab:a/b/-/b"),
		("one shown name", choice("gitlab:a/b", ["gitlab:a/b/c", "gitlab:a/b/-/z"]), "found gitlab:a/b/-/z"),
		("one shown name of a nested project", choice("gitlab:a/b/c", ["gitlab:a/b/c/-/z"]), "found gitlab:a/b/c/-/z"),
		("2 shown names", choice("gitlab:a/b", ["gitlab:a/b/-/z", "gitlab:a/b/-/y"]), "several gitlab:a/b/-/y gitlab:a/b/-/z"),
		("a typed shown name is exact", choice("gitlab:a/b/-/y", ["gitlab:a/b/-/z"]), "none"),
	]) == []
}

# R-HO30 R-SC8 (silent row 17, `of_name`): a nested project keeps all its candidates. A name with a shown part keeps those of that name.
expect {
	candidate = |file| {
		url = permanent("group/sub/x", "1.2.0", file)
		match Ident.of_url(url) {
			Ok(ident) => { url, ident, tag: "1.2.0", published_at: 0, size: 0 }
			Err(_) => crash "no candidate"
		}
	}
	list = [candidate("${h1}.tar.zst"), candidate("engine-${h2}.tar.zst")]
	urls = |name| Index.of_name(list, name).map(|c| c.url)
	bare = permanent("group/sub/x", "1.2.0", "${h1}.tar.zst")
	engine = permanent("group/sub/x", "1.2.0", "engine-${h2}.tar.zst")
	wrong([
		("the project", urls("gitlab:group/sub/x"), [bare, engine]),
		("the shown name", urls("gitlab:group/sub/x/-/engine"), [engine]),
	]) == []
}

# R-C12 (Q767-4): a pattern names one project, or the projects directly in one group.
expect {
	matches = |pattern, name| if (Age.check(pattern).is_err()) "bad pattern" else if (Age.matches({ pattern, name: Ok(name) })) "yes" else "no"
	wrong([
		("a group", matches("gitlab:group/*", "gitlab:group/x"), "yes"),
		("a group does not have its subgroups", matches("gitlab:group/*", "gitlab:group/sub/x"), "no"),
		("a subgroup", matches("gitlab:group/sub/*", "gitlab:Group/Sub/x"), "yes"),
		("a subgroup does not have the group", matches("gitlab:group/sub/*", "gitlab:group/x"), "no"),
		("a project", matches("gitlab:group/sub/x", "gitlab:group/sub/X"), "yes"),
		("another host", matches("gitlab:group/*", "group/x"), "no"),
		("no project", matches("gitlab:group", "gitlab:group/x"), "bad pattern"),
		("a shown part", matches("gitlab:group/x/-/engine", "gitlab:group/x"), "bad pattern"),
		("a star in the path", matches("gitlab:*/x", "gitlab:group/x"), "bad pattern"),
		("GUARD github", matches("acme/x/*", "acme/x"), "bad pattern"),
	]) == []
}

# R-HO12 R-HO16: gitlab.com gets the polite transport, for each URL of the host (the API and a permanent link). The whole host name is compared.
expect {
	host = |url| match Host.api_host_of_url(url) {
		Ok(got) => got.host
		Err(NoApiHost) => "none"
	}
	outside = |url| Host.outside_url(url)
	wrong([
		("a permanent link", host(permanent("group/sub/x", "1.2.0", "a")), "gitlab.com"),
		("the API", host("https://gitlab.com/api/v4/projects/1/packages/generic/x/1/a"), "gitlab.com"),
		("a Forgejo host", host("https://codeberg.org/acme/x/releases/download/1.2.0/a"), "codeberg.org"),
		("github.com", host("https://github.com/acme/x/releases/download/1.2.0/a"), "none"),
		("sourcehut", host("https://git.sr.ht/~acme/x/a"), "git.sr.ht"),
		("a look-alike", host("https://gitlab.com.evil.com/group/x/a"), "none"),
		("another instance", host("https://gitlab.example.org/group/x/a"), "none"),
	]) == []
		and wrong([
			("a permanent link", outside(permanent("group/sub/x", "1.2.0", "a")), Bool.True),
			("the API", outside("https://gitlab.com/api/v4/projects/1/packages/generic/x/1/a"), Bool.True),
			("a look-alike", outside("https://gitlab.com.evil.com/group/x/a"), Bool.False),
			("github.com", outside("https://github.com/acme/x/a"), Bool.False),
		]) == []
}

# R-HO4 R-DI11: only a permanent link has an index. Another URL of gitlab.com stays an anchor, as before this slice.
expect {
	kind = |url| match Index.direct_kind(url) {
		Indexed => "indexed"
		Fixed(host) => "fixed ${host}"
	}
	registry = "https://gitlab.com/api/v4/projects/1/packages/generic/x/1.2.0/${h1}.tar.zst"
	wrong([
		("a permanent link", kind(permanent("group/sub/x", "1.2.0", "${h1}.tar.zst")), "indexed"),
		("the package registry", kind(registry), "fixed gitlab.com"),
		("the form of github.com", kind("https://gitlab.com/group/x/releases/download/1.2.0/${h1}.tar.zst"), "fixed gitlab.com"),
	]) == []
		and Index.from_host(permanent("group/sub/x", "1.2.0", "${h1}.tar.zst"))
		and !Index.from_host(registry)
}
