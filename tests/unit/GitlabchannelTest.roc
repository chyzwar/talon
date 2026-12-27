import lib.Channel
import lib.ConfigToml
import lib.Consent
import lib.Db
import lib.Fail
import lib.GitlabPage
import lib.Host
import lib.JsonDoc
import lib.Nightlies
import lib.NoRankPure
import lib.RocInstall
import lib.ShaFile
import lib.ToolCompiler
import lib.ToolNoPin
import lib.ToolUpdate
import lib.Toolchain

GitlabchannelTest :: [].{}

# Slice 353j2 (docs/slices/353j-gitlab.md section 7): compiler channels of gitlab.com, and the texts for a compiler with no known size (T6). A wrong row prints with `dbg`.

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

lab : { name : Str, source : Str, tag_prefix : Str }
lab = { name: "acme", source: "gitlab:acme/forks/roc", tag_prefix: "acme-" }

base : Str
base = "https://gitlab.com/acme/forks/roc/-/releases/${tag}/downloads"

table : { shape : Str, source : Str } -> Str
table = |t| "[channels.acme]\nshape = \"${t.shape}\"\nsource = \"${t.source}\"\ntag-prefix = \"acme-\"\n"

# The tables of a `config.toml`, or the exit code and the text of the failure.
config : { shape : Str, source : Str } -> Try(List({ name : Str, source : Str, tag_prefix : Str }), (I32, Str))
config = |t| match ConfigToml.read({ path: "/c/config.toml", text: table(t) }) {
	Ok(done) => Ok(done.config.channels)
	Err(fail) => Err((fail.kind.code(), fail.message))
}

# R-HO35 R-CH4 R-CH10 R-CH18 R-HO1: a table of gitlab.com has the shape `gitlab-release` and a source with all groups. Another shape is the T1 text of slice 353i. A shown part, `.git` and one part are no source.
expect {
	good = |source| Ok([{ name: "acme", source, tag_prefix: "acme-" }])
	shaped = |source| config({ shape: "gitlab-release", source })
	fault = |source| Err((19, "/c/config.toml:3: channels.acme.source: '${source}' is not owner/repo"))
	shape_fault = |shape, source, right| Err((19, "/c/config.toml:2: channels.acme.shape: '${shape}' is not the shape of ${source} (it is ${right})"))
	wrong([
		("2 parts", shaped("gitlab:acme/roc"), good("gitlab:acme/roc")),
		("nested", shaped("gitlab:acme/forks/sub/roc"), good("gitlab:acme/forks/sub/roc")),
		("the letter case stays", shaped("gitlab:Acme/Forks/Roc"), good("gitlab:Acme/Forks/Roc")),
		("the shape of a Forgejo host", config({ shape: "forgejo-release", source: "gitlab:acme/forks/roc" }), shape_fault("forgejo-release", "gitlab:acme/forks/roc", "gitlab-release")),
		("the shape of github.com", config({ shape: "github-release", source: "gitlab:acme/roc" }), shape_fault("github-release", "gitlab:acme/roc", "gitlab-release")),
		("its shape on a Forgejo host", shaped("codeberg:acme/roc"), shape_fault("gitlab-release", "codeberg:acme/roc", "forgejo-release")),
		("its shape on github.com", shaped("acme/roc"), shape_fault("gitlab-release", "acme/roc", "github-release")),
		("a shown part", shaped("gitlab:acme/forks/-/roc"), fault("gitlab:acme/forks/-/roc")),
		("one part", shaped("gitlab:acme"), fault("gitlab:acme")),
		(".git", shaped("gitlab:acme/forks/roc.git"), fault("gitlab:acme/forks/roc.git")),
		("a part that starts with a dot", shaped("gitlab:acme/../roc"), fault("gitlab:acme/../roc")),
		("the host in place of the prefix", shaped("gitlab.com/acme/roc"), fault("gitlab.com/acme/roc")),
	]) == []
}

# R-HO35 R-CH12: the forms of `tln roc channel add <name> <URL>`: the page of a project, with `/`, `/-/releases` or `/-/releases/<tag>` at its end, and the name.
# A page of another form is no channel source.
expect {
	bad = [
		"http://gitlab.com/acme/roc",
		"gitlab.com/acme/roc",
		"https://gitlab.com/acme",
		"https://gitlab.com/acme/",
		"https://gitlab.com/",
		"https://gitlab.com/acme/forks/roc/-/issues",
		"https://gitlab.com/acme/forks/roc/-/tags",
		"https://gitlab.com/acme/forks/roc/-/tree/main",
		"https://gitlab.com/acme/forks/roc/-/releases/${tag}/downloads/${file_name}",
		"https://gitlab.com/acme/-/releases",
		"https://gitlab.com/acme/forks/roc/-/",
		"https://gitlab.com/acme//roc",
		"https://gitlab.com/acme/forks/roc.git",
		"https://gitlab.com.evil.example/acme/roc",
		"https://www.gitlab.com/acme/roc",
		"https://gitlab.com/api/v4/projects/acme%2Froc/releases",
		"gitlab:acme",
		"gitlab:acme/forks/-/roc",
		"rad:acme/roc",
	]
	wrong(
		[
			("page", Channel.source_of_url("https://gitlab.com/acme/roc"), Ok("gitlab:acme/roc")),
			("page, nested", Channel.source_of_url("https://gitlab.com/Acme/forks/sub/Roc"), Ok("gitlab:Acme/forks/sub/Roc")),
			("page with /", Channel.source_of_url("https://gitlab.com/acme/forks/roc/"), Ok("gitlab:acme/forks/roc")),
			("releases", Channel.source_of_url("https://gitlab.com/acme/forks/roc/-/releases"), Ok("gitlab:acme/forks/roc")),
			("one release", Channel.source_of_url("https://GITLAB.com/acme/forks/roc/-/releases/${tag}"), Ok("gitlab:acme/forks/roc")),
			("name", Channel.source_of_url("gitlab:acme/forks/roc"), Ok("gitlab:acme/forks/roc")),
			# GUARD: the other hosts have 2 parts and `/releases/tag/<tag>`.
			("github.com with /-/", Channel.source_of_url("https://github.com/acme/roc/-/releases"), Err(BadUrl)),
			("codeberg.org with /-/", Channel.source_of_url("https://codeberg.org/acme/roc/-/releases"), Err(BadUrl)),
			("codeberg.org with 3 parts", Channel.source_of_url("https://codeberg.org/acme/forks/roc"), Err(BadUrl)),
		].concat(bad.map(|url| (url, Channel.source_of_url(url), Err(BadUrl)))),
	) == []
}

# R-HO35 R-CH12 R-CH13 R-HO2 (T9): what Talon writes and prints for such a table, and the hint for a URL that is no source.
expect {
	source = lab.source
	shape_of_data = |doc| match doc {
		JsonDoc.Arr([_, JsonDoc.Obj(pairs)]) => pairs.find_first(|(key, _)| key == "shape").map_ok(|(_, value)| value)
		_ => Err(NotFound)
	}
	rows = match Channel.list_data({ config: [lab], project: [] }) {
		JsonDoc.Obj(pairs) => pairs.first().map_ok(|(_, value)| value) ?? JsonDoc.Null
		other => other
	}
	refused = Channel.url_text("https://git.example.org/o/r")
	wrong([
		("table", Channel.table_text(lab), table({ shape: "gitlab-release", source })),
		("list", Channel.list_text({ config: [lab], project: [] }).split_on("\n").last() ?? "", "acme     gitlab-release  gitlab:acme/forks/roc  config.toml"),
		("trust", Channel.trust_text(lab).message, "talon.toml uses compiler channel acme (gitlab:acme/forks/roc)."),
		("place", Channel.place(source), "gitlab:acme/forks/roc"),
		("not a source", refused.message, "https://git.example.org/o/r is not a channel source"),
		("T9", refused.hint, "known channel sources: github:<owner>/<repo>, codeberg:<owner>/<repo>, pubsolar:<owner>/<repo>, codefloe:<owner>/<repo>, gitlab:<group>/<repo>"),
	]) == [] and wrong([("list --json", shape_of_data(rows), Ok(JsonDoc.Text("gitlab-release")))]) == []
}

# One link of `assets.links`: the permanent link of a file, and the place that it points to.
link : { file : Str, at : Str, url : Str } -> Str
link = |l| "{\"id\":1,\"name\":\"${l.file}\",\"url\":\"${l.url}\",\"direct_asset_url\":\"${l.at}/${l.file}\",\"link_type\":\"other\"}"

own : Str -> Str
own = |file| link({ file, at: base, url: "https://gitlab.com/api/v4/projects/acme%2Fforks%2Froc/packages/generic/roc/1/${file}" })

# The asset of the one release of a page of gitlab.com.
asset_in : { upcoming : Bool }, List(Str) -> Try(Nightlies.Asset, [NoAsset, Several(U64), Gone, BadPage(U64)])
asset_in = |facts, links| {
	upcoming = if (facts.upcoming) "true" else "false"
	page = "[{\"tag_name\":\"${tag}\",\"created_at\":\"2026-11-01T10:00:00.000Z\",\"released_at\":\"2026-11-03T10:00:00.123Z\",\"upcoming_release\":${upcoming},\"assets\":{\"count\":9,\"sources\":[{\"format\":\"tar.gz\",\"url\":\"https://gitlab.com/acme/forks/roc/-/archive/${tag}/${file_name}\"}],\"links\":[${Str.join_with(links, ",")}]}}]"
	at = Channel.repo_of(lab.source)
	text = GitlabPage.to_page({ host: at.host, repo: Host.path_of(at), text: page })
	match Nightlies.releases_of({ host: LinuxX64, pages: [text], channel: lab }) {
		Ok([one]) => if one.published_at != 1793700000 {
			Err(BadPage(9))
		} else {
			match one.asset {
				Ok(asset) => Ok(asset)
				Err(NoAsset) => Err(NoAsset)
				Err(Several(n)) => Err(Several(n))
			}
		}
		Ok(_) => Err(Gone)
		Err(BadPage(n)) => Err(BadPage(n))
	}
}

# R-HO35 R-HO32 R-CH19 R-CV2: the build of a release of gitlab.com. The archive and `<archive>.sha256` count only as files of the project (3.3 of the slice file). The size is not known: 0.
expect {
	now = { upcoming: Bool.False }
	sum = "${file_name}.sha256"
	bare = { name: file_name, url: "${base}/${file_name}", size: 0, sha256: Err(None) }
	full = { ..bare, sha256: Err(File({ url: "${base}/${sum}", size: 0 })) }
	away = |file| link({ file, at: base, url: "https://files.example.org/${file}" })
	other_tag = |file| link({ file, at: "https://gitlab.com/acme/forks/roc/-/releases/v1/downloads", url: "https://gitlab.com/x" })
	group = |file| link({ file, at: "https://gitlab.com/acme/forks/-/releases/${tag}/downloads", url: "https://gitlab.com/x" })
	wrong([
		("archive and hash file", asset_in(now, [own(sum), own("roc_acme-macos_apple_silicon-2026-11-03-1708298.tar.gz"), own(file_name)]), Ok(full)),
		("no hash file", asset_in(now, [own(file_name)]), Ok(bare)),
		("the hash file of another system", asset_in(now, [own(file_name), own("roc_acme-macos_x86_64-2026-11-03-1708298.tar.gz.sha256")]), Ok(bare)),
		("the hash file is on another host", asset_in(now, [own(file_name), away(sum)]), Ok(bare)),
		("the hash file is of another tag", asset_in(now, [own(file_name), other_tag(sum)]), Ok(bare)),
		("the archive is on another host", asset_in(now, [away(file_name), own(sum)]), Err(NoAsset)),
		("the archive is of another project", asset_in(now, [group(file_name), own(sum)]), Err(NoAsset)),
		("the source archive of the host is no build", asset_in(now, []), Err(NoAsset)),
		("an upcoming release", asset_in({ upcoming: Bool.True }, [own(file_name), own(sum)]), Err(Gone)),
	]) == []
}

# R-HO35 R-CH19 R-CV4 R-CV5: where the hash is, before the question. The size of the hash file is not known (0): that is no reason to stop, and it is checked after its download. The source of the hash is `sha256-file`.
expect {
	here = "${base}/${file_name}"
	of = |sha256| Toolchain.hash_of({ id: tag, asset: { name: file_name, url: here, size: 0, sha256 } })
	file = { url: "${here}.sha256", size: 0 }
	from = RocInstall.source_of(Direct, Ok(lab))
	wrong([
		("the hash file", of(Err(File(file))), Ok(File(file))),
		("no hash file", of(Err(None)), Err(Fail.new(Integrity, "the release ${tag} has no file ${file_name}.sha256, so Talon cannot check the compiler. Talon does not install it."))),
	]) == [] and ShaFile.too_large({ id: tag, url: file.url, size: 65537 }).message == "${file.url} has 65537 bytes, too many for a hash file (at most 65536). Talon does not install ${tag}."
		and from == HostFile({ name: "acme", source: lab.source })
		and Db.source_word(from) == "sha256-file"
}

# R-HO35 R-CH17: the tag of a stored URL of gitlab.com. `clean` and `list` ask if a dir with a name of a user tag is an old one: with the URL they know it with no table.
expect {
	url = |t, file| "https://gitlab.com/acme/forks/roc/-/releases/${t}/downloads/${file}"
	needs = |record| Channel.old_dir_needs_tables({ name: tag, record })
	old = |record| Channel.old_dir({ name: tag, record, config: [] })
	wrong([
		("its tag", needs(Url(url(tag, file_name))), Bool.False),
		("its tag, not old", old(Url(url(tag, file_name))), Bool.False),
		("another tag: old", old(Url(url("v1", file_name))), Bool.True),
		("a file with 2 segments", needs(Url(url(tag, "bin/${file_name}"))), Bool.True),
		("no file", needs(Url(url(tag, ""))), Bool.True),
		("the page of a release", needs(Url("https://gitlab.com/acme/forks/roc/-/releases/${tag}")), Bool.True),
		("GUARD: github.com", needs(Url("https://github.com/acme/roc/releases/download/${tag}/${file_name}")), Bool.False),
	]) == []
}

# R-HO35 R-CH20: one tag on 2 hosts: a second source of one tag-prefix is refused, also in a group with the same last part.
expect {
	copy = |source, there| Channel.copy_conflict({ prefix: "acme-", source, installed: [{ id: "acme-2026-10-30-abc1234", source: Ok(there) }] })
	wrong([
		("gitlab, then codeberg", copy("codeberg:acme/roc", lab.source), Err(Conflict(lab.source))),
		("github, then gitlab", copy(lab.source, "acme/roc"), Err(Conflict("acme/roc"))),
		("another group", copy(lab.source, "gitlab:acme/roc"), Err(Conflict("gitlab:acme/roc"))),
		("the same source", copy(lab.source, lab.source), Ok({})),
	]) == []
}

# R-NR2 R-DL1 R-NI6 (T6, each host): 0 is a size that the host did not give. The question and the answer line of 1 compiler say `size not known`, never `0 B`. With a size each text is as before.
expect {
	id = tag
	both = |prompt| "${prompt.question} | ${(prompt.answer_line)(Yes)}"
	first = |prompt| "${if (prompt.question.contains("  1) Download ${id} (size not known)    [default]\n")) "shown" else prompt.question} ${(prompt.answer_line)(Option(1))}"
	unknown = "downloading ${id} (size not known)"
	wrong([
		("roc install", both(Consent.roc_install({ id, size: 0 })), "Download 1 compiler (size not known): ${id}? | ${unknown}"),
		("the first compiler", both(Consent.roc_install_default({ id, size: 0 })), "Download 1 compiler (size not known): ${id}? It becomes the default compiler. | ${unknown}, the default compiler"),
		("the proxy", both(Consent.proxy_download({ id, source: "ROC_TOOLCHAIN", size: 0 })), "${id} (ROC_TOOLCHAIN) is not installed. Download 1 compiler (size not known)? | ${unknown}"),
		("a command", both(Consent.command_download({ id, count: 1, size: 0 })), "${id} is not installed. Download 1 compiler (size not known)? | ${unknown}"),
		("roc use", both(Consent.use_download({ ids: [id], size: 0 })), "Download 1 compiler (size not known): ${id}? | downloading 1 compiler (size not known)"),
		("tool update", both(ToolUpdate.prompt({ ids: [id], size: 0 })), "Download 1 compiler (size not known): ${id}? | downloading 1 compiler (size not known)"),
		("no compiler is selected", both(NoRankPure.prompt({ id, size: 0 })), "No compiler is selected. Download ${id} (size not known)? It becomes the default compiler. | ${unknown}, the default compiler"),
		("a tool, the first question", first(ToolCompiler.question({ name: "acme/x", version: "1.0.0", pin: id, size: 0, installed: [], becomes_default: Bool.False })), "shown ${unknown}"),
		("a tool, after a try", first(ToolCompiler.prompt({ name: "acme/x", version: "1.0.0", pin: id, size: 0, tried: [], becomes_default: Bool.False })), "shown ${unknown}"),
		("a tool with no pin", first(ToolNoPin.prompt({ name: "acme/x", version: "1.0.0", id, why: Channel, size: 0, tried: [], becomes_default: Bool.False })), "shown ${unknown}"),
		("the stop", Consent.download_stop({ count: 1, size: 0 }).message, "1 compiler download (size not known) needs consent. Pass --allow-downloads or set TALON_AUTO_INSTALL=yes."),
		("the skip of a search", Consent.optional_skipped({ count: 1, size: 0 }), "skipped 1 compiler download (size not known), pass --probe-downloads"),
		("the line of a search", Consent.optional_line({ id, size: 0 }), unknown),
		("GUARD: a size", both(Consent.roc_install({ id, size: 73400000 })), "Download 1 compiler, 73.4 MB: ${id}? | downloading ${id} (73.4 MB)"),
		("GUARD: a size of a file", Toolchain.size_text(0), "0 B"),
	]) == []
}
