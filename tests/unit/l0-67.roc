app [main!] { lib: "../../cli/lib/main.roc" }

# l0 driver 67: `roc test` runs the `expect`s of the unit modules that it imports. Slice 359 (docs/slices/359-tool-tables.md): TooltablesTest checks the writes of a `[tools]` entry that is a table `[tools.<key>]`.
# Each unit module of this dir is imported by exactly one driver (`scripts/test.sh` checks it).

import TooltablesTest

main! = |_args| Ok({})
