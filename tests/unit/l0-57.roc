app [main!] { lib: "../../cli/lib/main.roc" }

# l0 driver 57: `roc test` runs the `expect`s of the unit modules that it imports. Slice 353g (docs/slices/353g-git-on-hosts.md): GithostsTest checks the pure decisions of `--git` on the Forgejo hosts
# (`GitRef`, `GitBuild`, `ToolGit`, `ToolUpdate.origin`, `Manage`). Its own driver.
# Each unit module of this dir is imported by exactly one driver (`scripts/test.sh` checks it).

import GithostsTest

main! = |_args| Ok({})
