import Fail

## The file `<asset>.sha256` of a compiler release on a Forgejo host (slice 353i, docs/slices/353i-compiler-channels.md section 4, rule R-CH19). Pure.
ShaFile :: [].{

	## The most bytes of such a file.
	max_size : U64
	max_size = 65536

	## The sha256 that the text gives for `asset`: 64 hex digits, in lower case. The accepted forms are in section 4 of the slice file:
	##
	## | Text | Result |
	## | --- | --- |
	## | One line that is only the 64 digits | the digits |
	## | `<digits>  <name>` or `<digits> *<name>`, one or more lines | the digits of the lines whose last path part of `<name>` is `asset`. The lines must agree |
	## | Any other text | `NoHash` |
	read : { text : Str, asset : Str } -> Try(Str, [NoHash])
	read = |facts| {
		lines = facts.text.split_on("\n").map(|line| line.trim()).drop_if(|line| line.is_empty())
		match lines {
			[only] if hash_of(only).is_ok() => hash_of(only)
			_ => match lines.keep_oks(|line| named(line, facts.asset)) {
				[first, .. as rest] if rest.all(|other| other == first) => Ok(first)
				_ => Err(NoHash)
			}
		}
	}

	## The failure (exit 16, T7, TW24) of a text with no hash of the asset.
	no_hash : { id : Str, asset : Str, url : Str } -> Fail
	no_hash = |facts| Fail.new(Integrity, "${facts.url} has no sha256 of ${facts.asset}. Talon does not install ${facts.id}.")

	## The failure (exit 16, T6, TW24) of a file with more than `max_size` bytes.
	too_large : { id : Str, url : Str, size : U64 } -> Fail
	too_large = |facts| Fail.new(Integrity, "${facts.url} has ${facts.size.to_str()} bytes, too many for a hash file (at most ${ShaFile.max_size.to_str()}). Talon does not install ${facts.id}.")
}

# The hash of a line `<digits>  <name>` or `<digits> *<name>` when the last path part of the name is `asset`.
named : Str, Str -> Try(Str, [NoHash])
named = |line, asset| match line.split_first(" ") {
	Ok({ before, after }) => {
		name = after.trim().drop_prefix("*")
		if (name.split_on("/").last() == Ok(asset)) hash_of(before) else Err(NoHash)
	}
	Err(_) => Err(NoHash)
}

# 64 hex digits, in lower case.
hash_of : Str -> Try(Str, [NoHash])
hash_of = |text| if text.count_utf8_bytes() == 64 and text.to_utf8().all(is_hex) {
	Ok(text.with_ascii_lowercased())
} else {
	Err(NoHash)
}

is_hex : U8 -> Bool
is_hex = |b| (b >= '0' and b <= '9') or (b >= 'a' and b <= 'f') or (b >= 'A' and b <= 'F')
