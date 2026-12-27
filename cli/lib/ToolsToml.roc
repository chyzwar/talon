import Fail
import Host
import Ident
import Ref
import Scope
import Text
import ToolBin
import TomlKeys
import toml.Toml
import toml.Value

## The `[tools]` table of `talon.toml` (slice 056, CLI 6.4: R-PT1, R-PT2, R-PT3, R-PT5, R-TF4, R-CC7). Part A (pure, TESTING.md 2.2). `Intent.read` calls `read_table` (R-PT1: a form that is not valid is exit code 19, R-TF4), the commands
## call `put`, `drop` and `spans` for the edits. An edit changes only its own bytes (the file is edited with `roc-toml`), so the comments, the order and the blank lines of the file stay.
##
## One entry is an inline table with the key `ref` (required) and the key `url` (optional, because `tln install` writes it, R-PT5):
##
## ```toml
## [tools]
## roc-cfw = { ref = "github:Karakatiza666/roc-cloudflare-workers-cli@^1", url = "https://github.com/.../releases/download/1.0.3/<hash>.tar.zst" }
## ```
ToolsToml :: [].{

	## One entry of `[tools]`: the key (the name of the program in a step), the `ref` text as written, the `url` text as written (`Err(Unset)` when the entry has none), and the 1-based line of the key.
	Entry : { key : Str, ref : Str, url : Try(Str, [Unset]), line : U64 }

	## R-PT1: is the text a key of `[tools]`? The form is `[a-z0-9][a-z0-9._-]*`: lower case letters, digits, `.`, `_` and `-`, and it starts with a letter or a digit.
	is_key : Str -> Bool
	is_key = |text| match text.to_utf8() {
		[first, .. as rest] => key_head(first) and rest.all(|b| key_head(b) or b == '.' or b == '_' or b == '-')
		[] => Bool.False
	}

	## R-PT1, R-TF4: the entries of the table `[tools]` of a parsed document, in the order of their lines. No table gives no entry. `issues` are failures of kind `Input` (exit 19): the read of `Intent` takes the first one by line, as for the other tables. `warnings` do not stop the command.
	## The form of the messages is `<table>.<key>...: <why>` (`Intent.read` puts `<path>:<line>: ` before it). The texts are proposals (TW24):
	##
	## | Case | Message | Kind of note |
	## | --- | --- | --- |
	## | `[tools]` is not a table | `tools: must be a table` | issue |
	## | The key is not `is_key` | `tools.<key>: the key is not a tool name (lower case letters, digits, '.', '_' and '-', and the first one a letter or a digit)` | issue |
	## | The value is not a table | `tools.<key>: must be a table with ref and url` | issue |
	## | No `ref`, or a `ref` that is not a string | `tools.<key>.ref: must be a string` | issue |
	## | `ref` is not `Ref.parse` with the scope `Tool` | `tools.<key>.ref: <the failure message of Ref.parse>` | issue |
	## | `ref` is not a full name `owner/app` | `tools.<key>.ref: '<name>' is not an owner/app name` | issue |
	## | `ref` has a selector other than a version, a range or `latest` (a git sha, a compiler) | `tools.<key>.ref: '<selector text>' is not a release selector (a version, a range or latest)` | issue |
	## | `url` is not a string | `tools.<key>.url: must be a string` | issue |
	## | `url` is not a release URL (`Ident.of_url` fails) | `tools.<key>.url: '<url>' is not a release URL with a version and a hash`; a padded hash: `tools.<key>.url: <P1 of Ident.padded_message>` (slice 279a) | issue |
	## | Another key of the entry | `unknown key tools.<key>.<name>` | warning |
	##
	## A `ref` with no selector and `@latest` are the same (R-PT1, R-T26). The `url` text is not compared with the `ref` here: that is R-PT7 (`ToolsPlan.frozen_check`).
	## Slice 091 (R-PT18): `bins` has one row for each entry that has the key `bin`, in the order of the entries: `false` is `Off`, a table is `Hashes` (in the text order of the targets). The key `bin` is no unknown key (no warning). A key of `bin` that is no target is a warning `unknown key tools.<key>.bin.<name>` and is not checked (slice 233, R-PT18). A `bin` of another form is an issue of the entry (exit code 19, R-PT1, R-PT18).
	## The texts are proposals (TW24): `tools.<key>.bin: must be a table of target hashes, or false`, `tools.<key>.bin.<target>: must be 64 lower case hex digits`.
	read_table : Toml -> { value : List(ToolsToml.Entry), bins : List({ key : Str, bin : ToolBin.Lock }), issues : List(TomlKeys.Note), warnings : List(TomlKeys.Note) }
	read_table = |doc| match Toml.get(doc, ["tools"]) {
		Err(NotFound) => { value: [], bins: [], issues: [], warnings: [] }
		Ok(Value.Table(t)) => {
			rows = t.to_list().map(|(key, value)| read_entry(doc, key, value)).sort_with(|a, b| TomlKeys.compare_lines(a.line, b.line))
			{
				value: rows.keep_oks(|r| r.entry),
				bins: rows.keep_oks(|r| r.bin),
				issues: rows.join_map(|r| r.issues),
				warnings: rows.join_map(|r| r.warnings),
			}
		}
		Ok(_) => { value: [], bins: [], issues: [{ line: TomlKeys.key_line(doc, ["tools"]), message: "tools: must be a table" }], warnings: [] }
	}

	## Slice 091, R-PT19, R-PT25: `put` also keeps `bin = false` of the entry that it replaces (no command changes or removes it), and drops a `bin` table of that entry (it belongs to the old `url`).
	## Slice 233, R-PT19, R-TF8: `put` keeps each other key of the entry (also a key that Talon does not know) after `ref` and `url`, in the order of the file.
	## Slice 353a, R-HO2: Talon writes the `ref` with its host (`Host.with_default_host`), here and in `put_bin` and `drop_bin`.
	## R-PT3, R-PT5: the text with the entry `<key> = { ref = "<ref>", url = "<url>" }` (the key `ref` first). The entry of `key` that is there is replaced where it is (the comment on its line stays). A new key goes after the last entry of `[tools]`. With no table, a new `[tools]` table goes
	## at the end of the text, after a blank line. The empty text gives `[tools]`, the entry, and the line end (not the form `[tools.<key>]`). A text with no line end at its end gets one first. All other bytes stay.
	##
	## | Case | Result |
	## | --- | --- |
	## | A text that is not TOML | Failure of kind `Input`: `<path>:<line>: not valid TOML` |
	## | The entry cannot be written (`tools` is a value that is not a table) | Failure of kind `Input`: `<path>: the key tools.<key> cannot be written` |
	## Slice 359 (Q771): an entry that is a table `[tools.<key>]`, or that dotted keys make, keeps its form: see `put_entry`.
	put : { path : Str, text : Str, key : Str, ref : Str, url : Str } -> Try(Str, Fail)
	put = |facts| ToolsToml.put_entry({ path: facts.path, text: facts.text, key: facts.key, ref: facts.ref, url: facts.url, bin: Err(None) })

	## Slice 359 (R-PT19, Q771): `put` and the new `bin` in one write. `Err(None)`: no new `bin`. `Ok(list)`: the `bin` of the new `url` (as `put_bin`, but no key of the old `bin` stays).
	## An entry in the form `<key> = { ... }`, and a new entry: `put`, then `put_bin`. An entry that is a table, or that dotted keys make: only the changed values, lines and headers change. A value changes where it is, also `bin`. A new key goes after the last key of the table.
	## The result is read again: when it is not TOML, or when another entry of `[tools]` or another table changed, the result is the failure `<path>: the key tools.<key> cannot be written`.
	put_entry : { path : Str, text : Str, key : Str, ref : Str, url : Str, bin : Try(List(ToolBin.Hash), [None]) } -> Try(Str, Fail)
	put_entry = |facts| {
		new_fields = [("ref", Value.String(Host.with_default_host(facts.ref))), ("url", Value.String(facts.url))]
		if facts.text == "" {
			made = "[tools]\n${key_text(facts.key)} = ${Value.print(Value.Table(Dict.from_list(new_fields)))}\n"
			return match facts.bin {
				Ok(bin) => ToolsToml.put_bin({ path: facts.path, text: made, key: facts.key, bin })
				Err(None) => Ok(made)
			}
		}
		match Toml.parse(facts.text) {
			Err(TomlErr(e)) => Err(Fail.new(Input, "${facts.path}:${e.line.to_str()}: not valid TOML"))
			Ok(doc) => {
				unwritable = Fail.new(Input, "${facts.path}: the key tools.${facts.key} cannot be written")
				if is_apart(doc, ["tools", facts.key]) {
					return put_apart(doc, facts).map_ok(|done| done.to_str()).map_err(|_| unwritable)
				}
				made = put_key(doc, facts.key, Value.Table(Dict.from_list(new_fields.concat(old_keys(doc, facts.key))))).map_ok(|done| done.to_str()).map_err(|_| unwritable)?
				match facts.bin {
					Ok(bin) => ToolsToml.put_bin({ path: facts.path, text: made, key: facts.key, bin })
					Err(None) => Ok(made)
				}
			}
		}
	}

	## R-PT18, R-PT19: the text with `bin = { <target> = "<sha256>", ... }` in the entry `key` (an entry that is there). The table has the keys in the order of the list (the list is in text order), then each key of the old table that is not a target (slice 233, as written), as one inline table in the entry (`{ ref = "...", url = "...", bin = { x64musl = "..." } }`). A `bin` of the entry that is there is replaced (also `false`: the caller never asks). The empty list gives `bin = {}`.
	## All other bytes stay. A key that is not in `[tools]` is a failure of kind `Internal`: `<path>: the key '<key>' is not there`. A text that is not TOML is a failure of kind `Input`: `<path>:<line>: not valid TOML`.
	## Slice 359 (R-PT18, Q771): in a table `[tools.<key>]` the value of `bin` changes where it is, and a new `bin` goes after the last key. A table `[tools.<key>.bin]` (also of dotted keys) stays: a target that is there keeps its place, a new one goes after the last key, a target that is not in the list goes, and an empty list keeps the header.
	put_bin : { path : Str, text : Str, key : Str, bin : List(ToolBin.Hash) } -> Try(Str, Fail)
	put_bin = |facts| edit_bin(facts.path, facts.text, facts.key, Ok(facts.bin), |fields, unknown| fields.concat([("bin", bin_value(facts.bin, unknown))]))

	## Slice 091, R-PT19: the text without the key `bin` of the entry `key` (a table, not `false`). Nothing to remove gives the text as it is. Same failures as `put_bin`.
	drop_bin : { path : Str, text : Str, key : Str } -> Try(Str, Fail)
	drop_bin = |facts| edit_bin(facts.path, facts.text, facts.key, Err(None), |fields, _| fields)

	## R-PT5 (slice 357, Q770): the text with `ref` as the `ref` of the entry `key` (an entry that is there). Only the value of `ref` changes, also in an entry that is a table `[tools.<key>]`: the other bytes stay, also `bin` and the comments. The same `ref` gives the text as it is. Same failures as `put_bin`.
	put_ref : { path : Str, text : Str, key : Str, ref : Str } -> Try(Str, Fail)
	put_ref = |facts| match Toml.parse(facts.text) {
		Err(TomlErr(e)) => Err(Fail.new(Input, "${facts.path}:${e.line.to_str()}: not valid TOML"))
		Ok(doc) => {
			missing = Fail.new(Internal, "${facts.path}: the key '${facts.key}' is not there")
			new = Host.with_default_host(facts.ref)
			match Toml.get(doc, ["tools", facts.key]) {
				Ok(Value.Table(t)) => match t.get("ref") {
					Ok(Value.String(old)) if Host.with_default_host(old) == new => Ok(facts.text)
					_ => Toml.replace(doc, ["tools", facts.key, "ref"], Value.String(new)).map_ok(|done| done.to_str()).map_err(|_| missing)
				}
				_ => Err(missing)
			}
		}
	}

	## R-PT3: the text without the entries `keys` of `[tools]` (`Toml.remove`: the lines of the entry go, with the comment on its last line; the comment lines above and the header of a table that becomes empty stay). All other bytes stay.
	##
	## Slice 359 (Q771): an entry that is a table goes with its header, its keys, the comments on their lines, the comment lines between the header and the last key, and each sub-table `[tools.<key>.*]`. The comment lines above a header and after the last key stay, and the empty lines there too. Of an entry of dotted keys each line goes.
	## The result is read again, as for `put_entry`, with the same failure.
	##
	## | Case | Result |
	## | --- | --- |
	## | A key that is not in `[tools]` | Failure of kind `Internal`: `<path>: the key '<key>' is not there` |
	## | A text that is not TOML | Failure of kind `Input`: `<path>:<line>: not valid TOML` |
	## | No key | The text as it is |
	drop : { path : Str, text : Str, keys : List(Str) } -> Try(Str, Fail)
	drop = |facts| if facts.keys.is_empty() {
		Ok(facts.text)
	} else {
		match Toml.parse(facts.text) {
			Err(TomlErr(e)) => Err(Fail.new(Input, "${facts.path}:${e.line.to_str()}: not valid TOML"))
			Ok(doc) => facts.keys.fold_try(doc, |current, key| drop_key(facts.path, current, key)).map_ok(|done| done.to_str())
		}
	}

	## R-PT1: the full name `owner/app` of a `ref` (the text before the first `@`), as Talon holds it (`Host.read_name`, R-HO1): `github:owner/app` gives `owner/app`.
	app_of : Str -> Str
	app_of = |ref| {
		name = match ref.split_first("@") {
			Ok({ before, .. }) => before
			Err(_) => ref
		}
		Host.read_name(name) ?? name
	}

	## R-CC7: the text of the value of each key in `[tools]` (the text that `Toml.get` gives, printed with `Value.print`), `""` for a key that is not there, in the order of `keys`. They are the span texts for `Guard.check_all`.
	spans : { text : Str, keys : List(Str) } -> List(Str)
	spans = |facts| match Toml.parse(facts.text) {
		Ok(doc) => facts.keys.map(
			|key| match Toml.get(doc, ["tools", key]) {
				Ok(value) => Value.print(value)
				Err(NotFound) => ""
			},
		)
		Err(_) => facts.keys.map(|_| "")
	}
}

Note : TomlKeys.Note

# One entry of the table, read: the entry (or `Bad`), its issues and warnings, and the line of its key.
One : { line : U64, entry : Try(ToolsToml.Entry, [Bad]), bin : Try({ key : Str, bin : ToolBin.Lock }, [Unset]), issues : List(Note), warnings : List(Note) }

# The characters that start a key and the first group of the others: `a-z` and `0-9`.
key_head : U8 -> Bool
key_head = |b| (b >= 'a' and b <= 'z') or (b >= '0' and b <= '9')

# A key in the form of the text of a table: bare when it has letters, digits, `_` and `-` only, else quoted.
key_text : Str -> Str
key_text = |key| if (key.to_utf8().all(|b| key_head(b) or b == '_' or b == '-')) key else "\"${key}\""

# A new key is inserted, a key that is there is replaced in place.
put_key : Toml, Str, Value -> Try(Toml, [Unwritable])
put_key = |doc, key, value| match Toml.get(doc, ["tools", key]) {
	Ok(_) => Toml.replace(doc, ["tools", key], value).map_err(|_| Unwritable)
	Err(NotFound) => Toml.insert(doc, ["tools", key], value).map_err(|_| Unwritable)
}

# One key of `[tools]` goes (`Toml.remove` takes the lines of the entry).
drop_key : Str, Toml, Str -> Try(Toml, Fail)
drop_key = |path, doc, key| match Toml.remove(doc, ["tools", key]) {
	Ok(done) => Ok(done)
	Err(NoEntry) if is_apart(doc, ["tools", key]) => {
		unwritable = Fail.new(Input, "${path}: the key tools.${key} cannot be written")
		done = cut_table(doc, ["tools", key]).map_err(|_| unwritable)?
		if (Toml.get(done, ["tools", key]).is_err() and same_others(doc, done, key)) Ok(done) else Err(unwritable)
	}
	Err(NoEntry) => Err(Fail.new(Internal, "${path}: the key '${key}' is not there"))
}

# R-PT1, R-TF4: one entry of the table. The first problem of an entry is its one issue.
read_entry : Toml, Str, Value -> One
read_entry = |doc, key, value| {
	line = TomlKeys.key_line(doc, ["tools", key])
	if !ToolsToml.is_key(key) {
		return refused(line, "tools.${key}: the key is not a tool name (lower case letters, digits, '.', '_' and '-', and the first one a letter or a digit)")
	}
	match value {
		Value.Table(t) => read_fields(doc, key, t, line)
		_ => refused(line, "tools.${key}: must be a table with ref and url")
	}
}

refused : U64, Str -> One
refused = |line, message| { line, entry: Err(Bad), bin: Err(Unset), issues: [{ line, message }], warnings: [] }

# The keys `ref` and `url` of an entry. Another key is a warning.
read_fields : Toml, Str, Dict(Str, Value), U64 -> One
read_fields = |doc, key, t, line| {
	at = |path| match Toml.line(doc, ["tools", key].concat(path)) {
		Ok(n) => n
		Err(NoEntry) => line
	}
	unknown = Text.sorted(t.keys().keep_if(|k| k != "ref" and k != "url" and k != "bin")).map(|k| { line: at([k]), message: "unknown key tools.${key}.${k}" })
	fail = |name, why| { line, entry: Err(Bad), bin: Err(Unset), issues: [{ line: at(name.split_on(".")), message: "tools.${key}.${name}: ${why}" }], warnings: unknown }
	good = |ref, url| match read_bin(t) {
		Err({ name, why }) => fail(name, why)
		Ok({ lock, unknown_bin }) => {
			bin_warnings = unknown_bin.map(|k| { line: at(["bin", k]), message: "unknown key tools.${key}.bin.${k}" })
			{ line, entry: Ok({ key, ref, url, line }), bin: lock.map_ok(|b| { key, bin: b }), issues: [], warnings: unknown.concat(bin_warnings) }
		}
	}
	match t.get("ref") {
		Ok(Value.String(ref)) => match check_ref(ref) {
			Err(why) => fail("ref", why)
			Ok({}) => match t.get("url") {
				Err(_) => good(ref, Err(Unset))
				Ok(Value.String(url)) => match Ident.of_url(url) {
					Ok(_) => good(ref, Ok(url))
					Err(Foreign) => fail("url", Ident.padded_message(url) ?? "'${url}' is not a release URL with a version and a hash")
				}
				Ok(_) => fail("url", "must be a string")
			}
		}
		_ => fail("ref", "must be a string")
	}
}

# R-PT1: a `ref` is `owner/app` with no selector, or a version, a range or `latest`.
check_ref : Str -> Try({}, Str)
check_ref = |ref| match Ref.parse(ref, Scope.Tool, Bool.False) {
	Err(fail) => Err(fail.message)
	Ok(parsed) => match parsed.form {
		Full => match parsed.selector {
			Ok(GitSha(_)) | Ok(GitRef(_)) => Err("'${selector_text(ref)}' is not a release selector (a version, a range or latest)")
			_ => Ok({})
		}
		_ => Err("'${parsed.name}' is not an owner/app name")
	}
}

# The text after the first `@`.
selector_text : Str -> Str
selector_text = |ref| match ref.split_first("@") {
	Ok({ after, .. }) => after
	Err(_) => ""
}

# R-PT19, R-TF8: the keys of the old entry that `put` keeps, in file order. `ref` and `url` are new, a `bin` table belongs to the old `url`, `bin = false` stays.
old_keys : Toml, Str -> List((Str, Value))
old_keys = |doc, key| match Toml.get(doc, ["tools", key]) {
	Ok(Value.Table(t)) => t.to_list().keep_if(
		|(name, v)| name != "ref" and name != "url" and (
			name != "bin" or match v {
				Value.Boolean(_) => Bool.True
				_ => Bool.False
			}
		),
	)
	_ => []
}

# R-PT18: the value of a `bin` table: the known targets, then the old keys that are no target (as written).
bin_value : List(ToolBin.Hash), List((Str, Value)) -> Value
bin_value = |hashes, unknown| Value.Table(Dict.from_list(hashes.map(|h| (h.target, Value.String(h.sha256))).concat(unknown)))

# R-PT18, R-PT19: the entry `key` with its fields changed by `change`. The key `bin` goes first, `change` can add it again. `change` also gets the keys of the old `bin` table that are no target.
# Slice 359: an entry that is a table gets `bin` with `bin_apart` (`Err(None)`: `bin` goes).
edit_bin : Str, Str, Str, Try(List(ToolBin.Hash), [None]), (List((Str, Value)), List((Str, Value)) -> List((Str, Value))) -> Try(Str, Fail)
edit_bin = |path, text, key, bin, change| match Toml.parse(text) {
	Err(TomlErr(e)) => Err(Fail.new(Input, "${path}:${e.line.to_str()}: not valid TOML"))
	Ok(doc) => match Toml.get(doc, ["tools", key]) {
		Ok(Value.Table(t)) if is_apart(doc, ["tools", key]) => {
			if (bin.is_err() and t.get("bin").is_err()) return Ok(text)
			edited = || {
				ref = match t.get("ref") {
					Ok(Value.String(old)) => old
					_ => return Err(Broken)
				}
				named = set_text(doc, ["tools", key, "ref"], Host.with_default_host(ref))?
				done = match bin {
					Ok(list) => bin_apart(named, key, list, Bool.True)?
					Err(None) => cut(named, ["tools", key, "bin"])?
				}
				if (same_others(doc, done, key)) Ok(done.to_str()) else Err(Broken)
			}
			edited().map_err(|_| Fail.new(Input, "${path}: the key tools.${key} cannot be written"))
		}
		Ok(Value.Table(t)) => {
			kept = t.to_list().keep_if(|(name, _)| name != "bin").map(
				|(name, v)| match v {
					Value.String(ref) if name == "ref" => (name, Value.String(Host.with_default_host(ref)))
					_ => (name, v)
				},
			)
			old_bin = match t.get("bin") {
				Ok(Value.Table(bt)) => bt.to_list().keep_if(|(name, _)| !ToolBin.all_targets.contains(name))
				_ => []
			}
			fields = change(kept, old_bin)
			# Nothing to remove and nothing to add: no write, so the entry stays as it is (also a `ref` with no host).
			if t.get("bin").is_err() and fields.len() == kept.len() {
				return Ok(text)
			}
			Toml.replace(doc, ["tools", key], Value.Table(Dict.from_list(fields))).map_ok(|done| done.to_str()).map_err(|_| Fail.new(Internal, "${path}: the key '${key}' is not there"))
		}
		_ => Err(Fail.new(Internal, "${path}: the key '${key}' is not there"))
	}
}

# R-PT18: the key `bin` of an entry. A missing key is `Err(Unset)` in `lock`, another form is the name and the reason of the issue. `unknown_bin` has the keys of the table that are no target (in file order, a warning, not checked).
read_bin : Dict(Str, Value) -> Try({ lock : Try(ToolBin.Lock, [Unset]), unknown_bin : List(Str) }, { name : Str, why : Str })
read_bin = |t| match t.get("bin") {
	Err(_) => Ok({ lock: Err(Unset), unknown_bin: [] })
	Ok(Value.Boolean(b)) => if (b) Err({ name: "bin", why: bin_form }) else Ok({ lock: Ok(Off), unknown_bin: [] })
	Ok(Value.Table(bt)) => read_hashes(bt).map_ok(|lock| { lock, unknown_bin: bt.keys().keep_if(|k| !ToolBin.all_targets.contains(k)) })
	Ok(_) => Err({ name: "bin", why: bin_form })
}

bin_form = "must be a table of target hashes, or false"

# The values of a `bin` table, in the text order of the targets.
read_hashes : Dict(Str, Value) -> Try(Try(ToolBin.Lock, [Unset]), { name : Str, why : Str })
read_hashes = |bt| {
	rows = ToolBin.all_targets.keep_oks(|target| bt.get(target).map_ok(|v| (target, v)))
	bad = rows.find_first(
		|(_, v)| match v {
			Value.String(s) => !ToolBin.is_sha256(s)
			_ => Bool.True
		},
	)
	match bad {
		Ok((target, _)) => Err({ name: "bin.${target}", why: "must be 64 lower case hex digits" })
		Err(_) => Ok(
			Ok(
				Hashes(
					rows.keep_oks(
						|(target, v)| match v {
							Value.String(sha256) => Ok({ target, sha256 })
							_ => Err(Skip)
						},
					),
				),
			),
		)
	}
}

# Slice 359 (Q771): the writes of an entry that is a table `[tools.<key>]`, or that dotted keys make. `roc-toml` changes only an entry `key = value`: it has no function that removes a header line.

# Is the value at the path a table with no `key = value` of its own (a header or dotted keys make it)?
is_apart : Toml, List(Str) -> Bool
is_apart = |doc, path| match Toml.get(doc, path) {
	Ok(Value.Table(_)) => Toml.line(doc, path).is_err()
	_ => Bool.False
}

# The safety net of a write: each table and key of the file is the same before and after, but not the entry `key` of `[tools]`.
same_others : Toml, Toml, Str -> Bool
same_others = |before, after, key| {
	tools_of = |doc| match Toml.get(doc, ["tools"]) {
		Ok(Value.Table(t)) => t.remove(key)
		_ => Dict.from_list([])
	}
	rest_of = |doc| Value.Table(doc.table().remove("tools"))
	rest_of(before) == rest_of(after) and Value.Table(tools_of(before)) == Value.Table(tools_of(after))
}

# The text value of a key, where it is, or after the last key of its table. The same text is no change.
set_text : Toml, List(Str), Str -> Try(Toml, [Broken])
set_text = |doc, path, text| match Toml.get(doc, path) {
	Ok(Value.String(old)) if old == text => Ok(doc)
	Ok(_) => Toml.replace(doc, path, Value.String(text)).map_err(|_| Broken)
	Err(NotFound) => Toml.insert(doc, path, Value.String(text)).map_err(|_| Broken)
}

# `put_entry` for a table. The old `bin` table goes, `bin = false` stays (R-PT19, R-PT25). With a new `bin` its place stays.
put_apart : Toml, { path : Str, text : Str, key : Str, ref : Str, url : Str, bin : Try(List(ToolBin.Hash), [None]) } -> Try(Toml, [Broken])
put_apart = |doc, facts| {
	at = |name| ["tools", facts.key, name]
	named = set_text(doc, at("ref"), Host.with_default_host(facts.ref))?
	locked = set_text(named, at("url"), facts.url)?
	done = match (facts.bin, Toml.get(doc, at("bin"))) {
		(Ok(list), _) => bin_apart(locked, facts.key, list, Bool.False)?
		(Err(None), Ok(Value.Table(_))) => cut(locked, at("bin"))?
		_ => locked
	}
	if (same_others(doc, done, facts.key)) Ok(done) else Err(Broken)
}

# R-PT18: the `bin` of a table. `keep`: the keys that are no target stay. An inline `bin`, or `false`, is replaced where it is. In a table `bin` the new targets are written before the old ones go, so that they come after the last key of the same table.
bin_apart : Toml, Str, List(ToolBin.Hash), Bool -> Try(Toml, [Broken])
bin_apart = |doc, key, hashes, keep| {
	path = ["tools", key, "bin"]
	old = match Toml.get(doc, path) {
		Ok(Value.Table(t)) => t.to_list()
		_ => []
	}
	is_unknown = |name| !ToolBin.all_targets.contains(name)
	if !is_apart(doc, path) {
		value = bin_value(hashes, if (keep) old.keep_if(|(name, _)| is_unknown(name)) else [])
		return if (Toml.get(doc, path).is_ok()) Toml.replace(doc, path, value).map_err(|_| Broken) else Toml.insert(doc, path, value).map_err(|_| Broken)
	}
	written = hashes.fold_try(doc, |current, h| set_text(current, path.append(h.target), h.sha256))?
	gone = old.map(|(name, _)| name).keep_if(|name| !hashes.any(|h| h.target == name) and !(keep and is_unknown(name)))
	done = gone.fold_try(written, |current, name| cut(current, path.append(name)))?
	# The last dotted key of `bin` is gone: `bin = {}` says that Talon checked (R-PT19).
	if (Toml.get(done, path).is_err()) Toml.insert(done, path, bin_value([], [])).map_err(|_| Broken) else Ok(done)
}

# The document without the key at the path: an entry `key = value`, or a table.
cut : Toml, List(Str) -> Try(Toml, [Broken])
cut = |doc, path| match Toml.remove(doc, path) {
	Ok(done) => Ok(done)
	Err(NoEntry) => cut_table(doc, path)
}

# R-PT3: the document without a table: first each header of the table and of its sub-tables, from the header line to the last key below it. Then the dotted keys that are left, one by one.
cut_table : Toml, List(Str) -> Try(Toml, [Broken])
cut_table = |doc, path| {
	bytes = doc.to_str().to_utf8()
	var $kept = []
	# The start of the text that is not copied yet, and the end of the last header or key of a table that goes.
	var $from = 0
	var $cut_end = Err(None)
	for part in parts_of(bytes) {
		match part.kind {
			Header => {
				match $cut_end {
					Ok(end) => {
						$from = end
						$cut_end = Err(None)
					}
					Err(None) => {}
				}
				names = header_path(Str.from_utf8_lossy(bytes.sublist({ start: part.start, len: part.end - part.start })))
				if names.take_first(path.len()) == path {
					$kept = $kept.concat(bytes.sublist({ start: $from, len: part.start - $from }))
					$cut_end = Ok(part.end)
				}
			}
			Pair => {
				if $cut_end.is_ok() {
					$cut_end = Ok(part.end)
				}
			}
			Blank => {}
		}
	}
	last = $cut_end ?? $from
	text = Str.from_utf8($kept.concat(bytes.drop_first(last))) ? |_| Broken
	left = Toml.parse(text) ? |_| Broken
	cut_pairs(left, path)
}

# Each entry `key = value` of a table that dotted keys make goes. Nothing at the path: the document as it is.
cut_pairs : Toml, List(Str) -> Try(Toml, [Broken])
cut_pairs = |doc, path| match Toml.get(doc, path) {
	Err(NotFound) => Ok(doc)
	Ok(value) => match (Toml.remove(doc, path), value) {
		(Ok(done), _) => Ok(done)
		(Err(NoEntry), Value.Table(t)) => t.keys().fold_try(doc, |current, name| cut_pairs(current, path.append(name)))
		_ => Err(Broken)
	}
}

# The key path of a header `[a.b]` or `[[a.b]]`: the one chain of keys of the header as a document.
header_path : Str -> List(Str)
header_path = |line| {
	chain = |value, path| match value {
		Value.Table(t) => match t.to_list() {
			[(name, inner)] => chain(inner, path.append(name))
			_ => path
		}
		_ => path
	}
	match Toml.parse(line) {
		Ok(doc) => chain(Value.Table(doc.table()), [])
		Err(_) => []
	}
}

# One part of a TOML text: a header, an entry `key = value` (all lines of its value), or a line with no more than a comment. `start` and `end` are byte positions, `end` is after the line end.
Part : { start : U64, end : U64, kind : [Header, Pair, Blank] }

# The parts of a text that is TOML, in order. A line in a value with more than one line is no part. One pass over the bytes.
parts_of : List(U8) -> List(Part)
parts_of = |bytes| {
	var $parts = []
	var $at = 0
	while $at < bytes.len() {
		first = skip_while(bytes, $at, |b| b == ' ' or b == '\t')
		kind = match bytes.get(first) {
			Ok('[') => Header
			Ok('#') | Ok('\n') | Ok('\r') | Err(_) => Blank
			Ok(_) => Pair
		}
		end = part_end(bytes, first)
		$parts = $parts.append({ start: $at, end, kind })
		$at = end
	}
	$parts
}

# The position after the line end that ends the part: not in a text value, and not in an open bracket.
part_end : List(U8), U64 -> U64
part_end = |bytes, start| {
	var $at = start
	var $depth = 0.U64
	var $done = Bool.False
	while !$done and $at < bytes.len() {
		b = bytes.get($at) ?? 0
		if b == '"' or b == '\'' {
			$at = after_text(bytes, $at, b)
		} else if b == '#' {
			$at = skip_while(bytes, $at, |c| c != '\n')
		} else {
			$at = $at + 1
			if b == '[' or b == '{' {
				$depth = $depth + 1
			} else if b == ']' or b == '}' {
				$depth = $depth.minus_saturated(1)
			} else if b == '\n' and $depth == 0 {
				$done = Bool.True
			}
		}
	}
	$at
}

# The position after the text that starts at `start` with the quote `quote`. Only a text with the quote `"` has escapes. A text of 3 quotes can end with 1 or 2 more quotes, which are in it.
after_text : List(U8), U64, U8 -> U64
after_text = |bytes, start, quote| {
	run_end = |at| skip_while(bytes, at, |b| b == quote)
	opening = run_end(start) - start
	# `""` is an empty text, and 6 quotes or more are an empty text of 3 quotes.
	if (opening == 2) return start + 2
	if (opening >= 6) return start + opening
	wide = opening >= 3
	var $at = start + (if (wide) 3 else 1)
	var $done = Bool.False
	while !$done and $at < bytes.len() {
		b = bytes.get($at) ?? 0
		if b == '\\' and quote == '"' {
			$at = $at + 2
		} else if b == quote {
			end = run_end($at)
			if !wide {
				$at = $at + 1
				$done = Bool.True
			} else {
				$done = end - $at >= 3
				$at = end
			}
		} else {
			$at = $at + 1
		}
	}
	if ($at > bytes.len()) bytes.len() else $at
}

# The first position from `start` whose byte does not pass.
skip_while : List(U8), U64, (U8 -> Bool) -> U64
skip_while = |bytes, start, pass| {
	var $at = start
	while bytes.get($at).map_ok(pass) ?? Bool.False {
		$at = $at + 1
	}
	$at
}
