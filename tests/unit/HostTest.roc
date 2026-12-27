import lib.Age
import lib.Alias
import lib.Fail
import lib.Host
import lib.Ident
import lib.IndexQuery
import lib.Intent
import lib.IntentEdit
import lib.Lookup
import lib.Ref
import lib.Scope
import lib.ToolsPlan
import lib.ToolsToml

HostTest :: [].{}

# Slice 353a (docs/slices/353a-host-names.md): host names. No request: all pure.
# R-HO1 to R-HO3 are proposals of that slice file. The failure text of an unknown prefix is a proposal (TW24).
# A comment `GUARD` marks an `expect` that is green before the code step.

# A hash that `Ident.of_url` reads.
h = "EUQ59oYxaBxvFpFSYhbkNUcMgDyiuG8TvXSTXttvA9jc"

url = |place| "https://${place}/releases/download/1.2.0/${h}.tar.zst"

shown_text = |shown| match shown {
	Ok(s) => s
	Err(None) => "-"
}

# `<host> <kind> <repo> <shown>`, `none`, or `unknown <prefix>`.
of_name_view = |name| match Host.of_name(name) {
	Ok(got) => {
		# Slice 353l: `own` is a kind that is none of these.
		kind = if (got.host.kind == Github) "github" else if (got.host.kind == Forgejo) "forgejo" else if (got.host.kind == Gitlab) "gitlab" else if (got.host.kind == Git) "git" else "own"
		"${got.host.host} ${kind} ${got.repo} ${shown_text(got.shown)}"
	}
	Err(UnknownPrefix(p)) => "unknown ${p}"
	Err(_) => "none"
}

# R-HO1 R-SC7 R-ID3: the prefix form and (for GitHub) the bare form of one repository give the same host and repository. A third part is the shown name.
expect {
	rows = [
		("acme/x", "github.com github acme/x -"),
		("github:acme/x", "github.com github acme/x -"),
		("github:acme/x/engine", "github.com github acme/x engine"),
		("codeberg:acme/x", "codeberg.org forgejo acme/x -"),
		("codeberg:acme/x/engine", "codeberg.org forgejo acme/x engine"),
		("pubsolar:acme/x", "git.pub.solar forgejo acme/x -"),
		("codefloe:acme/x", "codefloe.com forgejo acme/x -"),
		("sourcehut:~acme/x", "git.sr.ht own ~acme/x -"),
		("tangled:acme.example/x", "tangled.org git acme.example/x -"),
	]
	bad = rows.keep_if(|(name, want)| of_name_view(name) != want).map(|(name, _)| "${name}: ${of_name_view(name)}")
	dbg bad
	bad == []
}

# R-HO1 R-HO3: an unknown prefix is named. A host name is compared as a whole: a look-alike host and a short name are no host of the table.
expect {
	rows = [
		("foo:acme/x", "unknown foo"),
		("Codeberg:acme/x", "unknown Codeberg"),
		("Gitlab:acme/x", "unknown Gitlab"),
		("sourcehut:acme/x", "none"),
		("rad:acme/x", "unknown rad"),
		("codefloe.org/acme/x", "none"),
		("codeberg.org.evil.com/acme/x", "none"),
		("c0deberg.org/acme/x", "none"),
		("git.example.org/acme/x", "none"),
		("x", "none"),
	]
	bad = rows.keep_if(|(name, want)| of_name_view(name) != want).map(|(name, _)| "${name}: ${of_name_view(name)}")
	dbg bad
	bad == []
}

# R-HO1: the name as Talon holds it. GitHub has no prefix, each other host of the table has one.
expect {
	written = |name| Host.of_name(name).map_ok(|got| Host.name_of(got)) ?? "none"
	rows = [
		("acme/x", "acme/x"),
		("github:acme/x", "acme/x"),
		("github:acme/x/engine", "acme/x/engine"),
		("codeberg:acme/x", "codeberg:acme/x"),
		("codeberg:acme/x/engine", "codeberg:acme/x/engine"),
		("pubsolar:acme/x", "pubsolar:acme/x"),
		("codefloe:acme/x", "codefloe:acme/x"),
	]
	bad = rows.keep_if(|(name, want)| written(name) != want).map(|(name, _)| "${name}: ${written(name)}")
	dbg bad
	bad == []
}

# R-HO1 R-ID3: the host and the repository of a URL. The whole host name is compared.
expect {
	view = |u| match Host.of_url(u) {
		Ok(got) => "${got.host.host} ${got.repo}"
		Err(NoHost) => "none"
	}
	rows = [
		(url("github.com/acme/x"), "github.com acme/x"),
		(url("codeberg.org/acme/x"), "codeberg.org acme/x"),
		(url("git.pub.solar/acme/x"), "git.pub.solar acme/x"),
		(url("codefloe.com/acme/x"), "codefloe.com acme/x"),
		(url("codeberg.org.evil.com/acme/x"), "none"),
		(url("example.com/acme/x"), "none"),
	]
	bad = rows.keep_if(|(u, want)| view(u) != want).map(|(u, _)| "${u}: ${view(u)}")
	dbg bad
	bad == []
}

# The name of a parsed ref, or the failure line. A ref with a name of a host is never `Bare` (R-AD2: no search).
ref_view = |text, scope| match Ref.parse(text, scope, Bool.False) {
	Ok(ref) => if (ref.form == Bare) "bare ${ref.name}" else ref.name
	Err(fail) => "${fail.kind.code().to_str()} ${fail.message}"
}

# R-HO1 R-SL1 R-SC7: `Ref.parse` gives the written name, in each scope of a package or a tool. The selector stays.
expect {
	rows = [
		("github:acme/x", Scope.Install, "acme/x"),
		("github:acme/x@^1", Scope.Project, "acme/x"),
		("github:acme/x/engine", Scope.X, "acme/x/engine"),
		("codeberg:acme/x", Scope.Install, "codeberg:acme/x"),
		("codeberg:acme/x@1.2.0", Scope.Project, "codeberg:acme/x"),
		("codeberg:acme/x/engine", Scope.Tool, "codeberg:acme/x/engine"),
		("pubsolar:acme/x", Scope.Tool, "pubsolar:acme/x"),
		("codefloe:acme/x", Scope.Install, "codefloe:acme/x"),
	]
	bad = rows.keep_if(|(text, scope, want)| ref_view(text, scope) != want).map(|(text, scope, _)| "${text}: ${ref_view(text, scope)}")
	dbg bad
	bad == []
}

# R-HO1: `<host>/<path>` of a host of the table is refused (exit 2), and the text gives the prefix form. The quoted name has no selector. The text is a proposal (TW24).
expect {
	refused = |name, written| "2 '${name}' is not a package name. Write ${written}."
	rows = [
		("github.com/acme/x", Scope.Install, refused("github.com/acme/x", "github:acme/x")),
		("github.com/acme/x@^1", Scope.Project, refused("github.com/acme/x", "github:acme/x")),
		("GitHub.com/acme/x", Scope.Tool, refused("GitHub.com/acme/x", "github:acme/x")),
		("github.com/acme/x/engine", Scope.X, refused("github.com/acme/x/engine", "github:acme/x/engine")),
		("codeberg.org/acme/x", Scope.Install, refused("codeberg.org/acme/x", "codeberg:acme/x")),
		("Codeberg.org/acme/x@1.2.0", Scope.Project, refused("Codeberg.org/acme/x", "codeberg:acme/x")),
		("codeberg.org/acme/x/engine", Scope.Tool, refused("codeberg.org/acme/x/engine", "codeberg:acme/x/engine")),
		("git.pub.solar/acme/x", Scope.Tool, refused("git.pub.solar/acme/x", "pubsolar:acme/x")),
		("codefloe.com/acme/x", Scope.Install, refused("codefloe.com/acme/x", "codefloe:acme/x")),
	]
	bad = rows.keep_if(|(text, scope, want)| ref_view(text, scope) != want).map(|(text, scope, _)| "${text}: ${ref_view(text, scope)}")
	dbg bad
	bad == []
}

# R-HO1: a host of the table with a rest that is not `owner/repo[/<shown>]` keeps the present bad-name text.
expect {
	texts = ["codeberg.org/x", "github.com/x", "codeberg.org/a/b/c/d"]
	want = |text| "2 '${text}' is not a package name: use a short name, owner/repo or host/path"
	bad = texts.keep_if(|text| ref_view(text, Scope.Install) != want(text)).map(|text| ref_view(text, Scope.Install))
	dbg bad
	bad == []
}

# R-HO1: an unknown prefix is a usage failure (exit 2) that lists the prefixes. The text is a proposal (TW24).
expect {
	list = "The prefixes are github:, codeberg:, pubsolar:, codefloe:, gitlab:, sourcehut: and tangled:."
	rows = [
		("foo:acme/x", Scope.Install, "2 'foo:acme/x' has the unknown prefix 'foo:'. ${list}"),
		("foo:acme/x@^1", Scope.Tool, "2 'foo:acme/x' has the unknown prefix 'foo:'. ${list}"),
		("Codeberg:acme/x", Scope.Project, "2 'Codeberg:acme/x' has the unknown prefix 'Codeberg:'. ${list}"),
		("rad:acme/x", Scope.Install, "2 'rad:acme/x' has the unknown prefix 'rad:'. ${list}"),
	]
	bad = rows.keep_if(|(text, scope, want)| ref_view(text, scope) != want).map(|(text, scope, _)| "${text}: ${ref_view(text, scope)}")
	dbg bad
	bad == []
}

# R-HO1 R-CH3: a reserved word is never a prefix, and a prefix needs `owner/repo`: each is a usage failure (exit 2). `codeberg:x` must not be a short name, so it never goes in `?short=` (R-RG4).
expect {
	texts = ["roc:acme/x", "talon:acme/x", "http:acme/x", "file:acme/x", "nightly:acme/x", "codeberg:x", "codeberg:"]
	bad = texts.keep_if(
		|text| match Ref.parse(text, Scope.Install, Bool.False) {
			Err(fail) => fail.kind.code() != 2
			Ok(_) => Bool.True
		},
	)
	dbg bad
	bad == []
}

# GUARD R-SC7: a host with no prefix, a URL typed as a name and a short name are read as before.
expect {
	ref_view("example.com/pkgs/json", Scope.Install) == "example.com/pkgs/json"
		and ref_view("acme/x", Scope.Install) == "acme/x"
		and ref_view("json", Scope.Install) == "bare json"
		and ref_view("https://github.com/acme/x", Scope.Install) == "2 'https://github.com/acme/x' is not a package name: use a short name, owner/repo or host/path"
}

name_of_url = |u| match Ident.of_url(u) {
	Ok(ident) => ident.name ?? "no name"
	Err(Foreign) => "foreign"
}

# R-ID3 R-HO1: the name of a release URL of a Forgejo host of the table has the prefix, with the shown part of a file prefix. The label has the same name (R-ID4).
expect {
	prefixed = "https://codeberg.org/acme/x/releases/download/1.2.0/engine-${h}.tar.zst"
	rows = [
		(url("codeberg.org/acme/x"), "codeberg:acme/x"),
		(prefixed, "codeberg:acme/x/engine"),
		(url("git.pub.solar/acme/x"), "pubsolar:acme/x"),
		(url("codefloe.com/acme/x"), "codefloe:acme/x"),
	]
	bad = rows.keep_if(|(u, want)| name_of_url(u) != want).map(|(u, _)| "${u}: ${name_of_url(u)}")
	label = Ident.of_url(url("codeberg.org/acme/x")).map_ok(|i| i.label)
	dbg bad
	bad == [] and label == Ok(Ok("codeberg:acme/x@1.2.0"))
}

# GUARD R-ID3 R-HO2: a GitHub name has no prefix, and a host that is not in the table has no name.
expect {
	name_of_url(url("github.com/acme/x")) == "acme/x"
		and name_of_url(url("example.com/acme/x")) == "no name"
		and name_of_url(url("codeberg.org.evil.com/acme/x")) == "no name"
}

# R-HO3 R-DI2: a name of another host is never a GitHub repository, so no command asks GitHub for the owner `codeberg:acme`.
expect {
	names = ["codeberg:acme/x", "codeberg:acme/x/engine", "pubsolar:acme/x", "codefloe:acme/x"]
	bad = names.keep_if(|name| Ident.github_repo(name).is_ok())
	dbg bad
	bad == []
}

# R-C12 R-HO1: a pattern can have a prefix. A pattern with `codeberg:` matches that host only, one with `github:` or with no prefix matches GitHub only.
expect {
	rows = [
		("codeberg:acme/*", "codeberg:acme/x", Bool.True),
		("codeberg:acme/x", "codeberg:Acme/X", Bool.True),
		("codeberg:acme/*", "acme/x", Bool.False),
		("codeberg:acme/*", "pubsolar:acme/x", Bool.False),
		("github:acme/*", "acme/x", Bool.True),
		("github:acme/x", "acme/x", Bool.True),
		("github:acme/*", "codeberg:acme/x", Bool.False),
	]
	bad = rows.keep_if(|(pattern, name, want)| Age.matches({ pattern, name: Ok(name) }) != want or Age.check(pattern).is_err())
	dbg bad
	bad == []
}

# GUARD R-C12: `acme/*` matches GitHub only, and an unknown prefix is no pattern.
expect {
	!Age.matches({ pattern: "acme/*", name: Ok("codeberg:acme/x") })
		and Age.matches({ pattern: "acme/*", name: Ok("acme/x") })
		and Age.check("foo:acme/*").is_err()
}

# A scoped variable of the host `host` with the name `name`.
scoped = |form, name, host, free, movable| {
	variable: { group: { form, series: "1" }, name: Ok(name), is_platform: Bool.False, host, patched: Bool.False, uses: [], ranges: [{ range: "^1", from: "/p/talon.toml:2" }] },
	free,
	movable,
	any_series: Bool.False,
	note: Err(None),
}

cb_form = "codeberg.org/acme/x/releases/download/{v}/"

gh_form = "github.com/acme/y/releases/download/{v}/"

# R-RG4 R-DI11 (the privacy test of the slice): a variable of another host has a name now, and its group never goes to a registry: not in the first query and not in the second one of a held move.
expect {
	list = [
		scoped(cb_form, "codeberg:acme/x", Fixed("codeberg.org"), Bool.True, Bool.False),
		scoped(gh_form, "acme/y", Indexed, Bool.True, Bool.False),
		scoped(cb_form, "codeberg:acme/x", Fixed("codeberg.org"), Bool.False, Bool.True),
	]
	first = IndexQuery.groups(list).map(|g| g.group)
	second = IndexQuery.second_groups(list).map(|g| g.group)
	dbg (first, second)
	first == [gh_form] and second == []
}

# GUARD R-RG4 R-DI11: `tln outdated` sends no group of another host.
expect {
	v = scoped(cb_form, "codeberg:acme/x", Fixed("codeberg.org"), Bool.True, Bool.False).variable
	IndexQuery.report_groups([v]) == []
}

entities = Lookup.build([
	{ alias: "x", what: Release({ name: "codeberg:acme/roc-parser", series: "1", version: "1.0.0" }), role: Direct },
])

found_view = |text| match Ref.parse(text, Scope.Project, Bool.False) {
	Ok(ref) => match Lookup.find(Scope.Project, ref, entities) {
		Ok(Existing({ alias: a, .. })) => a
		Ok(New(n)) => "new ${n}"
		Err({ fail, .. }) => fail.message
	}
	Err(fail) => fail.message
}

# R-SN3 R-SC8: a package of another host never matches a short name.
expect {
	found_view("parser") == "'parser' is not in the project" and found_view("roc-parser") == "'roc-parser' is not in the project"
}

# R-SC7 R-HO1: its full name with the prefix finds it (`why`, `add`). The `host/path` spelling is refused.
expect {
	found_view("codeberg:acme/roc-parser") == "x"
		and found_view("codeberg.org/acme/roc-parser") == "'codeberg.org/acme/roc-parser' is not a package name. Write codeberg:acme/roc-parser."
}

# GUARD R-SC7 R-HO3 R-AD8: the GitHub name of the same owner and repository is another package, and the default alias has no prefix.
expect {
	found_view("acme/roc-parser") == "'acme/roc-parser' is not in the project" and Alias.default("codeberg:acme/roc-json") == "json"
}

talon_text =
	\\[dependencies]
	\\a = "github:acme/a@^1"
	\\b = "codeberg:acme/b@^1"
	\\c = "codeberg:acme/c@^1"
	\\d = "acme/d@^1"
	\\
	\\[tools]
	\\app = { ref = "codeberg:acme/app@^1" }
	\\gh = { ref = "github:acme/gh@^1" }

# R-I2 R-I8 R-HO1: a name in a value of `talon.toml` is read the same way, so `github:acme/a` and `acme/a` are one package.
expect {
	got = match Intent.read({ path: "/p/talon.toml", text: talon_text, role: Root }) {
		Ok(r) => r.intent.deps.map(|d| d.name ?? "-")
		Err(fail) => [fail.message]
	}
	dbg got
	got == ["acme/a", "codeberg:acme/b", "codeberg:acme/c", "acme/d"]
}

# R-PT1 R-HO1: a `ref` of `[tools]` with a host is a ref, and its app has the written name.
expect {
	got = match Intent.read({ path: "/p/talon.toml", text: talon_text, role: Root }) {
		Ok(r) => r.intent.tools.map(|t| ToolsToml.app_of(t.ref))
		Err(fail) => [fail.message]
	}
	dbg got
	got == ["codeberg:acme/app", "acme/gh"]
}

# R-HO1 R-HO2: the one function of the implicit default host. A name with no prefix and no host gets `github:`. A prefix and a `host/path` text stay, also `github.com/`.
expect {
	rows = [
		("acme/x", "github:acme/x"),
		("acme/x/pkg", "github:acme/x/pkg"),
		("acme/x@^1", "github:acme/x@^1"),
		("github.com/acme/x", "github.com/acme/x"),
		("GitHub.com/acme/x@^1", "GitHub.com/acme/x@^1"),
		("github:acme/x", "github:acme/x"),
		("codeberg:acme/x", "codeberg:acme/x"),
		("codefloe:acme/x/pkg@=1.0.0", "codefloe:acme/x/pkg@=1.0.0"),
		("example.com/pkgs/json", "example.com/pkgs/json"),
	]
	bad = rows.keep_if(|(name, want)| Host.with_default_host(name) != want).map(|(name, _)| "${name}: ${Host.with_default_host(name)}")
	dbg bad
	bad == []
}

# R-HO2 R-AD23 R-NI1 (slice 353a): each write of a value of `talon.toml` gives a GitHub name the prefix: a new or moved key (`apply`), the full name of a short key (`set_values`) and a key that
# only gets a new name (`rename`). A name that has `github:` keeps one. A value with only a range and an entry that is not written stay.
expect {
	path = "/p/talon.toml"
	text = "[dependencies]\nkeep = \"acme/keep@^1\"\nkn = \"acme/known@^1.0\" # c\nshort = \"^1\"\n\n[overrides]\nov = \"^2\"\n"
	applied = IntentEdit.apply({ path, text, writes: [{ key: "a", value: "acme/a@^1" }, { key: "b", value: "github:acme/b@^1" }, { key: "c", value: "codeberg:acme/c@^1" }, { key: "short", value: "^2" }] })
	set = IntentEdit.set_values({ path, text, writes: [{ table: Overrides, key: "ov", value: "acme/ov@^2" }] })
	renamed = IntentEdit.rename({ path, text, renames: [{ from: "kn", to: "known" }] })
	dbg (applied, set, renamed)
	applied == Ok("[dependencies]\nkeep = \"acme/keep@^1\"\nkn = \"acme/known@^1.0\" # c\nshort = \"^2\"\na = \"github:acme/a@^1\"\nb = \"github:acme/b@^1\"\nc = \"codeberg:acme/c@^1\"\n\n[overrides]\nov = \"^2\"\n")
		and set == Ok("[dependencies]\nkeep = \"acme/keep@^1\"\nkn = \"acme/known@^1.0\" # c\nshort = \"^1\"\n\n[overrides]\nov = \"github:acme/ov@^2\"\n")
		and renamed == Ok("[dependencies]\nkeep = \"acme/keep@^1\"\nknown = \"github:acme/known@^1.0\" # c\nshort = \"^1\"\n\n[overrides]\nov = \"^2\"\n")
}

# R-HO2 R-PT19 (slice 353a): each write of an entry of `[tools]` gives the `ref` the prefix, also when only the `url` or the `bin` changes. An entry that is not written stays.
expect {
	path = "/p/talon.toml"
	other = "o = { ref = \"acme/o\" }"
	text = "[tools]\n${other}\na = { ref = \"acme/a@^1\", url = \"u\" }\n"
	put = ToolsToml.put({ path, text, key: "a", ref: "github:acme/a@^1", url: "v" })
	bin = ToolsToml.put_bin({ path, text, key: "a", bin: [] })
	dropped = ToolsToml.drop_bin({ path, text: "[tools]\n${other}\na = { ref = \"acme/a@^1\", url = \"u\", bin = {} }\n", key: "a" })
	dbg (put, bin, dropped)
	put == Ok("[tools]\n${other}\na = { ref = \"github:acme/a@^1\", url = \"v\" }\n")
		and bin == Ok("[tools]\n${other}\na = { ref = \"github:acme/a@^1\", url = \"u\", bin = {} }\n")
		and dropped == Ok("[tools]\n${other}\na = { ref = \"github:acme/a@^1\", url = \"u\" }\n")
}

# `<exit code> <message>` of the read of a `talon.toml`, else `read`.
file_view = |text| match Intent.read({ path: "/p/talon.toml", text, role: Root }) {
	Ok(_) => "read"
	Err(fail) => "${fail.kind.code().to_str()} ${fail.message}"
}

# The present form of a bad value of a file (R-TF4, R-TF8).
bad_value = |why| "19 /p/talon.toml:2: ${why}\nA newer tln may know this value. Update tln: tln tool update talon"

# R-TF8 (slice 353a, Q757): a `<host>/<path>` name has no hint line: a newer tln refuses it too.
host_value = |why| "19 /p/talon.toml:2: ${why}"

# R-TF4 R-TF8 R-HO1 R-EC19: in a file, an unknown prefix and a bad prefixed name are a bad value (exit 19), not a usage failure. The texts are a proposal (TW24).
expect {
	list = "The prefixes are github:, codeberg:, pubsolar:, codefloe:, gitlab:, sourcehut: and tangled:."
	rows = [
		("[dependencies]\nlib = \"foo:acme/lib@^1\"\n", bad_value("dependencies.lib: 'foo:acme/lib' has the unknown prefix 'foo:'. ${list}")),
		("[overrides]\nlib = \"rad:acme/lib@^1\"\n", bad_value("overrides.lib: 'rad:acme/lib' has the unknown prefix 'rad:'. ${list}")),
		("[dependencies]\nlib = \"codeberg:lib@^1\"\n", bad_value("dependencies.lib: 'codeberg:lib' is not a package name: use a short name, owner/repo or host/path")),
		("[tools]\napp = { ref = \"foo:acme/app@^1\" }\n", bad_value("tools.app.ref: 'foo:acme/app' has the unknown prefix 'foo:'. ${list}")),
		("[dependencies]\nlib = \"codeberg.org/acme/lib@^1\"\n", host_value("dependencies.lib: 'codeberg.org/acme/lib' is not a package name. Write codeberg:acme/lib.")),
		("[overrides]\nlib = \"github.com/acme/lib@^1\"\n", host_value("overrides.lib: 'github.com/acme/lib' is not a package name. Write github:acme/lib.")),
		("[tools]\napp = { ref = \"github.com/acme/app@^1\" }\n", host_value("tools.app.ref: 'github.com/acme/app' is not a package name. Write github:acme/app.")),
	]
	bad = rows.keep_if(|(text, want)| file_view(text) != want).map(|(text, _)| file_view(text))
	dbg bad
	bad == []
}

# GUARD R-C12 R-TF4: a pattern with an unknown prefix is a bad value with the present text.
expect {
	file_view("[resolution]\nmin-release-age-exclude = [\"rad:acme/*\"]\n") == bad_value("resolution.min-release-age-exclude: 'rad:acme/*' must be owner/repo or owner/*")
}
