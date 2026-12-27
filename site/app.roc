app [Model, main] {
	core: "https://github.com/Karakatiza666/roc-boink/releases/download/0.0.9/roc-boink-core-9hqsWxPftiNhrMC8VG1Sbwwc3pF58W48726KHk7h1jtR.tar.zst",
	html: "https://github.com/Karakatiza666/roc-boink/releases/download/0.0.9/roc-boink-html-8sfhjHvUthUeEJP5YSrSJTmRo2YY6WeEHp693E1RwpkU.tar.zst",
	lib: "lib/main.roc",
	pf: platform "https://github.com/Karakatiza666/roc-boink/releases/download/0.0.9/roc-boink-web-HqafKUVJD1rk7aqwWFxKjh5PmPwYun8XiHDJqsyNPr6N.tar.zst",
	roc: "nightly-2026-12-16-0107675",
}

## The browser half. The Worker (server.roc) renders the same Routes.view from the same flags.
import core.App
import core.View
import core.Ctx
import core.Template
import Routes

Model : Routes.Model

main = App.{ init!, view, ops }

init! : Str, Ctx(Model) => Model
init! = |flags, ctx| Routes.init!(flags, ctx)

view : View(Model)
view = Routes.view

ops : (Template.Block -> Ctx(Model)), (Template.Block, View(Model) => {}) -> Template(Model)
ops = Routes.ops
