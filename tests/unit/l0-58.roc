app [main!] { lib: "../../cli/lib/main.roc" }

# l0 driver 58: `roc test` runs the `expect`s of the unit modules that it imports. Slice 353h (docs/slices/353h-git-program.md): GitprogramTest checks the pure decisions of `--git` with the program `git`
# (`Host.source_of`, `GitRef`, `GitProgram`, `ToolGit`, `ToolUpdate.origin`). Its own driver.
# Each unit module of this dir is imported by exactly one driver (`scripts/test.sh` checks it).

import GitprogramTest

main! = |_args| Ok({})
