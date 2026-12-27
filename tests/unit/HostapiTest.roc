import lib.Clock
import lib.Download
import lib.Help
import lib.Host
import lib.HostApi
import lib.Roots

HostapiTest :: [].{}

# Slice 353b (docs/slices/353b-polite-transport.md): polite transport for the Forgejo hosts of the table. All pure.
# R-HO9 and R-HO12 to R-HO16 are proposals of that slice file. The texts are proposals (TW24). `Q<n>` names the question Q353b-<n> that a row depends on.
# A comment `GUARD` marks an `expect` that is green before the code step.

# 2026-10-15T12:00:00Z
now = 1792065600

roots = Roots.{ cache: "/c/roc", pkgs: "/c/roc/packages", build: "/c/roc", config: "/c/cfg/talon", data: "/c/data/talon" }

# The text that `use` gives for the host record of codeberg.org.
on_codeberg = |use| Host.of_name("codeberg:acme/x").map_ok(|got| use(got.host)) ?? "no host"

# `limit +<s>`, `page +<s>` (seconds after `now`) or `none`.
stop_view = |stopped| match stopped {
	Ok({ until, why }) => {
		word = match why {
			Limit => "limit"
			Page => "page"
		}
		if (until < now) "${word} before now" else "${word} +${(until - now).to_str()}"
	}
	Err(None) => "none"
}

json = "{\"message\":\"no\"}"

html = "<!DOCTYPE html><html><title>Making sure you're not a bot!</title></html>"

# R-HO14 R-HO16: which answers of the API stop the requests to a host, and for how long. The header forms are those of Codeberg (353 section 12) and of GitHub.
# The latest time of the answer counts. No usable time: 60 s. Never more than 3600 s. A limit is looked at before the body, so its page is no bot check.
expect {
	rows = [
		("429 with seconds", 429, [("retry-after", "120")], json, "limit +120"),
		("the name in any case", 429, [("Retry-After", "120")], json, "limit +120"),
		("429 with no time", 429, [], json, "limit +60"),
		("429, Codeberg form", 429, [("ratelimit-policy", "\"baseline\";q=2000;w=600"), ("ratelimit", "\"baseline\";r=0;t=540")], json, "limit +540"),
		("a window that is not empty gives no time", 429, [("ratelimit", "\"baseline\";r=1962;t=600")], json, "limit +60"),
		("two windows: only the empty one counts", 429, [("ratelimit", "\"burst\";r=0;t=30, \"baseline\";r=900;t=600")], json, "limit +30"),
		("the latest time counts", 429, [("retry-after", "30"), ("ratelimit", "\"baseline\";r=0;t=540")], json, "limit +540"),
		("403, Codeberg form", 403, [("ratelimit", "\"baseline\";r=0;t=540")], json, "limit +540"),
		("403, GitHub form", 403, [("x-ratelimit-remaining", "0"), ("x-ratelimit-reset", "1792065900")], json, "limit +300"),
		("403 with retry-after", 403, [("retry-after", "90")], json, "limit +90"),
		("a plain 403", 403, [], json, "none"),
		("403 with requests left", 403, [("ratelimit", "\"baseline\";r=1962;t=600")], json, "none"),
		("a date (Q4)", 429, [("retry-after", "Thu, 15 Oct 2026 12:05:00 GMT")], json, "limit +300"),
		("a date in the past", 429, [("retry-after", "Thu, 15 Oct 2026 11:00:00 GMT")], json, "limit +60"),
		("zero seconds", 429, [("retry-after", "0")], json, "limit +60"),
		("not a time", 429, [("retry-after", "soon")], json, "limit +60"),
		("one day: the cap (Q3)", 429, [("retry-after", "86400")], json, "limit +3600"),
		("the largest U64: no overflow", 429, [("retry-after", "18446744073709551615")], json, "limit +3600"),
		("429 with a web page is a limit", 429, [("retry-after", "120")], html, "limit +120"),
		("503 with retry-after (Q5)", 503, [("retry-after", "120")], html, "limit +120"),
		("502 with a web page (Q5)", 502, [], html, "none"),
		("200 with a web page", 200, [], html, "page +600"),
		("white space before the page", 200, [], "\n  ${html}", "page +600"),
		("200, not JSON", 200, [], "please log in", "page +600"),
		("403 with a web page", 403, [], html, "page +600"),
		("a redirect has a short web page (a renamed repository)", 301, [("location", "/x")], "<a href=\"/x\">Moved Permanently</a>.", "none"),
		("304 has no body", 304, [], "", "none"),
		("200 with an empty window is a good answer", 200, [("ratelimit", "\"baseline\";r=0;t=540")], "[]", "none"),
		("401", 401, [], json, "none"),
		("404", 404, [], json, "none"),
	]
	bad = rows.map(|(label, status, headers, body, want)| (label, want, stop_view(HostApi.stop({ status, headers, body, now })))).keep_if(|(_, want, got)| want != got)
	dbg bad
	bad == []
}

# R-HO14: the date form of `Retry-After`. The old forms, another zone and a day that does not exist are no time.
expect {
	rows = [
		("Thu, 15 Oct 2026 12:00:00 GMT", Ok(now)),
		("Thu, 01 Jan 1970 00:00:00 GMT", Ok(0)),
		("Thu, 31 Dec 2026 23:59:59 GMT", Ok(1798761599)),
		("Thu, 15 Oct 2026 12:00:00 +0100", Err(BadTime)),
		("Thu, 31 Feb 2026 12:00:00 GMT", Err(BadTime)),
		("Thursday, 15-Oct-26 12:00:00 GMT", Err(BadTime)),
		("Thu Oct 15 12:00:00 2026", Err(BadTime)),
		("", Err(BadTime)),
	]
	bad = rows.map(|(text, want)| (text, want, Clock.parse_http(text))).keep_if(|(_, want, got)| want != got)
	dbg bad
	bad == []
}

# R-HO14: the wait file. What Talon writes, it reads back. A time that is over, a time that Talon cannot have written (more than 3600 s from now: another clock, an edit) and a file with no time are no wait (Q2, Q3).
expect {
	written = HostApi.wait_text({ until: now + 60, why: Limit }) == "until 1792065660\nwhy limit\n" and HostApi.wait_text({ until: now + 600, why: Page }) == "until 1792066200\nwhy page\n"
	rows = [
		("until 1792065660\nwhy limit\n", "limit +60"),
		("until 1792066200\nwhy page\n", "page +600"),
		("until 1792069200\nwhy limit\n", "limit +3600"),
		("until 1792069201\nwhy limit\n", "none"),
		("until 1792065600\nwhy limit\n", "none"),
		("until 1792065000\nwhy page\n", "none"),
		("until 1792065660\n", "limit +60"),
		("until 1792065660\nwhy moon\nnew line\n", "limit +60"),
		("until soon\nwhy limit\n", "none"),
		("why page\n", "none"),
		("", "none"),
	]
	bad = rows.map(|(text, want)| (text, want, stop_view(HostApi.waiting({ text, now })))).keep_if(|(_, want, got)| want != got)
	dbg (written, bad)
	written and bad == []
}

# R-HO13: a page with an ETag is young for 60 s, a page with no ETag for 600 s. `--offline` takes each page.
expect {
	tag = Ok("\"v1\"")
	rows = [
		("no ETag, 599 s", { cached: Ok({ etag: Err(None), mtime: now - 599 }), now, offline: Bool.False }, Use),
		("no ETag, 600 s", { cached: Ok({ etag: Err(None), mtime: now - 600 }), now, offline: Bool.False }, Fetch),
		("ETag, 59 s", { cached: Ok({ etag: tag, mtime: now - 59 }), now, offline: Bool.False }, Use),
		("ETag, 60 s", { cached: Ok({ etag: tag, mtime: now - 60 }), now, offline: Bool.False }, Revalidate("\"v1\"")),
		("a time in the future", { cached: Ok({ etag: Err(None), mtime: now + 5 }), now, offline: Bool.False }, Use),
		("no page", { cached: Err(Missing), now, offline: Bool.False }, Fetch),
		("offline, old page", { cached: Ok({ etag: Err(None), mtime: 0 }), now, offline: Bool.True }, Use),
		("offline, no page", { cached: Err(Missing), now, offline: Bool.True }, Missing),
	]
	bad = rows.map(|(label, facts, want)| (label, want, HostApi.plan(facts))).keep_if(|(_, want, got)| want != got)
	dbg bad
	bad == []
}

# R-HO12 R-HO13 R-HO14 R-SE18: the URL and the paths of a host. An owner or a repo that is not a safe path part has no dir.
expect {
	dir = |owner, repo| on_codeberg(|host| HostApi.index_dir({ roots, host, owner, repo }) ?? "bad part")
	got = [
		on_codeberg(|host| HostApi.list_url({ host, owner: "acme", repo: "x" })),
		on_codeberg(|host| HostApi.wait_file({ roots, host })),
		dir("acme", "x"),
		dir("..", "x"),
		dir("acme", "a\\b"),
	]
	dbg got
	got == ["https://codeberg.org/api/v1/repos/acme/x/releases?limit=50", "/c/roc/talon/index/codeberg.org/.wait", "/c/roc/talon/index/codeberg.org/acme/x", "bad part", "bad part"]
}

# R-HO14 R-HO16: the 2 texts (TW24). They name the host and the time, and no command that does not exist (`tln login` is of slice 353f, Q1).
expect {
	got = [
		on_codeberg(|host| HostApi.stop_text({ host, stop: { until: now + 60, why: Limit } })),
		on_codeberg(|host| HostApi.stop_text({ host, stop: { until: now + 600, why: Page } })),
	]
	dbg got
	got == [
		"codeberg.org limits requests. tln sends it no request until 2026-10-15T12:01:00Z",
		"codeberg.org sent a web page in place of data (a bot check or a login page). tln does not solve it, and sends it no request until 2026-10-15T12:10:00Z",
	]
}

# R-HO14 R-HO16: a download has a status only, and no header (Q6). A web page in place of the archive is text that starts with `<`. A damaged archive stays the matter of `roc unbundle` (R-FE2).
expect {
	rows = [
		("429", { outcome: Http(Ok(429)), text: Err(NotText), now }, "limit +60"),
		("403", { outcome: Http(Ok(403)), text: Err(NotText), now }, "none"),
		("404", { outcome: Http(Ok(404)), text: Err(NotText), now }, "none"),
		("wget gives no status", { outcome: Http(Err(Unknown)), text: Err(NotText), now }, "none"),
		("no connection", { outcome: Failed, text: Err(NotText), now }, "none"),
		("an archive", { outcome: Done, text: Err(NotText), now }, "none"),
		("a web page", { outcome: Done, text: Ok(html), now }, "page +600"),
		("white space before the page", { outcome: Done, text: Ok("\n ${html}"), now }, "page +600"),
		("another text", { outcome: Done, text: Ok("fake"), now }, "none"),
	]
	bad = rows.map(|(label, facts, want)| (label, want, stop_view(HostApi.download_stop(facts)))).keep_if(|(_, want, got)| want != got)
	dbg bad
	bad == []
}

release = |place, n| "https://${place}/releases/download/1.0.${n}/9LY5pVf1tPH1sGnyVhEC45z3R7SZc3MApWRN8QvUat17.tar.zst"

# R-HO12: one download at a time for each host of the table that is not GitHub. The hosts do not wait for each other in a round, and GitHub and a host that is not in the table are all in round 1 (R-DA5, Q7).
expect {
	cb = |n| release("codeberg.org/acme/x", n)
	sol = release("git.pub.solar/acme/x", "1")
	gh = |n| release("github.com/acme/x", n)
	own = |n| release("git.example.org/acme/x", n)
	rows = [
		([], []),
		([gh("1"), gh("2"), own("1"), own("2")], [[gh("1"), gh("2"), own("1"), own("2")]]),
		([cb("1"), gh("1"), cb("2"), sol, gh("2"), cb("3")], [[cb("1"), gh("1"), sol, gh("2")], [cb("2")], [cb("3")]]),
	]
	bad = rows.map(|(urls, want)| (want, Download.rounds(urls))).keep_if(|(want, got)| want != got)
	dbg bad
	bad == []
}

# R-HO14 R-HO15 R-DA3: the command line of a download from a host of the table that is not GitHub: the name and version of tln, and no second try. No other header, and no token.
expect {
	url = release("codeberg.org/acme/x", "1")
	agent = "tln/${Help.version}"
	curl = Download.command({ program: Curl, url, dest: "/t/a" })
	wget = Download.command({ program: Wget, url, dest: "/t/a" })
	dbg (curl, wget)
	curl == ["curl", "--fail", "--location", "--silent", "--show-error", "--proto", "=https,http", "--proto-redir", "=https", "--user-agent", agent, "--connect-timeout", "30", "--output", "/t/a", url]
		and wget == ["wget", "--quiet", "--tries=1", "--timeout=30", "--user-agent=${agent}", "--output-document=/t/a", url]
}

# GUARD R-DA3 R-HO15: a host that is not in the table (also a look-alike of Codeberg) and a loopback host keep the command line of today. A check of the host with `contains` or `starts_with` makes it red.
# (`DownloadTest` has the same for github.com.)
expect {
	rows = [release("codeberg.org.example.com/acme/x", "1"), release("git.example.org/acme/x", "1"), "http://127.0.0.1:8080/codeberg.org/x/1.0.0/a.tar.zst"]
	bad = rows.keep_if(
		|url| Download.command({ program: Curl, url, dest: "/t/a" }) != ["curl", "--fail", "--location", "--silent", "--show-error", "--proto", "=https,http", "--proto-redir", "=https", "--retry", "2", "--connect-timeout", "30", "--output", "/t/a", url]
			or Download.command({ program: Wget, url, dest: "/t/a" }) != ["wget", "--quiet", "--tries=3", "--timeout=30", "--output-document=/t/a", url],
	)
	dbg bad
	bad == []
}

# Slice 353j1 (docs/slices/353j-gitlab.md): gitlab.com. R-HO31 and R-HO33 are proposals of that slice file. The record is written here, so these rows do not depend on the host table.
gitlab : Host
gitlab = { prefix: Ok("gitlab"), host: "gitlab.com", kind: Gitlab, api: "https://gitlab.com/api/v4" }

# R-HO31 R-DI8 R-SE18: the requests and the cache files of a project. The path is one percent-encoded part of the URL. The files are in the dir `-`, so they never mix with the dir of a project `group/x/y`.
expect {
	dir = |owner, repo| HostApi.index_dir({ roots, host: gitlab, owner, repo }) ?? "bad part"
	base = "/c/roc/talon/index/gitlab.com"
	rows = [
		("the list", HostApi.list_url({ host: gitlab, owner: "acme", repo: "x" }), "https://gitlab.com/api/v4/projects/acme%2Fx/releases?per_page=100"),
		("the list, nested", HostApi.list_url({ host: gitlab, owner: "acme/tools", repo: "x.y" }), "https://gitlab.com/api/v4/projects/acme%2Ftools%2Fx.y/releases?per_page=100"),
		("the hint", HostApi.hint_url({ host: gitlab, owner: "acme/tools", repo: "x", tag: "v1.2.0+a" }), "https://gitlab.com/api/v4/projects/acme%2Ftools%2Fx/repository/files/%2Eroc-version/raw?ref=v1.2.0%2Ba"),
		("the wait file", HostApi.wait_file({ roots, host: gitlab }), "${base}/.wait"),
		("the dir", dir("acme", "x"), "${base}/acme/x/-"),
		("the dir, nested", dir("acme/x", "y"), "${base}/acme/x/y/-"),
		("a step up", dir("acme/..", "x"), "bad part"),
		("an empty part", dir("acme//b", "x"), "bad part"),
		("the name of the wait file", dir(".wait", "x"), "bad part"),
		("the dir of another project", dir("acme/x", "-"), "bad part"),
		("a backslash", dir("acme", "a\\b"), "bad part"),
	]
	bad = rows.keep_if(|(_, got, want)| got != want)
	dbg bad
	bad == []
}

# R-HO14 (slice 353j1, a correction for each host): an owner `.wait` of a Forgejo host makes no dir at the place of the wait file. A repository can start with a `.` (`acme/.profile`).
expect {
	dir = |owner, repo| on_codeberg(|host| HostApi.index_dir({ roots, host, owner, repo }) ?? "bad part")
	got = (dir(".wait", "x"), dir("acme", ".profile"))
	dbg got
	got == ("bad part", "/c/roc/talon/index/codeberg.org/acme/.profile")
}

# R-DI8 R-HO31: the project and the tag of a release URL, for the hint.
expect {
	view = |url| match HostApi.hint_ref(url) {
		Ok(got) => "${got.host.host}: ${got.owner} | ${got.repo} | ${got.tag}"
		Err(_) => "none"
	}
	rows = [
		("2 parts", "https://gitlab.com/acme/x/-/releases/1.2.0/downloads/a.tar.zst", "gitlab.com: acme | x | 1.2.0"),
		("nested", "https://gitlab.com/acme/tools/x/-/releases/v1.2.0/downloads/a.tar.zst", "gitlab.com: acme/tools | x | v1.2.0"),
		("a step up", "https://gitlab.com/acme/../x/-/releases/1.2.0/downloads/a.tar.zst", "none"),
		("a tag ..", "https://gitlab.com/acme/x/-/releases/../downloads/a.tar.zst", "none"),
		("no file", "https://gitlab.com/acme/x/-/releases/1.2.0/downloads/", "none"),
	]
	bad = rows.keep_if(|(_, url, want)| view(url) != want).map(|(label, url, want)| (label, want, view(url)))
	dbg bad
	bad == []
}

# GUARD R-HO14 R-HO16: the answers of gitlab.com. A 429 waits the time of `Retry-After` (half an hour here). The counters `ratelimit-*` have other names than those of R-HO14, and are not read. A 403 in JSON is no stop.
expect {
	live = [("ratelimit-limit", "500"), ("ratelimit-name", "throttle_unauthenticated_api"), ("ratelimit-remaining", "0"), ("ratelimit-reset", (now + 60).to_str())]
	view = |status, headers, body| stop_view(HostApi.stop({ status, headers, body, now }))
	rows = [
		("429", view(429, live.append(("Retry-After", "1800")), "Retry later\n"), "limit +1800"),
		("429 with no header", view(429, [], json), "limit +60"),
		("the last request of a minute", view(200, live, "[]"), "none"),
		("403 in JSON", view(403, live, json), "none"),
		("a web page", view(403, [], html), "page +600"),
	]
	bad = rows.keep_if(|(_, got, want)| got != want)
	dbg bad
	bad == []
}

# R-HO12 R-HO15 R-HO33 R-DA3: a download from a permanent link is as one from a Forgejo host: the name and version of tln, no second try, each redirect with https only, no token. One at a time.
expect {
	url = |n| "https://gitlab.com/acme/tools/x/-/releases/${n}.0.0/downloads/a.tar.zst"
	agent = "tln/${Help.version}"
	curl = Download.command({ program: Curl, url: url("1"), dest: "/t/a" })
	wget = Download.command({ program: Wget, url: url("1"), dest: "/t/a" })
	rounds = Download.rounds([url("1"), url("2"), release("github.com/acme/x", "1")])
	dbg (curl, wget, rounds)
	curl == ["curl", "--fail", "--location", "--silent", "--show-error", "--proto", "=https,http", "--proto-redir", "=https", "--user-agent", agent, "--connect-timeout", "30", "--output", "/t/a", url("1")]
		and wget == ["wget", "--quiet", "--tries=1", "--timeout=30", "--user-agent=${agent}", "--output-document=/t/a", url("1")]
		and rounds == [[url("1"), release("github.com/acme/x", "1")], [url("2")]]
}
