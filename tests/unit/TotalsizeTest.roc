import lib.Consent

TotalsizeTest :: [].{}

# Slice 353j2 (docs/slices/353j-gitlab.md, Q767-17: A). A text has the sum of the sizes of the compilers that it names. A size that the host does not give is 0. With one such size the sum is not known, so it is 0 too, and the text says `size not known`: the sum of the others is too small.

# R-NR2 R-DL1: the sum of the sizes of the downloads of one text.
expect {
	rows = [
		("no download", [], 0),
		("one", [73400000], 73400000),
		("the sum", [73400000, 70100000, 5], 143500005),
		("two equal sizes", [100, 100], 200),
		("one that is not known", [0], 0),
		("not known first", [0, 73400000], 0),
		("not known in the middle", [73400000, 0, 70100000], 0),
		("not known last", [73400000, 70100000, 0], 0),
		("none is known", [0, 0], 0),
	]
	bad = rows.map(|(name, sizes, want)| (name, want, Consent.total_size(sizes))).keep_if(|(_, want, got)| want != got)
	dbg bad
	bad == []
}

# R-DL1 R-DL6 R-NR2 R-DL4: the plan of the optional downloads of one round, and its line. Only the ids of `fetch` count: a size that is not known of an installed id, of an id that the cap drops, or of an id that is not in the round, changes nothing.
expect {
	sizes = [{ id: "a", size: 73400000 }, { id: "b", size: 70100000 }, { id: "zero", size: 0 }]
	skipped = |ids, installed, left| {
		r = Consent.optional_round({ ids, installed, left, sizes })
		Consent.optional_skipped({ count: r.fetch.len(), size: r.size })
	}
	line = |what| "skipped ${what}, pass --probe-downloads"
	rows = [
		("all sizes are known", skipped(["a", "b"], [], 5), line("2 compiler downloads (143.5 MB)")),
		("a size of 0", skipped(["a", "zero"], [], 5), line("2 compiler downloads (size not known)")),
		("a size of 0 first", skipped(["zero", "a", "b"], [], 5), line("3 compiler downloads (size not known)")),
		("no row in the list of sizes", skipped(["a", "none"], [], 5), line("2 compiler downloads (size not known)")),
		("the one that is not known is installed", skipped(["a", "zero", "b"], ["zero"], 5), line("2 compiler downloads (143.5 MB)")),
		("the cap drops the one that is not known", skipped(["a", "b", "zero"], [], 2), line("2 compiler downloads (143.5 MB)")),
		("the cap drops a known one", skipped(["zero", "b", "a"], [], 1), line("1 compiler download (size not known)")),
	]
	bad = rows.keep_if(|(_, got, want)| got != want)
	dbg bad
	bad == []
}
