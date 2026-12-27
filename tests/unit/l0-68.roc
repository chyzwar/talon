app [main!] { lib: "../../cli/lib/main.roc" }

# l0 driver 68: `roc test` runs the `expect`s of the unit modules that it imports. Slice 353l (docs/slices/353l-sourcehut-releases.md): SrhtfeedTest checks the tag feed of git.sr.ht and its dates, SourcehutTest the names, URLs and requests of that host.
# Each unit module of this dir is imported by exactly one driver (`scripts/test.sh` checks it).

import SourcehutTest
import SrhtfeedTest

main! = |_args| Ok({})
