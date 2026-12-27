# 360 The page "Publish"

Status: text, contract and tests approved, 2026-12-27 (Q772). Built, all checks pass with slice 353l. Base: 8fad0402f. Site only: no change in `cli/`, no new dependency.
Test agent: this file, `site/PublishChecks.roc`, the e2e section `publish`, 2 stubs (section 6).

The user request (2026-12-27): a page "Publish" that tells, for each package host, what a release needs. In the header, "GitHub" goes to the README and "Publish" replaces "Guide". "About" refers to "Publish".

## 1. Rules

| Id | Rule |
| --- | --- |
| S-126 | `/publish` is a page with the title "Publish", its own description and the canonical URL `/publish`. The server sends the full text. It asks for no data. It has one section for each kind of host: `#github`, `#codeberg` (with git.pub.solar and Codefloe), `#gitlab`, `#sourcehut`, `#other`. A table compares the hosts. Each prefix of `Host.table` is on the page |
| S-127 | The header link "Publish" goes to `/publish`. It replaces "Guide". "GitHub" goes to `https://github.com/roc-talon/talon#readme`. This applies to each page and each width. At 360 px each link is fully in the window |
| S-128 | In the footer "Publish" replaces "Guide" too, and goes to `/publish` (user, 2026-12-27; before, "Guide" stayed) |
| S-129 | `/about` keeps its text. Its section `#publish` links to `/publish` for the releases that each host needs |
| S-130 | `sitemap.xml` has `/publish` after `/about`. `llms.txt` links to it |
| S-131 | At 360 px and at 1280 px, light and dark, the page does not scroll to the side. The table and the command blocks scroll in their own box, and the box takes the keyboard focus. No axe finding |
| S-132 | The home page link "How publishing works" goes to `/publish`. A search with no result says "Is it your package? See how to publish it.", and "See how to publish it" links to `/publish` |

## 2. The page: `site/routes/publish/Page.boink`

The text is a proposal for the review (TW24). The file below was built and tested as a prototype.

```html
<script lang="roc">
code : Str
code = "font-mono text-base wrap-anywhere"

block : Str
block = "focus-ring mt-2 overflow-x-auto bg-sheet px-5 py-3 font-mono text-sm lg:text-base"

cell : Str
cell = "border-t border-rule py-3 pr-5 align-top"
</script>

<main id="main" class="mx-auto w-full max-w-3xl px-4 sm:px-8 py-14 sm:py-20">
	<boink:title>Publish</boink:title>
	<h1 class="font-title text-5xl font-bold tracking-tight">Publish</h1>
	<p class="mt-4 text-lg">Talon installs Roc packages, platforms and apps from the releases of your own repository. You need a bundle, a version tag and a release. You do not need a Talon account.</p>
	<section aria-labelledby="steps" class="mt-12">
		<h2 id="steps" class="scroll-mt-6 font-title text-3xl font-bold">The short path</h2>
		<ol class="mt-4 grid grid-cols-1 list-decimal gap-3 pl-6 text-lg marker:font-semibold">
			<li>Run <code class={code}>roc bundle main.roc</code>. It writes a file named <code class={code}>&lt;hash&gt;.tar.zst</code>. The hash comes from the content.</li>
			<li>Tag the commit with a version: <code class={code}>1.2.0</code> or <code class={code}>v1.2.0</code>. A pre-release is <code class={code}>1.2.0-rc1</code>. Keep one style: Talon reads <code class={code}>1.2.0</code> and <code class={code}>v1.2.0</code> as two separate lines of releases.</li>
			<li>Add the file to a release in a public repository. The steps for your host are below.</li>
			<li>Test it in a Roc project with the exact version: <code class={code}>tln add you/your-package@1.2.0</code>. On other hosts than GitHub, the name has a prefix. With no version, <code class={code}>tln</code> skips releases that are less than 2 days old.</li>
		</ol>
	</section>
	<section aria-labelledby="files" class="mt-12">
		<h2 id="files" class="scroll-mt-6 font-title text-3xl font-bold">Rules for the file</h2>
		<ul class="mt-4 grid grid-cols-1 list-disc gap-3 pl-6 text-lg">
			<li><strong>Do not replace or delete a released file.</strong> The apps of your users hold its link and its hash. Release a new version instead.</li>
			<li><strong>Keep the hash in the name.</strong> You can only put a prefix before it: <code class={code}>engine-&lt;hash&gt;.tar.zst</code>. End the prefix with <code class={code}>-</code>, and put no version in it.</li>
			<li><strong>More than one package in a repository:</strong> give each file its own prefix. They can share one release. Users add <code class={code}>engine-&lt;hash&gt;.tar.zst</code> with <code class={code}>tln add you/your-package/engine</code>. Only one package in a release can have no prefix.</li>
			<li><strong>An app is a tool.</strong> Bundle it in the same way. Users install it with <code class={code}>tln tool install you/your-app</code>, and Talon builds it on their computer. If the release also has a package, give the app a prefix.</li>
			<li><strong>Description, tags, licence and docs link:</strong> put them in a <a class="link" href="https://github.com/roc-talon/talon/blob/main/docs/package-metadata.md"><code class={code}>package.toml</code></a> and bundle it too: <code class={code}>roc bundle main.roc package.toml</code>. This site shows them.</li>
		</ul>
	</section>
	<section aria-labelledby="hosts" class="mt-12">
		<h2 id="hosts" class="scroll-mt-6 font-title text-3xl font-bold">What each host needs</h2>
		<div class="focus-ring mt-4 overflow-x-auto" tabindex="0" role="region" aria-label="Table of the hosts">
			<table class="w-full min-w-2xl text-left">
				<thead><tr><th scope="col" class="py-3 pr-5">Host</th><th scope="col" class="py-3 pr-5">Name</th><th scope="col" class="py-3 pr-5">Talon accepts</th><th scope="col" class="py-3 pr-5">On this site</th><th scope="col" class="py-3">Tools</th></tr></thead>
				<tbody>
					<tr><th scope="row" class={cell}><a class="link" href="#github">GitHub</a></th><td class={cell}><code class="font-mono text-sm">you/repo</code></td><td class={cell}>A release with the file attached</td><td class={cell}>Yes</td><td class={cell}>Built from source, or prebuilt for a project</td></tr>
					<tr><th scope="row" class={cell}><a class="link" href="#codeberg">Codeberg, git.pub.solar, Codefloe</a></th><td class={cell}><code class="font-mono text-sm">codeberg:you/repo</code><br /><code class="font-mono text-sm">pubsolar:you/repo</code><br /><code class="font-mono text-sm">codefloe:you/repo</code></td><td class={cell}>A release with the file attached</td><td class={cell}>No</td><td class={cell}>Built from source</td></tr>
					<tr><th scope="row" class={cell}><a class="link" href="#gitlab">GitLab</a></th><td class={cell}><code class="font-mono text-sm">gitlab:group/project</code></td><td class={cell}>A release with a link to a file in the package registry of the project</td><td class={cell}>No</td><td class={cell}>Built from source</td></tr>
					<tr><th scope="row" class={cell}><a class="link" href="#sourcehut">SourceHut</a> (new)</th><td class={cell}><code class="font-mono text-sm">sourcehut:~you/repo</code></td><td class={cell}>An annotated tag that names the file, with the file attached</td><td class={cell}>No</td><td class={cell}>Built from source</td></tr>
					<tr><th scope="row" class={cell}><a class="link" href="#other">Tangled, other git servers</a></th><td class={cell}><code class="font-mono text-sm">tangled:you.example/repo</code><br /><code class="font-mono text-sm">git.example.org/you/repo</code></td><td class={cell}>No releases</td><td class={cell}>No</td><td class={cell}>Built from source with <code class="font-mono text-sm">--git</code></td></tr>
				</tbody>
			</table>
		</div>
		<p class="mt-4 text-lg">Only packages on GitHub are in the Talon registry, so only they are in the search of this site. <code class={code}>tln</code> reads the other hosts directly. For those packages, users type the full name, you cannot yank a release, and there are no shared compatibility results.</p>
	</section>
	<section id="github" aria-labelledby="github-title" class="mt-12 scroll-mt-6">
		<h2 id="github-title" class="font-title text-3xl font-bold">GitHub</h2>
		<ol class="mt-4 grid grid-cols-1 list-decimal gap-3 pl-6 text-lg marker:font-semibold">
			<li>Make a release for the tag and attach the file. The <a class="link" href="https://github.com/roc-lang/release-package">release-package</a> action can do it in GitHub Actions.</li>
			<li>Publish the release. Talon skips drafts, and releases that are marked as a pre-release. For <code class={code}>1.2.0-rc1</code>, leave that mark off: the version says it already.</li>
			<li>Run <code class={code}>tln add you/your-package@1.2.0</code> one time. This puts your package in the registry. Talon finds your later releases by itself, usually within an hour or two.</li>
		</ol>
		<ul class="mt-6 grid grid-cols-1 list-disc gap-3 pl-6 text-lg">
			<li><code class={code}>tln publish</code> in your release workflow registers a release at once. Run it after the release is public, in a job with <code class={code}>permissions: id-token: write</code>. It is optional.</li>
			<li><code class={code}>tln yank 1.2.0</code> withdraws a bad release: Talon stops offering it, and apps that use it keep working. Run it in a workflow that you start by hand (<code class={code}>workflow_dispatch</code>).</li>
			<li>The registry takes files of up to 256 MiB.</li>
			<li>A release of an app can also have prebuilt binaries, named <code class={code}>&lt;hash&gt;-x64musl</code>, <code class={code}>&lt;hash&gt;-arm64mac</code> and so on, with a GitHub attestation. <code class={code}>tln install --tool</code> can use them. <code class={code}>tln tool install</code> always builds from source.</li>
		</ul>
	</section>
	<section id="codeberg" aria-labelledby="codeberg-title" class="mt-12 scroll-mt-6">
		<h2 id="codeberg-title" class="font-title text-3xl font-bold">Codeberg, git.pub.solar and Codefloe</h2>
		<ol class="mt-4 grid grid-cols-1 list-decimal gap-3 pl-6 text-lg marker:font-semibold">
			<li>Make a release for the tag on the page of your repository, and upload the file to it. A link to a file in another place does not count.</li>
			<li>Publish the release. Do not leave it as a draft, and do not mark it as a pre-release.</li>
			<li>Users add it with <code class={code}>tln add codeberg:you/your-package</code>. The prefix is <code class={code}>pubsolar:</code> for git.pub.solar and <code class={code}>codefloe:</code> for codefloe.com.</li>
		</ol>
	</section>
	<section id="gitlab" aria-labelledby="gitlab-title" class="mt-12 scroll-mt-6">
		<h2 id="gitlab-title" class="font-title text-3xl font-bold">GitLab</h2>
		<p class="mt-2 text-lg">A GitLab release has links, not files. Talon accepts a link to a file in the package registry of the same project, on gitlab.com.</p>
		<ol class="mt-4 grid grid-cols-1 list-decimal gap-3 pl-6 text-lg marker:font-semibold">
			<li>Keep the package registry of the project public.</li>
			<li>
				In a CI job for the tag, upload the file. <code class={code}>FILE</code> is its name, <code class={code}>&lt;hash&gt;.tar.zst</code>:
				<pre class={block} tabindex="0"><code>{"curl --fail --header \"JOB-TOKEN: $CI_JOB_TOKEN\" --upload-file \"$FILE\" \\\n  \"$CI_API_V4_URL/projects/$CI_PROJECT_ID/packages/generic/bundle/$CI_COMMIT_TAG/$FILE\""}</code></pre>
			</li>
			<li>Make a release for the tag with a link to the file: <code class={code}>name</code> is <code class={code}>$FILE</code>, <code class={code}>url</code> is the upload address, and <code class={code}>direct_asset_path</code> is <code class={code}>/$FILE</code>, with no other <code class={code}>/</code>.</li>
			<li>Users add it with <code class={code}>tln add gitlab:group/project</code>. Write all subgroups: <code class={code}>gitlab:group/sub/project</code>. One package of several is <code class={code}>gitlab:group/project/-/engine</code>.</li>
		</ol>
		<p class="mt-4 text-lg">Do not link a job artifact: GitLab deletes artifacts after some time. Talon also skips a release with a date in the future.</p>
	</section>
	<section id="sourcehut" aria-labelledby="sourcehut-title" class="mt-12 scroll-mt-6">
		<h2 id="sourcehut-title" class="font-title text-3xl font-bold">SourceHut</h2>
		<p class="mt-2 text-lg">SourceHut support is new, and we have not tested it on the live site. If something does not work, <a class="link" href="https://github.com/roc-talon/talon/issues">open an issue</a>.</p>
		<ol class="mt-4 grid grid-cols-1 list-decimal gap-3 pl-6 text-lg marker:font-semibold">
			<li>
				Make an annotated tag. Put the file name on its own line in the tag message, because Talon finds the file there:
				<pre class={block} tabindex="0"><code>{"git tag -a 1.2.0 -m \"your-package 1.2.0\" -m \"<hash>.tar.zst\"\ngit push origin 1.2.0"}</code></pre>
			</li>
			<li>
				Attach the file to the tag immediately. Use the form on the page of the tag, or <code class={code}>hut</code>:
				<pre class={block} tabindex="0"><code>{"hut git artifact upload <hash>.tar.zst --rev 1.2.0"}</code></pre>
			</li>
			<li>Users add it with <code class={code}>tln add sourcehut:~you/your-package</code>. The <code class={code}>~</code> is part of the name.</li>
		</ol>
		<ul class="mt-6 grid grid-cols-1 list-disc gap-3 pl-6 text-lg">
			<li>A tag with no message does not work: SourceHut does not serve its files.</li>
			<li>Talon sees only the 20 newest tags of the repository.</li>
			<li>Do not move a tag and do not rename the repository. The links of your users stop working.</li>
		</ul>
	</section>
	<section id="other" aria-labelledby="other-title" class="mt-12 scroll-mt-6">
		<h2 id="other-title" class="font-title text-3xl font-bold">Tangled and other git servers</h2>
		<p class="mt-2 text-lg">Talon does not read releases from Tangled or from other servers, also not from your own Forgejo or GitLab server. Users can install an app from its source, with the program <code class={code}>git</code>:</p>
		<pre class={block} tabindex="0"><code>{"tln tool install --git tangled:you.example/your-app@main\ntln tool install --git git.example.org/you/your-app@main"}</code></pre>
		<p class="mt-4 text-lg">For a package, users can put the full link of a release file in the header of their app. Talon downloads it, but does not find newer versions.</p>
	</section>
	<p class="mt-12 text-lg text-muted">More in the <a class="link" href="https://github.com/roc-talon/talon#readme">guide</a>. To report a problem, <a class="link" href="https://github.com/roc-talon/talon/issues">open an issue</a>.</p>
</main>
```

`Head.publish_text`: "How to publish a Roc package, platform or app so that Talon can install it: the steps for GitHub, Codeberg, GitLab, SourceHut and other git hosts."

The line in `llms.txt`, after "About": `- [Publish](<site>/publish): what a release needs on each host: GitHub, Codeberg, GitLab, SourceHut and other git hosts.`

The new paragraph of `/about`, at the end of the text of the section `#publish`: "Your package can also be on Codeberg, GitLab or SourceHut. [Publish](/publish) says what releases Talon accepts on each host."

## 3. Sources of the facts

| Fact | Source |
| --- | --- |
| `<hash>.tar.zst`; a prefix ends with a character that is not base58; one bare file for each release | R-DI4, `cli/lib/Index.roc` |
| One `X.Y.Z` in the tag; `v1.2.0` and `1.2.0` are two groups; no version in a prefix | R-DI5 |
| Drafts and marked pre-releases are skipped; `-rc1` only on request | R-DI3 |
| Do not replace a file | R-PU19, R-DI15 |
| `owner/repo/engine`; `gitlab:group/project/-/engine` | R-ID3, R-DI6, R-HO30 |
| 2 days with no version named | R-C7 (`min-release-age`) |
| Public repositories only | R-PU31 |
| `package.toml` | `docs/package-metadata.md`, R-MD1, R-MD2. Checked here: `roc bundle main.roc package.toml` puts both in the archive |
| Only GitHub is in the registry; other hosts are read directly | R-PU40, R-HO3, R-HO4 |
| `tln add` registers; later releases in 1 or 2 hours | R-AD35, R-PU22, text of `/about` |
| `tln publish`, `id-token: write`, after the release is public | R-PU16, R-AP27, R-PUB1, R-PUB2 |
| `tln yank` in `workflow_dispatch` | R-CM21 |
| 256 MiB | R-PU38 row 2 |
| Prebuilt binaries only for project tools of GitHub, with an attestation | R-PT17, R-PT20, R-T22 |
| Forgejo: an uploaded file, not a link | R-HO5 |
| GitLab: public package registry, upload, `direct_asset_path`, no artifact, no future release | R-HO31 to R-HO33, README "For package authors on gitlab.com" |
| SourceHut | `docs/slices/353l-sourcehut-releases.md`, sections 1 and 5. Not tested on the live site |
| Tangled and other servers: `--git` only; a full URL in a header works | R-HO24, R-DI11 |

The words of the web forms of Codeberg and SourceHut are not confirmed in the repository, so the page does not quote them.

## 4. Layout notes for the code agent

Only existing colours, components and semantic classes are used. The prototype passed at 360 px and 1280 px with these changes:

| File | Change |
| --- | --- |
| `site/routes/Layout.boink`, home | The row: `gap-1 sm:gap-6` in place of `gap-6`. The `nav`: `-mr-3 flex sm:mr-0`. With the present classes, "GitHub" ends at 375 px in a window of 360 px |
| `site/routes/Layout.boink`, other pages | "Publish" before "GitHub", with no `hidden`: this row is also the menu of a small screen |
| `site/routes/publish/Page.boink` | Lists need `grid-cols-1`. With `grid` only, a long command makes the page 811 px wide |
| `site/server.roc` | A branch `Publish` in `page!`. `render` gives each `NoPart` page the head of `/about` today: it must tell the two pages apart |
| `site/Head.roc` | The sitemap has 3 fixed URLs now: cut the packages at `sitemap_max - 3` |

The header does not mark the current page today. This slice does not add that.
| `site/routes/Page.boink` | Only the address of "How publishing works" changes (S-132) |
| `site/routes/search/Page.boink` | The last line of the empty search: `Is it your package? <a href="/publish" class="link">See how to publish it</a>.` (S-132) |

## 5. Tests

| Test | Checks | Rules |
| --- | --- | --- |
| `site/PublishChecks.roc` (in `checks.roc`) | The text of the page against `cli/lib/Host.roc` and `README.md`; the head, the sitemap, `llms.txt` | S-126, S-130 |
| `e2e.mjs`, section `publish` | The server answer, header, footer, `/about`, client navigation, direct anchors, keyboard, JavaScript off, 2 widths, 2 themes, the links of the home page and of the empty search | S-126 to S-132 |
| `e2e.mjs`, section `register` | The home link goes to `/publish` | S-132 |
| `e2e.mjs`, section `about` | No link goes to `/about#publish` now. To keep the check of a link to a section of another page, the test gives the About link that address | S-132 |
| `e2e.mjs`, lists of `hydrate` and `axe`; `shots.mjs` | `/publish` added | S-126, S-131 |

**One check stays red until slice 353l is in the branch.** The page says `tln add sourcehut:~...`, and the check needs a kind other than `Git` for `sourcehut` in `Host.table`. Merge 353l first, then close this slice.

| Run | Present code with the stubs | Prototype of sections 2 and 4 |
| --- | --- | --- |
| `roc test checks.roc` | 13 failed, 471 passed, 0 compiler errors | 1 failed (the SourceHut check above), 483 passed |
| e2e `publish` | 53 failed, 24 passed | 77 passed |
| e2e `about` | 1 failed (S-132), 15 passed | 16 passed |
| e2e `register` | 1 failed (S-132), 12 passed | 13 passed |
| e2e `about_text`, `http` | all pass | all pass |
| e2e `axe` | 2 failed on `/publish` (the stub has no `h1`), 14 passed | all pass |

The checks that pass now are guards: the footer, the skip link, the place of the links in the window, the redirect of `/publish/`. The runs used a local copy of the catalogue and no registry.

## 6. Stubs

| Stub | Why |
| --- | --- |
| `site/routes/publish/Page.boink`: an empty `<main>` | The checks import the file |
| `Head.publish_text = ""` | The checks must compile |

The code agent replaces both.

## 7. Decisions (Q772, 2026-12-27)

All the recommendations are accepted.

| Id | Question | Decision |
| --- | --- | --- |
| 360-1 | The link of a search with no result | "Is it your package? See how to publish it.", to `/publish` (S-132) |
| 360-2 | The home page link "How publishing works" | To `/publish` (S-132) |
| 360-3 | The time of the deploy. `tln` 0.0.8 does not know `codeberg:`, `gitlab:` and `sourcehut:` | With the release that has these hosts, not before it |
| 360-4 | `/about` says "one package or platform file and one app file" for each release. That is true only for files with no prefix | No change. `/publish` has the full rule |
| 360-5 | `roc bundle` fails when the folder of `--output-dir` does not exist | Done: `mkdir -p dist` in `docs/package-metadata.md` |

## Verify results

2026-12-27, on 8bd69159e plus this slice. No request left the machine: the fake registries ran with a preload that answers from a saved registry dump of 2026-12-19.

| Step | Result |
| --- | --- |
| `build.sh all`, `OPT=size` | pass, 0 errors, 0 warnings |
| `tests/unit/w0.roc` | pass |
| `checks.roc` | 484 passed, on 8fad0402f (with slice 353l). Before it: 483 passed, 1 failed, the SourceHut check of section 5 |
| `roc fmt --check` of `Head.roc`, `server.roc` | pass |
| e2e `http`, `hydrate`, `about`, `publish`, `register`, `about_text` | 203 passed |
| e2e `seamless`, `typing`, `module_text`, `stale`, `loading`, `trouble`, `scroll`, `keyboard`, `copy`, `plain` | 71 passed |
| e2e `new_version`, `axe` | 46 passed |
| e2e `app_bare`, `repo_text` (with `http`, `hydrate` again) | 129 passed |
| e2e `readme`, `readme_later`, `readme_marker` | 79, 36 and 11 passed |
| e2e `compat_cache` | 10 passed |
| Screenshots of `/publish`, `/`, `/about`, empty search: 360 px and 1280 px, light and dark | No side scroll, the header does not wrap |

One change from section 2: `whitespace-nowrap` on the head cell "On this site" and on `--git` in the table. Without it, the first took 3 lines and the second broke after its first hyphen. The text is the same. After this change: `checks.roc`, `http`, `hydrate`, `about`, `publish`, `register`, `about_text` and `axe` again.

| Mutant | Result |
| --- | --- |
| `/publish` gets the head of `/about` | Dies: 2 checks of `publish` |
| The header has no "Publish" | Dies: 17 checks of `publish` |
| The section `#gitlab` has another id | Dies: 3 more checks in `checks.roc`, 2 checks of `publish` |
