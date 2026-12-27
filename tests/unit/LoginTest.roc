import lib.Host
import lib.HostsJson
import lib.Login

LoginTest :: [].{}

# Slice 353f (docs/slices/353f-login.md): the pure parts of `tln login`, `tln logout` and of the token of a code host. The commands, the requests and the texts are L2 cases (tests/commands/cases/login/).
# R-HO7 to R-HO11 are proposals of docs/slices/353-more-hosts.md. `Q<n>` names the question Q763-<n> that a row depends on. All token values are invented.

path = "/d/talon/hosts.json"

# The value that `use` gives for a host of the table.
on_host = |name, use| Host.of_name(name).map_ok(|got| use(got.host)) ?? "no host"

plan_view = |plan| match plan {
	Off => "off"
	Look => "look"
	Use({ name, token }) => "${name}=${token}"
}

# R-HO7 R-HO10 R-EV3 R-EV15 R-EV19 R-RG3: the first step of the order of the token sources. `Look`: no variable has a token, so `hosts.json` is next (then `gh` for GitHub). An empty value is no value.
# `GITHUB_TOKEN` is left out when `GITHUB_SERVER_URL` is set and is not exactly `https://github.com`; `GH_TOKEN` stays (Q9). A variable of one host is never the token of another host.
expect {
	of = |name, env| on_host(name, |host| plan_view(Login.plan({ host, env })))
	gh = "acme/x"
	cb = "codeberg:acme/x"
	both = [("GH_TOKEN", "t2"), ("GITHUB_TOKEN", "t1")]
	every = [("TALON_TOKEN_CODEBERG", "cb"), ("TALON_TOKEN_PUBSOLAR", "ps"), ("TALON_TOKEN_CODEFLOE", "cf"), ("GITHUB_TOKEN", "t1")]
	rows = [
		("nothing set", of(gh, []), "look"),
		("GITHUB_TOKEN first", of(gh, both), "GITHUB_TOKEN=t1"),
		("empty GITHUB_TOKEN", of(gh, [("GITHUB_TOKEN", ""), ("GH_TOKEN", "t2")]), "GH_TOKEN=t2"),
		("both empty", of(gh, [("GITHUB_TOKEN", ""), ("GH_TOKEN", "")]), "look"),
		("the API hook turns the token off", of(gh, both.append(("TALON_GITHUB_API", "http://127.0.0.1:1"))), "off"),
		("an empty API hook is not set", of(gh, both.append(("TALON_GITHUB_API", ""))), "GITHUB_TOKEN=t1"),
		("the API hook is for GitHub only", of(cb, every.append(("TALON_GITHUB_API", "http://127.0.0.1:1"))), "TALON_TOKEN_CODEBERG=cb"),
		("Actions of github.com", of(gh, both.append(("GITHUB_SERVER_URL", "https://github.com"))), "GITHUB_TOKEN=t1"),
		("an empty server is not set", of(gh, both.append(("GITHUB_SERVER_URL", ""))), "GITHUB_TOKEN=t1"),
		("Actions of Forgejo", of(gh, both.append(("GITHUB_SERVER_URL", "https://codeberg.org"))), "GH_TOKEN=t2"),
		("a server name that only starts as github.com", of(gh, [("GITHUB_TOKEN", "t1"), ("GITHUB_SERVER_URL", "https://github.com.evil.example")]), "look"),
		("Actions of GitHub Enterprise", of(gh, [("GITHUB_TOKEN", "t1"), ("GITHUB_SERVER_URL", "https://github.example.com")]), "look"),
		("codeberg", of(cb, every), "TALON_TOKEN_CODEBERG=cb"),
		("pubsolar", of("pubsolar:acme/x", every), "TALON_TOKEN_PUBSOLAR=ps"),
		("codefloe", of("codefloe:acme/x", every), "TALON_TOKEN_CODEFLOE=cf"),
		("a GitHub token is no token of codeberg", of(cb, both), "look"),
		("an empty value", of(cb, [("TALON_TOKEN_CODEBERG", "")]), "look"),
	]
	bad = rows.keep_if(|(_, got, want)| got != want)
	dbg bad
	bad == []
}

# R-HO11: the text of a token. One line end at the end is no part of it. Else each byte is from `!` (33) to `~` (126). So no token can end the header line or add a header.
expect {
	view = |text| match Login.check_token(text) {
		Ok(token) => "ok ${token}"
		Err(Empty) => "empty"
		Err(BadText) => "bad"
	}
	rows = [
		("", "empty"),
		("\n", "empty"),
		("\r\n", "empty"),
		("abc", "ok abc"),
		("abc\n", "ok abc"),
		("abc\r\n", "ok abc"),
		("!~-._=/+", "ok !~-._=/+"),
		("abc\n\n", "bad"),
		("abc\r", "bad"),
		(" ", "bad"),
		(" abc", "bad"),
		("abc ", "bad"),
		("a b", "bad"),
		("a\tb", "bad"),
		("abc\r\nX-Evil: 1", "bad"),
		("a\u(0)b", "bad"),
		("a\u(1b)b", "bad"),
		("a\u(7f)b", "bad"),
		("a\u(e9)b", "bad"),
	]
	bad = rows.keep_if(|(text, want)| view(text) != want).map(|(text, want)| (text, want, view(text)))
	dbg bad
	bad == []
}

# R-HO11: `tln login <host>` takes a prefix or a host name of the table. The case of the letters does not matter, as in a DNS name. Another word is refused, and the text does not have the word: it can be a token.
expect {
	view = |word| match Login.host_of(word) {
		Ok(host) => host.host
		Err(fail) => if (fail.message.contains("ghp_abc") or fail.message.contains("example.com")) "the text shows the word" else "refused"
	}
	rows = [
		("github", "github.com"),
		("github.com", "github.com"),
		("codeberg", "codeberg.org"),
		("Codeberg.org", "codeberg.org"),
		("pubsolar", "git.pub.solar"),
		("git.pub.solar", "git.pub.solar"),
		("codefloe.com", "codefloe.com"),
		("ghp_abc", "refused"),
		("example.com", "refused"),
		("codeberg.org.example.com", "refused"),
		("https://codeberg.org", "refused"),
		("codeberg:", "refused"),
		# Slice 353h: a host that Talon reads only with the program git gets no token.
		("sourcehut", "refused"),
		("git.sr.ht", "refused"),
		("tangled", "refused"),
		("", "refused"),
	]
	bad = rows.keep_if(|(word, want)| view(word) != want).map(|(word, want)| (word, want, view(word)))
	dbg bad
	bad == []
}

# R-HO8 R-TF1 R-TF2: the form of `hosts.json`. The text that Talon writes is one line with one line end. A new token keeps the place of its host, the members that Talon does not know and the other hosts.
expect {
	view = |text, change| match HostsJson.read({ path, text }) {
		Ok(doc) => HostsJson.text(change(doc))
		Err(fail) => "refused: ${fail.message}"
	}
	same = |doc| doc
	set = |host, token| |doc| HostsJson.with_token(doc, { host, token })
	drop = |host| |doc| HostsJson.without(doc, host)
	two = "{\"format\":1,\"hosts\":{\"a.example\":{\"token\":\"a1\"},\"b.example\":{\"token\":\"b1\"}}}"
	extra = "{\"x\":[1],\"format\":1,\"hosts\":{\"a.example\":{\"later\":true,\"token\":\"a1\"},\"b.example\":{\"token\":\"b1\"}}}"
	rows = [
		("the same", view(two, same), "${two}\n"),
		("a new host is last", view(two, set("c.example", "c1")), "{\"format\":1,\"hosts\":{\"a.example\":{\"token\":\"a1\"},\"b.example\":{\"token\":\"b1\"},\"c.example\":{\"token\":\"c1\"}}}\n"),
		("replace", view(extra, set("a.example", "a2")), "{\"format\":1,\"hosts\":{\"a.example\":{\"later\":true,\"token\":\"a2\"},\"b.example\":{\"token\":\"b1\"}},\"x\":[1]}\n"),
		("remove", view(extra, drop("b.example")), "{\"format\":1,\"hosts\":{\"a.example\":{\"later\":true,\"token\":\"a1\"}},\"x\":[1]}\n"),
		("the last one", view(two, |doc| HostsJson.without(HostsJson.without(doc, "a.example"), "b.example")), "{\"format\":1,\"hosts\":{}}\n"),
		("no file", HostsJson.text(HostsJson.with_token(HostsJson.empty, { host: "a.example", token: "a1" })), "{\"format\":1,\"hosts\":{\"a.example\":{\"token\":\"a1\"}}}\n"),
	]
	bad = rows.keep_if(|(_, got, want)| got != want)
	dbg bad
	tokens = match HostsJson.read({ path, text: extra }) {
		Ok(doc) => (HostsJson.token(doc, "a.example"), HostsJson.token(doc, "A.example"), HostsJson.token(doc, "c.example"))
		Err(_) => (Err(None), Err(None), Err(None))
	}
	dbg tokens
	# The compare is exact: a longer name is another host, in the file and in the question.
	longer = match HostsJson.read({ path, text: "{\"format\":1,\"hosts\":{\"a.example.evil.example\":{\"token\":\"e1\"}}}" }) {
		Ok(doc) => (HostsJson.token(doc, "a.example"), HostsJson.token(doc, "a.example.evil.example.org"))
		Err(_) => (Ok("not read"), Err(None))
	}
	bad == [] and tokens == (Ok("a1"), Err(None), Err(None)) and longer == (Err(None), Err(None))
}

# R-HO8 R-TF3 R-TF6 R-HO11: a text that is no `hosts.json` of format 1 is refused, kind `Input` (exit 19). No text of a failure has a part of the content.
expect {
	view = |text| match HostsJson.read({ path, text }) {
		Ok(_) => "ok"
		Err(fail) => if (fail.kind == Input) fail.message else "another kind"
	}
	garbage = "${path}: the content does not parse"
	rows = [
		("", garbage),
		("[]", garbage),
		("{\"format\":1", garbage),
		("{\"format\":1}", garbage),
		("{\"hosts\":{}}", garbage),
		("{\"format\":1,\"hosts\":[]}", garbage),
		("{\"format\":1,\"hosts\":{\"a.example\":\"secret\"}}", garbage),
		("{\"format\":1,\"hosts\":{\"a.example\":{}}}", garbage),
		("{\"format\":1,\"hosts\":{\"a.example\":{\"token\":7}}}", garbage),
		("{\"format\":2,\"hosts\":\"secret\"}", "${path}: format 2 is newer than this tln (format 1). Run: tln tool update talon, or move ${path} away to start fresh"),
		("{\"format\":1,\"hosts\":{}}", "ok"),
	]
	bad = rows.keep_if(|(text, want)| view(text) != want).map(|(text, want)| (text, want, view(text)))
	dbg bad
	bad == []
}

# Slice 353j1 (docs/slices/353j-gitlab.md, section 6): gitlab.com. R-HO34 is a proposal of that slice file. The texts are proposals (TW24).
gitlab : Host
gitlab = { prefix: Ok("gitlab"), host: "gitlab.com", kind: Gitlab, api: "https://gitlab.com/api/v4" }

# R-HO34 R-HO7: `TALON_TOKEN_GITLAB` is the only variable. `GITLAB_TOKEN` can have write rights, and `CI_JOB_TOKEN` is there in each job, also of another instance: they are never read. A token of another host is never sent to gitlab.com.
expect {
	of = |env| plan_view(Login.plan({ host: gitlab, env }))
	never = [("GITLAB_TOKEN", "g1"), ("CI_JOB_TOKEN", "j1"), ("GITHUB_TOKEN", "t1"), ("GH_TOKEN", "t2"), ("TALON_TOKEN_CODEBERG", "cb"), ("CI_SERVER_URL", "https://gitlab.com")]
	rows = [
		("nothing set", of([]), "look"),
		("the variables of others", of(never), "look"),
		("its own variable", of(never.append(("TALON_TOKEN_GITLAB", "gl"))), "TALON_TOKEN_GITLAB=gl"),
		("an empty value", of([("TALON_TOKEN_GITLAB", "")]), "look"),
		("the API hook is for GitHub only", of([("TALON_GITHUB_API", "http://127.0.0.1:1"), ("TALON_TOKEN_GITLAB", "gl")]), "TALON_TOKEN_GITLAB=gl"),
		("no token of gitlab.com goes to codeberg.org", on_host("codeberg:acme/x", |host| plan_view(Login.plan({ host, env: [("TALON_TOKEN_GITLAB", "gl")] }))), "look"),
	]
	bad = rows.keep_if(|(_, got, want)| got != want)
	dbg bad
	bad == []
}

# R-HO34 R-HO23: the request that checks a token, and what its answer says. A 403 in JSON is a token with too few rights: on gitlab.com it makes the list of a public project fail, so it is not good. On a Forgejo host it is good.
# Slice 358 (Q769): one 403 is different. Its member `error` is `insufficient_granular_scope`: the token is fine-grained, GitLab knows it, and it reads public projects. The result is `FineGrained`. Only the value of the member `error` counts, the whole value.
expect {
	of = |host, status, body| Str.inspect(Login.verdict({ host, status, body }))
	forgejo = |status, body| on_host("codeberg:acme/x", |host| of(host, status, body))
	classic = "{\"error\":\"insufficient_scope\",\"error_description\":\"The request requires higher privileges.\",\"scope\":\"api read_api\"}"
	fine = "{\"error\":\"insufficient_granular_scope\",\"error_description\":\"Access denied: [Namespace: Read].\"}"
	rows = [
		("the request", Login.check_url(gitlab), "https://gitlab.com/api/v4/namespaces?per_page=1"),
		("200", of(gitlab, 200, "[]"), "Good"),
		("401", of(gitlab, 401, "{\"message\":\"401 Unauthorized\"}"), "Refused"),
		("403, a classic token", of(gitlab, 403, classic), "NoScope"),
		("403, a fine-grained token", of(gitlab, 403, fine), "FineGrained"),
		("403, only the member error", of(gitlab, 403, "{\"error\":\"insufficient_granular_scope\"}"), "FineGrained"),
		("403, another JSON", of(gitlab, 403, "{\"message\":\"403 Forbidden\"}"), "NoScope"),
		("403, the word in another member", of(gitlab, 403, "{\"error\":\"insufficient_scope\",\"error_description\":\"insufficient_granular_scope\"}"), "NoScope"),
		("403, the word as a part of error", of(gitlab, 403, "{\"error\":\"insufficient_granular_scope_x\"}"), "NoScope"),
		("403, error is no text", of(gitlab, 403, "{\"error\":[\"insufficient_granular_scope\"]}"), "NoScope"),
		("403, JSON that is no object", of(gitlab, 403, "[\"insufficient_granular_scope\"]"), "NoScope"),
		("403, not JSON", of(gitlab, 403, "insufficient_granular_scope"), "Unknown"),
		("404", of(gitlab, 404, fine), "Unknown"),
		("401 with the word", of(gitlab, 401, fine), "Refused"),
		("GUARD 403 in JSON, Forgejo", forgejo(403, "{\"message\":\"no\"}"), "Good"),
		("GUARD the word, Forgejo", forgejo(403, fine), "Good"),
	]
	bad = rows.keep_if(|(_, got, want)| got != want)
	dbg bad
	bad == []
}

# R-HO34 R-HO11 (slice 358, Q769): the failure of a request with a fine-grained token that has no permission for it. The source and the next step are those of `no_scope`. No text of GitLab is in it.
expect {
	fail = |source| {
		got = Login.no_permission({ host: gitlab, source })
		"${got.kind.code().to_str()} ${got.message}"
	}
	rows = [
		("a variable", fail(Var("TALON_TOKEN_GITLAB")), "15 gitlab.com refused the token from TALON_TOKEN_GITLAB: it is a fine-grained token with no permission for this request. Set another token, or unset TALON_TOKEN_GITLAB"),
		("hosts.json", fail(Stored), "15 gitlab.com refused the token from hosts.json: it is a fine-grained token with no permission for this request. Run: tln login gitlab"),
	]
	bad = rows.keep_if(|(_, got, want)| got != want)
	dbg bad
	bad == []
}

# R-HO34 (TW24, T5 and T7): the texts. The lines before the prompt, and the failure of a request with a token that has too few rights.
expect {
	fail = |source| {
		got = Login.no_scope({ host: gitlab, source })
		"${got.kind.code().to_str()} ${got.message}"
	}
	rows = [
		("lead", Login.lead(gitlab), "Make a token at https://gitlab.com/-/user_settings/personal_access_tokens?name=tln&scopes=read_api\nIt needs the scope read_api only. A fine-grained token needs no permission for public projects.\n"),
		("a variable", fail(Var("TALON_TOKEN_GITLAB")), "15 gitlab.com refused the token from TALON_TOKEN_GITLAB: it does not have the scope read_api. Set another token, or unset TALON_TOKEN_GITLAB"),
		("hosts.json", fail(Stored), "15 gitlab.com refused the token from hosts.json: it does not have the scope read_api. Run: tln login gitlab"),
	]
	bad = rows.keep_if(|(_, got, want)| got != want)
	dbg bad
	bad == []
}

# R-HO34 R-HO11: gitlab.com is a host of `tln login`, after codefloe.com.
expect {
	view = |word| match Login.host_of(word) {
		Ok(host) => host.host
		Err(fail) => fail.message
	}
	rows = [
		("gitlab", view("gitlab"), "gitlab.com"),
		("GitLab.com", view("GitLab.com"), "gitlab.com"),
		("the list", view("nohost"), "the host is not one that tln knows. The hosts are github, codeberg, pubsolar, codefloe, gitlab"),
	]
	bad = rows.keep_if(|(_, got, want)| got != want)
	dbg bad
	bad == []
}
