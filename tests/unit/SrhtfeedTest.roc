import lib.Clock
import lib.Host
import lib.Index
import lib.SrhtFeed

SrhtfeedTest :: [].{}

# Slice 353l (docs/slices/353l-sourcehut-releases.md, sections 4.2 and 6.1): the tag feed of git.sr.ht, changed to a page that `Index` reads. All pure.
# R-HO18 and R-HO19 are proposals of that slice file. The texts are proposals (TW24).
# The form of the feed comes from the source mirror of git.sr.ht, not from the live site. So the reader is strict where a wrong guess gives a wrong URL, and tolerant for the small differences below.
# The tests look at the candidates of `Index`, so the inner form of a changed page is free. A wrong row prints with `dbg`.

h1 = "7vqcxRy8v7AeYcCSstUq6Pjx8PuvoVvxdmhXvUYjTa21"

h2 = "EUQ59oYxaBxvFpFSYhbkNUcMgDyiuG8TvXSTXttvA9jc"

file = "${h1}.tar.zst"

# 2026-10-15T10:00:00Z
time = 1792058400

date = "Thu, 15 Oct 2026 12:00:00 +0200"

wrong : List((Str, a, a)) -> List(Str) where [a.is_eq : a, a -> Bool]
wrong = |rows| {
	bad = rows.keep_if(|(_, got, want)| got != want)
	dbg bad
	bad.map(|(label, _, _)| label)
}

# An item in the form of the source of git.sr.ht: no white space between the elements.
item : Str, Str, Str -> Str
item = |tag, message, when| "<item><title>${tag}</title><description>${message}</description><author>hidden-tagger@mail.invalid (Hidden Tagger)</author><link>https://git.sr.ht/~acme/x/refs/${tag}</link><guid>https://git.sr.ht/~acme/x/refs/${tag}</guid><pubDate>${when}</pubDate></item>"

head = "<title>~acme/x refs</title><link>https://git.sr.ht/~acme/x/refs</link><description>Git refs for ~acme/x</description><language>en</language>"

feed : List(Str) -> Str
feed = |items| "<?xml version='1.0' encoding='UTF-8'?>\n<rss version=\"2.0\"><channel>${head}${Str.join_with(items, "")}</channel></rss>"

View : { list : List({ url : Str, name : Str, published_at : U64 }), warnings : List(Str) }

# What `Index` gives for a feed of the repository `~acme/x`. An error of the feed is its text.
read : Str -> Try(View, Str)
read = |text| {
	host = Host.of_name("sourcehut:~acme/x").map_ok(|n| n.host) ?? Host.github
	page = SrhtFeed.to_page(text) ? |e| match e {
		WebPage => "web page"
		Unknown(why) => why
	}
	Index.candidates({ host, owner: "~acme", repo: "x", pages: [page], known: [] })
		.map_ok(|found| { list: found.list.map(|c| { url: c.url, name: c.ident.name ?? "no name", published_at: c.published_at }), warnings: found.warnings })
		.map_err(|_| "Index cannot read the page")
}

url : Str, Str -> Str
url = |tag, name| "https://git.sr.ht/~acme/x/refs/download/${tag}/${name}"

found : List({ url : Str, name : Str, published_at : U64 }) -> Try(View, Str)
found = |list| Ok({ list, warnings: [] })

one : Try(View, Str)
one = found([{ url: url("1.2.0", file), name: "sourcehut:~acme/x", published_at: time }])

nothing : Try(View, Str)
nothing = found([])

# R-HO18 R-HO19: one tag of the form of the server. The URL is made by tln: not one of the feed.
expect wrong([("one tag", read(feed([item("1.2.0", "x 1.2.0\n\n${file}\n", date)])), one)]) == []

# R-HO18 R-DI4: two packages in one tag, and a tag that is not a release between two releases. The order of the feed stays.
expect {
	engine = "engine-${h2}.tar.zst"
	text = feed([
		item("1.3.0", "both\n${file}\n${engine}\n", date),
		item("1.2.9", "words only\n", date),
		item("1.2.0", "${engine}\n", "Mon, 05 Oct 2026 10:00:00 +0000"),
	])
	want = found([
		{ url: url("1.3.0", file), name: "sourcehut:~acme/x", published_at: time },
		{ url: url("1.3.0", engine), name: "sourcehut:~acme/x/engine", published_at: time },
		{ url: url("1.2.0", engine), name: "sourcehut:~acme/x/engine", published_at: 1791194400 },
	])
	wrong([("packages", read(text), want)]) == []
}

# R-HO18: 20 tags give 20 releases.
expect {
	tags = (0.U64).to(19).fold([], |list, n| list.append(item("1.0.${n.to_str()}", "${file}\n", date)))
	(read(feed(tags)).map_ok(|v| v.list.len()) ?? 0) == 20
}

# R-HO18: which line of a message is a file. A line with other text is none: the author did not write it as the file of the tag.
expect {
	by = |message| read(feed([item("1.2.0", message, date)]))
	two = |a, b| Ok({ list: [], warnings: ["sourcehut:~acme/x 1.2.0: the release has 2 package assets with no prefix (${a}, ${b}). They are not candidates.\n  Give each package asset its own file prefix, for example <name>-<hash>.tar.zst."] })
	signature = "-----BEGIN PGP SIGNATURE-----\n\niHUEABYKAB0WIQTq/abc+def==\n=AbCd\n-----END PGP SIGNATURE-----\n"
	wrong([
		("the only line", by(file), one),
		("the first line", by("${file}\nwords\n"), one),
		("CRLF", by("x\r\n\r\n${file}\r\nwords\r\n"), one),
		("white space at the ends of the line", by("x\n  ${file}\t\nwords"), one),
		("a signature", by("x\n\n${file}\n${signature}"), one),
		("escaped text", by("a &lt;b&gt; &amp;amp; c\n${file}\n&lt;/description&gt;\n"), one),
		("the same line twice", by("${file}\nwords\n${file}\n"), one),
		("a line of another file", by("${file}\nx.tar.gz\n${h2}.tar.zst.sig\n"), one),
		("two files with no prefix", by("${file}\n${h2}.tar.zst\n"), two(h1, h2)),
		("a word before", by("File: ${file}\n"), nothing),
		("a word after", by("${file} (new)\n"), nothing),
		("a list item", by("- ${file}\n"), nothing),
		("a URL", by("https://git.sr.ht/~acme/x/refs/download/1.2.0/${file}\n"), nothing),
		("a path", by("dist/${file}\n"), nothing),
		("a path with ..", by("../../../~evil/x/refs/download/1.2.0/${file}\n"), nothing),
		("no hash", by("x-1.2.0.tar.zst\n"), nothing),
		("a hash with no end", by("${h1}\n"), nothing),
		("no message", by(""), nothing),
	]) == []
}

# R-HO18 R-DI5: tags that are no release: a lightweight tag (no message), a tag with `/` (its download URL has no known form), a tag with no version, a pre-release.
expect {
	lightweight = "<item><title>1.2.0</title><description /><author>a@mail.invalid (A)</author><link>l</link><guid>l</guid><pubDate>${date}</pubDate></item>"
	wrong([
		("lightweight", read(feed([lightweight])), nothing),
		("lightweight, short form", read(feed([lightweight.replace_each("<description />", "<description/>")])), nothing),
		("a tag with /", read(feed([item("sub/1.2.0", "${file}\n", date)])), nothing),
		("no version", read(feed([item("latest", "${file}\n", date)])), nothing),
		("no tag", read(feed([])), nothing),
	]) == []
}

# R-HO18: small differences of the live feed do not matter.
expect {
	message = "<description>x\n${file}\n</description>"
	plain = "<title>1.2.0</title>${message}<pubDate>${date}</pubDate>"
	of_item = |inner| read(feed(["<item>${inner}</item>"]))
	wrong([
		("no author, link and guid", of_item(plain), one),
		("another order", of_item("<pubDate>${date}</pubDate>${message}<title>1.2.0</title>"), one),
		("an unknown element", of_item("<category>tag</category><comments/>${plain}"), one),
		("a name space, and attributes", of_item("<dc:title>9.9.9</dc:title><guid isPermaLink=\"false\">9.9.9</guid>${plain}"), one),
		("the elements of an inner element are not of the tag", of_item("${plain}<source><title>9.9.9</title><pubDate>never</pubDate></source>"), one),
		("CDATA", of_item("<title><![CDATA[1.2.0]]></title><description><![CDATA[a <b> & c\n${file}\n]]></description><pubDate>${date}</pubDate>"), one),
		("a number for a character", of_item("<title>1&#46;2&#x2E;0</title><description>x&#10;${file}&#xA;</description><pubDate>${date}</pubDate>"), one),
		("an unknown entity stays as text", of_item("<title>1.2.0</title><description>a&nbsp;b &unknown; &\n${file}\n</description><pubDate>${date}</pubDate>"), one),
		("a comment", of_item("<!-- a > b -->${plain}"), one),
		("white space", of_item("\r\n  <title>\n 1.2.0 </title>\r\n  ${message}\r\n  <pubDate> ${date} </pubDate>\r\n"), one),
		("an image of the channel", read(feed(["<image><title>9.9.9</title><url>u</url></image>", "<item>${plain}</item>"])), one),
		("no XML line", read("<rss version=\"2.0\"><channel><item>${plain}</item></channel></rss>\n"), one),
		("a byte order mark", read("\u(FEFF)${feed(["<item>${plain}</item>"])}"), one),
		("a style sheet and a doctype", read("<?xml version=\"1.0\"?><?xml-stylesheet href=\"a.xsl\"?><!DOCTYPE rss><rss><channel><item>${plain}</item></channel></rss>"), one),
		("the elements of the channel after the tags", read("<rss><channel><item>${plain}</item>${head}</channel></rss>"), one),
	]) == []
}

# R-HO18: an entity is read one time. `&amp;lt;` is the text `&lt;`, and not `<`. The tag is a text of the author.
expect {
	page = SrhtFeed.to_page(feed([item("a&amp;lt;b", "x\n", date)])) ?? "no page"
	page.contains("a&lt;b")
}

# R-HO18: the page that goes to the cache has no email, no name of the author and no message.
expect {
	page = SrhtFeed.to_page(feed([item("1.2.0", "private words\n${file}\n", date)])) ?? "no page"
	page.contains(file) and !page.contains("hidden-tagger") and !page.contains("Hidden Tagger") and !page.contains("private words")
}

# R-HO19: a time that tln cannot read stops the feed only for a tag with a file. An offset is counted.
expect {
	at = |message, when| read(feed([item("1.2.0", message, when)]))
	bad = Err("the tag 1.2.0 has no <pubDate> that tln can read")
	no_date = "<item><title>1.2.0</title><description>${file}</description></item>"
	wrong([
		("GMT", at(file, "Thu, 15 Oct 2026 10:00:00 GMT"), one),
		("an offset below 0", at(file, "Thu, 15 Oct 2026 04:30:00 -0530"), one),
		("a word", at(file, "yesterday"), bad),
		("no element", read(feed([no_date])), bad),
		("a word, and no file", at("words\n", "yesterday"), nothing),
	]) == []
}

# R-HO18: an answer that is not the feed. A web page is one case (R-HO16: a bot check). Each other form has a text that says what is there.
expect {
	whole = feed([item("1.2.0", "${file}\n", date)])
	cut = |mark| match whole.split_first(mark) {
		Ok({ before, .. }) => before
		Err(_) => "no mark"
	}
	bad_item = |inner| feed(["<item>${inner}</item>"])
	wrong([
		("a web page", read("<!DOCTYPE html>\n<html lang=\"en\"><head><title>x</title></head></html>\n"), Err("web page")),
		("a web page in upper case", read("\n<HTML><BODY>x</BODY></HTML>"), Err("web page")),
		("a web page after a comment", read("<!-- check --><!doctype html><html><p>not closed"), Err("web page")),
		("a web page as XML", read("<?xml version=\"1.0\"?><!DOCTYPE html PUBLIC \"-//W3C//DTD XHTML 1.0 Strict//EN\" \"x.dtd\"><html xmlns=\"http://www.w3.org/1999/xhtml\"></html>"), Err("web page")),
		("empty", read(""), Err("the answer is not XML")),
		("JSON", read("[]"), Err("the answer is not XML")),
		("words", read("Please wait"), Err("the answer is not XML")),
		("Atom", read("<?xml version=\"1.0\"?><feed xmlns=\"http://www.w3.org/2005/Atom\"></feed>"), Err("the first element is <feed>, not <rss>")),
		("no channel", read("<rss version=\"2.0\"></rss>"), Err("the feed has no <channel>")),
		("cut in a tag", read(cut("</description><author>")), Err("the feed is cut off")),
		("cut in the name of an element", read(cut("Date></item>")), Err("the feed is cut off")),
		("cut before the end of the channel", read(cut("</channel>")), Err("the feed is cut off")),
		("cut before the last element", read(cut("</rss>")), Err("the feed is cut off")),
		("no title", read(bad_item("<description>${file}</description><pubDate>${date}</pubDate>")), Err("a tag has no <title>")),
		("an empty title", read(bad_item("<title> </title><description>${file}</description><pubDate>${date}</pubDate>")), Err("a tag has no <title>")),
		("another end", read("<rss><channel><item></channel></rss>"), Err("the element </channel> is not open")),
	]) == []
}

# R-HO18: a very long message (about 1 MB) has no effect on the result.
expect read(feed([item("1.2.0", "${"word &lt;b&gt; 123\n".repeat(50000)}${file}\n", date)])) == one

# R-HO19: the date of a feed (RFC 822). The name of the day is not checked.
expect {
	rows = [
		(date, Ok(time)),
		("Thu, 15 Oct 2026 10:00:00 GMT", Ok(time)),
		("Thu, 15 Oct 2026 10:00:00 UTC", Ok(time)),
		("Thu, 15 Oct 2026 10:00:00 +0000", Ok(time)),
		("Thu, 15 Oct 2026 10:00:00 -0000", Ok(time)),
		("15 Oct 2026 10:00:00 +0000", Ok(time)),
		("Thu, 15 Oct 2026 04:30:00 -0530", Ok(time)),
		("Thu, 1 Oct 2026 10:00:00 +0000", Ok(1790848800)),
		("Thu, 01 Oct 2026 10:00:00 +0000", Ok(1790848800)),
		("Wed, 31 Dec 2025 23:30:00 -0100", Ok(1767227400)),
		("Thu, 29 Feb 2024 00:00:00 +0000", Ok(1709164800)),
		("Thu, 15 Oct 2026 10:00:00", Err(BadTime)),
		("Thu, 15 Oct 2026 10:00:00 EST", Err(BadTime)),
		("Thu, 15 Okt 2026 10:00:00 +0000", Err(BadTime)),
		("Thu, 32 Oct 2026 10:00:00 +0000", Err(BadTime)),
		("Sun, 29 Feb 2026 10:00:00 +0000", Err(BadTime)),
		("Thu, 15 Oct 26 10:00:00 +0000", Err(BadTime)),
		("Thu, 15 Oct 2026 25:00:00 +0000", Err(BadTime)),
		("Thu, 15 Oct 2026 10:00:00 +2", Err(BadTime)),
		("2026-10-15T10:00:00Z", Err(BadTime)),
		("", Err(BadTime)),
	]
	bad = rows.keep_if(|(text, want)| Clock.parse_rfc822(text) != want).map(|(text, _)| (text, Clock.parse_rfc822(text)))
	dbg bad
	bad == []
}
