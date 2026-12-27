import lib.Fx
import lib.Github
import lib.Host
import lib.HostApi
import lib.Roots
import L2Util

## The entry `hostapi` of the L2 test app (slice 353b): `HostApi.releases!` with the fake `Fx`, for each line of `fx/runs`: `<prefix>:<owner>/<repo> [offline] [now=<seconds>]`.
## `now` is the real clock for the age of a page (default 1792065600, the default of `clock!`). `fx/env` is not read: the module gets no environment.
## It prints `== <line>`, then `source: <live, cached <time> or missing>` and `pages: <the sizes>`, or `exit <code>` and the failure on stderr. Exit code 0.
L2HostApi :: [].{

	entry! : Fx, Str => I32
	entry! = |fx, w| {
		cache = "${w}/home/.cache/roc"
		roots = Roots.{ cache, pkgs: "${cache}/packages", build: cache, config: "${w}/home/.config/talon", data: "${w}/home/.local/share/talon" }
		for line in L2Util.file_lines!("${w}/fx/runs") {
			fx.out!("== ${line}\n")
			given = L2Util.words(line)
			now = match given.find_first(|word| word.starts_with("now=")) {
				Ok(word) => U64.from_str(word.drop_prefix("now=")) ?? 0
				Err(_) => 1792065600
			}
			match Host.of_name(given.first() ?? "") {
				Ok(got) => {
					(owner, repo) = match got.repo.split_first("/") {
						Ok({ before, after }) => (before, after)
						Err(_) => (got.repo, "")
					}
					match HostApi.releases!(fx, { host: got.host, roots, owner, repo, now, offline: given.contains("offline") }) {
						Ok(found) => {
							source = match found.source {
								Live => "live"
								Cached(t) => {
									fx.err!("${Github.offline_line(t)}\n")
									"cached ${t.to_str()}"
								}
								Missing => "missing"
							}
							fx.out!("source: ${source}\n")
							fx.out!("pages: ${Str.inspect(found.pages.map(|page| page.count_utf8_bytes()))}\n")
						}
						Err(fail) => L2Util.report!(fx, fail)
					}
				}
				Err(_) => fx.out!("bad line\n")
			}
		}
		0
	}
}
