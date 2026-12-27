app [main!] { lib: "../../cli/lib/main.roc" }

# l0 driver 65: `roc test` runs the `expect`s of the unit modules that it imports. Slice 353k0 (docs/slices/353k-self-hosted.md, Part 353k0, Q768-9): UnknownhostTest checks that no hash of a file on an unknown host goes to a registry. Its own driver.
# Each unit module of this dir is imported by exactly one driver (`scripts/test.sh` checks it).

import UnknownhostTest

main! = |_args| Ok({})
