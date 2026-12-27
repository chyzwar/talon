## Small text helpers of the pure decisions: the byte order of paths and the segments of a path.
## `Str` has no default order, so every sorted list in Talon uses `Text.compare` (TW2: sorted output).
Text :: [].{

	## The byte order of two texts.
	compare : Str, Str -> [Before, Same, After]
	compare = |a, b| compare_bytes(a.to_utf8(), b.to_utf8(), 0)

	## The list in byte order.
	sorted : List(Str) -> List(Str)
	sorted = |items| items.sort_with(Text.compare)

	## The list in byte order, with no repeated text.
	sorted_unique : List(Str) -> List(Str)
	sorted_unique = |items| Text.sorted(items).fold(
		[],
		|kept, item| if (kept.last() == Ok(item)) kept else kept.append(item),
	)

	## The last segment of a path: `/a/b/c` gives `c`.
	last_segment : Str -> Str
	last_segment = |path| match path.split_on("/").last() {
		Ok(name) => name
		Err(_) => path
	}

	## The directory part of a path: `/a/b/c` gives `/a/b`. A name with no `/` gives the empty text.
	dir_of : Str -> Str
	dir_of = |path| Str.join_with(path.split_on("/").drop_last(1), "/")

	## The 1-based line of a byte offset in a text.
	line_of : Str, U64 -> U64
	line_of = |text, offset| 1 + text.to_utf8().sublist({ start: 0, len: offset }).keep_if(|b| b == 10).len()

	## The absolute path of `path` seen from the absolute directory `dir`, with the `.` and `..` parts and the double `/` removed. A `path` that starts with `/` ignores `dir`.
	resolve : Str, Str -> Str
	resolve = |dir, path| {
		full = if (path.starts_with("/")) path else "${dir}/${path}"
		parts = full.split_on("/").fold(
			[],
			|kept, part| match part {
				"" | "." => kept
				".." => kept.drop_last(1)
				_ => kept.append(part)
			},
		)
		"/${Str.join_with(parts, "/")}"
	}

	## Q717, R-PX6: the plain form of a Windows canonical path. `\\?\X:...` gives `X:...`, and `\\?\UNC\server\...` (a server that is not empty, `UNC` in any case) gives `\\server\...`.
	## Each other text is the same. Only Windows code calls this function.
	plain : Str -> Str
	plain = |path| {
		prefix = "\\\\?\\"
		if !path.starts_with(prefix) {
			path
		} else {
			rest = path.drop_prefix(prefix)
			letter = |b| (b >= 65 and b <= 90) or (b >= 97 and b <= 122)
			match rest.to_utf8() {
				[first, 58] if letter(first) => rest
				[first, 58, 92, ..] if letter(first) => rest
				[u, n, c, 92, next, ..] if (u == 85 or u == 117) and (n == 78 or n == 110) and (c == 67 or c == 99) and next != 92 => "\\\\${Str.join_with(rest.split_on("\\").drop_first(1), "\\")}"
				_ => path
			}
		}
	}

	## A directory and a name. The root `/` gives `/name`.
	join : Str, Str -> Str
	join = |dir, name| if (dir.ends_with("/")) "${dir}${name}" else "${dir}/${name}"

	## R-HO28: a text of a server for the screen: each control character (C0, DEL and C1) is a space, and at most 200 bytes.
	clean : Str -> Str
	clean = |text| {
		# At most 5 bytes give one byte of the result that counts, so the start of a long text is enough.
		start = { out: List.with_capacity(1024), c2: Bool.False }
		read = text.to_utf8().take_first(1000).fold(
			start,
			|acc, byte| if acc.c2 {
				# A C1 character is the byte C2 and a byte from 80 to 9F.
				{ out: if (byte >= 128 and byte <= 159) acc.out.append(32) else acc.out.append(194).append(byte), c2: Bool.False }
			} else if byte == 194 {
				{ ..acc, c2: Bool.True }
			} else {
				{ ..acc, out: acc.out.append(if (byte < 32 or byte == 127) 32 else byte) }
			},
		)
		Str.from_utf8_lossy(cut(read.out, 200))
	}
}

compare_bytes : List(U8), List(U8), U64 -> [Before, Same, After]
compare_bytes = |a, b, i| match (a.get(i), b.get(i)) {
	(Err(_), Err(_)) => Same
	(Err(_), Ok(_)) => Before
	(Ok(_), Err(_)) => After
	(Ok(x), Ok(y)) => if (x < y) Before else if (x > y) After else compare_bytes(a, b, i + 1)
}

# At most `most` bytes, and no part of a character at the end.
cut : List(U8), U64 -> List(U8)
cut = |bytes, most| match bytes.get(most) {
	Ok(byte) if byte >= 128 and byte <= 191 and most > 0 => cut(bytes, most - 1)
	_ => bytes.take_first(most)
}
