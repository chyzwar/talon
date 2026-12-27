## The host table of code hosts and the names on them (slice 353a; docs/slices/353a-host-names.md, rules R-HO1 to R-HO3; docs/slices/353-more-hosts.md sections 3 and 4). Pure.
## One closed record for each host, with no function in it. The request functions (`releases_url`, `auth_header` and so on) are of later slices.
##
## | Prefix | Host | Kind |
## | --- | --- | --- |
## | `github` | `github.com` | `Github` |
## | `codeberg` | `codeberg.org` | `Forgejo` |
## | `pubsolar` | `git.pub.solar` | `Forgejo` |
## | `codefloe` | `codefloe.com` | `Forgejo` |
## | `gitlab` | `gitlab.com` | `Gitlab` |
## | `sourcehut` | `git.sr.ht` | `Sourcehut` |
## | `tangled` | `tangled.org` | `Git` |
##
## Kind `Git` (slice 353h, R-HO24): Talon uses the program `git` for a source of the host. It reads no release list and sends no token there. A host that is not in the table has this kind too, for a git source only (`source_of`).
##
## Kind `Gitlab` (slice 353j, docs/slices/353j-gitlab.md, R-HO30 to R-HO35): the path of a project can have more than 2 parts. Talon reads its releases from its own API, as those of a Forgejo host. Where a doc of `cli/lib` says "a Forgejo host" for the reading of releases, for a download, for a token or for a compiler channel, gitlab.com is meant too (`api_host_of_url`).
##
## Kind `Sourcehut` (slice 353l, docs/slices/353l-sourcehut-releases.md, R-HO17 to R-HO20): Talon reads the tags of a repository from its feed (`HostApi`, `SrhtFeed`) and makes the URL of a release file. For a source to build, a token and a compiler channel it is as `Git`.
##
## A host name is compared as a whole, with no letter case. A prefix is lower case only. The words `roc`, `talon`, `http`, `https`, `file` and the channel words of R-CH3 are never a prefix.
Host := {
	prefix : Try(Str, [None]),
	host : Str,
	kind : [Github, Forgejo, Gitlab, Sourcehut, Git],
	api : Str,
}.{
	is_eq : _

	## R-HO1: the host and the repository of a name with no selector: `owner/repo` (GitHub) or `<prefix>:owner/repo` of a host of the table, each with an optional `/<shown>`. `<host>/owner/repo` is not a name, also for a host of the table (`refused_text`).
	## Slice 353j (R-HO30): for a host of the kind `Gitlab` a name is `<prefix>:<path>[/-/<shown>]`. The path has 2 parts or more, and each part is a part of the project: `gitlab:group/sub/x` is never the package `x` of `group/sub`.
	## `repo` is `owner/repo` (the whole path). `UnknownPrefix(p)`: the text before the first `:` of the name is no prefix of the table (`p` has no `:`). `NoHost`: any other text (a short name, a `host/path`, also with a port).
	of_name : Str -> Try({ host : Host, repo : Str, shown : Try(Str, [None]) }, [NoHost, UnknownPrefix(Str)])
	of_name = |name| match prefix_of(Host.with_default_host(name)) {
		Ok({ prefix, path }) => match table.find_first(|h| h.prefix == Ok(prefix)) {
			Ok(host) => parts_of(host, path)
			Err(_) => Err(UnknownPrefix(prefix))
		}
		Err(None) => Err(NoHost)
	}

	## Slice 353c (R-HO4): the host, the owner and the repository of a name (`of_name`). `NoRepo`: any other text.
	repo_parts : Str -> Try({ host : Host, owner : Str, repo : Str }, [NoRepo])
	repo_parts = |name| {
		got = Host.of_name(name) ? |_| NoRepo
		cut = Host.cut_path(got.repo)?
		Ok({ host: got.host, owner: cut.owner, repo: cut.repo })
	}

	## Slice 353j (R-HO30): the owner and the repository of a repository path, split at its last `/`: `group/sub/x` is the owner `group/sub` and the repository `x`. So an owner can have a `/`. `NoRepo`: one of them is empty. `path_of` is the opposite.
	cut_path : Str -> Try({ owner : Str, repo : Str }, [NoRepo])
	cut_path = |path| match path.split_last("/") {
		Ok({ before, after }) if !before.is_empty() and !after.is_empty() => Ok({ owner: before, repo: after })
		_ => Err(NoRepo)
	}

	## Slice 353j (R-HO30): is it the name of a repository (`of_name`) with no shown part? The number of parts does not say it: `gitlab:group/sub/x` is a repository, and `codeberg:acme/x/engine` is a package of one.
	is_repo_name : Str -> Bool
	is_repo_name = |name| match Host.of_name(name) {
		Ok({ shown: Err(None), .. }) => Bool.True
		_ => Bool.False
	}

	## Slice 353j (R-HO30): the name of a package of a repository: the name of the repository and the shown part, in the form of the host: `<name>/<shown>`, or `<name>/-/<shown>` for the kind `Gitlab`. A text that is no name gets `/<shown>`.
	with_shown : Str, Str -> Str
	with_shown = |name, shown| match Host.of_name(name) {
		Ok({ host, .. }) if host.kind == Gitlab => "${name}/-/${shown}"
		_ => "${name}/${shown}"
	}

	## Slice 353j: only the host of an `https://` URL, when it is a host of the table. The path is not read. `NoHost`: another host, or a URL with no path (`https://codeberg.org/`).
	host_of_url : Str -> Try(Host, [NoHost])
	host_of_url = |url| if (url.starts_with("https://") and !path_of_url(url).is_empty()) host_of(url.drop_prefix("https://").split_on("/").first() ?? "") else Err(NoHost)

	## Slice 353h (R-HO24): the host, the owner and the repository of the name of a source that Talon builds. A name of `of_name` with no shown part, or `<host>/<path>` of a host that is not in the table: 1 part or more, the last one is `repo` and the parts before it are `owner` (can be empty). Its host has the kind `Git` and no prefix.
	## For the kind `Git`: a host is lower case letters, digits, `-` and `.`, with no port. A part of a path has only `A-Z`, `a-z`, `0-9`, `.`, `_`, `~`, `+` and `-`, does not start with `-`, and is not `.` or `..`. So no text of a name is an option of `git` or changes the URL.
	## `Refused`: chiselapp.com (Fossil). `NoRepo`: any other text.
	source_of : Str -> Try({ host : Host, owner : Str, repo : Str }, [NoRepo, Refused(Str)])
	source_of = |name| match Host.of_name(name) {
		Ok({ host, repo, shown: Err(None) }) => {
			cut = Host.cut_path(repo)?
			by_git = match host.kind {
				Git | Gitlab | Sourcehut => Bool.True
				Github | Forgejo => Bool.False
			}
			if (by_git and !repo.split_on("/").all(good_part)) Err(NoRepo) else Ok({ host, owner: cut.owner, repo: cut.repo })
		}
		Err(NoHost) if !Host.names_host(name) => path_source(name)
		_ => Err(NoRepo)
	}

	## The host and the repository (`owner/repo`) of an `https://` URL of a host of the table. `NoHost`: another host, or a URL with no repository.
	## Slice 353j (R-HO30): on a host of the kind `Gitlab` the repository is the whole path up to `/-/`. With no `/-/` it is the whole path (the page of the project). To know only the host, use `host_of_url`.
	of_url : Str -> Try({ host : Host, repo : Str }, [NoHost])
	of_url = |url| {
		host = Host.host_of_url(url)?
		path = path_of_url(url)
		match host.kind {
			Gitlab => {
				repo = path.split_on("/-/").first() ?? ""
				if (project_path(repo)) Ok({ host, repo }) else Err(NoHost)
			}
			Github | Forgejo | Sourcehut | Git => match path.split_on("/") {
				[owner, repo, ..] if !owner.is_empty() and !repo.is_empty() => Ok({ host, repo: "${owner}/${repo}" })
				_ => Err(NoHost)
			}
		}
	}

	## Slice 353c: `github.com`, the host of a name with no prefix.
	github : Host
	github = default_host

	## Slice 353f (R-HO7): each host of the table, in the order of the table.
	hosts : List(Host)
	hosts = table

	## Slice 353c (R-HO5, R-DI5): the URL of a release file. It is the only place that makes a release URL of a host of the table: `https://<host>/<owner>/<repo>/releases/download/<tag>/<file>` for `Github` and `Forgejo`,
	## and `https://<host>/<path>/-/releases/<tag>/downloads/<file>` for `Gitlab` (slice 353j, R-HO32: the permanent link of a file). Slice 353l (R-HO17): `https://<host>/~<user>/<repo>/refs/download/<tag>/<file>` for `Sourcehut`. A later host with another path gets its form here and in `release_of`. No part is checked or changed. `repo` is `owner/repo`.
	asset_url : { host : Host, repo : Str, tag : Str, file : Str } -> Str
	asset_url = |facts| {
		tail = match facts.host.kind {
			Gitlab => "-/releases/${facts.tag}/downloads/${facts.file}"
			Sourcehut => "refs/download/${facts.tag}/${facts.file}"
			# Slice 353h: Talon makes no release URL of the kind `Git`.
			Github | Forgejo | Git => "releases/download/${facts.tag}/${facts.file}"
		}
		"https://${facts.host.host}/${facts.repo}/${tail}"
	}

	## Slice 353c: the opposite of `asset_url`: the parts of a release URL of a host of the table. The host text must be the exact text of the table (R-ID2: a group is compared as text). The tag and the file are one segment each.
	## `file` can be empty (the URL form of a package with no file prefix). `NoRelease`: another host, another path, `http://`, or an empty owner, repository or tag. No part is checked as a path part (`Ident.safe_part`): the caller does it.
	release_of : Str -> Try({ host : Host, owner : Str, repo : Str, tag : Str, file : Str }, [NoRelease])
	release_of = |url| {
		found = Host.host_of_url(url) ? |_| NoRelease
		path = path_of_url(url)
		if url != "https://${found.host}/${path}" {
			return Err(NoRelease)
		}
		match found.kind {
			Github | Forgejo => match path.split_on("/") {
				[owner, repo, "releases", "download", tag, file] if !owner.is_empty() and !repo.is_empty() and !tag.is_empty() => Ok({ host: found, owner, repo, tag, file })
				_ => Err(NoRelease)
			}
			Gitlab => match path.split_on("/-/") {
				[project, tail] if project_path(project) => match (Host.cut_path(project), tail.split_on("/")) {
					(Ok(cut), ["releases", tag, "downloads", file]) if !tag.is_empty() => Ok({ host: found, owner: cut.owner, repo: cut.repo, tag, file })
					_ => Err(NoRelease)
				}
				_ => Err(NoRelease)
			}
			# Slice 353l (R-HO17): the owner has its `~`, as in a name.
			Sourcehut => match path.split_on("/") {
				[owner, repo, "refs", "download", tag, file] if owner.starts_with("~") and owner != "~" and !repo.is_empty() and !tag.is_empty() => Ok({ host: found, owner, repo, tag, file })
				_ => Err(NoRelease)
			}
			# Slice 353h: no release URL has this form.
			Git => Err(NoRelease)
		}
	}

	## Slice 353d (R-ID2): is it the exact host text of a host of the table whose release URLs Talon reads? Slice 353h: not a host of the kind `Git` or `Sourcehut` (slice 353l), so a header URL there is compared as text, as before.
	is_host : Str -> Bool
	is_host = |text| table.any(
		|h| h.host == text and (
			match h.kind {
				Github | Forgejo | Gitlab => Bool.True
				Sourcehut | Git => Bool.False
			}
		),
	)

	## Slice 353b (R-HO12, R-HO15): the host of a URL when it is a host of the table with an API that is not GitHub (kinds `Forgejo` and `Gitlab`), or of the kind `Sourcehut`, whose feed is its API (slice 353l). `NoApiHost`: GitHub, a host of the kind `Git`, and a host that is not in the table (also a look-alike: the whole host name is compared).
	api_host_of_url : Str -> Try(Host, [NoApiHost])
	api_host_of_url = |url| {
		host = Host.host_of_url(url) ? |_| NoApiHost
		match host.kind {
			Forgejo | Gitlab | Sourcehut => Ok(host)
			Github | Git => Err(NoApiHost)
		}
	}

	## Slice 353k0 (R-HO36, Q768-9): is it an `https://` URL on a host of the table, with no port? Only the hash of such a URL can go to a registry. Each other host, localhost and an IP address: `False`.
	known_url : Str -> Bool
	known_url = |url| Host.host_of_url(url).is_ok()

	## Slice 353h (R-HO4, R-HO24): is it a URL on a host of the table that is not github.com? Its hash goes to no registry.
	outside_url : Str -> Bool
	outside_url = |url| match Host.host_of_url(url) {
		Ok(host) => host.kind != Github
		Err(_) => Bool.False
	}

	## R-HO1: the name as Talon holds it and prints it: `owner/repo[/<shown>]` for GitHub, `<prefix>:owner/repo[/<shown>]` for another host of the table, `<prefix>:<path>[/-/<shown>]` for the kind `Gitlab` (slice 353j, R-HO30).
	name_of : { host : Host, repo : Str, shown : Try(Str, [None]) } -> Str
	name_of = |parts| {
		path = match (parts.shown, parts.host.kind) {
			(Ok(shown), Gitlab) => "${parts.repo}/-/${shown}"
			(Ok(shown), _) => "${parts.repo}/${shown}"
			(Err(None), _) => parts.repo
		}
		match parts.host.kind {
			Github => path
			Forgejo | Gitlab | Sourcehut | Git => "${prefix_text(parts.host)}${path}"
		}
	}

	## The opposite of `with_default_host`: a name of a file or of the command line (with no selector), as Talon holds it in memory and in its own files and prints it (`name_of`): `github:acme/x` gives `acme/x`.
	## Each reader of a name uses it, so the names of one package are equal texts after the read.
	read_name : Str -> Try(Str, [NoHost, UnknownPrefix(Str)])
	read_name = |name| Host.of_name(name).map_ok(|got| Host.name_of(got))

	## Does the name start with a prefix or with a host of the table (`codeberg:lib`, `codeberg.org/lib`, `codeberg.org`)? With `NoHost` of `of_name` it is a bad name of that host, and no short name (R-HO1, R-RG4).
	names_host : Str -> Bool
	names_host = |name| match prefix_of(name) {
		Ok(_) => Bool.True
		Err(None) => host_of(name.split_on("/").first() ?? "").is_ok()
	}

	## R-HO1 (TW24): the text for a `<host>/owner/repo[/<shown>]` of a host of the table: it is not a name, and the text gives the form with the prefix.
	## Slice 353g (Q764-3): the same for the URL of the page of a repository of a host that is not GitHub (`https://codeberg.org/acme/x`, with an optional `.git` or `/` at its end).
	## Slice 353h: also for an owner of sourcehut with no `~` (`sourcehut:acme/x`), and an owner of Tangled with an `@` (`tangled:@acme.example/x`). A URL of `github.com` is `None`.
	## `None`: any other text, also a host of the table with another rest (`github.com/x`).
	refused_text : Str -> Try(Str, [None])
	refused_text = |name| Host.refused(name).map_ok(|got| got.text)

	## Slice 353g: `refused_text` with the host of the name.
	refused : Str -> Try({ host : Host, text : Str }, [None])
	refused = |name| bad_form(name).map_ok(|got| { host: got.host, text: "'${name}'${write_text}${prefix_text(got.host)}${got.path}." })

	## R-TF8 (Design Q757): is it a message with the text of `refused_text`? A newer tln refuses such a name too, so the message gets no hint line.
	hintless : Str -> Bool
	hintless = |message| message.contains("'${write_text}")

	## R-HO3: is it a name on a host of the table that is not GitHub (`codeberg:acme/x`)? No command asks GitHub or a registry for such a name.
	other_host : Str -> Bool
	other_host = |name| match Host.of_name(name) {
		Ok(got) => got.host.kind != Github
		Err(_) => Bool.False
	}

	## Slice 353h (R-HO3, R-HO24): is it the name of a repository that is not on github.com: `other_host`, or a text with a `/` that is no name of `of_name` (`git.example.org/a/b`, the name of a tool from git)? No name, URL, hash or commit of it goes to a registry. A text that is not known is `True`: it is never sent.
	outside : Str -> Bool
	outside = |name| match Host.of_name(name) {
		Ok(got) => got.host.kind != Github
		Err(_) => name.contains("/")
	}

	## Slice 353h (R-HO24): the path of a repository on its host. The owner of a `host/path` with one part is empty.
	path_of : { owner : Str, repo : Str, .. } -> Str
	path_of = |at| if (at.owner.is_empty()) at.repo else "${at.owner}/${at.repo}"

	## R-HO1 (TW24): the text for a name with an unknown prefix (`UnknownPrefix` of `of_name`).
	unknown_text : { name : Str, prefix : Str } -> Str
	unknown_text = |facts| {
		all = table.map(prefix_text)
		front = Str.join_with(all.drop_last(1), ", ")
		"'${facts.name}' has the unknown prefix '${facts.prefix}:'. The prefixes are ${front} and ${all.last() ?? ""}."
	}

	## The only place of the implicit default host of a name (R-HO1, R-HO2): a name with no prefix and no host is a `github.com` name and gets `github:`.
	## A name with a prefix and a `host/path` text (its first part has a `.`), also `github.com/<path>`, stay. A selector `@...` stays. A text with no `/` (a range, a short name) stays: it names no host.
	##
	## Callers:
	##
	## | Group | Where |
	## | --- | --- |
	## | Read a name | `Host.of_name`, and with it `read_name` and `other_host`. No other reader adds the default |
	## | Write `talon.toml` | `IntentEdit` (`set_key`, `set_value`, `host_value`, and the compare `same_value`), `ToolsToml` (`put`, `edit_bin`) |
	## | Write `config.toml`, and `[channels]` of `talon.toml` | `Channel.table_text` |
	## | Print a line of such a file | `InstallWrite` (`report!`, `was_text`), `ToolsPlan.file_line` |
	## | `--json` of packages | `AuditReport`, `Consent`, `Explain`, `IndexNotes`, `Listing`, `MoveCheck`, `Outdated`, `OwnerNote`, `PatchCmd`, `ProbeCmd`, `Publish`, `Report`, `YankCheck` |
	## | `--json` of tools | `ToolGit`, `ToolInstall`, `ToolManage`, `ToolUpdate`, `ToolsPlan` |
	## | `--json` of compiler channels | `Channel.list_data`, `ChannelCmd`, `Manage` |
	##
	## When Talon gets a native artifact host: change the default here and find each caller. A stored name with no prefix stays a GitHub name for ever (R-HO2): the reading of files
	## must not use the new default. A new default changes only what a typed name means, and Talon writes the prefix from then on.
	with_default_host : Str -> Str
	with_default_host = |name| match name.split_first("/") {
		Ok({ before, .. }) => if before.is_empty() {
			name
		} else if before.contains(":") or before.contains(".") {
			name
		} else {
			"${prefix_text(default_host)}${name}"
		}
		Err(_) => name
	}
}

default_host : Host
default_host = { prefix: Ok("github"), host: "github.com", kind: Github, api: "https://api.github.com" }

table : List(Host)
table = [
	default_host,
	{ prefix: Ok("codeberg"), host: "codeberg.org", kind: Forgejo, api: "https://codeberg.org/api/v1" },
	{ prefix: Ok("pubsolar"), host: "git.pub.solar", kind: Forgejo, api: "https://git.pub.solar/api/v1" },
	{ prefix: Ok("codefloe"), host: "codefloe.com", kind: Forgejo, api: "https://codefloe.com/api/v1" },
	{ prefix: Ok("gitlab"), host: "gitlab.com", kind: Gitlab, api: "https://gitlab.com/api/v4" },
	{ prefix: Ok("sourcehut"), host: "git.sr.ht", kind: Sourcehut, api: "https://git.sr.ht" },
	{ prefix: Ok("tangled"), host: "tangled.org", kind: Git, api: "" },
]

# The path of an `https://` URL: the text after the first `/` that follows the host.
path_of_url : Str -> Str
path_of_url = |url| url.drop_prefix("https://").split_first("/").map_ok(|cut| cut.after) ?? ""

# Slice 353j (R-HO30): the path of a project of the kind `Gitlab`: 2 parts or more. No part is empty or starts with `-` or `.`, so no part is `-` (the end of the path) or `..`. No other check of the characters: the `*` of an age pattern must pass.
project_path : Str -> Bool
project_path = |path| {
	parts = path.split_on("/")
	parts.len() >= 2 and !path.contains(":") and parts.all(|part| !part.is_empty() and !part.starts_with("-") and !part.starts_with("."))
}

# The middle of the text of `refused_text`, between the name and the form to write.
write_text : Str
write_text = " is not a package name. Write "

prefix_text : Host -> Str
prefix_text = |host| match host.prefix {
	Ok(prefix) => "${prefix}:"
	Err(None) => "${host.host}/"
}

# The host and the path of a text that is not a name, but names a repository of a host of the table (`Host.refused`).
bad_form : Str -> Try({ host : Host, path : Str }, [None])
bad_form = |name| match (page_of(name), name.split_first("/")) {
	(Ok(page), _) => Ok(page)
	(Err(NoPage), Ok({ before, after })) => match (host_of(before), prefix_of(name)) {
		(Ok(host), _) => right_path(host, after).map_ok(|path| { host, path })
		(_, Ok({ prefix, path: typed })) => match table.find_first(|h| h.prefix == Ok(prefix)) {
			# Slice 353h: a good path is a name.
			Ok(host) if parts_of(host, typed).is_err() => right_path(host, typed).map_ok(|path| { host, path })
			_ => Err(None)
		}
		_ => Err(None)
	}
	_ => Err(None)
}

# Slice 353h: the path of a name of the host for a path that a person typed: as it is, or with the `~` of sourcehut, or with no `@` before the handle of Tangled.
right_path : Host, Str -> Try(Str, [None])
right_path = |host, typed| {
	path = match host.prefix {
		Ok("sourcehut") if !typed.starts_with("~") => "~${typed}"
		Ok("tangled") => typed.drop_prefix("@")
		_ => typed
	}
	if (parts_of(host, path).is_ok()) Ok(path) else Err(None)
}

# Slice 353g: the URL of the page of a repository of a host of the table that is not GitHub: `https://<host>/<owner>/<repo>` (slice 353j: `https://<host>/<path>` for the kind `Gitlab`), with an optional `.git` or `/` at its end.
page_of : Str -> Try({ host : Host, path : Str }, [NoPage])
page_of = |text| {
	url = text.drop_suffix("/").drop_suffix(".git")
	match Host.of_url(url) {
		# The page of the repository only: its path is the whole path of the URL.
		Ok({ host, repo }) if host.kind != Github and repo == path_of_url(url) => right_path(host, repo).map_ok(|path| { host, path }).map_err(|_| NoPage)
		_ => Err(NoPage)
	}
}

# Slice 353h (R-HO24): `<host>/<path>` of a host that is not in the table (`Host.source_of`).
path_source : Str -> Try({ host : Host, owner : Str, repo : Str }, [NoRepo, Refused(Str)])
path_source = |name| match name.split_on("/") {
	[first, .. as owners, last] if good_host(first) => if refused_hosts.contains(first) {
		Err(Refused(first))
	} else if owners.append(last).all(good_part) {
		Ok({ host: { prefix: Err(None), host: first, kind: Git, api: "" }, owner: Str.join_with(owners, "/"), repo: last })
	} else {
		Err(NoRepo)
	}
	_ => Err(NoRepo)
}

# Q765-5: chiselapp.com is Fossil, not git.
refused_hosts : List(Str)
refused_hosts = ["chiselapp.com"]

# R-HO24: 2 labels or more, each of lower case letters, digits and `-`, and not with a `-` at its start.
good_host : Str -> Bool
good_host = |text| {
	labels = text.split_on(".")
	labels.len() >= 2 and labels.all(|label| !label.is_empty() and !label.starts_with("-") and label.to_utf8().all(|b| (b >= 'a' and b <= 'z') or is_digit(b) or b == '-'))
}

# R-HO24: a part of the path of a repository. It is no option of `git`, and it does not change the URL.
good_part : Str -> Bool
good_part = |part| !part.is_empty() and !part.starts_with("-") and part != "." and part != ".." and part.to_utf8().all(|b| (b >= 'a' and b <= 'z') or (b >= 'A' and b <= 'Z') or is_digit(b) or b == '.' or b == '_' or b == '~' or b == '+' or b == '-')

is_digit : U8 -> Bool
is_digit = |b| b >= '0' and b <= '9'

# The host of the table with this host name: the whole name, with no letter case.
host_of : Str -> Try(Host, [NoHost])
host_of = |text| table.find_first(|h| h.host.caseless_ascii_equals(text)).map_err(|_| NoHost)

# The text before the first `:`, when it can be a prefix: with no `/` (`acme/x:y`) and no `.` (a host with a port).
prefix_of : Str -> Try({ prefix : Str, path : Str }, [None])
prefix_of = |name| match name.split_first(":") {
	Ok({ before, after }) if !before.contains("/") and !before.contains(".") => Ok({ prefix: before, path: after })
	_ => Err(None)
}

# `owner/repo[/<shown>]`, or `<path>[/-/<shown>]` for the kind `Gitlab` (slice 353j, R-HO30). A GitHub owner has no `.`: such a text is a host name. Slice 353h: an owner of sourcehut starts with `~`, and an owner of Tangled is a handle with no `@`.
parts_of : Host, Str -> Try({ host : Host, repo : Str, shown : Try(Str, [None]) }, [NoHost, UnknownPrefix(Str)])
parts_of = |host, path| {
	form = |owner| match host.prefix {
		Ok("sourcehut") => owner.starts_with("~") and owner != "~"
		Ok("tangled") => !owner.starts_with("@")
		_ => !(host.kind == Github and owner.contains("."))
	}
	good = |owner| !owner.contains(":") and form(owner)
	parts = path.split_on("/")
	match parts {
		_ if host.kind == Gitlab => match path.split_on("/-/") {
			[repo] if project_path(repo) => Ok({ host, repo, shown: Err(None) })
			[repo, shown] if project_path(repo) and !shown.is_empty() and !shown.contains("/") => Ok({ host, repo, shown: Ok(shown) })
			_ => Err(NoHost)
		}
		_ if parts.any(|p| p.is_empty()) => Err(NoHost)
		[owner, repo] if good(owner) => Ok({ host, repo: "${owner}/${repo}", shown: Err(None) })
		[owner, repo, shown] if good(owner) => Ok({ host, repo: "${owner}/${repo}", shown: Ok(shown) })
		_ => Err(NoHost)
	}
}
