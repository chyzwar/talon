app [main!] { lib: "../../cli/lib/main.roc" }

# l0 driver 51: `roc test` runs the `expect`s of the unit modules that it imports. Slice 353c (docs/slices/353c-forgejo-releases.md): ForgejoTest checks the pure decisions for the releases of the
# Forgejo hosts (`Host.asset_url`, `Host.release_of`, `Clock.parse_offset`, `Index.candidates` with a host, `Index.direct_kind`, `Vars.in_direct`, the hints). Its own driver.
# Each unit module of this dir is imported by exactly one driver (`scripts/test.sh` checks it).

import ForgejoTest

main! = |_args| Ok({})
