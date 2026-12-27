app [main!] { lib: "../../cli/lib/main.roc" }

# l0 driver 59: `roc test` runs the `expect`s of the unit modules that it imports. Slice 353i (docs/slices/353i-compiler-channels.md): HostchannelsTest checks the pure decisions of compiler channels of the Forgejo hosts
# (`Channel`, `Nightlies.releases_of`, `ShaFile`, `Toolchain.hash_of`, `Db`). Its own driver.
# Each unit module of this dir is imported by exactly one driver (`scripts/test.sh` checks it).

import HostchannelsTest

main! = |_args| Ok({})
