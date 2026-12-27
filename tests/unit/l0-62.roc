app [main!] { lib: "../../cli/lib/main.roc" }

# l0 driver 62: `roc test` runs the `expect`s of the unit modules that it imports. Slice 353j1 (docs/slices/353j-gitlab.md, section 14): GitlabstopTest checks the next page, the text of a 404 and a sha with no `--git`. Its own driver.
# Each unit module of this dir is imported by exactly one driver (`scripts/test.sh` checks it).

import GitlabstopTest

main! = |_args| Ok({})
