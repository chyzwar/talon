import lib.Channel
import lib.ConfigToml
import lib.Db
import lib.Facts
import lib.Fail
import lib.JsonDoc
import lib.Nightlies
import lib.RocInstall
import lib.ShaFile
import lib.Toolchain

HostchannelsTest :: [].{}

# Slice 353i (docs/slices/353i-compiler-channels.md): compiler channels of codeberg.org, git.pub.solar and codefloe.com. The numbers T1 to T9 are the texts of section 5 of that file (TW24).

# The rows with a wrong result.
wrong : List((Str, a, a)) -> List(Str) where [a.is_eq : a, a -> Bool]
wrong = |rows| {
	bad = rows.keep_if(|(_, got, want)| got != want)
	dbg bad
	bad.map(|(label, _, _)| label)
}

tag : Str
tag = "acme-2026-11-03-1708298"

file_name : Str
file_name = "roc_acme-linux_x86_64-2026-11-03-1708298.tar.gz"

sha_a : Str
sha_a = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa0123"

sha_b : Str
sha_b = "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb0123"

solar : { name : Str, source : Str, tag_prefix : Str }
solar = { name: "acme", source: "pubsolar:acme/roc", tag_prefix: "acme-" }

hub : { name : Str, source : Str, tag_prefix : Str }
hub = { name: "acme", source: "acme/roc", tag_prefix: "acme-" }

base : Str
base = "https://git.pub.solar/acme/roc/releases/download/${tag}"

# One item of `assets`. `more` is the rest of the object.
item : { name : Str, url : Str, size : U64, more : Str } -> Str
item = |a| "{\"name\":\"${a.name}\",\"size\":${a.size.to_str()},\"browser_download_url\":\"${a.url}\"${a.more}}"

attachment : Str
attachment = ",\"type\":\"attachment\""

own : Str, U64 -> Str
own = |name, size| item({ name, url: "${base}/${name}", size, more: attachment })

page : { at : Str, flags : Str }, List(Str) -> Str
page = |facts, items| "[{\"tag_name\":\"${tag}\",${facts.flags}\"published_at\":\"${facts.at}\",\"assets\":[${Str.join_with(items, ",")}]}]"

plain : { at : Str, flags : Str }
plain = { at: "2026-11-03T10:00:00Z", flags: "" }

# `asset`: the asset of the one release; `Gone`: no release.
read : { name : Str, source : Str, tag_prefix : Str }, Str -> Try({ published_at : U64, asset : Try(Nightlies.Asset, [NoAsset, Several(U64)]) }, [Gone, BadPage(U64)])
read = |channel, text| match Nightlies.releases_of({ host: LinuxX64, pages: [text], channel }) {
	Ok([one]) => Ok({ published_at: one.published_at, asset: one.asset })
	Ok(_) => Err(Gone)
	Err(BadPage(n)) => Err(BadPage(n))
}

asset_in : List(Str) -> Try(Nightlies.Asset, [NoAsset, Several(U64), Gone, BadPage(U64)])
asset_in = |items| match read(solar, page(plain, items)) {
	Ok(got) => match got.asset {
		Ok(asset) => Ok(asset)
		Err(NoAsset) => Err(NoAsset)
		Err(Several(n)) => Err(Several(n))
	}
	Err(Gone) => Err(Gone)
	Err(BadPage(n)) => Err(BadPage(n))
}

table : { shape : Str, source : Str } -> Str
table = |t| "[channels.acme]\nshape = \"${t.shape}\"\nsource = \"${t.source}\"\ntag-prefix = \"acme-\"\n"

# The tables of a `config.toml`, or the exit code and the text of the failure.
config : { shape : Str, source : Str } -> Try(List({ name : Str, source : Str, tag_prefix : Str }), (I32, Str))
config = |t| match ConfigToml.read({ path: "/c/config.toml", text: table(t) }) {
	Ok(done) => Ok(done.config.channels)
	Err(fail) => Err((fail.kind.code(), fail.message))
}

# R-CH10 R-CH18 R-HO1 R-HO2 R-TF8: a table of a Forgejo host has the shape `forgejo-release` and a source with the prefix of the host. T1: a shape that is not the shape of the source is exit 19, with no hint.
# `codeberg.org/acme/roc` and a source with a bad part are the fault of today.
expect {
	forgejo = |source| config({ shape: "forgejo-release", source })
	hubbed = |source| config({ shape: "github-release", source })
	good = |source| Ok([{ name: "acme", source, tag_prefix: "acme-" }])
	source_fault = |source| Err((19, "/c/config.toml:3: channels.acme.source: '${source}' is not owner/repo"))
	wrong([
		("codeberg", forgejo("codeberg:acme/roc"), good("codeberg:acme/roc")),
		("pubsolar", forgejo("pubsolar:acme/roc"), good("pubsolar:acme/roc")),
		("codefloe, the letter case stays", forgejo("codefloe:Acme/Roc"), good("codefloe:Acme/Roc")),
		("T1 the shape of github.com", hubbed("codeberg:acme/roc"), Err((19, "/c/config.toml:2: channels.acme.shape: 'github-release' is not the shape of codeberg:acme/roc (it is forgejo-release)"))),
		("T1 the shape of a Forgejo host", forgejo("github:acme/roc"), Err((19, "/c/config.toml:2: channels.acme.shape: 'forgejo-release' is not the shape of acme/roc (it is github-release)"))),
		("a third part", forgejo("codeberg:acme/roc/x"), source_fault("codeberg:acme/roc/x")),
		(".git", forgejo("codeberg:acme/roc.git"), source_fault("codeberg:acme/roc.git")),
		("a host in place of the prefix", forgejo("codeberg.org/acme/roc"), source_fault("codeberg.org/acme/roc")),
		("a prefix that is not known", forgejo("foo:acme/roc"), source_fault("foo:acme/roc")),
		# R-HO24: a host that Talon reads only with `git` has no release list.
		("sourcehut", forgejo("sourcehut:~acme/roc"), source_fault("sourcehut:~acme/roc")),
		("sourcehut with no `~`", hubbed("sourcehut:acme/roc"), source_fault("sourcehut:acme/roc")),
		("tangled", forgejo("tangled:acme.example/roc"), source_fault("tangled:acme.example/roc")),
	]) == []
}

# R-CH12 R-CH18: the forms of `tln roc channel add <name> <URL>`: the pages of a repository of a Forgejo host as for github.com, and the name with the prefix. The host has no letter case (R-HO1).
expect {
	bad = [
		"http://codeberg.org/acme/roc",
		"codeberg.org/acme/roc",
		"https://codeberg.org/acme",
		"https://codeberg.org/acme/roc/issues",
		"https://codeberg.org/acme/roc/releases/tag/",
		"https://codeberg.org.evil.example/acme/roc",
		"https://codeberg.org/acme/roc.git",
		"codeberg:acme",
		"codeberg:acme/roc/x",
		"sourcehut:~acme/roc",
		"sourcehut:acme/roc",
		"tangled:acme/roc",
		"https://git.sr.ht/~acme/roc",
		"https://tangled.org/acme/roc",
		"git.example.org/acme/roc",
	]
	wrong(
		[
			("page", Channel.source_of_url("https://codeberg.org/acme/roc"), Ok("codeberg:acme/roc")),
			("page with /", Channel.source_of_url("https://git.pub.solar/acme/roc/"), Ok("pubsolar:acme/roc")),
			("releases", Channel.source_of_url("https://codefloe.com/Acme/Roc/releases"), Ok("codefloe:Acme/Roc")),
			("one release", Channel.source_of_url("https://CODEBERG.org/acme/roc/releases/tag/${tag}"), Ok("codeberg:acme/roc")),
			("name", Channel.source_of_url("codeberg:acme/roc"), Ok("codeberg:acme/roc")),
		].concat(bad.map(|url| (url, Channel.source_of_url(url), Err(BadUrl)))),
	) == []
}

# R-CH12 R-CH13 R-CH18 R-HO2: what Talon writes and prints for such a table: the shape of the host, the source with its prefix, and never `github.com/`. T2 to T4.
expect {
	source = "codeberg:acme/roc"
	entry = { name: "acme", source, tag_prefix: "acme-" }
	texts = [
		Channel.trust_text(entry).message,
		Channel.given_text({ given: "x-", kind: NoTag, source }),
		Channel.already_text({ name: "acme", source }),
		Channel.taken_text({ name: "two", prefix: "acme-", source, taken: Same("acme") }),
		Channel.no_build_text(source),
		Channel.added_text({ path: "/c/config.toml", table: entry, read: 1, newest: { id: tag, has_asset: Bool.True }, target: "linux_x86_64" }).split_on("\n").first() ?? "",
	]
	shape_of_data = |doc| match doc {
		JsonDoc.Arr([_, JsonDoc.Obj(pairs)]) => pairs.find_first(|(key, _)| key == "shape").map_ok(|(_, value)| value)
		_ => Err(NotFound)
	}
	rows = match Channel.list_data({ config: [entry], project: [] }) {
		JsonDoc.Obj(pairs) => pairs.first().map_ok(|(_, value)| value) ?? JsonDoc.Null
		other => other
	}
	wrong([
		("table", Channel.table_text(entry), table({ shape: "forgejo-release", source })),
		("list", Channel.list_text({ config: [entry], project: [] }).split_on("\n").last() ?? "", "acme     forgejo-release  codeberg:acme/roc   config.toml"),
		("T2 trust", texts.get(0) ?? "", "talon.toml uses compiler channel acme (codeberg:acme/roc)."),
		("no tag", texts.get(1) ?? "", "no release tag on page 1 of codeberg:acme/roc starts with x- and ends with <date>-<sha>"),
		("already", texts.get(2) ?? "", "channel acme is already added (codeberg:acme/roc)"),
		("taken", texts.get(3) ?? "", "codeberg:acme/roc with the tag-prefix acme- is already added as channel acme. Use the name acme, or remove it first: tln roc channel remove acme"),
		("no build", texts.get(4) ?? "", "codeberg:acme/roc has no build on page 1 (drafts and prereleases do not count)"),
		("added", texts.get(5) ?? "", "read 1 release of codeberg:acme/roc"),
	]) == [] and wrong([("list --json", shape_of_data(rows), Ok(JsonDoc.Text("forgejo-release")))]) == []
}

# R-CH19 R-CV2 R-HO5 R-DI10: the release list of a Forgejo host. The asset has the name pattern of each channel. A link (another `type`, no `type`, another host, another repository, another file name) is no asset and no hash file.
# The time can have an offset. A draft and a prerelease are no build.
expect {
	tar = own(file_name, 73400000)
	sum = own("${file_name}.sha256", 114)
	hash = Err(File({ url: "${base}/${file_name}.sha256", size: 114 }))
	good = { name: file_name, url: "${base}/${file_name}", size: 73400000, sha256: hash }
	at = |url, name, more| item({ name, url, size: 114, more })
	link_sum = |url, more| asset_in([tar, at(url, "${file_name}.sha256", more)])
	bare = Ok({ ..good, sha256: Err(None) })
	wrong([
		("asset and hash file", asset_in([sum, own("roc_acme-macos_apple_silicon-2026-11-03-1708298.tar.gz", 5), tar]), Ok(good)),
		("no hash file", asset_in([tar]), bare),
		("a digest does not count", asset_in([item({ name: file_name, url: good.url, size: good.size, more: "${attachment},\"digest\":\"sha256:${sha_a}\"" })]), bare),
		("the hash file of another asset", asset_in([tar, own("roc_acme-macos_x86_64-2026-11-03-1708298.tar.gz.sha256", 114)]), bare),
		("the hash file is on another host", link_sum("https://codeberg.org/acme/roc/releases/download/${tag}/${file_name}.sha256", attachment), bare),
		("the hash file is external", link_sum("${base}/${file_name}.sha256", ",\"type\":\"external\""), bare),
		("the hash file has no type", link_sum("${base}/${file_name}.sha256", ""), bare),
		("the hash file has another name in its URL", link_sum("${base}/other.sha256", attachment), bare),
		("the asset is on another host", asset_in([item({ name: file_name, url: "https://git.pub.solar.evil.example/acme/roc/releases/download/${tag}/${file_name}", size: 5, more: attachment }), sum]), Err(NoAsset)),
		("the asset is in another repository", asset_in([item({ name: file_name, url: "https://git.pub.solar/other/roc/releases/download/${tag}/${file_name}", size: 5, more: attachment }), sum]), Err(NoAsset)),
		("the letter case of the repository", asset_in([item({ name: file_name, url: "https://git.pub.solar/Acme/Roc/releases/download/${tag}/${file_name}", size: 73400000, more: attachment }), sum]), Ok({ ..good, url: "https://git.pub.solar/Acme/Roc/releases/download/${tag}/${file_name}" })),
	]) == [] and wrong([
		("an offset", read(solar, page({ ..plain, at: "2026-11-03T12:00:00+02:00" }, [])).map_ok(|r| r.published_at), Ok(1793700000)),
		("a bad time", read(solar, page({ ..plain, at: "yesterday" }, [])).map_ok(|r| r.published_at), Err(BadPage(1))),
		("a draft", read(solar, page({ ..plain, flags: "\"draft\":true," }, [])).map_ok(|r| r.published_at), Err(Gone)),
		("a prerelease", read(solar, page({ ..plain, flags: "\"prerelease\":true," }, [])).map_ok(|r| r.published_at), Err(Gone)),
	]) == []
}

# R-CH19 R-CV4: the text of `<asset>.sha256`. The rows are the table of section 4 of the slice file.
expect {
	of = |text| ShaFile.read({ text, asset: file_name })
	upper = sha_a.with_ascii_uppercased()
	mac = "roc_acme-macos_x86_64-2026-11-03-1708298.tar.gz"
	wrong([
		("the digits only", of("${sha_a}\n"), Ok(sha_a)),
		("no line end", of(sha_a), Ok(sha_a)),
		("sha256sum", of("${sha_a}  ${file_name}\n"), Ok(sha_a)),
		("the binary mark, \\r\\n", of("${sha_a} *${file_name}\r\n"), Ok(sha_a)),
		("a dir before the name", of("${sha_a}  ./dist/${file_name}\n"), Ok(sha_a)),
		("upper case", of("${upper}  ${file_name}\n"), Ok(sha_a)),
		("more lines: the line of the asset", of("${sha_b}  ${mac}\n\n${sha_a}  ${file_name}\n"), Ok(sha_a)),
		("the same line 2 times", of("${sha_a}  ${file_name}\n${upper}  ${file_name}\n"), Ok(sha_a)),
		("2 hashes for the asset", of("${sha_a}  ${file_name}\n${sha_b}  ${file_name}\n"), Err(NoHash)),
		("another name", of("${sha_a}  ${mac}\n"), Err(NoHash)),
		("the end of another name", of("${sha_a}  my-${file_name}\n"), Err(NoHash)),
		("the digits only, 2 lines", of("${sha_a}\n${sha_b}\n"), Err(NoHash)),
		("63 digits", of(sha_a.drop_suffix("3")), Err(NoHash)),
		("65 digits", of("${sha_a}4"), Err(NoHash)),
		("65 digits and the name", of("${sha_a}4  ${file_name}"), Err(NoHash)),
		("no space before the name", of("${sha_a}${file_name}"), Err(NoHash)),
		("not hex", of("${sha_a.drop_suffix("3")}g"), Err(NoHash)),
		("the form of BSD", of("SHA256 (${file_name}) = ${sha_a}\n"), Err(NoHash)),
		("empty", of(""), Err(NoHash)),
	]) == []
}

# R-CH19 R-CV4: where the hash is, before the consent and before any download. T5: no hash file. T6: a hash file that is too large. T7: a text with no hash. A digest of github.com, and its failure, are as before.
expect {
	at = |url, sha256| Toolchain.hash_of({ id: tag, asset: { name: file_name, url, size: 73400000, sha256 } })
	here = "${base}/${file_name}"
	file = |size| { url: "${here}.sha256", size }
	large = |size| Fail.new(Integrity, "${here}.sha256 has ${size} bytes, too many for a hash file (at most 65536). Talon does not install ${tag}.")
	wrong([
		("the hash file", at(here, Err(File(file(114)))), Ok(File(file(114)))),
		("the largest one", at(here, Err(File(file(65536)))), Ok(File(file(65536)))),
		("T6", at(here, Err(File(file(65537)))), Err(large("65537"))),
		("T5", at(here, Err(None)), Err(Fail.new(Integrity, "the release ${tag} has no file ${file_name}.sha256, so Talon cannot check the compiler. Talon does not install it."))),
		("github.com", at("https://github.com/acme/roc/releases/download/${tag}/${file_name}", Ok(sha_a)), Ok(Known(sha_a))),
		("github.com with no digest", at("https://github.com/acme/roc/releases/download/${tag}/${file_name}", Err(None)), Err(Fail.new(Integrity, "the asset of ${tag} has no sha256 digest. Talon does not install it."))),
	]) == [] and wrong([
		("T6 of the text", ShaFile.too_large({ id: tag, url: "${here}.sha256", size: 70000 }), large("70000")),
		("T7", ShaFile.no_hash({ id: tag, asset: file_name, url: "${here}.sha256" }), Fail.new(Integrity, "${here}.sha256 has no sha256 of ${file_name}. Talon does not install ${tag}.")),
	]) == []
}

# R-CH19 R-CV5 R-CV6: the source of such a hash is `sha256-file` in `.talon.json`, in `compat.db` and in the failure of a changed hash (T8). The row has the channel and its source, as one of github.com.
expect {
	from = RocInstall.source_of(Direct, Ok(solar))
	row = |sha256| { tag, target: "linux_x86_64", sha256, source: HostFile({ name: "acme", source: "pubsolar:acme/roc" }) }
	line = "pinned\t${tag}\tlinux_x86_64\t${sha_a}\tsha256-file\tacme\tpubsolar:acme/roc"
	meta = Toolchain.meta_from({ id: tag, url: "u", sha256: sha_a, typed: "acme", compat: Ok("1708298"), now: 1793700000, published_at: 1793700000, channel: { name: "acme", source: "pubsolar:acme/roc" } }, from)
	changed = Facts.changed_fail({ first: row(sha_a), now: row(sha_b) })
	wrong([
		("line", Db.pinned_line(row(sha_a)), line),
		("T8", changed.message, "the sha256 of ${tag} for linux_x86_64 changed: first seen ${sha_a} (sha256-file), now ${sha_b} (sha256-file). Talon does not use this compiler. Select another compiler."),
		("meta", if (meta.contains("\"sha256_source\":\"sha256-file\"") and meta.contains("\"source\":\"pubsolar:acme/roc\"")) "both" else meta, "both"),
	]) == [] and from == HostFile({ name: "acme", source: "pubsolar:acme/roc" }) and Db.parse_line(line) == Ok(Pinned(row(sha_a))) and Db.source_of("sha256-file").map_ok(Db.source_word) == Ok("sha256-file")
}

# R-CH20 R-CH12 R-CH17: one tag on 2 hosts. The id is the tag, so a second source of one tag-prefix is refused: at `add <name> <URL>` and at `add <name>` while a build of the other source is installed.
# For 2 sources of github.com `add <name>` does what it did.
expect {
	installed = |source| [{ id: "acme-2026-10-30-abc1234", source: Ok(source) }]
	copy = |source, there| Channel.copy_conflict({ prefix: "acme-", source, installed: installed(there) })
	wrong([
		("copy: codeberg, then pubsolar", copy("pubsolar:acme/roc", "codeberg:acme/roc"), Err(Conflict("codeberg:acme/roc"))),
		("copy: github, then codeberg", copy("codeberg:acme/roc", "acme/roc"), Err(Conflict("acme/roc"))),
		("copy: codeberg, then github", copy("acme/roc", "codeberg:acme/roc"), Err(Conflict("codeberg:acme/roc"))),
		("copy: the same source", copy("codeberg:acme/roc", "codeberg:acme/roc"), Ok({})),
		("copy: another tag-prefix", Channel.copy_conflict({ prefix: "other-", source: "codeberg:acme/roc", installed: installed("acme/roc") }), Ok({})),
		("copy: 2 of github.com", copy("acme/roc", "other/roc"), Ok({})),
		("add with a URL", Channel.source_conflict({ prefix: "acme-", source: "codeberg:acme/roc", installed: installed("acme/roc") }), Err(Conflict("acme/roc"))),
	]) == [] and Channel.prefix_taken({ prefix: "acme-", source: "codeberg:acme/roc", config: [hub] }) == Other("acme")
}

# R-CH4 R-CH10 R-CV3 R-CV5 R-CV6: GUARD: github.com is as before: the shape, the texts, the time with `Z` only, the digest, an asset URL of another host (Design Q614 item 8), the word `github-digest`. Green before and after the slice.
expect {
	mirror = "https://mirror.example.org/${file_name}"
	one = item({ name: file_name, url: mirror, size: 5, more: ",\"digest\":\"sha256:${sha_a}\"" })
	sum = item({ name: "${file_name}.sha256", url: "${mirror}.sha256", size: 114, more: "" })
	got = read(hub, page(plain, [one, sum]))
	from = RocInstall.source_of(Direct, Ok(hub))
	wrong([
		("shape", Channel.shape_of("acme/roc"), "github-release"),
		("place", Channel.place("acme/roc"), "github.com/acme/roc"),
		("table", Channel.table_text(hub), table({ shape: "github-release", source: "github:acme/roc" })),
		("word", Db.source_word(from), "github-digest"),
	]) == []
		and got == Ok({ published_at: 1793700000, asset: Ok({ name: file_name, url: mirror, size: 5, sha256: Ok(sha_a) }) })
		and read(hub, page({ ..plain, at: "2026-11-03T12:00:00+02:00" }, [one])) == Err(BadPage(1))
		and from == GithubChannel({ name: "acme", source: "acme/roc" })
}
