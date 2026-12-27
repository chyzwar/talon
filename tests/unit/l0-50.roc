app [main!] { lib: "../../cli/lib/main.roc" }

# l0 driver 50: `roc test` runs the `expect`s of the unit modules that it imports. Slice 353b (docs/slices/353b-polite-transport.md): HostapiTest checks the polite transport
# (`HostApi`, `Download.rounds`, `Download.command`, `Clock.parse_http`). Its own driver.
# Each unit module of this dir is imported by exactly one driver (`scripts/test.sh` checks it).

import HostapiTest

main! = |_args| Ok({})
