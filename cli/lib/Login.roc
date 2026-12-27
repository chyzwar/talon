import Fail
import Host
import JsonDoc

## The pure decisions and the texts of `tln login`, `tln logout` and of the token of a code host (slice 353f, docs/slices/353f-login.md; R-HO7 to R-HO11, R-HO23).
## The calls are in `HostToken` (which token a request sends) and `LoginFlow` (the two commands). No text of this module has a token in it.
Login :: [].{

	## R-HO7: the first step of the order. `Off`: no token of this host is read or sent (`TALON_GITHUB_API`, R-EV19). `Use`: a variable. `Look`: no variable has a token: `hosts.json` is next, then for GitHub `gh auth token`.
	Plan : [Off, Use({ name : Str, token : Str }), Look]

	## Where a token came from: a variable, `hosts.json`, or `gh auth token`.
	Source : [Var(Str), Stored, Gh]

	## R-HO7, R-HO24: the hosts that take a token, in the order of the host table. A host of the kind `Git` or `Sourcehut` takes none: Talon sends no API request to it.
	hosts : List(Host)
	hosts = Host.hosts.keep_if(
		|host| match host.kind {
			Github | Forgejo | Gitlab => Bool.True
			Sourcehut | Git => Bool.False
		},
	)

	## R-HO7, R-HO10: the first variable of the host that has a value. An empty value is the same as no value.
	##
	## | Host | Variables, in order |
	## | --- | --- |
	## | `github.com` | `GITHUB_TOKEN` (left out when `GITHUB_SERVER_URL` is set and is not exactly `https://github.com`), `GH_TOKEN`. With `TALON_GITHUB_API`: `Off` |
	## | A Forgejo host, a GitLab host | `TALON_TOKEN_<PREFIX>` of that host only. Never `GITLAB_TOKEN` or `CI_JOB_TOKEN`: the first can have write rights, the second is there in each job, also of another instance (slice 353j, R-HO34) |
	## | A host of the kind `Git` or `Sourcehut` | None: `Off` |
	plan : { host : Host, env : List((Str, Str)) } -> Plan
	plan = |facts| {
		value : Str -> Try(Str, [Unset])
		value = |name| match facts.env.find_first(|(key, _)| key == name) {
			Ok((_, text)) if !text.is_empty() => Ok(text)
			_ => Err(Unset)
		}
		off = match facts.host.kind {
			Github => value("TALON_GITHUB_API").is_ok()
			Forgejo | Gitlab => Bool.False
			Sourcehut | Git => Bool.True
		}
		names = match facts.host.kind {
			Github => match value("GITHUB_SERVER_URL") {
				Ok(server) if server != "https://github.com" => ["GH_TOKEN"]
				_ => ["GITHUB_TOKEN", "GH_TOKEN"]
			}
			Forgejo | Gitlab => match facts.host.prefix {
				Ok(short) => ["TALON_TOKEN_${short.with_ascii_uppercased()}"]
				Err(None) => []
			}
			Sourcehut | Git => []
		}
		if off {
			Off
		} else {
			match names.keep_oks(|name| value(name).map_ok(|token| { name, token })).first() {
				Ok(found) => Use(found)
				Err(_) => Look
			}
		}
	}

	## R-HO11: the text of a token before each use, without one line end at its end. Only the bytes 33 to 126, at least one.
	check_token : Str -> Try(Str, [Empty, BadText])
	check_token = |text| {
		token = if (text.ends_with("\r\n")) text.drop_suffix("\r\n") else text.drop_suffix("\n")
		if token.is_empty() {
			Err(Empty)
		} else if token.to_utf8().all(|byte| byte >= 33 and byte <= 126) {
			Ok(token)
		} else {
			Err(BadText)
		}
	}

	## R-HO11: the failure of `check_token`: kind `Usage` (exit 2). `what` names the source: `the token`, or the text of `what`.
	bad_token : { what : Str, problem : [Empty, BadText] } -> Fail
	bad_token = |facts| match facts.problem {
		Empty => Fail.new(Usage, "${facts.what} is empty")
		BadText => Fail.new(Usage, "${facts.what} has a space, a line end or another character that no token has")
	}

	## The source of a token in the text of `bad_token`. `path` is `hosts.json`.
	what : { host : Host, source : Login.Source, path : Str } -> Str
	what = |facts| match facts.source {
		Var(name) => "the token in ${name}"
		Stored => "the token of ${facts.host.host} in ${facts.path}"
		Gh => "the token from gh auth token"
	}

	## R-HO11: the one text of a 401 to a request that had a token: kind `Network` (exit 15). It has the source, and never the body of the answer (a Forgejo host writes the token in it).
	refused : { host : Host, source : Login.Source } -> Fail
	refused = |facts| {
		host = facts.host.host
		name_word = Login.word(facts.host)
		Fail.new(
			Network,
			match facts.source {
				Var(name) => "${host} refused the token from ${name}. Set another token, or unset ${name}"
				Stored => "${host} refused the token from hosts.json. Run: tln login ${name_word}, or tln logout ${name_word}"
				Gh => "${host} refused the token from gh auth token. Run: gh auth login"
			},
		)
	}

	## R-HO14: the end of the text of a limit, when the request had no token.
	hint : Host -> Str
	hint = |host| ". Or run: tln login ${Login.word(host)}"

	## The word for a host in a command: its prefix.
	word : Host -> Str
	word = |host| host.prefix ?? host.host

	## The host of the operand of `tln login` and `tln logout`: a prefix or a host name of `hosts`, the whole word, with no letter case. The failure does not show the word: it can be a token.
	host_of : Str -> Try(Host, Fail)
	host_of = |typed| match Login.hosts.find_first(|h| h.host.caseless_ascii_equals(typed) or Login.word(h).caseless_ascii_equals(typed)) {
		Ok(host) => Ok(host)
		Err(_) => Err(Fail.new(Usage, "the host is not one that tln knows. The hosts are ${Str.join_with(Login.hosts.map(Login.word), ", ")}"))
	}

	## The operands and the flags of `tln login`: the list, or the login of one host. The failures show no word of the line.
	read_login : { operands : List(Str), stdin : Bool } -> Try([List, One(Host)], Fail)
	read_login = |facts| match facts.operands {
		[] if facts.stdin => Err(Fail.new(Usage, "--token-stdin needs a host: tln login <host> --token-stdin"))
		[] => Ok(List)
		[typed] => Login.host_of(typed).map_ok(|host| One(host))
		_ => Err(Fail.new(Usage, "tln login takes one host at most. A token is never a word of the command: use the prompt or --token-stdin"))
	}

	## The operand of `tln logout`.
	read_logout : List(Str) -> Try(Host, Fail)
	read_logout = |operands| match operands {
		[typed] => Login.host_of(typed)
		_ => Err(Fail.new(Usage, "tln logout takes one host: tln logout <host>"))
	}

	## The page of a host that makes and deletes tokens. This function, `lead` and `check_url` are for a host of `hosts`: for the kinds `Git` and `Sourcehut` they have the page of the host and no request.
	page : Host -> Str
	page = |host| match host.kind {
		Github => "https://github.com/settings/tokens"
		Forgejo => "https://${host.host}/user/settings/applications"
		# Slice 353j (R-HO34): the address fills the form of the page.
		Gitlab => "https://${host.host}/-/user_settings/personal_access_tokens?name=tln&scopes=read_api"
		Sourcehut | Git => "https://${host.host}"
	}

	## The 2 lines before the prompt (stderr).
	lead : Host -> Str
	lead = |host| {
		scope = match host.kind {
			Github => "It needs no scope."
			Forgejo => "It needs the scope read:repository only, and access to public repositories only."
			Gitlab => "It needs the scope read_api only. A fine-grained token needs no permission for public projects."
			Sourcehut | Git => "tln sends no token to this host."
		}
		"Make a token at ${Login.page(host)}\n${scope}\n"
	}

	## R-HO23: the request that checks a token (section 6 of the slice file). R-HO34 (Q767-9): for a GitLab host a request that needs the scope `read_api`, so a token with less is found at the login.
	check_url : Host -> Str
	check_url = |host| match host.kind {
		Github => "${host.api}/rate_limit"
		Forgejo => "${host.api}/user"
		Gitlab => "${host.api}/namespaces?per_page=1"
		Sourcehut | Git => "https://${host.host}"
	}

	## R-HO23: what the answer to the request of `check_url` says about the token. A stop of `HostApi.stop` comes before it. `body`: the body of the answer. A Forgejo token with no scope for `/user` is good: 403 in JSON.
	## Slice 353j (R-HO34): for a GitLab host a 403 in JSON is `NoScope`: such a token makes also the list of a public project fail.
	## Slice 358 (R-HO34, Q769): one such 403 is `FineGrained`: the member `error` is `insufficient_granular_scope`, the whole value. GitLab knows the token, and it reads public projects. At `tln login` it is good. For another request it is `no_permission`.
	verdict : { host : Host, status : U16, body : Str } -> [Good, Refused, NoScope, FineGrained, Unknown]
	verdict = |facts| match (facts.host.kind, facts.status) {
		(_, 200) => Good
		(_, 401) => Refused
		(Forgejo, 403) if JsonDoc.parse(facts.body).is_ok() => Good
		(Gitlab, 403) => match JsonDoc.parse(facts.body) {
			Ok(Obj(members)) if members.any(|member| member == ("error", Text("insufficient_granular_scope"))) => FineGrained
			Ok(_) => NoScope
			Err(BadJson) => Unknown
		}
		_ => Unknown
	}

	## Slice 353j (R-HO34, Q767-14): the failure of a request whose token has too few rights (`verdict` is `NoScope`): kind `Network` (exit 15). The source is as in `refused`. There is no second try with no token.
	no_scope : { host : Host, source : Login.Source } -> Fail
	no_scope = |facts| too_few_rights(facts, scope_text)

	## Slice 358 (R-HO34, Q769): the failure of a request whose token is fine-grained and has no permission for it (`verdict` is `FineGrained`). As `no_scope`, with another reason.
	no_permission : { host : Host, source : Login.Source } -> Fail
	no_permission = |facts| too_few_rights(facts, "it is a fine-grained token with no permission for this request")

	## The reason of `not_stored` for the same answer to the check of `tln login`.
	no_scope_reason : Host -> Str
	no_scope_reason = |host| "${host.host} refused the token: ${scope_text}"

	## The failure of a login that stored nothing: `why` is the reason, with no `.` at its end.
	not_stored : Str -> Fail
	not_stored = |why| Fail.new(Network, "${why}. No token was stored")

	## A request that got no answer: `cannot reach <url>: <why>`, for `not_stored`. The text of `Github.network_failure` names a cached index, which a login does not have.
	no_answer : { url : Str, why : [Timeout, Failed(Str)] } -> Str
	no_answer = |facts| {
		why = match facts.why {
			Timeout => "no answer in 20 s"
			Failed(text) => text
		}
		"cannot reach ${facts.url}: ${why}"
	}

	## The variable that hides a stored token, if any.
	hiding : Plan -> Try(Str, [None])
	hiding = |planned| match planned {
		Use({ name, .. }) => Ok(name)
		_ => Err(None)
	}

	## The lines of a good login. `hidden` is `hiding`.
	stored_lines : { host : Host, path : Str, hidden : Try(Str, [None]) } -> List(Str)
	stored_lines = |facts| {
		first = ["The token of ${facts.host.host} is stored in ${facts.path}\n"]
		match facts.hidden {
			Ok(name) => first.append("${name} is set, so tln uses that token and not the stored one\n")
			Err(None) => first
		}
	}

	stored_data : { host : Host, hidden : Try(Str, [None]) } -> JsonDoc
	stored_data = |facts| JsonDoc.Obj([("host", JsonDoc.Text(facts.host.host)), ("stored", JsonDoc.Flag(Bool.True)), ("source", JsonDoc.Text(facts.hidden ?? "stored"))])

	## The lines of `tln logout`. `removed`: the file had a token of the host.
	removed_lines : { host : Host, removed : Bool, hidden : Try(Str, [None]) } -> List(Str)
	removed_lines = |facts| {
		host = facts.host.host
		first = if facts.removed {
			["The token of ${host} is removed from this computer\n", "It stays valid at ${host} until you delete it there: ${Login.page(facts.host)}\n"]
		} else {
			["No token of ${host} is stored\n"]
		}
		match facts.hidden {
			Ok(name) => first.append("${name} is set, so tln still uses that token\n")
			Err(None) => first
		}
	}

	removed_data : { host : Host, removed : Bool } -> JsonDoc
	removed_data = |facts| JsonDoc.Obj([("host", JsonDoc.Text(facts.host.host)), ("removed", JsonDoc.Flag(facts.removed))])

	## One row of `tln login` with no host: the source that the next request uses, and if `hosts.json` has a token of the host. `off`: `TALON_GITHUB_API` is set (R-EV19).
	Row : { host : Host, source : Try(Login.Source, [None]), stored : Bool, off : Bool }

	source_text : Try(Login.Source, [None]) -> Str
	source_text = |source| match source {
		Ok(Var(name)) => name
		Ok(Stored) => "stored"
		Ok(Gh) => "gh"
		Err(None) => "none"
	}

	list_lines : List(Row) -> List(Str)
	list_lines = |rows| {
		width = rows.fold(0, |most, row| if (row.host.host.count_utf8_bytes() > most) row.host.host.count_utf8_bytes() else most)
		rows.map(
			|row| {
				gap = Str.repeat(" ", width - row.host.host.count_utf8_bytes() + 2)
				note = if row.off {
					" (TALON_GITHUB_API is set)"
				} else if row.stored and row.source != Ok(Stored) {
					" (the stored token is not used)"
				} else {
					""
				}
				"${row.host.host}${gap}${Login.source_text(row.source)}${note}\n"
			},
		)
	}

	list_data : List(Row) -> JsonDoc
	list_data = |rows| JsonDoc.Obj([
		(
			"hosts",
			JsonDoc.Arr(
				rows.map(
					|row| JsonDoc.Obj([
						("host", JsonDoc.Text(row.host.host)),
						("prefix", JsonDoc.Text(Login.word(row.host))),
						("source", JsonDoc.Text(Login.source_text(row.source))),
						("stored", JsonDoc.Flag(row.stored)),
					]),
				),
			),
		),
	])
}

# The failure of `no_scope` and `no_permission`: the source of the token, the reason, the next step.
too_few_rights : { host : Host, source : Login.Source }, Str -> Fail
too_few_rights = |facts, reason| {
	(source, next) = match facts.source {
		Var(name) => (name, "Set another token, or unset ${name}")
		Stored => ("hosts.json", "Run: tln login ${Login.word(facts.host)}")
		Gh => ("gh auth token", "Run: gh auth login")
	}
	Fail.new(Network, "${facts.host.host} refused the token from ${source}: ${reason}. ${next}")
}

# The end of the reason of a token with too few rights. Only a GitLab host has it.
scope_text : Str
scope_text = "it does not have the scope read_api"
