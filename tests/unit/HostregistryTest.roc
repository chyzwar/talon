import lib.AuditReport
import lib.ClosureIndex
import lib.ClosureRequest
import lib.FullName
import lib.Host
import lib.Ident
import lib.Index
import lib.IndexQuery
import lib.InstallPlan
import lib.Intent
import lib.Locked
import lib.Mode
import lib.Net
import lib.PrivacyGuard
import lib.Project
import lib.ResolveBase
import lib.Roots
import lib.Vars

HostregistryTest :: [].{}

# Slice 353d (docs/slices/353d-hosts-with-registry.md, Design Q761): packages of codeberg.org, git.pub.solar and codefloe.com in a run with a registry. All pure.
# The texts are proposals (TW24). `Q761-<n>` names the question of that file that a row depends on. A comment `GUARD` marks an `expect` that is green before the code step.

h1 = "7vqcxRy8v7AeYcCSstUq6Pjx8PuvoVvxdmhXvUYjTa21"

h2 = "EUQ59oYxaBxvFpFSYhbkNUcMgDyiuG8TvXSTXttvA9jc"

h3 = "ETX49rRcEPgWszPhqs7vdTKdSKuJuCJHiWWzw8BF5QMt"

release = |on, repo, tag, hash| "https://${on}/acme/${repo}/releases/download/${tag}/${hash}.tar.zst"

form = |on, repo| "${on}/acme/${repo}/releases/download/{v}/"

# The rows that are not as expected: (label, expected, got).
wrong = |rows| rows.keep_if(|(_, got, want)| got != want).map(|(label, got, want)| (label, want, got))

# A request of `tln update` with the fields that no function of this module reads set to empty values.
request : [Off, Setting(Try(Str, [Unset])), Read(ResolveBase.Query), Compilers(ResolveBase.Query), Fell({ registry : Str, cause : Str })], ClosureIndex.Source, Str -> ResolveBase.Request
request = |registry, index, dir| {
	project = match Project.find({ file: Err(Unset), walk: [{ dir, names: ["main.roc"], toml: Err(None) }], members: [] }) {
		Ok(p) => p
		Err(_) => crash "no project"
	}
	roots = match Roots.from_env([("HOME", "${dir}/home")]) {
		Ok(r) => r
		Err(_) => crash "no roots"
	}
	{
		command: Update,
		names: [],
		fixed: [],
		frozen: Bool.False,
		no_check: Bool.False,
		project,
		roots,
		net: Net.from_env([]),
		now: 1792065600,
		offline: Bool.False,
		strategy: Err(Unset),
		nightly: Err(Unset),
		compiler: Err(NoCompiler),
		selected: "",
		none: Stop,
		index,
		registry,
		toolchain: Err(Unset),
		snapshot: Err(Unset),
		dry_run: Bool.False,
		add: { as_platform: Bool.False, as_alias: Err(Unset), no_pin: Bool.False },
		prompt: { mode: Mode.from_env({ env: Dict.empty(), json: Bool.False }), yes: Bool.False, quiet: Bool.False, rename_keys: Err(NoFlag), allow_moves: Err(NoFlag) },
		downloads: { auto: Ask, allow: Err(NoFlag), probe: Err(NoFlag), env: [] },
		probe: { no_probe: Bool.False, slots: Err(Unset) },
	}
}

query = |snapshot| { origin: "https://r.example", snapshot, window: None, listed: Bool.False, share: Err(Unset), source: "" }

# R-HO4 R-HO3 R-RG9 R-DT3 (Q761-1, Q761-3): does the run read the release lists of the Forgejo hosts from the hosts? One row for each value of `registry`. Only `log:<n>` and a setting that is not read yet say no.
expect {
	reads = |registry, index| ResolveBase.reads_hosts(request(registry, index, "/p"))
	fell = Fell({ registry: "https://r.example", cause: "no answer in 20 s" })
	bad = wrong([
		("Off: direct", reads(Off, Direct), Bool.True),
		("Off: --offline with a registry", reads(Off, Offline("https://r.example")), Bool.True),
		("Read, no snapshot", reads(Read(query(None)), Direct), Bool.True),
		("Read, a time", reads(Read(query(Time(1792000000))), Direct), Bool.True),
		("Read, log:50", reads(Read(query(Log(50))), Direct), Bool.False),
		("Compilers, no snapshot", reads(Compilers(query(None)), Direct), Bool.True),
		("Compilers, log:50", reads(Compilers(query(Log(50))), Direct), Bool.False),
		("Fell", reads(fell, Direct), Bool.True),
		("Setting: not read yet", reads(Setting(Err(Unset)), Direct), Bool.False),
		("Setting: the flag direct is not read yet", reads(Setting(Ok("direct")), Direct), Bool.False),
	])
	dbg bad
	bad == []
}

# R-HO4 R-AP28: the release list of the URL comes from its own host, also with a registry. For such a URL the answer `unknown` of the registry gives no `fixed:` line and no anchor.
expect {
	bad = wrong([
		("github.com", Index.from_host(release("github.com", "x", "1.0.0", h1)), Bool.False),
		("codeberg.org", Index.from_host(release("codeberg.org", "x", "1.0.0", h1)), Bool.True),
		("git.pub.solar", Index.from_host(release("git.pub.solar", "x", "1.0.0", h1)), Bool.True),
		("codefloe.com", Index.from_host(release("codefloe.com", "x", "1.0.0", h1)), Bool.True),
		("a host that is not in the table", Index.from_host(release("example.org", "x", "1.0.0", h1)), Bool.False),
		("a look-alike", Index.from_host(release("codeberg.org.example.com", "x", "1.0.0", h1)), Bool.False),
		("a path", Index.from_host("../lib/main.roc"), Bool.False),
	])
	dbg bad
	bad == []
}

variable = |name, on, range| { group: { form: form(on, "x"), series: "1" }, name: Ok(name), is_platform: Bool.False, host: Indexed, patched: Bool.False, uses: [], ranges: [{ range, from: "talon.toml:2" }] }

scope = |name, on, range, free, movable| { variable: variable(name, on, range), free, movable, any_series: Bool.False, note: Err(None) }

# R-RG4 R-HO3 R-AP16 R-ID3: the groups of the closure query, of the second query and of the query of `outdated`: only the group of github.com, also for the same `owner/repo` and for a variable that is marked `Indexed`.
expect {
	forms = |items| items.map(|i| i.group)
	mixed = |free, movable| [scope("codeberg:acme/x", "codeberg.org", "^1.0", free, movable), scope("acme/x", "github.com", "^1.1", free, movable), scope("pubsolar:acme/x", "git.pub.solar", "^1.2", free, movable), scope("codefloe:acme/x", "codefloe.com", "^1.3", free, movable)]
	only = [form("github.com", "x")]
	bad = wrong([
		("the first query", forms(IndexQuery.groups(mixed(Bool.True, Bool.False))), only),
		("the second query: the movable variables", forms(IndexQuery.second_groups(mixed(Bool.False, Bool.True))), only),
		("the second query of Forgejo variables only: no group, so no second request", forms(IndexQuery.second_groups([scope("codeberg:acme/x", "codeberg.org", "^1.0", Bool.False, Bool.True)])), []),
		("outdated", forms(IndexQuery.report_groups(mixed(Bool.True, Bool.False).map(|s| s.variable))), only),
	])
	dbg bad
	bad == [] and IndexQuery.groups(mixed(Bool.True, Bool.False)).map(|g| g.range) == [Ok("^1.1")]
}

# R-AP16 R-ID3 R-ID7 (slice 348, Q761): GUARD. `merge_groups` compares the whole group text: 2 hosts with the same `owner/repo` stay 2 items, and no range gets wider by the other. (No caller gives it a group of a Forgejo host: the row above.)
expect {
	item = |on, range| { group: form(on, "x"), series: Err(None), range: Ok(range) }
	got = ClosureRequest.merge_groups([item("github.com", "^1.1"), item("codeberg.org", "^1.0"), item("github.com", "^1.2")]).map(|g| (g.group, g.range))
	got == [(form("github.com", "x"), Ok(">=1.1.0, <2.0.0")), (form("codeberg.org", "x"), Ok("^1.0"))]
}

# R-HO4 R-OUT2 R-J3 (TW24, Q761-3): the line of the first entry of a host in the project. One line for each host, in the order of the names; none for a host that an entry has, for github.com, for another host and with `direct`.
expect {
	notes = |registry, names, entries| InstallPlan.host_notes({ registry, names, entries })
	cb = "codeberg.org is not in the registry: tln reads it directly"
	ps = "git.pub.solar is not in the registry: tln reads it directly"
	gh = release("github.com", "x", "1.0.0", h1)
	bad = wrong([
		("a new host", notes(Bool.True, ["codeberg:acme/x"], [gh]), [cb]),
		("the host has an entry of another package", notes(Bool.True, ["codeberg:acme/x"], [gh, release("codeberg.org", "y", "1.0.0", h2)]), []),
		("2 names of a new host", notes(Bool.True, ["codeberg:acme/x", "codeberg:acme/y"], []), [cb]),
		("2 new hosts, in the order of the names", notes(Bool.True, ["pubsolar:acme/x", "acme/x", "codeberg:acme/y"], [gh]), [ps, cb]),
		("one host is new", notes(Bool.True, ["pubsolar:acme/x", "codeberg:acme/y"], [release("git.pub.solar", "y", "1.0.0", h2)]), [cb]),
		("a name of github.com", notes(Bool.True, ["acme/x"], []), []),
		("a short key", notes(Bool.True, ["x"], []), []),
		("no name", notes(Bool.True, [], [release("codeberg.org", "y", "1.0.0", h2)]), []),
		("direct", notes(Bool.False, ["codeberg:acme/x"], [gh]), []),
	])
	dbg bad
	bad == []
}

# R-DT3 R-HO4 R-C7 (TW24, Q761-1): the stop for a new name with a snapshot `log:<n>`.
expect {
	fail = FullName.no_log({ name: "codeberg:acme/x", log: 50 })
	fail.line() == "tln: error[usage]: 'codeberg:acme/x' is not on github.com, and the snapshot log:50 has packages of github.com only. Use a UTC time for the snapshot, or put the release URL in the header."
}

# R-ID2 (Q760-2): the letter case of the owner and the repository has no effect for each host of the table. The host, the rest of the form and another host are exact text.
expect {
	same = |a, b| Ident.same_form(a, b)
	other_case = |on| "${on}/Acme/X/releases/download/{v}/"
	bad = wrong([
		("github.com", same(form("github.com", "x"), other_case("github.com")), Bool.True),
		("codeberg.org", same(form("codeberg.org", "x"), other_case("codeberg.org")), Bool.True),
		("git.pub.solar", same(form("git.pub.solar", "x"), other_case("git.pub.solar")), Bool.True),
		("codefloe.com", same(form("codefloe.com", "x"), other_case("codefloe.com")), Bool.True),
		("a host that is not in the table", same(form("example.org", "x"), other_case("example.org")), Bool.False),
		("2 hosts, the same owner and repository", same(form("github.com", "x"), form("codeberg.org", "x")), Bool.False),
		("2 Forgejo hosts", same(form("codeberg.org", "x"), form("git.pub.solar", "x")), Bool.False),
		("another letter case of the host", same(form("codeberg.org", "x"), form("Codeberg.org", "x")), Bool.False),
		("another letter case of the rest", same(form("codeberg.org", "x"), "codeberg.org/acme/x/Releases/download/{v}/"), Bool.False),
		("another repository", same(form("codeberg.org", "x"), form("codeberg.org", "y")), Bool.False),
	])
	dbg bad
	bad == []
}

member = |header, toml_text| {
	locked = match Locked.read({ path: "/p/main.roc", text: header }) {
		Ok(l) => l
		Err(e) => crash e.line()
	}
	toml = match Intent.read({ path: "/p/talon.toml", text: toml_text, role: Standalone }) {
		Ok({ intent, .. }) => Ok({ path: "/p/talon.toml", intent })
		Err(e) => crash e.line()
	}
	{ file: "/p/main.roc", locked, toml }
}

header = |entries| "app [main!] {\n${Str.join_with(entries.map(|e| "\t${e},"), "\n")}\n}\n"

pf = "pf: platform \"${release("github.com", "pfx", "0.1.0", h3)}\""

wants_of = |one| match Vars.build({ members: [one], priority: Err(Unset) }) {
	Ok(b) => b.wants
	Err(e) => crash e.line()
}

# R-ID3 R-I8 R-I9 R-AD39 (Q761, slice 351): GUARD. A key and a new name with the same `owner/repo` on 2 hosts are 2 packages: `stale` looks at the entries of its own host only, and `wants_of_add` takes no want out for the name of the other host, and stops when the key is the same.
expect {
	text = "[dependencies]\ng = \"acme/x@^1\"\nc = \"codeberg:acme/x@^1\"\n"
	empty = wants_of(member(header([pf]), text))
	add = |name, key| Vars.wants_of_add(empty, [{ name, key, range: "^1" }], "/p/main.roc").map_ok(|left| left.map(|w| w.key)).map_err(|f| f.message)
	with_gh = wants_of(member(header([pf, "x: \"${release("github.com", "x", "1.0.0", h1)}\""]), text)).map(|w| (w.key, w.stale))
	with_cb = wants_of(member(header([pf, "x: \"${release("codeberg.org", "x", "1.0.0", h2)}\""]), text)).map(|w| (w.key, w.stale))
	bad = wrong([
		("the names", empty.map(|w| w.name ?? "short"), ["acme/x", "codeberg:acme/x"]),
		("add of the codeberg.org name with its key", add("codeberg:acme/x", "c") ?? ["stop"], ["g"]),
		("add of the github.com name with its key", add("acme/x", "g") ?? ["stop"], ["c"]),
	])
	stops = wrong([
		("the key of the other host", add("codeberg:acme/x", "g"), Err("/p/talon.toml:2: the key 'g' names acme/x, not codeberg:acme/x. Use --as <alias>.")),
	])
	dbg (bad, stops)
	bad == [] and stops == [] and with_gh == [("g", Ok("x")), ("c", Err(None))] and with_cb == [("g", Err(None)), ("c", Ok("x"))]
}

# R-AD34 R-I8 R-ID3 (Q761, slice 352): GUARD. A short key has one match, a package of github.com. It is not stale because of an entry of codeberg.org with the same `owner/repo`.
expect {
	one = member(header([pf, "cx: \"${release("codeberg.org", "x", "1.0.0", h2)}\""]), "[dependencies]\nx = \"^1\"\n")
	Vars.with_matches([one], wants_of(one), [{ short: "x", name: "acme/x" }]).map(|w| (w.key, w.name, w.stale)) == [("x", Ok("acme/x"), Err(None))]
}

# R-RG4 R-HO3 R-I2 (TW24, Q761-7): a short key that names a code host is no short name: a failure before the `?short=` request, so no registry gets the text.
expect {
	stop = |text| Vars.no_host_keys([{ key: "a", short: "a", from: "/p/talon.toml:2", range: "^1" }, { key: text, short: text, from: "/p/talon.toml:3", range: "^2" }]).map_err(|f| f.line())
	alias_text = |name| Err("tln: error[usage]: /p/talon.toml:3: '${name}' is the name of a package, and the key is an alias. Write <alias> = \"${name}@^2\".")
	bad = wrong([
		("a name of codeberg.org", stop("codeberg:acme/x"), alias_text("codeberg:acme/x")),
		("a name of github.com with its prefix", stop("github:acme/x"), alias_text("github:acme/x")),
		("no repository", stop("codeberg:x"), alias_text("codeberg:x")),
		("the host in place of the prefix", stop("codeberg.org/acme/x"), Err("tln: error[usage]: /p/talon.toml:3: 'codeberg.org/acme/x' is not a package name. Write codeberg:acme/x.")),
		("a short name", stop("codeberg"), Ok({})),
		("a short name with a line", stop("roc-codeberg"), Ok({})),
	])
	dbg bad
	bad == [] and Vars.no_host_keys([]) == Ok({})
}

# R-RG4 R-HO3: GUARD. The privacy guard asks GitHub about repositories of github.com only: a name, a group and a URL of a Forgejo host give no check, also with the same `owner/repo`.
expect {
	check = |sources| PrivacyGuard.repos_to_check({ sources, offline: Bool.False, frozen: Bool.False })
	other = [Url(release("codeberg.org", "x", "1.0.0", h2)), Group(form("git.pub.solar", "x"))]
	check(other) == Ok([]) and check(other.append(Url(release("github.com", "x", "1.0.0", h1)))) == Ok([{ owner: "acme", repo: "x" }])
}

# R-AU1 R-OUT2 (TW24, Q761-2): `tln audit` reads no release list of a Forgejo host, with a registry and with `direct`: the note says why for each such package. The other packages keep their text.
expect {
	report = |index| { index, checked: 0, findings: [], unused: [], no_yank_data: Bool.False, unindexed: [{ name: "codeberg:acme/x", version: "1.0.0", hash: h1 }, { name: "acme/y", version: "2.0.0", hash: h2 }], gone: [] }
	lines = |index| AuditReport.text(report(index)).split_on("\n").keep_if(|l| l.starts_with("note: not checked:"))
	host_line = "note: not checked: codeberg:acme/x 1.0.0: tln audit does not read the releases of codeberg.org"
	is_right = |index| match lines(index) {
		[a, b] => a == host_line and b.starts_with("note: not checked: acme/y 2.0.0: ") and !b.contains("does not read the releases of")
		_ => Bool.False
	}
	dbg (lines(Registry), lines(Direct))
	is_right(Registry) and is_right(Direct)
}

# R-HO3: GUARD for the tests above: the names of the 3 hosts are names of another host.
expect ["codeberg:acme/x", "pubsolar:acme/x", "codefloe:acme/x"].all(|n| Host.other_host(n)) and !Host.other_host("acme/x")
