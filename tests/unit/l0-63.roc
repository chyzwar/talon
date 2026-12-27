app [main!] { lib: "../../cli/lib/main.roc" }

# l0 driver 63: `roc test` runs the `expect`s of the unit modules that it imports. Slice 353j2 (docs/slices/353j-gitlab.md, sections 7, 8 and 14): GitlabgitTest checks a git source of gitlab.com,
# GitlabchannelTest a compiler channel of gitlab.com and the texts for a size that is not known. Its own driver.
# Each unit module of this dir is imported by exactly one driver (`scripts/test.sh` checks it).

import GitlabchannelTest
import GitlabgitTest

main! = |_args| Ok({})
