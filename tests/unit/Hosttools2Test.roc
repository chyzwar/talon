import lib.Host
import lib.Index

Hosttools2Test :: [].{}

# Slice 353e (docs/slices/353e-tools-from-hosts.md section 7), after the code step: a release with a bare file and a file with the derived prefix. All pure.

h1 = "7vqcxRy8v7AeYcCSstUq6Pjx8PuvoVvxdmhXvUYjTa21"

h2 = "EUQ59oYxaBxvFpFSYhbkNUcMgDyiuG8TvXSTXttvA9jc"

codeberg = match Host.of_name("codeberg:acme/foo") {
	Ok(got) => got.host
	Err(_) => crash "no host"
}

# The rows that are not as expected: (label, expected, got).
wrong = |rows| rows.keep_if(|(_, got, want)| got != want).map(|(label, got, want)| (label, want, got))

# The page of release 1.0.0 with these files, in this order.
page = |root, files| {
	assets = files.map(|file| "{\"id\":7,\"name\":\"${file}\",\"size\":100,\"browser_download_url\":\"${root}/${file}\",\"type\":\"attachment\"}")
	"[{\"id\":1,\"tag_name\":\"1.0.0\",\"draft\":false,\"prerelease\":false,\"published_at\":\"2026-09-20T00:23:19Z\",\"assets\":[${Str.join_with(assets, ",")}]}]"
}

urls = |r| match r {
	Ok(found) => Ok(found.list.map(|c| c.url))
	Err(_) => Err(Bad)
}

# R-T10 R-DI4 R-HO3 R-HO4 (N16): a release has a bare file and the file `foo-<hash>`. The derived name takes only the file with the prefix, in each order of the files, for codeberg.org as for github.com.
expect {
	bare = "${h1}.tar.zst"
	prefixed = "foo-${h2}.tar.zst"
	cb = "https://codeberg.org/acme/foo/releases/download/1.0.0"
	gh = "https://github.com/acme/foo/releases/download/1.0.0"
	on_codeberg = |files| urls(Index.tool_candidates({ host: codeberg, owner: "acme", repo: "foo", pages: [page(cb, files)], known: [], name: "codeberg:acme/foo/foo" }))
	on_github = |files| urls(Index.tool_candidates({ owner: "acme", repo: "foo", pages: [page(gh, files)], known: [], name: "acme/foo/foo" }))
	wrong([
		("codeberg, the bare file first", on_codeberg([bare, prefixed]), Ok(["${cb}/${prefixed}"])),
		("codeberg, the prefix first", on_codeberg([prefixed, bare]), Ok(["${cb}/${prefixed}"])),
		("codeberg, only the bare file", on_codeberg([bare]), Ok(["${cb}/${bare}"])),
		("github, the bare file first", on_github([bare, prefixed]), Ok(["${gh}/${prefixed}"])),
	]) == []
}
