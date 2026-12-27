app [main!] { lib: "../../cli/lib/main.roc" }

# l0 driver 52: `roc test` runs the `expect`s of the unit modules that it imports. Slice 353d (docs/slices/353d-hosts-with-registry.md): HostregistryTest checks the pure decisions for the packages of the
# Forgejo hosts in a run with a registry (`ResolveBase.reads_hosts`, `Index.from_host`, the groups of the closure query, `InstallPlan.host_notes`, the wants and the short keys of 2 hosts). Its own driver.
# Each unit module of this dir is imported by exactly one driver (`scripts/test.sh` checks it).

import HostregistryTest

main! = |_args| Ok({})
