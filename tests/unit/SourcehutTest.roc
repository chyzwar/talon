import lib.Host
import lib.HostApi
import lib.Ident
import lib.Index
import lib.Login

SourcehutTest :: [].{}

# Slice 353l (docs/slices/353l-sourcehut-releases.md): names, URLs and requests of git.sr.ht. All pure.
# R-HO17 to R-HO19 are proposals of that slice file. The expected values are the text of the file, not the code.
# A comment `GUARD` marks an `expect` that is green before the code step.

h1 = "7vqcxRy8v7AeYcCSstUq6Pjx8PuvoVvxdmhXvUYjTa21"

file = "${h1}.tar.zst"

wrong : List((Str, a, a)) -> List(Str) where [a.is_eq : a, a -> Bool]
wrong = |rows| {
	bad = rows.keep_if(|(_, got, want)| got != want)
	dbg bad
	bad.map(|(label, _, _)| label)
}

srht : Host
srht = Host.of_name("sourcehut:~acme/x").map_ok(|n| n.host) ?? Host.github

facts = { host: srht, owner: "~acme", repo: "x" }

release : Str, Str -> Str
release = |tag, name| "https://git.sr.ht/~acme/x/refs/download/${tag}/${name}"

release_view : Str -> Str
release_view = |url| match Host.release_of(url) {
	Ok(got) => "${got.host.host} | ${got.owner} | ${got.repo} | ${got.tag} | ${got.file}"
	Err(NoRelease) => "none"
}

# GUARD R-HO17 R-HO1: the forms of a name. The owner has its `~`.
expect {
	view = |name| Host.of_name(name).map_ok(|n| "${n.host.host} ${n.repo} ${n.shown ?? "-"}") ?? "none"
	wrong([
		("the name", view("sourcehut:~acme/x"), "git.sr.ht ~acme/x -"),
		("a shown part", view("sourcehut:~acme/x/engine"), "git.sr.ht ~acme/x engine"),
		("no ~", view("sourcehut:acme/x"), "none"),
		("only ~", view("sourcehut:~/x"), "none"),
		("the host", view("git.sr.ht/~acme/x"), "none"),
		("the short host", view("sr.ht/~acme/x"), "none"),
	]) == []
}

# GUARD R-HO17: the text of a refused name gives the right form.
expect {
	text = |name| Host.refused_text(name) ?? "no text"
	form = |name| "'${name}' is not a package name. Write sourcehut:~acme/x."
	names = ["sourcehut:acme/x", "git.sr.ht/~acme/x", "https://git.sr.ht/~acme/x"]
	wrong(names.map(|name| (name, text(name), form(name)))) == []
}

# R-HO19: the URL of a file, and its parts. The two functions are the reverse of each other.
expect {
	wrong([
		("made", Host.asset_url({ host: srht, repo: "~acme/x", tag: "1.2.0", file }), release("1.2.0", file)),
		("read", release_view(release("1.2.0", file)), "git.sr.ht | ~acme | x | 1.2.0 | ${file}"),
		("a tag with v", release_view(release("v1.2.0", "engine-${file}")), "git.sr.ht | ~acme | x | v1.2.0 | engine-${file}"),
	]) == []
}

# GUARD R-HO19: a URL that is not a release of git.sr.ht. A look-alike host, and the form of another host, are none.
expect {
	urls = [
		"https://git.sr.ht/~acme/x/releases/download/1.2.0/${file}",
		"https://git.sr.ht/~acme/x/-/releases/1.2.0/downloads/${file}",
		"https://git.sr.ht/acme/x/refs/download/1.2.0/${file}",
		"https://git.sr.ht/~/x/refs/download/1.2.0/${file}",
		"https://git.sr.ht/%7Eacme/x/refs/download/1.2.0/${file}",
		"https://git.sr.ht/~acme/x/refs/download/sub/1.2.0/${file}",
		"https://git.sr.ht/~acme/x/refs/download//${file}",
		"https://git.sr.ht/~acme/x/refs/1.2.0",
		"https://git.sr.ht/~acme/x/archive/1.2.0.tar.gz",
		"https://git.sr.ht/query",
		"https://git.sr.ht.evil.com/~acme/x/refs/download/1.2.0/${file}",
		"https://git.sr.ht@evil.com/~acme/x/refs/download/1.2.0/${file}",
		"https://git.sr.ht:8443/~acme/x/refs/download/1.2.0/${file}",
		"https://sr.ht/~acme/x/refs/download/1.2.0/${file}",
		"http://git.sr.ht/~acme/x/refs/download/1.2.0/${file}",
	]
	wrong(urls.map(|url| (url, release_view(url), "none"))) == []
}

# R-HO19 R-DI11: the kind of a header entry with `direct`. The release form has an index. Each other URL of the host is an anchor, as it was.
expect {
	wrong([
		("a release", Index.direct_kind(release("1.2.0", file)), Indexed),
		("a prefixed package", Index.direct_kind(release("1.2.0", "engine-${file}")), Indexed),
		("another form", Index.direct_kind("https://git.sr.ht/~acme/x/releases/download/1.2.0/${file}"), Fixed("git.sr.ht")),
		("a tag with /", Index.direct_kind(release("sub/1.2.0", file)), Fixed("git.sr.ht")),
		("a look-alike", Index.direct_kind("https://git.sr.ht.evil.com/~acme/x/refs/download/1.2.0/${file}"), Fixed("git.sr.ht.evil.com")),
	]) == []
}

# R-HO12 R-HO14 R-HO19: the rules of a polite host are for a URL of git.sr.ht too: the user agent, the wait before a download.
expect {
	on = |url| Host.api_host_of_url(url).map_ok(|h| h.host) ?? "none"
	wrong([
		("a release", on(release("1.2.0", file)), "git.sr.ht"),
		("a look-alike", on("https://git.sr.ht.evil.com/~acme/x/refs/download/1.2.0/${file}"), "none"),
	]) == []
}

# GUARD R-ID2 R-ID3 R-HO19: the name and the group of a release URL.
expect {
	view = |url| match Ident.of_url(url) {
		Ok(got) => "${got.name ?? "no name"} ${got.version} ${got.group.form} ${got.group.series}"
		Err(Foreign) => "foreign"
	}
	wrong([
		("bare", view(release("1.2.0", file)), "sourcehut:~acme/x 1.2.0 git.sr.ht/~acme/x/refs/download/{v}/ 1"),
		("prefixed", view(release("1.2.0", "engine-${file}")), "sourcehut:~acme/x/engine 1.2.0 git.sr.ht/~acme/x/refs/download/{v}/engine- 1"),
	]) == []
}

# GUARD R-ID2: the names of git.sr.ht differ with the letter case, so two repositories are two groups.
expect !Ident.same_form("git.sr.ht/~acme/x/refs/download/{v}/", "git.sr.ht/~Acme/x/refs/download/{v}/")

# R-HO18: the address of the feed. It is not a web page, and not the GraphQL address.
expect HostApi.list_url(facts) == "https://git.sr.ht/~acme/x/refs/rss.xml"

# GUARD R-HO18: the dir of the kept page. A part that leaves the dir is refused.
expect {
	roots = { cache: "/c", pkgs: "/p", build: "/b", config: "/g", data: "/d" }
	dir = |at| HostApi.index_dir({ roots, host: srht, owner: at.owner, repo: at.repo }) ?? "refused"
	wrong([
		("a repository", dir({ owner: "~acme", repo: "x" }), "/c/talon/index/git.sr.ht/~acme/x"),
		("..", dir({ owner: "~acme", repo: ".." }), "refused"),
	]) == []
}

# GUARD R-DI8 R-HO18: no request for `.roc-version`: it is a web page path of the host.
expect HostApi.hint_ref(release("1.2.0", file)) == Err(NoRef)

# GUARD R-HO24: what stays as it is: `--git` names the repository, there is no login (channels: HostchannelsTest).
expect {
	source = Host.source_of("sourcehut:~acme/app").map_ok(|s| "${s.host.host} ${s.owner} ${s.repo}") ?? "none"
	source == "git.sr.ht ~acme app" and !Login.hosts.any(|h| h.host == "git.sr.ht") and !Host.is_host("git.sr.ht")
}
