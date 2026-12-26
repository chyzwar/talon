app [main!] { lib: "../../cli/lib/main.roc" }

# l0 driver 49: `roc test` runs the `expect`s of the unit modules that it imports. Slice 353a (docs/slices/353a-host-names.md): HostTest checks the host names
# (`Host`, `Ref.parse`, `Ident`, `Age`, `IndexQuery.groups`, `Lookup.find`, `Intent.read`). Its own driver.
# Each unit module of this dir is imported by exactly one driver (`scripts/test.sh` checks it).

import HostTest

main! = |_args| Ok({})
