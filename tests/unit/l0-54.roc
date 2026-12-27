app [main!] { lib: "../../cli/lib/main.roc" }

# l0 driver 54: `roc test` runs the `expect`s of the unit modules that it imports. Slice 353e (docs/slices/353e-tools-from-hosts.md): Hosttools2Test checks a release with a bare file and a file with the derived prefix on a
# Forgejo host (`Index.tool_candidates`). Its own driver, because l0-53 is locked.
# Each unit module of this dir is imported by exactly one driver (`scripts/test.sh` checks it).

import Hosttools2Test

main! = |_args| Ok({})
