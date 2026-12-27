app [main!] { lib: "../../cli/lib/main.roc" }

# l0 driver 55: `roc test` runs the `expect`s of the unit modules that it imports. Slice 353f (docs/slices/353f-login.md): LoginTest checks the pure parts of `tln login` and `tln logout` (`Login`, `HostsJson`). Its own driver.
# Each unit module of this dir is imported by exactly one driver (`scripts/test.sh` checks it).

import LoginTest

main! = |_args| Ok({})
