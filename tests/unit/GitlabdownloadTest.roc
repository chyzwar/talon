import lib.HostApi

GitlabdownloadTest :: [].{}

# Slice 353j1 (docs/slices/353j-gitlab.md, Q767-16): a web page with a good status in place of a download. All pure.
# R-HO33 is a proposal of that slice file. The text is a proposal (TW24, T10).
# A comment `GUARD` marks an `expect` that is green before the code step.

# 2026-10-15T12:00:00Z
now = 1792065600

html = "<!DOCTYPE html><html><title>You are leaving GitLab</title></html>"

# `limit +<s>`, `page +<s>` (seconds after `now`), `web page` or `other`.
view = |answer| match answer {
	Stopped({ until, why: Limit }) => "limit +${(until - now).to_str()}"
	Stopped({ until, why: Page }) => "page +${(until - now).to_str()}"
	WebPage => "web page"
	Other => "other"
}

wrong = |rows| rows.map(|(label, facts, want)| (label, want, view(HostApi.download_answer(facts)))).keep_if(|(_, want, got)| want != got)

# R-HO33 R-HO16 (Q767-16): a web page with a good status from a GitLab host is the failure of that download only: no stop, so no wait file. The kind of the host decides, not its name.
expect {
	bad = wrong([
		("a web page", { kind: Gitlab, outcome: Done, text: Ok(html), now }, "web page"),
		("white space before the page", { kind: Gitlab, outcome: Done, text: Ok("\n ${html}"), now }, "web page"),
	])
	dbg bad
	bad == []
}

# GUARD R-HO14 R-HO16 R-HO33: each other answer of a GitLab host, and each answer of a Forgejo host, is as before.
expect {
	bad = wrong([
		("GitLab, an archive", { kind: Gitlab, outcome: Done, text: Err(NotText), now }, "other"),
		("GitLab, another text", { kind: Gitlab, outcome: Done, text: Ok("fake"), now }, "other"),
		("GitLab, 403", { kind: Gitlab, outcome: Http(Ok(403)), text: Err(NotText), now }, "other"),
		("GitLab, 403 with a page in the file", { kind: Gitlab, outcome: Http(Ok(403)), text: Ok(html), now }, "other"),
		("GitLab, 429", { kind: Gitlab, outcome: Http(Ok(429)), text: Err(NotText), now }, "limit +60"),
		("GitLab, 429 with a page in the file", { kind: Gitlab, outcome: Http(Ok(429)), text: Ok(html), now }, "limit +60"),
		("GitLab, 503", { kind: Gitlab, outcome: Http(Ok(503)), text: Err(NotText), now }, "other"),
		("GitLab, no connection", { kind: Gitlab, outcome: Failed, text: Err(NotText), now }, "other"),
		("Forgejo, a web page", { kind: Forgejo, outcome: Done, text: Ok(html), now }, "page +600"),
		("Forgejo, an archive", { kind: Forgejo, outcome: Done, text: Err(NotText), now }, "other"),
		("Forgejo, 403", { kind: Forgejo, outcome: Http(Ok(403)), text: Err(NotText), now }, "other"),
		("Forgejo, 429", { kind: Forgejo, outcome: Http(Ok(429)), text: Err(NotText), now }, "limit +60"),
	])
	dbg bad
	bad == []
}

# R-HO33 R-EC2 (T10): the text: the host, the likely reason, the URL. The host is the one of the record, so a GitLab of another name has the same text. Exit 15.
expect {
	url = "https://git.example.org/acme/tools/text/-/releases/1.0.0/downloads/24rkETgKNBjGJpcTGb8WEQVf7ULptHeJM7c85KqCdLxL.tar.zst"
	host = { prefix: Err(None), host: "git.example.org", kind: Gitlab, api: "https://git.example.org/api/v4" }
	got = HostApi.web_page({ what: "gitlab:acme/tools/text 1.0.0", url, host })
	want = "download of gitlab:acme/tools/text 1.0.0 failed: git.example.org gave a web page in place of the file. The file is probably on another host, or the project is private (${url})"
	bad = [(got.message, want)].keep_if(|(have, right)| have != right)
	dbg bad
	bad == [] and got.kind == Network
}
