import Fail
import JsonDoc
import TalonFile

## `hosts.json` in the data dir (slice 353f, docs/slices/353f-login.md section 5, R-HO8): the tokens of the code hosts that `tln login` stored. Pure: the text of the file.
## The reads and the writes are in `HostToken` and `LoginFlow`. No text of a failure has a part of the content.
HostsJson :: [].{

	## The `format` that this Talon writes (R-TF1).
	format : U64
	format = 1

	## `hosts` are the pairs of the member `hosts`, `extra` the other members of the file (R-TF2), both in the order of the text.
	Doc : { hosts : List((Str, JsonDoc)), extra : List((Str, JsonDoc)) }

	## The content of a file that does not exist.
	empty : Doc
	empty = { hosts: [], extra: [] }

	## R-TF3, R-TF6: the text of the file. A failure is kind `Input` and shows no part of the text.
	##
	## | Text | Result |
	## | --- | --- |
	## | A newer `format` | The failure of `TalonFile.open`. Nothing else is looked at |
	## | No JSON object, no `format`, no object `hosts`, a host whose value is no object or has no text `token` | `<path>: the content does not parse` |
	## | Else | The content |
	read : { path : Str, text : Str } -> Try(Doc, Fail)
	read = |facts| {
		garbage = Err(Fail.new(Input, "${facts.path}: the content does not parse"))
		match TalonFile.open({ path: facts.path, text: facts.text, newest: HostsJson.format, can_recreate: Bool.False })? {
			Use({ fields, .. }) => match fields.find_first(|(key, _)| key == "hosts") {
				Ok((_, Obj(hosts))) if hosts.all(|(_, entry)| token_of(entry).is_ok()) => Ok({ hosts, extra: fields.keep_if(|(key, _)| key != "hosts") })
				_ => garbage
			}
			_ => garbage
		}
	}

	## The stored token of a host name (`codeberg.org`). The compare is exact.
	token : Doc, Str -> Try(Str, [None])
	token = |doc, host| match doc.hosts.find_first(|(name, _)| name == host) {
		Ok((_, entry)) => token_of(entry)
		Err(_) => Err(None)
	}

	## The content with a new token. The place of the host and the other members of its object stay. A new host is the last one.
	with_token : Doc, { host : Str, token : Str } -> Doc
	with_token = |doc, new| {
		value = JsonDoc.Text(new.token)
		if doc.hosts.any(|(name, _)| name == new.host) {
			changed = |entry| match entry {
				Obj(pairs) => JsonDoc.Obj(pairs.map(|(key, old)| if (key == "token") (key, value) else (key, old)))
				_ => JsonDoc.Obj([("token", value)])
			}
			{ ..doc, hosts: doc.hosts.map(|(name, entry)| if (name == new.host) (name, changed(entry)) else (name, entry)) }
		} else {
			{ ..doc, hosts: doc.hosts.append((new.host, JsonDoc.Obj([("token", value)]))) }
		}
	}

	## The content with no entry of a host.
	without : Doc, Str -> Doc
	without = |doc, host| { ..doc, hosts: doc.hosts.keep_if(|(name, _)| name != host) }

	## The text to write: one line with one line end: `format`, `hosts`, then `extra`.
	text : Doc -> Str
	text = |doc| TalonFile.render({ format: HostsJson.format, fields: [("hosts", JsonDoc.Obj(doc.hosts))].concat(doc.extra) })
}

# The text member `token` of the object of a host.
token_of : JsonDoc -> Try(Str, [None])
token_of = |entry| match entry {
	Obj(pairs) => match pairs.find_first(|(key, _)| key == "token") {
		Ok((_, Text(found))) => Ok(found)
		_ => Err(None)
	}
	_ => Err(None)
}
