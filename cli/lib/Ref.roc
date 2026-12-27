import Fail
import Host
import Scope
import Selector

## A reference as the user types it: `name[@selector]`, `@selector`, or a nightly tag (CLI 2, R-SL1).
##
## | Field | Holds |
## | --- | --- |
## | `form` | `Bare`: an alias or a short name (no `/`). `Full`: `owner/repo` (R-SC7), or `owner/repo/<shown>` of a prefixed package in each scope but `Roc` (slices 279b, 279c, R-SC8). `HostPath`: `host/path` with 2 or more `/` and a `.` in the first part, of a host that is not in the host table (Design 4.1, R-ID3). A name with a prefix of the table (`codeberg:owner/repo`) is `Full` (R-HO1). |
## | `name` | The name text as Talon holds it (`Host.read_name`, R-HO1): `github:acme/x` gives `acme/x`, `codeberg:acme/x` stays. For the short forms of `tln roc` (R-SL2): `roc-lang/roc`, with form `Full`. |
## | `selector` | `Err(None)` when the text has no `@`. Else the parsed selector (`Selector.parse`). |
##
## The short forms (R-SL2) are valid only in the scope `Roc`:
## `@sel` is `roc-lang/roc@sel`, and a full nightly tag with no `@` is `roc-lang/roc@<tag>`.
## In the other scopes, a text that starts with `@` is a failure. A nightly tag is then a short name (form `Bare`).
##
## The selectors `Nightly` and `Step` select a compiler (R-SL6, R-SL7). In a scope other than `Roc` they are a failure.
## `GitSha` and `GitRef` in the scopes `Install` and `Project` are question Q3 of the slice file.
##
## The failures have the kind `Usage` (R-EC2: bad ref). The texts are a proposal (slice 004, "Output"):
##
## | Case | Message |
## | --- | --- |
## | Name is empty, scope is not `Roc` | `'<text>' has no name: a reference with only @selector is for 'tln roc'` |
## | Selector is empty (`owner/app@`) | `'<text>' has an empty selector after '@'` |
## | `Selector.parse` gives `Unknown` | `bad selector '<sel>' in '<text>': use --git for a branch or tag` |
## | Compiler selector, scope is not `Roc` | `selector '<sel>' in '<text>' is for a compiler: use it with 'tln roc'` |
## | `GitSha` or `GitRef`, scope is `Install` or `Project` (Q3) | `git ref '<sel>' in '<text>' is not for this command: use it with 'tln tool install', 'tln x' or 'tln roc'` |
## | Unknown prefix (`foo:a/b`, R-HO1) | `Host.unknown_text` |
## | `<host>/owner/repo` of a host of the table (`github.com/acme/x`, R-HO1) | `Host.refused_text`. With `--git` and `github.com`: `--git takes a GitHub repository as owner/repo, not '<name>'` |
## | The URL of the page of a repository of a Forgejo host (`https://codeberg.org/acme/x`, slice 353g) | `Host.refused_text` |
## | A name of sourcehut with no `~`, a name of Tangled with an `@` before the handle (`tangled:@acme.example/x`, slice 353h) | `Host.refused_text` |
## | Name is not one of the 3 forms (`a/b/c`, `/x`, `a/`), or a bad name of a host (`codeberg:lib`, R-HO1) | `'<text>' is not a package name: use a short name, owner/repo or host/path` |
##
## `<sel>` is the text after `@`, as typed.
Ref := {
	form : [Bare, Full, HostPath],
	name : Str,
	selector : Try(Selector, [None]),
}.{
	is_eq : _

	## `parse(text, scope, git)`: `git` is `--git` (R-FL14: only for `tool install`, `x`, `roc install` and `roc default`).
	parse : Str, Scope, Bool -> Try(Ref, Fail)
	parse = |text, scope, git| match scope {
		Roc => parse_roc(text, git)
		_ => parse_in(text, scope, git)
	}

	## R-HO1: the name of a value of `talon.toml` (the text before the `@`) as Talon holds it. A text of no host of the table stays as written (R-I2).
	## `Err(<why>)`: an unknown prefix, a `<host>/owner/repo` of the table, or a bad name of a host of the table.
	stored_name : Str -> Try(Str, Str)
	stored_name = |name| match Host.read_name(name) {
		Ok(held) => Ok(held)
		Err(why) => match (Host.refused_text(name), why) {
			(Ok(text), _) => Err(text)
			(Err(None), UnknownPrefix(prefix)) => Err(Host.unknown_text({ name, prefix }))
			(Err(None), NoHost) => if (Host.names_host(name)) Err(not_a_name(name)) else Ok(name)
		}
	}
}

# The scope `Roc` (R-SL2): `@sel` and a full nightly tag are refs to `roc-lang/roc`.
parse_roc : Str, Bool -> Try(Ref, Fail)
parse_roc = |text, git| {
	if text.starts_with("@") {
		with_selector(text, "roc-lang/roc", text.drop_prefix("@"), Scope.Roc, git)
	} else {
		match Selector.parse(text, Bool.False) {
			Ok(Nightly(tag)) => Ok({ form: Full, name: "roc-lang/roc", selector: Ok(Nightly(tag)) })
			_ => parse_in(text, Scope.Roc, git)
		}
	}
}

# The ref has a name, and maybe a selector, after the first `@`.
parse_in : Str, Scope, Bool -> Try(Ref, Fail)
parse_in = |text, scope, git| {
	if text.starts_with("@") {
		return Err(usage("'${text}' has no name: a reference with only @selector is for 'tln roc'"))
	}
	# Slice 353h (R-HO1): here the first `@` is of the handle, not of a selector. Such a name is always a failure, and the text gives the right form.
	if text.starts_with(at_handle) {
		rest = text.drop_prefix(at_handle)
		_ = form_of("${at_handle}${rest.split_first("@").map_ok(|cut| cut.before) ?? rest}", scope, git)?
	}
	(name, sel) = match text.split_first("@") {
		Ok({ before, after }) => (before, Ok(after))
		Err(NotFound) => (text, Err(None))
	}
	form = form_of(name, scope, git)?
	match sel {
		Err(None) => Ok({ form, name: Host.read_name(name) ?? name, selector: Err(None) })
		Ok(sel_text) => with_selector(text, name, sel_text, scope, git)
	}
}

# A full ref: the selector text is read and checked for the scope.
with_selector : Str, Str, Str, Scope, Bool -> Try(Ref, Fail)
with_selector = |text, name, sel_text, scope, git| {
	form = form_of(name, scope, git)?
	selector = match Selector.parse(sel_text, git) {
		Ok(sel) => sel
		Err(Empty) => return Err(usage("'${text}' has an empty selector after '@'"))
		Err(Unknown) => return Err(usage("bad selector '${sel_text}' in '${text}': use --git for a branch or tag"))
	}
	check_scope(selector, scope, text, sel_text)?
	Ok({ form, name: Host.read_name(name) ?? name, selector: Ok(selector) })
}

# R-SL6, R-SL7: a compiler selector is for `tln roc`. Q3: a git ref is for `tool`, `x` and `roc`.
check_scope : Selector, Scope, Str, Str -> Try({}, Fail)
check_scope = |selector, scope, text, sel_text| {
	compiler = match selector {
		Nightly(_) | Step(_) => Bool.True
		_ => Bool.False
	}
	git_ref = match selector {
		GitSha(_) | GitRef(_) => Bool.True
		_ => Bool.False
	}
	package_scope = scope == Scope.Install or scope == Scope.Project
	if compiler and scope != Scope.Roc {
		Err(usage("selector '${sel_text}' in '${text}' is for a compiler: use it with 'tln roc'"))
	} else if git_ref and package_scope {
		Err(usage("git ref '${sel_text}' in '${text}' is not for this command: use it with 'tln tool install', 'tln x' or 'tln roc'"))
	} else {
		Ok({})
	}
}

# D6: `Bare` has no `/`. `Full` has one, with 2 parts. `HostPath` has 2 or more, and a `.` in the first part.
# Slice 279b, 279c (R-SC8, R-ID3, Q664 (4), Q279-5, Q279b-5): in each scope but `Roc`, `owner/repo/<shown>` (3 parts, no `.` in the first part) is `Full`: the name of a prefixed package.
# Slice 353a (R-HO1): a name with a prefix of the table is `Full`. `<host>/owner/repo` of the table is refused; with `--git` (`git`) and `github.com` the text is the one of a name that is not `owner/repo` (R-R14). Slice 353g: the URL of the page of a repository is refused with the same text. A bad name of such a host is no short name, so it never goes to a registry (R-RG4).
form_of : Str, Scope, Bool -> Try([Bare, Full, HostPath], Fail)
form_of = |name, scope, git| {
	parts = name.split_on("/")
	bad = Err(usage(not_a_name(name)))
	match Host.refused(name) {
		Ok({ host, .. }) if git and host.kind == Github => return Err(usage("--git takes a GitHub repository as owner/repo, not '${name}'"))
		Ok({ text, .. }) => return Err(usage(text))
		Err(None) => {}
	}
	if parts.any(|part| part.is_empty()) {
		return bad
	}
	match Host.of_name(name) {
		Ok({ shown: Ok(_), .. }) if scope == Scope.Roc => bad
		Ok(_) => Ok(Full)
		Err(UnknownPrefix(prefix)) => Err(usage(Host.unknown_text({ name, prefix })))
		Err(NoHost) => match parts {
			_ if Host.names_host(name) => bad
			[_] => Ok(Bare)
			[_, _] => Ok(Full)
			[first, ..] if first.contains(".") => Ok(HostPath)
			_ => bad
		}
	}
}

# The start of a name of Tangled whose handle has an `@`.
at_handle : Str
at_handle = "tangled:@"

not_a_name : Str -> Str
not_a_name = |name| "'${name}' is not a package name: use a short name, owner/repo or host/path"

usage : Str -> Fail
usage = |message| Fail.new(Usage, message)
