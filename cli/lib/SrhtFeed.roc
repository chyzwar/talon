import Clock
import Host
import Index
import JsonDoc
import Text

## The tag feed of a sourcehut repository (slice 353l, docs/slices/353l-sourcehut-releases.md, sections 4.2 and 4.5; R-HO18, R-HO19, R-HO20), changed to a page of the release list that `Index` reads. Pure.
##
## The feed is a text of a stranger. The reader looks at each byte a fixed number of times, and it calls no function for an inner element: the open elements are in a list. So a long text and a deep one cost only their length.
SrhtFeed :: [].{

	## R-HO18: the feed as a JSON array with one object for each `<item>`, in the order of the feed. The email, the name and the message of the author are not in it.
	##
	## | Member | Value |
	## | --- | --- |
	## | `tag_name` | `<title>`, with no white space at its ends |
	## | `published_at` | `<pubDate>` in UTC (R-HO19). Empty for a time that tln cannot read of a tag with no file: nobody reads it |
	## | `draft`, `prerelease` | `false` |
	## | `assets` | `name` and `size` (0: the feed has none) of each line of `<description>` that is only the name of a package file (R-DI4), each name once. Empty for a tag with a `/`: its download URL has no known form |
	##
	## Only the elements that are directly in `<item>` count. `WebPage`: the root is `html` (R-HO16). `Unknown(<why>)`: not the form that tln knows (section 4.5).
	to_page : Str -> Try(Str, [WebPage, Unknown(Str)])
	to_page = |text| {
		var $rest = text.drop_prefix("\u(FEFF)")
		# The names of the open elements are the first `$depth` items. A closed one stays in the list until the next one takes its place, so no step copies the list.
		var $open = []
		var $depth = 0.U64
		var $channel = Bool.False
		var $in_item = Bool.False
		var $item = no_fields
		var $pieces = []
		var $rows = []
		var $done = Bool.False
		while !$done {
			part = next_part($rest) ? |Cut| Unknown(if ($depth == 0 and !$rest.trim().starts_with("<")) not_xml else cut_off)
			$rest = part.after
			reads = $in_item and $depth == 4 and ["title", "description", "pubDate"].contains($open.get(3) ?? "")
			if $depth == 0 and !part.before.trim().is_empty() {
				return Err(Unknown(not_xml))
			}
			if reads and !part.before.is_empty() {
				$pieces = $pieces.append(decoded(part.before))
			}
			match part.markup {
				Nothing => {}
				Raw(raw) => {
					if reads {
						$pieces = $pieces.append(raw)
					}
				}
				Start({ name, closed }) => {
					if name.is_empty() {
						return Err(Unknown(not_xml))
					}
					if $depth == 0 {
						if name.caseless_ascii_equals("html") {
							return Err(WebPage)
						}
						if name != "rss" {
							return Err(Unknown("the first element is <${Text.clean(name)}>, not <rss>"))
						}
					}
					if $depth == 1 and name == "channel" {
						$channel = Bool.True
					}
					if $depth == 2 and name == "item" and $open.get(1) == Ok("channel") {
						$in_item = Bool.True
						$item = no_fields
					}
					if $depth == 3 {
						$pieces = []
					}
					if closed {
						# `<item/>`: a tag with no title.
						if $depth == 2 and $in_item {
							return Err(Unknown(no_title))
						}
						$done = $depth == 0
					} else {
						$open = if ($depth < $open.len()) $open.set($depth, name) ?? [] else $open.append(name)
						$depth = $depth + 1
					}
				}
				End(name) => {
					if $depth == 0 or $open.get($depth - 1) != Ok(name) {
						return Err(Unknown("the element </${Text.clean(name)}> is not open"))
					}
					$depth = $depth - 1
					if $in_item and $depth == 3 {
						$item = with_field($item, name, $pieces)
						$pieces = []
					}
					if $in_item and $depth == 2 {
						$rows = $rows.append(row_of($item)?)
						$in_item = Bool.False
					}
					$done = $depth == 0
				}
			}
		}
		if ($channel) Ok(JsonDoc.Arr($rows).render()) else Err(Unknown("the feed has no <channel>"))
	}

	## R-HO20: is it the name of a repository, or of a package, of sourcehut?
	is_name : Str -> Bool
	is_name = |name| Host.of_name(name).map_ok(|got| got.host.kind == Sourcehut) ?? Bool.False

	## R-HO20 (TW24): the sentence for a list that can be cut off: the feed has only the 20 newest tags. It has a space first. `pages` are the changed pages of the repository. Empty: another host, or fewer than 20 tags.
	cut_note : { name : Str, pages : List(Str) } -> Str
	cut_note = |facts| if SrhtFeed.is_name(facts.name) and facts.pages.fold(0.U64, |sum, page| sum + tags_of(page)) >= 20 {
		" tln sees only the 20 newest tags of a sourcehut repository."
	} else {
		""
	}

	## R-HO20 (TW24): `cut_note` and the way out for a command that writes a header. Empty when `cut_note` is empty.
	header_note : { name : Str, pages : List(Str) } -> Str
	header_note = |facts| {
		note = SrhtFeed.cut_note(facts)
		if (note.is_empty()) "" else "${note}${url_note}"
	}

	## R-HO20 (TW24): the text for a repository of sourcehut with no candidate at all, with `cut_note`. A tool command adds the build from source to it.
	nothing_listed : { name : Str, pages : List(Str) } -> Str
	nothing_listed = |facts| "${facts.name} has no release that tln can read. A tag must be annotated and have the package file name on its own line.${SrhtFeed.cut_note(facts)}"

	## R-HO20 (TW24): `nothing_listed` for a command that writes a header (`add`, `init`).
	nothing_for_header : { name : Str, pages : List(Str) } -> Str
	nothing_for_header = |facts| "${SrhtFeed.nothing_listed(facts)}${url_note}"
}

# R-HO20: the end of a text of `add`, `init`, `update` and `upgrade`.
url_note : Str
url_note = " You can also put the full release URL in the header."

# The number of tags in a changed page.
tags_of : Str -> U64
tags_of = |page| match JsonDoc.parse(page) {
	Ok(Arr(items)) => items.len()
	_ => 0
}

# The fields of an `<item>`. A field that comes 2 times: the first one.
Fields : { title : Str, description : Str, date : Str }

no_fields : Fields
no_fields = { title: "", description: "", date: "" }

with_field : Fields, Str, List(Str) -> Fields
with_field = |fields, name, pieces| match name {
	"title" if fields.title.is_empty() => { ..fields, title: Str.join_with(pieces, "").trim() }
	"description" if fields.description.is_empty() => { ..fields, description: Str.join_with(pieces, "") }
	"pubDate" if fields.date.is_empty() => { ..fields, date: Str.join_with(pieces, "").trim() }
	_ => fields
}

# The object of one tag. A time that tln cannot read stops the feed only for a tag with a file (R-HO19).
row_of : Fields -> Try(JsonDoc, [WebPage, Unknown(Str)])
row_of = |item| {
	if item.title.is_empty() {
		return Err(Unknown(no_title))
	}
	files = if (item.title.contains("/")) [] else files_of(item.description)
	published_at = match Clock.parse_rfc822(item.date) {
		Ok(time) => Clock.format_utc(time)
		Err(BadTime) if files.is_empty() => ""
		Err(BadTime) => return Err(Unknown("the tag ${Text.clean(item.title)} has no <pubDate> that tln can read"))
	}
	Ok(
		JsonDoc.Obj([
			("tag_name", JsonDoc.Text(item.title)),
			("published_at", JsonDoc.Text(published_at)),
			("draft", JsonDoc.Flag(Bool.False)),
			("prerelease", JsonDoc.Flag(Bool.False)),
			("assets", JsonDoc.Arr(files.map(|file| JsonDoc.Obj([("name", JsonDoc.Text(file)), ("size", JsonDoc.Num(0))])))),
		]),
	)
}

# R-HO18, R-DI4: the lines that are only the name of a package file, each one once, in order.
files_of : Str -> List(Str)
files_of = |message| {
	names = message.split_on("\n").map(|line| line.trim()).keep_if(|line| line.ends_with(".tar.zst") and !line.contains("/"))
	once = names.fold({ seen: Set.empty(), list: [] }, |acc, name| if (acc.seen.contains(name)) acc else { seen: acc.seen.insert(name), list: acc.list.append(name) }).list
	once.keep_if(|name| !Index.assets_of([("assets", JsonDoc.Arr([JsonDoc.Obj([("name", JsonDoc.Text(name))])]))]).is_empty())
}

# One step in the text: the text before the next `<`, the markup, and the rest. `Nothing`: a comment, a `<?...?>` or a doctype.
Part : { before : Str, markup : [Nothing, Raw(Str), Start({ name : Str, closed : Bool }), End(Str)], after : Str }

# `Cut`: no `<`, or a markup with no end. Each search starts where the one before it stopped.
next_part : Str -> Try(Part, [Cut])
next_part = |text| {
	{ before, after } = text.split_first("<") ? |_| Cut
	past = |rest, mark| rest.split_first(mark).map_err(|_| Cut)
	if after.starts_with("!--") {
		cut = past(after.drop_prefix("!--"), "-->")?
		Ok({ before, markup: Nothing, after: cut.after })
	} else if after.starts_with("![CDATA[") {
		cut = past(after.drop_prefix("![CDATA["), "]]>")?
		Ok({ before, markup: Raw(cut.before), after: cut.after })
	} else if after.starts_with("?") {
		cut = past(after, "?>")?
		Ok({ before, markup: Nothing, after: cut.after })
	} else if after.starts_with("!") {
		# A doctype can have declarations in `[...]`.
		short = past(after, ">")?
		cut = if (short.before.contains("[")) past(past(after, "]")?.after, ">")? else short
		Ok({ before, markup: Nothing, after: cut.after })
	} else if after.starts_with("/") {
		cut = past(after.drop_prefix("/"), ">")?
		Ok({ before, markup: End(cut.before.trim()), after: cut.after })
	} else {
		tag = start_tag(after)?
		Ok({ before, markup: Start({ name: tag.name, closed: tag.closed }), after: tag.after })
	}
}

# An element that opens: the text after its `<`. A `>` in the quotes of an attribute is not its end.
start_tag : Str -> Try({ name : Str, closed : Bool, after : Str }, [Cut])
start_tag = |text| {
	var $cut = text.split_first(">") ? |_| Cut
	name = name_of($cut.before)
	var $quote = quote_after($cut.before, 0)
	while $quote != 0 {
		$cut = $cut.after.split_first(">") ? |_| Cut
		$quote = quote_after($cut.before, $quote)
	}
	Ok({ name, closed: $cut.before.ends_with("/"), after: $cut.after })
}

# The name at the start of an element: up to white space or a `/`.
name_of : Str -> Str
name_of = |inner| {
	bytes = inner.to_utf8()
	end = bytes.find_first_index(|b| b <= ' ' or b == '/') ?? bytes.len()
	Str.from_utf8_lossy(bytes.take_first(end))
}

# The quote that is open after `text` (0: none), when `quote` is open before it.
quote_after : Str, U8 -> U8
quote_after = |text, quote| text.to_utf8().fold(quote, |open, b| if (open == 0 and (b == '"' or b == '\'')) b else if (open == b) 0 else open)

# The text with its entities changed, one time. An unknown entity, and a `&` alone, stay as text.
decoded : Str -> Str
decoded = |text| match text.split_on("&") {
	[first, .. as others] => Str.join_with(
		[first].concat(
			others.map(
				|part| match part.split_first(";") {
					Ok({ before, after }) => match entity(before) {
						Ok(char) => "${char}${after}"
						Err(None) => "&${part}"
					}
					Err(NotFound) => "&${part}"
				},
			),
		),
		"",
	)
	_ => text
}

# The character of an entity, for example `lt`, `#46` or `#x2E`.
entity : Str -> Try(Str, [None])
entity = |name| match name {
	"lt" => Ok("<")
	"gt" => Ok(">")
	"amp" => Ok("&")
	"quot" => Ok("\"")
	"apos" => Ok("'")
	_ => match name.to_utf8().take_first(10) {
		['#', 'x', .. as digits] if name.count_utf8_bytes() < 10 => char_of(digits, 16)
		['#', .. as digits] if name.count_utf8_bytes() < 10 => char_of(digits, 10)
		_ => Err(None)
	}
}

# The character with this number, as UTF-8. `None`: no digits, 0, a surrogate, or a number above 10FFFF.
char_of : List(U8), U32 -> Try(Str, [None])
char_of = |digits, base| {
	code = digits.fold_try(
		0.U32,
		|sum, b| {
			value = if (b >= '0' and b <= '9') b - '0' else if (b >= 'a' and b <= 'f') b - 'a' + 10 else if (b >= 'A' and b <= 'F') b - 'A' + 10 else 255
			if (value.to_u32() < base) Ok(sum * base + value.to_u32()) else Err(None)
		},
	)?
	last = |n| (128 + n % 64).to_u8_wrap()
	bytes = if code < 128 {
		[code.to_u8_wrap()]
	} else if code < 2048 {
		[(192 + code // 64).to_u8_wrap(), last(code)]
	} else if code < 65536 {
		[(224 + code // 4096).to_u8_wrap(), last(code // 64), last(code)]
	} else {
		[(240 + code // 262144).to_u8_wrap(), last(code // 4096), last(code // 64), last(code)]
	}
	if (digits.is_empty() or code == 0 or code > 1114111) Err(None) else Str.from_utf8(bytes).map_err(|_| None)
}

not_xml : Str
not_xml = "the answer is not XML"

cut_off : Str
cut_off = "the feed is cut off"

no_title : Str
no_title = "a tag has no <title>"
