app [main!] {
	core: "https://github.com/Karakatiza666/roc-boink/releases/download/0.0.9/roc-boink-core-9hqsWxPftiNhrMC8VG1Sbwwc3pF58W48726KHk7h1jtR.tar.zst",
	html: "https://github.com/Karakatiza666/roc-boink/releases/download/0.0.9/roc-boink-html-8sfhjHvUthUeEJP5YSrSJTmRo2YY6WeEHp693E1RwpkU.tar.zst",
	lib: "lib/main.roc",
	md: "https://github.com/Karakatiza666/roc-boink/releases/download/0.0.9/roc-boink-markdown-4e9x3XLchFbJG5pBLimBgNMgzCSFBHeGceMKcGzApM2Q.tar.zst",
	records: "../packages/records/main.roc",
}

## Runs the `expect`s of the pure modules of the site: `roc test checks.roc`.
import AboutChecks
import AppBareChecks
import Api
import Head
import Look
import Make
import PublishChecks
import Shell
import FileChecks
import tests/unit/ReadmeTest
import tests/unit/ReadmeLinkTest
import tests/unit/ReadmeHtmlTest
import tests/unit/ReadmeViewTest
import tests/unit/LoadTest

main! = |_args| Ok({})
