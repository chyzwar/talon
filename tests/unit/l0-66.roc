app [main!] { lib: "../../cli/lib/main.roc" }

# l0 driver 66: `roc test` runs the `expect`s of the unit modules that it imports. Slice 357 (docs/slices/357-four-bugs.md): FourbugsTest checks the keys of `talon.toml` that are full names, and the `[tools]` lock of an app with a file prefix.
# Each unit module of this dir is imported by exactly one driver (`scripts/test.sh` checks it).

import FourbugsTest

main! = |_args| Ok({})
