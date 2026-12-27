import lib.Catalog
import Head
import "routes/publish/Page.boink" as page : Str
import "../cli/lib/Host.roc" as hosts : Str
import "../README.md" as readme : Str

## Checks of slice 360 (docs/slices/360-publish-page.md, rules S-126 to S-131): the facts of the page /publish are those of the code and of the README.
## They run with `roc test checks.roc`. They read the source text of the page. The served page is in the e2e section `publish`.
PublishChecks :: [].{}

# The text between the first `a` and the next `b`, or "".
between : Str, Str, Str -> Str
between = |text, a, b| match text.split_first(a) {
	Ok({ after, .. }) => after.split_first(b).map_ok(|cut| cut.before) ?? ""
	Err(_) => ""
}

# The section of the page with this id.
section : Str -> Str
section = |id| between(page, "<section id=\"${id}\"", "</section>")

# The hosts of `Host.table`: one line of the source for each.
rows : List({ prefix : Str, host : Str, kind : Str })
rows = hosts.split_on("\n").keep_if(|line| line.contains("{ prefix: Ok(\"") and line.contains(", kind: ")).map(
	|line| { prefix: between(line, "prefix: Ok(\"", "\")"), host: between(line, "host: \"", "\""), kind: between(line, "kind: ", ",") },
)

# The section that tells about a host.
place : { prefix : Str, host : Str, kind : Str } -> Str
place = |row| match row.kind {
	"Github" => "github"
	"Forgejo" => "codeberg"
	"Gitlab" => "gitlab"
	_ => if (row.prefix == "sourcehut") "sourcehut" else "other"
}

# A guard of the reader above: a new host in `Host.table` must come here, and to the page.
expect rows.map(|row| row.prefix) == ["github", "codeberg", "pubsolar", "codefloe", "gitlab", "sourcehut", "tangled"]

# S-126: each prefix that `tln` knows is in the section of its host. GitHub needs no prefix.
expect rows.keep_if(|row| row.prefix != "github" and !section(place(row)).contains("${row.prefix}:")).map(|row| row.prefix) == []

# S-126: the comparison table has the name form of each host.
expect {
	table = between(page, "<table", "</table>")
	rows.keep_if(|row| row.prefix != "github" and !table.contains("${row.prefix}:")).map(|row| row.prefix) == []
}

# S-126: a host whose releases `tln` reads has a `tln add` line. A host of the kind `Git` has only `--git`.
expect rows.keep_if(|row| row.kind != "Git" and !section(place(row)).contains("tln add ")).map(|row| row.prefix) == []
expect section("other").contains("tln tool install --git tangled:") and !section("other").contains("tln add ")

# S-126: the page must not promise SourceHut releases before `tln` reads them (slice 353l gives the host its own kind).
expect section("sourcehut").contains("tln add sourcehut:~") and rows.any(|row| row.prefix == "sourcehut" and row.kind != "Git")

# S-126: the SourceHut section says that it is new and where to report a problem.
expect section("sourcehut").contains("https://github.com/roc-talon/talon/issues") and section("sourcehut").contains("not tested")

# S-126: the GitLab upload address and the link path are those of the README. `\"` is the quote in a Roc string.
expect {
	address = "$CI_API_V4_URL/projects/$CI_PROJECT_ID/packages/generic/bundle/$CI_COMMIT_TAG/$FILE"
	readme.contains(address) and page.contains(address) and readme.contains("`/$FILE`") and section("gitlab").contains("/$FILE")
}

# S-126: only GitHub is in the registry, and the page links to the description of package.toml.
expect page.contains("Only packages on GitHub are in the Talon registry")
expect page.contains("https://github.com/roc-talon/talon/blob/main/docs/package-metadata.md")

# S-126: no internal id of the design is in the text.
expect page.contains("<h1") and ["R-HO", "R-DI", "R-PU", "R-PT", "(Q", "S-12", "slice"].keep_if(|id| page.contains(id)) == []

# S-126: the page has its own description.
expect Head.publish_text.count_utf8_bytes() > 50 and Head.publish_text != Head.about_text

# S-130: the sitemap has the page after /about, and llms.txt links to it.
expect Head.sitemap("https://x", Catalog.empty, |_| "").contains("<loc>https://x/about</loc></url>\n<url><loc>https://x/publish</loc>")
expect Head.llms({ site: "https://x", registry: "https://r" }).contains("- [Publish](https://x/publish)")
