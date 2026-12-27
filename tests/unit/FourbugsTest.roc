import lib.ToolsPlan
import lib.ToolsToml
import lib.Vars

FourbugsTest :: [].{}

# Slice 357 (docs/slices/357-four-bugs.md): the pure decisions of bugs 1 and 4.

hash = "AL3LZTP3UWR21xDHSrJudR7Cb5ofsXBNqdwip4kv6fVY"

frozen = |ref, repo, file| match ToolsPlan.frozen_check({ path: "/p/talon.toml", tools: [{ key: "t", ref, url: Ok("https://github.com/${repo}/releases/download/1.1.0/${file}${hash}.tar.zst"), line: 2 }] }) {
	Ok({}) => "ok"
	Err(f) => f.kind.code().to_str()
}

keys_of = |short| [{ key: "a", short: "a", from: "/p/talon.toml:2", range: "^1" }, { key: short, short, from: "/p/talon.toml:3", range: "^2" }]

# R-PT7 R-PT3 R-LF1: the lock that `add --tool acme/foo` writes for a bundle `foo-<hash>.tar.zst` is locked. The letter case of the owner and the repository does not count (R-ID2).
expect frozen("acme/foo@^1.1.0", "acme/foo", "foo-") == "ok"
expect frozen("Acme/Foo@^1.1.0", "acme/foo", "foo-") == "ok"

# R-PT7: GUARD. The forms that are locked now stay locked: no prefix, and the full name in the `ref`.
expect frozen("acme/foo@^1.1.0", "acme/foo", "") == "ok"
expect frozen("acme/foo/foo@^1.1.0", "acme/foo", "foo-") == "ok"

# R-PT7: GUARD. Another app is not locked (exit 14): another repository with the same prefix, another repository with the prefix of the `ref`, and another app than the one that the `ref` names.
expect frozen("acme/bar@^1.1.0", "acme/foo", "foo-") == "14"
expect frozen("acme/foo@^1.1.0", "acme/bar", "foo-") == "14"
expect frozen("acme/foo/foo@^1.1.0", "acme/foo", "bar-") == "14"

# R-RG4 R-AD34 R-I2: a key with a `/` is no short name: it stops before the `?short=` request. The kind is `Usage` (exit 2, Q770).
expect Vars.no_host_keys(keys_of("acme/x")).map_err(|f| f.kind.code()) == Err(2)
expect Vars.no_host_keys(keys_of("acme/x/y")).map_err(|f| f.kind.code()) == Err(2)

# R-RG4 R-I2 (TW24, Q770): the text names the place, the key and the form to write.
expect Vars.no_host_keys(keys_of("acme/x")).map_err(|f| f.line()) == Err("tln: error[usage]: /p/talon.toml:3: 'acme/x' is the name of a package, and the key is an alias. Write <alias> = \"acme/x@^2\".")

# R-AD34 R-I8: GUARD. A short key goes on to the request.
expect Vars.no_host_keys(keys_of("roc-x")) == Ok({})

# R-PT7 R-PT3 (Q770, answer 357-3): GUARD. A bundle `cli-<hash>` of acme/bar is the app `acme/bar/cli`: the `ref` with the full name is locked, the `ref` with 2 parts is not (exit 14).
expect frozen("acme/bar/cli@^1.1.0", "acme/bar", "cli-") == "ok"
expect frozen("acme/bar@^1.1.0", "acme/bar", "cli-") == "14"

put_ref = |text| ToolsToml.put_ref({ path: "/p/talon.toml", text, key: "bar", ref: "github:acme/bar/cli@^1.0" }).map_err(|f| f.message)

table_form = |ref| "[tools.bar]\n# a comment\nref = \"${ref}\" # the range\nurl = \"https://github.com/acme/bar/releases/download/1.1.0/cli-${hash}.tar.zst\"\nbin = { arm64mac = \"cc\" }\n\n[tools.zed]\nref = \"github:acme/zed@^1\"\n"

inline_form = |ref| "[tools]\nbar = { ref = \"${ref}\", url = \"https://github.com/acme/bar/releases/download/1.1.0/cli-${hash}.tar.zst\", bin = { arm64mac = \"cc\" } } # the range\n"

# R-PT5 (Q770, 357-5): the repair of a `ref` changes only that value, also when the entry is a table `[tools.bar]`: `url`, `bin`, the comments and the other entries stay. A lock that `install` accepts today must not become a failure.
expect put_ref(table_form("github:acme/bar@^1.0")) == Ok(table_form("github:acme/bar/cli@^1.0"))
expect put_ref(inline_form("github:acme/bar@^1.0")) == Ok(inline_form("github:acme/bar/cli@^1.0"))

# R-PT5: GUARD. A `ref` that has the full name gives the text as it is, in both forms.
expect put_ref(table_form("github:acme/bar/cli@^1.0")) == Ok(table_form("github:acme/bar/cli@^1.0"))
expect put_ref(inline_form("github:acme/bar/cli@^1.0")) == Ok(inline_form("github:acme/bar/cli@^1.0"))
