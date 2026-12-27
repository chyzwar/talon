import lib.AuditCheck
import lib.ClosureRequest
import lib.Host
import lib.IndexQuery
import lib.JsonDoc
import lib.ProbeShare
import lib.UnknownValues

UnknownhostTest :: [].{}

# Slice 353k0 (docs/slices/353k-self-hosted.md, Part 353k0; Design Q768-9 A). Pure: the hash of a URL on a host that is not in the table of `Host` goes to no registry.

h_json = "7vqcxRy8v7AeYcCSstUq6Pjx8PuvoVvxdmhXvUYjTa21"

h_code = "2Qukd2NzMCSn9h814ynVEKzkQfsEtKxLkxeywRkDUonr"

h_other = "4fuYsvs8fLQptnhMHwz9pYv7M1j3knJFyQSmR4o1aaUu"

h_deep = "DrVX2Uz1uvFJ7Bo9MMiji1aHK9L8ueqVChacHXa7EMHk"

h_loop = "GTPH27GVhLxn3wU6m9FQUnH7FCRmhtceUkzV24KWAM4v"

release = |base, name, hash| "${base}/acme/${name}/releases/download/1.0.0/${hash}.tar.zst"

u_json = release("https://github.com", "json", h_json)

u_code = release("https://codeberg.org", "code", h_code)

u_other = release("https://git.example.org", "other", h_other)

u_deep = release("https://git.example.org", "deep", h_deep)

u_loop = release("http://127.0.0.1:8000", "loop", h_loop)

# R-HO36: which URL can give its hash to a registry. Only `https://`, a host of the table, no port and no user part. The host has no difference between letter cases.
expect {
	rows = [
		(u_json, Bool.True),
		(u_code, Bool.True),
		(release("https://GitHub.com", "json", h_json), Bool.True),
		(release("https://git.pub.solar", "a", h_json), Bool.True),
		(release("https://codefloe.com", "a", h_json), Bool.True),
		("https://gitlab.com/acme/a/-/releases/1.0.0/downloads/${h_json}.tar.zst", Bool.True),
		("https://git.sr.ht/~acme/a/refs/download/1.0.0/${h_json}.tar.zst", Bool.True),
		(u_other, Bool.False),
		(u_loop, Bool.False),
		(release("https://127.0.0.1", "a", h_json), Bool.False),
		(release("https://localhost", "a", h_json), Bool.False),
		(release("https://localhost:8443", "a", h_json), Bool.False),
		(release("https://github.com:8443", "a", h_json), Bool.False),
		(release("https://github.com.example.org", "a", h_json), Bool.False),
		(release("https://git.github.com", "a", h_json), Bool.False),
		(release("https://github.com@git.example.org", "a", h_json), Bool.False),
		(release("https://user@github.com", "a", h_json), Bool.False),
		(release("http://github.com", "a", h_json), Bool.False),
		("../lib/main.roc", Bool.False),
		("", Bool.False),
	]
	wrong = rows.keep_if(|(url, want)| Host.known_url(url) != want).map(|(url, _)| url)
	dbg wrong
	wrong == []
}

# R-HO36 R-AP16: the body of POST /v1/closure has the hash of an entry of each host of the table, in the order of first appearance, and no hash of another host.
expect {
	got = ClosureRequest.request({ groups: [], entries: [u_other, u_json, u_loop, u_code, "../lib/main.roc", u_deep, u_json], window: None })
	got == Ok({ groups: [], hashes: [h_json, h_code], compilers: Err(None) })
}

# R-HO36 R-RG4: the sources of the query (the names of the privacy guard). Only unknown hosts: no source, so there is no query.
expect {
	mixed = IndexQuery.sources({ groups: [], entries: [u_other, u_json, u_loop, u_code] })
	none = IndexQuery.sources({ groups: [], entries: [u_other, u_loop, "../lib/main.roc"] })
	mixed == [Url(u_json), Url(u_code)] and none == []
}

# R-HO36 R-AP28: the header values that the query does not carry are values of case 3 (the archive): each hash once, in the order of the header, and not a hash that the answer lists in `unknown`.
expect {
	urls = [u_loop, u_json, u_other, "../lib/main.roc", u_code, u_other, u_deep]
	UnknownValues.unasked(urls, [h_deep, h_json]) == [h_loop, h_other]
		and UnknownValues.unasked([u_json, u_code], []) == []
}

# R-HO36 R-AU1 R-OUT2 (TW24 proposal): with a registry, the note of an entry on an unknown host names the host (with its port). The entry of github.com that the registry does not know keeps its text. With `direct` the text stays.
expect {
	entry = |name| { name, version: "1.0.0", hash: h_other }
	names = ["git.example.org/acme/other/releases/download/1.0.0", "127.0.0.1:8000/x/1.0.0", "localhost:8443/x/1.0.0", "acme/json"]
	report = |index| { index, checked: 0, findings: [], unused: [], no_yank_data: Bool.False, unindexed: names.map(entry), gone: [] }
	lines = |index| AuditCheck.text(report(index)).split_on("\n").keep_if(|l| l.starts_with("note:"))
	lines(Registry)
		== [
			"note: not checked: git.example.org/acme/other/releases/download/1.0.0 1.0.0: tln audit does not read the releases of git.example.org",
			"note: not checked: 127.0.0.1:8000/x/1.0.0 1.0.0: tln audit does not read the releases of 127.0.0.1:8000",
			"note: not checked: localhost:8443/x/1.0.0 1.0.0: tln audit does not read the releases of localhost:8443",
			"note: not checked: acme/json 1.0.0: the registry has no release of it",
		]
		and lines(Direct) == names.map(|n| "note: not checked: ${n} 1.0.0: no index without a registry")
}

# R-HO36 R-PB6 R-OUT2 R-OUT4 (TW24 proposal): the reason of `tln probe <alias> --share` for a package on an unknown host, in the lines and in the word of `data`.
expect {
	shared = { requests: 0, sent: 0, counted: 0, first: 0, skipped: 0 }
	kept_back = [{ nightly: "nightly-2026-10-14-38a3029", target: "any", why: OtherHost }]
	ProbeShare.lines({ label: "x 1.0.0", shared, kept_back, unsent: [] })
		== [
			"nothing to share\n",
			"  not shared: nightly-2026-10-14-38a3029 any: the package is on a host that Talon does not know, so nothing about it goes to a registry\n",
		]
		and JsonDoc.render(ProbeShare.data({ shared, kept_back, unsent: [] })).contains("\"reason\":\"other-host\"")
}
