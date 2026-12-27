app [main!] { lib: "../../cli/lib/main.roc" }

# l0 driver 61: `roc test` runs the `expect`s of the unit modules that it imports. Slice 353j1 (docs/slices/353j-gitlab.md, Q767-16): GitlabdownloadTest checks a web page in place of a download. Its own driver.
# Each unit module of this dir is imported by exactly one driver (`scripts/test.sh` checks it).

import GitlabdownloadTest

main! = |_args| Ok({})
