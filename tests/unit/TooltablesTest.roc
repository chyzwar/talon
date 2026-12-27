import lib.ToolsToml

TooltablesTest :: [].{}

# Slice 359 (docs/slices/359-tool-tables.md, Q771): `put`, `put_bin`, `drop_bin` and `drop` for an entry that is a table `[tools.<key>]` (also with `[tools.<key>.bin]`, and with dotted keys). The form stays. All bytes that are not of the change stay.

old = "https://github.com/acme/bar/releases/download/1.0.0/bar-GTD8yh6ExWViorE8u3JMyK9mC5b6FRuCgpd5xNhd7xtW.tar.zst"

new = "https://github.com/acme/bar/releases/download/1.1.0/bar-AL3LZTP3UWR21xDHSrJudR7Cb5ofsXBNqdwip4kv6fVY.tar.zst"

h1 = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"

h2 = "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"

h3 = "cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc"

lines = |rows| "${Str.join_with(rows, "\n")}\n"

# The entries around the entry `bar`: a table before it and an inline-free table after it, with comments and empty lines.
around = |rows| lines(["# the tools", "[tools.abc] # first", "ref = \"github:acme/abc@^2\"", ""].concat(rows).concat(["", "# about zed", "[tools.zed]", "ref = 'github:acme/zed@^1'   # as written", "bin = false"]))

message = |result| result.map_err(|f| f.message)

put = |text| message(ToolsToml.put({ path: "talon.toml", text, key: "bar", ref: "github:acme/bar@^1.1", url: new }))

put_bin = |text, bin| message(ToolsToml.put_bin({ path: "talon.toml", text, key: "bar", bin }))

drop_bin = |text| message(ToolsToml.drop_bin({ path: "talon.toml", text, key: "bar" }))

drop = |text, keys| message(ToolsToml.drop({ path: "talon.toml", text, keys }))

ref_old = "ref = \"github:acme/bar@^1\" # the range"

ref_new = "ref = \"github:acme/bar@^1.1\" # the range"

url_old = "url = \"${old}\" # the lock"

url_new = "url = \"${new}\" # the lock"

# R-PT5 R-PT19 (Q771): `put` on a table changes the values of `ref` and `url`. The header, the comments, the key order and an unknown key stay.
expect put(around(["[tools.bar] # the bar", "# a comment", url_old, "note = \"keep\"", ref_old])) == Ok(around(["[tools.bar] # the bar", "# a comment", url_new, "note = \"keep\"", ref_new]))

# R-PT5: an entry with no `url`: the new key goes after the last key of the table (as `Toml.insert`), before the empty line and the comment of the next table.
expect put(around(["[tools.bar] # the bar", ref_old, "note = \"keep\" # why"])) == Ok(around(["[tools.bar] # the bar", ref_new, "note = \"keep\" # why", "url = \"${new}\""]))

# R-PT19: `put` drops the `bin` table of the old `url`, as a value and as a table `[tools.bar.bin]` (its header goes too). The comment above that header stays (R-PT3).
expect put(around(["[tools.bar] # the bar", ref_old, "bin = { x64musl = \"${h1}\", wasm32 = 7 }", url_old])) == Ok(around(["[tools.bar] # the bar", ref_new, url_new]))
expect put(around(["[tools.bar] # the bar", ref_old, url_old, "", "# the hashes", "[tools.bar.bin] # now", "x64musl = \"${h1}\" # mine", "wasm32 = 7"])) == Ok(around(["[tools.bar] # the bar", ref_new, url_new, "", "# the hashes"]))

# R-PT25 R-TF8: `bin = false` and an unknown sub-table `[tools.bar.extra]` stay.
expect put(around(["[tools.bar] # the bar", "bin = false # source", ref_old, url_old, "", "[tools.bar.extra]", "a = 1"])) == Ok(around(["[tools.bar] # the bar", "bin = false # source", ref_new, url_new, "", "[tools.bar.extra]", "a = 1"]))

# R-PT5 R-PT19: the dotted form under `[tools]` stays too.
expect put(lines(["[tools]", "bar.ref = \"acme/bar@^1\" # r", "bar.url = \"${old}\"", "bar.bin.x64musl = \"${h1}\"", "zed = { ref = \"acme/zed\" } # z"])) == Ok(lines(["[tools]", "bar.ref = \"github:acme/bar@^1.1\" # r", "bar.url = \"${new}\"", "zed = { ref = \"acme/zed\" } # z"]))

# R-PT18 R-PT19: `put_bin` replaces the value of `bin` where it is. An unknown key of the value stays, after the targets. The comment on the line stays.
expect put_bin(around(["[tools.bar] # the bar", ref_old, "bin = { x64musl = \"${h1}\", wasm32 = 7 } # b", url_old]), [{ target: "arm64mac", sha256: h2 }, { target: "x64musl", sha256: h1 }]) == Ok(around(["[tools.bar] # the bar", ref_old, "bin = { arm64mac = \"${h2}\", x64musl = \"${h1}\", wasm32 = 7 } # b", url_old]))

# R-PT18: a table with no `bin`: the new key goes after the last key, as one inline table. The empty list gives `bin = {}`.
expect put_bin(around(["[tools.bar] # the bar", ref_old, url_old]), [{ target: "x64musl", sha256: h1 }]) == Ok(around(["[tools.bar] # the bar", ref_old, url_old, "bin = { x64musl = \"${h1}\" }"]))
expect put_bin(around(["[tools.bar] # the bar", ref_old, url_old]), []) == Ok(around(["[tools.bar] # the bar", ref_old, url_old, "bin = {}"]))

# R-PT18 R-PT19: `[tools.bar.bin]` stays a table: a target that is there gets its new value where it is, a new target goes after the last key, a target that is not in the list goes.
expect put_bin(around(["[tools.bar] # the bar", ref_old, url_old, "", "[tools.bar.bin] # hashes", "arm64mac = \"${h1}\"", "arm64musl = \"${h1}\" # mine"]), [{ target: "arm64musl", sha256: h2 }, { target: "x64musl", sha256: h3 }]) == Ok(around(["[tools.bar] # the bar", ref_old, url_old, "", "[tools.bar.bin] # hashes", "arm64musl = \"${h2}\" # mine", "x64musl = \"${h3}\""]))

# R-PT18 R-TF8: an unknown key of `[tools.bar.bin]` stays. The empty list with no unknown key keeps the header: an empty table is `bin = {}`.
expect put_bin(around(["[tools.bar] # the bar", ref_old, url_old, "[tools.bar.bin]", "x64musl = \"${h1}\"", "wasm32 = 7 # w"]), [{ target: "x64musl", sha256: h2 }]) == Ok(around(["[tools.bar] # the bar", ref_old, url_old, "[tools.bar.bin]", "x64musl = \"${h2}\"", "wasm32 = 7 # w"]))
expect put_bin(around(["[tools.bar] # the bar", ref_old, url_old, "[tools.bar.bin]", "x64musl = \"${h1}\""]), []) == Ok(around(["[tools.bar] # the bar", ref_old, url_old, "[tools.bar.bin]"]))

# R-HO2: `put_bin` writes the host in `ref`, as in the inline form.
expect put_bin(around(["[tools.bar] # the bar", "ref = \"acme/bar@^1\"", url_old]), []) == Ok(around(["[tools.bar] # the bar", "ref = \"github:acme/bar@^1\"", url_old, "bin = {}"]))

# R-PT19: `drop_bin` on a table: `bin` goes in both forms. With no `bin` the text stays as it is.
expect drop_bin(around(["[tools.bar] # the bar", ref_old, "bin = { x64musl = \"${h1}\" }", url_old])) == Ok(around(["[tools.bar] # the bar", ref_old, url_old]))
expect drop_bin(around(["[tools.bar] # the bar", ref_old, url_old, "[tools.bar.bin]", "x64musl = \"${h1}\""])) == Ok(around(["[tools.bar] # the bar", ref_old, url_old]))
expect drop_bin(around(["[tools.bar] # the bar", "ref = \"acme/bar@^1\"", url_old])) == Ok(around(["[tools.bar] # the bar", "ref = \"acme/bar@^1\"", url_old]))

# R-PT3 (Q771): `drop` of a table in the middle: the header and the keys go, with the comments on their lines. The comment lines above the header stay, as above an inline entry. The empty lines around it stay.
expect drop(around(["# about bar", "[tools.bar] # the bar", ref_old, url_old, "bin = { x64musl = \"${h1}\" } # b"]), ["bar"]) == Ok(around(["# about bar"]))

# R-PT3: the first table and the last table.
expect drop(lines(["[tools.bar]", ref_old, "", "[tools.zed]", "ref = \"z\""]), ["bar"]) == Ok(lines(["", "[tools.zed]", "ref = \"z\""]))
expect drop(lines(["[tools.zed]", "ref = \"z\"", "", "# last", "[tools.bar]", ref_old]), ["bar"]) == Ok(lines(["[tools.zed]", "ref = \"z\"", "", "# last"]))

# R-PT3: each sub-table goes, also when another table is between them, and also one that Talon does not know. `[tools.bar2]` and `[tools.zed.bar]` stay.
expect drop(lines(["[tools.bar.bin]", "x64musl = \"${h1}\"", "[tools.bar2]", "ref = \"b2\"", "[tools.bar]", ref_old, "[tools.zed.bar]", "a = 1", "[tools.bar.extra.deep]", "a = 1", "[other]", "b = 2"]), ["bar"]) == Ok(lines(["[tools.bar2]", "ref = \"b2\"", "[tools.zed.bar]", "a = 1", "[other]", "b = 2"]))

# R-PT3: a header with spaces and with a quoted key is the same table.
expect drop(lines(["[ tools . \"bar\" ]", ref_old, "[tools.\"x.roc\"]", "ref = \"x\"", "[tools.zed]", "ref = \"z\""]), ["bar", "x.roc"]) == Ok(lines(["[tools.zed]", "ref = \"z\""]))

# R-PT3: a line of a text value that looks like the header is not the header. A value with more than one line goes whole.
expect {
	note = ["[tools.zed]", "note = \"\"\"", "[tools.bar]", "ref = 1", "\"\"\""]
	drop(lines(note.concat(["[tools.bar]", "text = \"\"\"", "", "[tools.zed]", "\"\"\"", "flags = [", "  1,", "]", "[last]"])), ["bar"]) == Ok(lines(note.append("[last]")))
}

# R-PT3: the dotted form: each of its lines goes.
expect drop(lines(["[tools]", "bar.ref = \"b\" # r", "zed.ref = \"z\"", "# u", "bar.bin.x64musl = \"${h1}\""]), ["bar"]) == Ok(lines(["[tools]", "zed.ref = \"z\"", "# u"]))

# R-PT3: a file with both forms, and more than one key. An empty `[tools]` stays.
expect drop(lines(["[tools]", "abc = { ref = \"a\" } # a", "", "[tools.bar]", ref_old, "", "[tools.zed]", "ref = \"z\""]), ["bar", "abc"]) == Ok(lines(["[tools]", "", "", "[tools.zed]", "ref = \"z\""]))

# R-PT3: `\r\n` line ends stay, and a last line with no line end goes.
expect drop("[tools.zed]\r\nref = \"z\"\r\n\r\n[tools.bar] # b\r\nref = \"b\"", ["bar"]) == Ok("[tools.zed]\r\nref = \"z\"\r\n\r\n")

# R-PT3 R-PT18: GUARD. A key that is not there is a failure, also in a file with only tables. No key gives the text as it is.
expect drop(lines(["[tools.zed]", "ref = \"z\""]), ["bar"]) == Err("talon.toml: the key 'bar' is not there") and put_bin(lines(["[tools.zed]", "ref = \"z\""]), []) == Err("talon.toml: the key 'bar' is not there") and drop(around(["[tools.bar] # the bar", ref_old]), []) == Ok(around(["[tools.bar] # the bar", ref_old]))

# R-PT3: GUARD. `put` of a new key in a file with only tables: a new table `[tools]` at the end, as today.
expect put(lines(["[tools.zed]", "ref = \"z\""])) == Ok(lines(["[tools.zed]", "ref = \"z\"", "", "[tools]", "bar = { ref = \"github:acme/bar@^1.1\", url = \"${new}\" }"]))

# R-PT3 (Q771, 359-1): a comment line between the header and the last key is in the entry: it goes. A comment line after the last key is not in it: it stays.
expect drop(around(["[tools.bar] # the bar", "# inside", ref_old, "", "# inside too", url_old, "# after"]), ["bar"]) == Ok(around(["# after"]))

# R-PT18 (Q771, 359-2): in `[tools.bar.bin]` the keys that are there keep their place, and a new target goes after them, also when text order puts it first.
expect put_bin(around(["[tools.bar] # the bar", ref_old, url_old, "[tools.bar.bin]", "x64musl = \"${h1}\" # mine"]), [{ target: "arm64mac", sha256: h2 }, { target: "x64musl", sha256: h1 }]) == Ok(around(["[tools.bar] # the bar", ref_old, url_old, "[tools.bar.bin]", "x64musl = \"${h1}\" # mine", "arm64mac = \"${h2}\""]))

# R-PT3: a line of an array that starts with `[` is not a header, in the entry and in another one.
expect drop(lines(["[tools.zed]", "a = [", "[1],", "]", "[tools.bar]", "b = [", "  [1],", "[2]", "]", ref_old, "[last]"]), ["bar"]) == Ok(lines(["[tools.zed]", "a = [", "[1],", "]", "[last]"]))

# R-PT3 (Q771): an array of tables `[[tools.bar.x]]` goes with the entry.
expect drop(lines(["[tools.bar]", ref_old, "[[tools.bar.x]]", "a = 1", "[[tools.bar.x]]", "a = 2", "[last]"]), ["bar"]) == Ok(lines(["[last]"]))

# R-PT19 (Q771): dotted `bin` keys have no header that can stay: the empty list gives `bar.bin = {}`, the mark of a check with no binary.
expect put_bin(lines(["[tools]", "bar.ref = \"github:acme/bar@^1\"", "bar.bin.x64musl = \"${h1}\"", "bar.url = \"${old}\""]), []) == Ok(lines(["[tools]", "bar.ref = \"github:acme/bar@^1\"", "bar.url = \"${old}\"", "bar.bin = {}"]))
