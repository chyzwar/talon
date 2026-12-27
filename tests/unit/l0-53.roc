app [main!] { lib: "../../cli/lib/main.roc" }

# l0 driver 53: `roc test` runs the `expect`s of the unit modules that it imports. Slice 353e (docs/slices/353e-tools-from-hosts.md): HosttoolsTest checks the pure decisions for tools (apps with releases) of the
# Forgejo hosts (`Index.tool_candidates`, `AppName.repo_of`, `ToolInstall.no_candidate`). Its own driver.
# Each unit module of this dir is imported by exactly one driver (`scripts/test.sh` checks it).

import HosttoolsTest

main! = |_args| Ok({})
