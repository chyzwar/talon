import Clock
import Host
import JsonDoc

## A page of the release list of a GitLab host (kind `Gitlab`), changed to the form of a page of a Forgejo host (slice 353j, docs/slices/353j-gitlab.md sections 3.2 and 3.3; R-HO6, R-HO31, R-HO32). So `Index` and `Nightlies` keep one reader. Pure. `HostApi.list!` calls it for each page.
GitlabPage :: [].{

	## | Field of the result | From the release |
	## | --- | --- |
	## | `tag_name` | `tag_name`, as it is. Absent when it is absent |
	## | `published_at` | The later one of `created_at` and `released_at` (R-HO6), with no fraction of a second. A time that Talon cannot read: an empty text, which the reader refuses |
	## | `draft` | `upcoming_release` (Q767-3) |
	## | `prerelease` | `false`: GitLab has no such mark |
	## | `assets` | One item for each item of `assets.links` |
	##
	## A link is a file of the project when 2 tests pass:
	##
	## | # | Test | `type` of the item when it fails |
	## | --- | --- | --- |
	## | 1 | `direct_asset_url` is the permanent link (`Host.asset_url`) of this project and this tag, with a file. The letter case of the path does not count | `unlinked`, `name` = the free name of the link |
	## | 2 | `url` is on the same host (Q767-2: for another target the host sends a web page) | `external`, `name` = the file of the permanent link |
	##
	## Both pass: `attachment`, `name` = the file of the permanent link (Q767-1), `browser_download_url` = the permanent link. The archives in `assets.sources` are never items.
	## A text that is no JSON array of objects stays as it is: the reader then gives its failure of a bad page.
	to_page : { host : Host, repo : Str, text : Str } -> Str
	to_page = |facts| match JsonDoc.parse(facts.text) {
		Ok(Arr(items)) => match items.map_try(|item| release({ host: facts.host, repo: facts.repo }, item)) {
			Ok(found) => JsonDoc.Arr(found).render()
			Err(NotObject) => facts.text
		}
		_ => facts.text
	}
}

Project : { host : Host, repo : Str }

release : Project, JsonDoc -> Try(JsonDoc, [NotObject])
release = |project, item| match item {
	Obj(pairs) => {
		tag = text_of(pairs, "tag_name")
		links = match field(pairs, "assets") {
			Ok(Obj(assets)) => match field(assets, "links") {
				Ok(Arr(found)) => found
				_ => []
			}
			_ => []
		}
		named = match field(pairs, "tag_name") {
			Ok(value) => [("tag_name", value)]
			Err(NotFound) => []
		}
		Ok(
			JsonDoc.Obj(
				named.concat([
					("published_at", JsonDoc.Text(later(text_of(pairs, "created_at"), text_of(pairs, "released_at")))),
					("draft", JsonDoc.Flag(field(pairs, "upcoming_release") == Ok(JsonDoc.Flag(Bool.True)))),
					("prerelease", JsonDoc.Flag(Bool.False)),
					("assets", JsonDoc.Arr(links.map(|link| asset(project, tag, link)))),
				]),
			),
		)
	}
	_ => Err(NotObject)
}

# R-HO32: the item of one link.
asset : Project, Str, JsonDoc -> JsonDoc
asset = |project, tag, link| {
	pairs = match link {
		Obj(found) => found
		_ => []
	}
	entry = |kind, name, more| JsonDoc.Obj([("type", JsonDoc.Text(kind)), ("name", JsonDoc.Text(name)), ("size", JsonDoc.Num(0))].concat(more))
	match file_of(project, tag, text_of(pairs, "direct_asset_url")) {
		Err(NotPermanent) => entry("unlinked", text_of(pairs, "name"), [])
		Ok(file) => if text_of(pairs, "url").starts_with("https://${project.host.host}/") {
			entry("attachment", file, [("browser_download_url", JsonDoc.Text(Host.asset_url({ host: project.host, repo: project.repo, tag, file })))])
		} else {
			entry("external", file, [])
		}
	}
}

# R-HO32, test 1: the file of a permanent link of this project and this tag.
file_of : Project, Str, Str -> Try(Str, [NotPermanent])
file_of = |project, tag, url| match Host.release_of(url) {
	Ok(found) if found.host.host == project.host.host and Host.path_of(found).caseless_ascii_equals(project.repo) and found.tag == tag and !found.file.is_empty() => Ok(found.file)
	_ => Err(NotPermanent)
}

# R-HO6: the later one of 2 times, compared as times. A time that `Clock.parse_offset` does not read gives the empty text.
later : Str, Str -> Str
later = |created, released| match (Clock.parse_offset(whole(created)), Clock.parse_offset(whole(released))) {
	(Ok(a), Ok(b)) => Clock.format_utc(if (a > b) a else b)
	_ => ""
}

# A time with no fraction of a second: `2026-12-16T11:20:35.903Z` gives `2026-12-16T11:20:35Z`. `Clock` reads whole seconds only.
whole : Str -> Str
whole = |text| match text.split_first(".") {
	Ok({ before, after }) => {
		bytes = after.to_utf8()
		zone = bytes.find_first_index(|b| b < '0' or b > '9') ?? bytes.len()
		"${before}${Str.from_utf8_lossy(bytes.drop_first(zone))}"
	}
	Err(_) => text
}

field : List((Str, JsonDoc)), Str -> Try(JsonDoc, [NotFound])
field = |pairs, key| pairs.find_first(|(name, _)| name == key).map_ok(|(_, value)| value)

# A member with a text. Another value and no member: the empty text.
text_of : List((Str, JsonDoc)), Str -> Str
text_of = |pairs, key| match field(pairs, key) {
	Ok(Text(text)) => text
	_ => ""
}
