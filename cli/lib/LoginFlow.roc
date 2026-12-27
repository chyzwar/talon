import Args
import Common
import Fail
import Fx
import Host
import HostApi
import HostToken
import HostsJson
import Item
import JsonDoc
import Login
import Mode
import Net
import Out
import Roots

## `tln login` and `tln logout` (slice 353f, docs/slices/353f-login.md section 4; R-HO7, R-HO8, R-HO11, R-HO23). Direct style over `Fx`. The pure decisions and the texts are in `Login`.
##
## `tln login <host>`. The first row that stops ends the command, and nothing is stored:
##
## | # | Step | Rule |
## | --- | --- | --- |
## | 1 | `Login.read_login`: the operands. No `Fx` call | R-HO11 |
## | 2 | `env_all!`. `TALON_GITHUB_API` with github.com, then `--offline` | R-HO7, R-EV19 |
## | 3 | One read of `hosts.json` (`HostToken.stored!`): a bad file stops before a person types the token | R-HO8 |
## | 4 | A host that is not GitHub: `HostApi.waits!`. A wait of a bot check stops. A wait of a limit does not: the limit was for requests with no token | R-HO14, R-HO16 |
## | 5 | The token. `--token-stdin`: `tty!` (its answer does not count on Windows), then `read_stdin!`. Else interactive mode: 2 lines on stderr, then `ask_secret!` | R-HO23 |
## | 6 | `Login.check_token` | R-HO11 |
## | 7 | One `http_get!` of `Login.check_url` with the token. A stop of `HostApi.stop` is written to the wait file. Then `Login.verdict`. No text of the body is printed | R-HO23 |
## | 8 | In the lock of `hosts.json`: read it again, then `write_secret!` | R-HO8, R-CC6 |
## | 9 | `delete!` of the wait file, only when step 4 found a wait | R-HO14 |
##
## `tln login` with no host: `env_all!`, one read of `hosts.json`, and `HostToken.pick!` for each host. No request, no write.
## `tln logout <host>`: `env_all!`, one read of `hosts.json`, and only when it has a token of the host: step 8 with `HostsJson.without`. No request.
LoginFlow :: [].{

	login! : Fx, Args => I32
	login! = |fx, args| shown!(fx, args, login_flow!(fx, args))

	logout! : Fx, Args => I32
	logout! = |fx, args| shown!(fx, args, logout_flow!(fx, args))
}

Shown : { lines : List(Str), data : JsonDoc }

shown! : Fx, Args, Try(Shown, Fail) => I32
shown! = |fx, args, result| match result {
	Err(fail) => Common.failed!(fx, args, fail)
	Ok({ lines, data }) => {
		if args.json {
			fx.out!(Out.json_ok({ command: args.typed, data }))
		} else {
			for line in lines {
				fx.out!(line)
			}
		}
		0
	}
}

login_flow! : Fx, Args => Try(Shown, Fail)
login_flow! = |fx, args| {
	from_stdin = args.options.any(|(name, _)| name == "--token-stdin")
	match Login.read_login({ operands: args.operands, stdin: from_stdin })? {
		List => list!(fx)
		One(host) => store!(fx, args, host, from_stdin)
	}
}

# `tln login`: the source of the token of each host.
list! : Fx => Try(Shown, Fail)
list! = |fx| {
	env = fx.env_all!()
	path = Roots.item(Roots.of_run!(fx, env)?, Item.HostsJson)
	doc = HostToken.stored!(fx, path)?
	var $rows = []
	for host in Login.hosts {
		used = HostToken.pick!(fx, { host, env }, || Ok(doc))?
		$rows = $rows.append({ host, source: used.map_ok(|found| found.source), stored: HostsJson.token(doc, host.host).is_ok(), off: Login.plan({ host, env }) == Off })
	}
	Ok({ lines: Login.list_lines($rows), data: Login.list_data($rows) })
}

# `tln login <host>`: the steps 2 to 9.
store! : Fx, Args, Host, Bool => Try(Shown, Fail)
store! = |fx, args, host, from_stdin| {
	env = fx.env_all!()
	planned = Login.plan({ host, env })
	if (planned == Off) return Err(Fail.new(Usage, "TALON_GITHUB_API is set, so tln reads and sends no token of github.com"))
	if (args.offline) return Err(Fail.new(Network, "tln login needs the network, and --offline is set"))
	roots = Roots.of_run!(fx, env)?
	path = Roots.item(roots, Item.HostsJson)
	_ = HostToken.stored!(fx, path)?
	wait = wait!(fx, roots, host)?
	typed = if (from_stdin) stdin_token!(fx, host)? else typed_token!(fx, args, env, host)?
	token = Login.check_token(typed) ? |problem| Login.bad_token({ what: "the token", problem })
	check!(fx, { roots, host, now: wait.now, token })?
	change!(fx, path, |doc| HostsJson.with_token(doc, { host: host.host, token }))?
	if wait.found {
		_ = fx.delete!([HostApi.wait_file({ roots, host })])
	}
	hidden = Login.hiding(planned)
	Ok({ lines: Login.stored_lines({ host, path, hidden }), data: Login.stored_data({ host, hidden }) })
}

# Step 4. GitHub has no wait file: no call. A host of the kind `Git` or `Sourcehut` does not come here (`Login.hosts`).
wait! : Fx, Roots, Host => Try({ now : U64, found : Bool }, Fail)
wait! = |fx, roots, host| match host.kind {
	Github | Sourcehut | Git => Ok({ now: 0, found: Bool.False })
	Forgejo | Gitlab => {
		waits = HostApi.waits!(fx, { roots, hosts: [host] })
		match waits.held {
			[{ stop, .. }, ..] if stop.why == Page => Err(Fail.new(Network, HostApi.stop_text({ host, stop })))
			held => Ok({ now: waits.now, found: !held.is_empty() })
		}
	}
}

# Step 5 with `--token-stdin`. A terminal shows what a person types, so it is refused. On Windows `tty!` always says that stdin is a terminal (R-HF1), so there is no check there.
stdin_token! : Fx, Host => Try(Str, Fail)
stdin_token! = |fx, host| if fx.tty!().stdin and !fx.windows!() {
	Err(Fail.new(Usage, "stdin is a terminal, so the token would show. Leave out --token-stdin, and tln login ${Login.word(host)} asks for the token"))
} else {
	match fx.read_stdin!() {
		Ok(text) => Ok(text)
		Err(TooLong) => Err(Login.bad_token({ what: "the token", problem: BadText }))
		Err(Failed(why)) => Err(Fail.new(Environment, "cannot read stdin: ${why}"))
	}
}

# Step 5 with a prompt.
typed_token! : Fx, Args, List((Str, Str)), Host => Try(Str, Fail)
typed_token! = |fx, args, env, host| {
	no_terminal = Err(Fail.new(Usage, "tln login ${Login.word(host)} needs a terminal to ask for the token. Or pass --token-stdin, and give the token on stdin"))
	mode = Mode.from_env({ env: Dict.from_list(env), json: args.json })
	asks = if (mode == NonInteractive) Bool.False else Mode.with_tty(mode, fx.tty!()) == Interactive
	if !asks {
		no_terminal
	} else {
		fx.err!(Login.lead(host))
		match fx.ask_secret!("Token for ${host.host} (it does not show): ") {
			Ok(text) => Ok(text)
			Err(Stopped) => Err(Fail.new(Consent, "stopped at the prompt. No token was stored"))
			Err(NoTerminal) => no_terminal
		}
	}
}

# Step 7. One request, with the token that was typed. No body of an answer is in a text: a Forgejo host writes the token in the body of a 401.
check! : Fx, { roots : Roots, host : Host, now : U64, token : Str } => Try({}, Fail)
check! = |fx, { roots, host, now, token }| {
	url = Login.check_url(host)
	answer = match fx.http_get!({ url, headers: Net.headers({ token: Ok(token), etag: Err(None) }) }) {
		Ok(got) => got
		Err(why) => return Err(Login.not_stored(Login.no_answer({ url, why })))
	}
	stop = match host.kind {
		Github | Sourcehut | Git => Err(None)
		Forgejo | Gitlab => HostApi.stop({ status: answer.status, headers: answer.headers, body: answer.body, now })
	}
	match stop {
		Ok(found) => {
			HostApi.keep_stops!(fx, { roots, stops: [{ host, stop: found }] })
			Err(Login.not_stored(HostApi.stop_text({ host, stop: found })))
		}
		Err(None) => match Login.verdict({ host, status: answer.status, body: answer.body }) {
			# Slice 358 (Q769): a fine-grained token reads public projects with no permission.
			Good | FineGrained => Ok({})
			NoScope => Err(Login.not_stored(Login.no_scope_reason(host)))
			Refused => Err(Login.not_stored("${host.host} refused the token"))
			Unknown => Err(Login.not_stored("${host.host} answered ${answer.status.to_str()} for ${url}"))
		}
	}
}

# R-HO8, R-CC6: one change of `hosts.json`: in its lock, read it again, then write it.
change! : Fx, Str, (HostsJson.Doc -> HostsJson.Doc) => Try({}, Fail)
change! = |fx, path, change| fx.locked!(
	path,
	|| {
		doc = HostToken.stored!(fx, path)?
		match fx.write_secret!({ path, content: HostsJson.text(change(doc)) }) {
			Ok(_) => Ok({})
			Err(err) => Err(Fail.new(Environment, "cannot write ${path}: ${Str.inspect(err)}"))
		}
	},
)

logout_flow! : Fx, Args => Try(Shown, Fail)
logout_flow! = |fx, args| {
	host = Login.read_logout(args.operands)?
	env = fx.env_all!()
	path = Roots.item(Roots.of_run!(fx, env)?, Item.HostsJson)
	removed = HostsJson.token(HostToken.stored!(fx, path)?, host.host).is_ok()
	if removed {
		change!(fx, path, |doc| HostsJson.without(doc, host.host))?
	}
	hidden = Login.hiding(Login.plan({ host, env }))
	Ok({ lines: Login.removed_lines({ host, removed, hidden }), data: Login.removed_data({ host, removed }) })
}
