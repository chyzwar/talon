app [main!] { lib: "../../cli/lib/main.roc" }

# l0 driver 60: `roc test` runs the `expect`s of the unit modules that it imports. Slice 353j1 (docs/slices/353j-gitlab.md): GitlabnameTest checks the names, the URLs and each place that assumed `owner/repo` (section 9.3),
# GitlabpageTest checks the change of a page of the release list (section 3.2 and 3.3). Its own driver.
# Each unit module of this dir is imported by exactly one driver (`scripts/test.sh` checks it).

import GitlabnameTest
import GitlabpageTest

main! = |_args| Ok({})
