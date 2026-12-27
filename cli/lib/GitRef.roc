import Args
import Fail
import Github
import Host
import JsonDoc
import Net
import Nightlies
import Ref
import Registry
import Scope
import Selector

## The pure decisions of `tln roc install --git`, `tln roc install @<sha>` and `tln roc default --git` (slice 045, CLI 6.6, R-R1 to R-R3, R-R5, R-R7, R-R9 to R-R11, R-SE12, R-DA3): the ref that the user typed, the requests to the host,
## the nightly note and the header line. The command code is `GitInstall` and `GitDefault`. The contract is in the doc comments (tables). Texts that the design does not give are a
## proposal (R-OUT2, TW24): `docs/slices/045-git-install.md`, section "Output". The tests are `tests/unit/GitTest.roc`.
##
## What the user types (R-SL1, R-SL2, R-SL8, R-SL10, R-SL13, R-FL14). `--git` is a flag, the ref is the operand:
##
## | Words | Source |
## | --- | --- |
## | `roc install --git @main` (R-R9) | `roc-lang/roc`, ref `main` (the short form of `tln roc` is `roc-lang/roc`, R-SL2) |
## | `roc install --git Karakatiza666/roc@my-branch` (R-R10) | `Karakatiza666/roc`, ref `my-branch` |
## | `roc install @dd03c09e` (R-R11) | `roc-lang/roc`, ref `dd03c09e` (a sha needs no `--git`: hex only, 7 or more digits, R-SL10) |
## | `roc install Karakatiza666/roc@dd03c09e` | the same with another repo |
## | `roc default --git Karakatiza666/roc@my-branch` (R-R5) | `Karakatiza666/roc`, ref `my-branch` |
## | `roc install --git codeberg:acme/roc@main` (slice 353g, R-HO21) | `acme/roc` of codeberg.org, ref `main` |
## | `roc install --git git.example.org/a/roc@main` (slice 353h, R-HO24) | `a/roc` of git.example.org, ref `main`. Also `sourcehut:~acme/roc@main`, `tangled:acme.example/roc@main` |
##
## The functions that make or read a request (`commit_url`, `archive_url`, `commit_of`) are the one place that selects the form of GitHub or of a Forgejo host. `GitFetch` sends the requests. A host of the kind `Git` has no such request: `GitProgram` and `GitFetch` start the program `git`.
GitRef :: [].{

	## The repo and the ref as the user typed it: a branch, a tag, or a sha (7 to 64 hex digits). The ref text is what `.talon.json` records (R-R1).
	## Slice 353g (R-HO21): `host` is the host of the repo, `Host.github` for a name with no prefix. It is not optional, so no place can ask GitHub for a source of another host by a field that it forgot.
	Source : { host : Host, owner : Str, repo : Str, ref : Str }

	## The operand of `tln roc install` and `tln roc default` as a git source. `bare_sha` is `True` for `roc install` (R-R11: a sha selector needs no `--git`), `False` for `roc default` (R-R5 names `--git`).
	## `Ref.parse(operand, Scope.Roc, git)` reads the operand (R-SL1, R-SL2, R-SL13: with `--git` each selector is a git ref, also `latest`). The result:
	##
	## | Case | Result |
	## | --- | --- |
	## | `--git` and one operand with a git ref (`GitRef` or `GitSha` selector) of the form `owner/repo@ref` or `@ref` | `Ok(Ok(source))` |
	## | no `--git`, `bare_sha`, one operand with a `GitSha` selector (`@dd03c09e`, `owner/repo@dd03c09e`) | `Ok(Ok(source))` |
	## | no `--git`, `bare_sha`, a bad selector of `@sel` or `owner/repo@sel` (`@deadbe`: fewer than 7 hex digits, R-SL12; a channel name keeps `NotGit`, R-CH8) | `Err(Usage)`: the `Ref.parse` failure, before any request |
	## | no `--git`, any other operand (a nightly tag with or without `@`, `@latest`, `@-1`, a prefix, a release version) or no operand or 2 or more | `Ok(Err(NotGit))`: the old command reads it |
	## | `--git`, no operand | `Err(Usage)`: `tln <typed> --git needs one ref: owner/repo@ref or @ref` (`typed` is `Args.typed`: `roc install`, `roc i`, `roc default`) |
	## | `--git`, 2 operands or more | `Err(Usage)`: `tln <typed> --git takes one ref, got <n>` |
	## | `--git`, a failure of `Ref.parse` | that failure |
	## | `--git`, an operand with no selector, a name that is not `owner/repo` | Question Q2, not decided by the design and not tested. The reference gives `Err(Usage)`. |
	read : { args : Args, bare_sha : Bool } -> Try(Try(GitRef.Source, [NotGit]), Fail)
	read = |facts| {
		args = facts.args
		git = args.options.any(|(flag, _)| flag == "--git")
		if git {
			match args.operands {
				[] => Err(Fail.new(Usage, "tln ${args.typed} --git needs one ref: owner/repo@ref or @ref"))
				[one] => match git_source(one) {
					Ok(source) => GitRef.checked(source).map_ok(|good| Ok(good))
					Err(fail) => Err(fail)
				}
				many => Err(Fail.new(Usage, "tln ${args.typed} --git takes one ref, got ${many.len().to_str()}"))
			}
		} else if facts.bare_sha {
			match args.operands {
				[one] => sha_source(one)
				_ => Ok(Err(NotGit))
			}
		} else {
			Ok(Err(NotGit))
		}
	}

	## The host, the owner and the repo of the name of a git source (`Ref.parse` read it), for a tool and for a compiler. Kind `Usage` (exit 2):
	##
	## | Name | Failure |
	## | --- | --- |
	## | It is not `owner/repo` and no name of `Host.source_of` (a short name, a `host/path` with a port) | `--git takes a GitHub repository as owner/repo, not '<name>'` |
	## | A name of another host with a third part (the name of an app of a release) | `--git takes a repository as <prefix>:owner/repo, not '<name>'` (`sourcehut:~user/repo`, `tangled:user.example/repo`) |
	## | A `host/path` of chiselapp.com (`Host.Refused`, Q765-5), and until slice 353j2 each name of the kind `Gitlab` | `--git does not take a repository of <host>` |
	repo_of : Ref -> Try({ host : Host, owner : Str, repo : Str }, Fail)
	repo_of = |parsed| {
		not_repo = Err(Fail.new(Usage, "--git takes a GitHub repository as owner/repo, not '${parsed.name}'"))
		if (parsed.form == Bare) return not_repo
		match Host.of_name(parsed.name) {
			Ok({ host, .. }) if host.kind == Github => match parsed.name.split_first("/") {
				Ok({ before, after }) => Ok({ host, owner: before, repo: after })
				Err(_) => not_repo
			}
			Ok({ host, .. }) if host.kind == Gitlab => Err(Fail.new(Usage, "--git does not take a repository of ${host.host}"))
			Ok({ host, shown: Ok(_), .. }) => Err(Fail.new(Usage, "--git takes a repository as ${on_host(host, path_form(host))}, not '${parsed.name}'"))
			_ => match Host.source_of(parsed.name) {
				Ok(at) => Ok(at)
				Err(Refused(host)) => Err(Fail.new(Usage, "--git does not take a repository of ${host}"))
				Err(NoRepo) => not_repo
			}
		}
	}

	## The failure of an operand with no ref. Kind `Usage`: `'<operand>' has no ref: use <form>`. `github` is the form for a repository of github.com. For a Forgejo host the form is the name: `codeberg:acme/app@ref`, because `owner/repo` is a name of github.com.
	no_ref : { operand : Str, host : Host, owner : Str, repo : Str, github : Str } -> Fail
	no_ref = |facts| {
		form = match facts.host.kind {
			Github => facts.github
			Forgejo | Gitlab | Git => "${on_host(facts.host, Host.path_of(facts))}@ref"
		}
		Fail.new(Usage, "'${facts.operand}' has no ref: use ${form}")
	}

	## R-R1, R-R7: the repo URL that `.talon.json` records, whatever the API base is: `https://<host>/<owner>/<repo>`.
	repo_url : GitRef.Source -> Str
	repo_url = |source| "https://${source.host.host}/${Host.path_of(source)}"

	## `<owner>/<repo>` with the prefix of a host that is not GitHub, as Talon prints it (R-HO1), or `<host>/<path>` (slice 353h).
	repo_text : GitRef.Source -> Str
	repo_text = |source| repo_name(source)

	## `<owner>/<repo>@<ref>`, with the prefix of a host that is not GitHub (R-HO3): `codeberg:acme/roc@main`.
	name_text : GitRef.Source -> Str
	name_text = |source| "${repo_name(source)}@${source.ref}"

	## Slice 353h (R-HO24): the ref of a source on a host of the kind `Git` goes to `git`, so it must have the form of a ref: `git check-ref-format`, and no `-` or `+` at its start. Any other host: no check (the ref goes in a URL). Kind `Usage`: `'<ref>' is not the name of a branch or a tag`.
	checked : GitRef.Source -> Try(GitRef.Source, Fail)
	checked = |source| match source.host.kind {
		Github | Forgejo => Ok(source)
		Gitlab | Git => if (is_ref_name(source.ref)) Ok(source) else Err(Fail.new(Usage, "'${source.ref}' is not the name of a branch or a tag"))
	}

	## The request that fixes a ref to a commit (question Q1: the design says "a branch or tag is fixed to a commit at install time" and does not name the request): `<api>/repos/<owner>/<repo>/commits/<ref>`.
	## `api` is `Net.Settings.api` (`https://api.github.com`, or `TALON_GITHUB_API`: R-EV19), for github.com only.
	## A host of the kind `Git` has no such request (`GitFetch` starts `git`): the URL of the repository.
	## A Forgejo host (R-HO21): `<api of the host>/repos/<owner>/<repo>/commits?sha=<ref>&limit=1&stat=false&verification=false&files=false`. The ref is percent-encoded (`Registry.encode`), so no character of it changes the request.
	commit_url : { api : Str, source : GitRef.Source } -> Str
	commit_url = |facts| match facts.source.host.kind {
		Github => "${repo_api(facts)}/commits/${facts.source.ref}"
		Forgejo => "${repo_api(facts)}/commits?sha=${Registry.encode(facts.source.ref)}&limit=1&stat=false&verification=false&files=false"
		Gitlab | Git => GitRef.repo_url(facts.source)
	}

	## The headers of the commit request to github.com: `Net.headers({ token, etag: Err(None) })` (the request goes to the GitHub API, so it has the token as the release list has it: R-RG3, review Q1; R-DI9 excludes only an archive and `.roc-version`), then
	## `Accept: application/vnd.github.sha` (the answer is the 40 hex digits as text, not the JSON of the commit, which has all the changed files). `token` is that of `HostToken.find!`.
	commit_headers : { token : Try(Str, [None]) } -> List((Str, Str))
	commit_headers = |facts| Net.headers({ token: facts.token, etag: Err(None) }).append(("Accept", "application/vnd.github.sha"))

	## The answer of the commit request. `now` is the real clock (for the reset time of a rate limit). The answer of github.com:
	##
	## | Answer | Result |
	## | --- | --- |
	## | 200, the body is 40 lower case hex digits (a line end at the end is cut) | `Ok(sha)` |
	## | 200, any other body (short, upper case, 41 digits, JSON, empty) | `Err(Network)`: `GitHub gave no commit sha for <owner>/<repo>@<ref> at <url>` |
	## | a rate limit (`Github.rate_limit` gives `Ok`) | `Github.rate_limit_failure` (R-DI13, exit 15) |
	## | 404 or 422, no rate limit | `Err(Usage)`: `no commit <ref> in <owner>/<repo>`. The real API answers 404 for a missing repo and 422 for a ref that does not exist. |
	## | any other status | `Github.status_failure({ url, status })` |
	##
	## The answer of a Forgejo host (R-HO21). A limit and a web page do not come here: `HostApi.commit!` stops at them (R-HO14, R-HO16).
	##
	## | Answer | Result |
	## | --- | --- |
	## | 200, a JSON array, and `sha` of its first item has 40 or 64 lower case hex digits | `Ok(sha)` |
	## | the same, but the typed ref is a whole sha (40 or 64 hex digits) and `sha` is another one (R-SE12) | `Err(Network)`: `<host> gave no commit sha for <name>@<ref> at <url>` |
	## | 200, any other body | the same failure |
	## | 404, 409 (an empty repository) or 422 | `Err(Usage)`: `no commit <ref> in <name>` |
	## | any other status | `Github.answered`: `<host> answered <status> for <url>` |
	commit_of : { source : GitRef.Source, url : Str, now : U64, status : U16, headers : List((Str, Str)), body : Str } -> Try(Str, Fail)
	commit_of = |facts| {
		source = facts.source
		no_sha = |who| Fail.new(Network, "${who} gave no commit sha for ${GitRef.name_text(source)} at ${facts.url}")
		no_commit = Fail.new(Usage, "no commit ${source.ref} in ${repo_name(source)}")
		match source.host.kind {
			Github => match Github.rate_limit({ status: facts.status, headers: facts.headers, now: facts.now }) {
				Ok({ reset }) => Err(Github.rate_limit_failure({ reset: reset }))
				Err(NotLimited) => match facts.status {
					200 => {
						sha = facts.body.trim_end()
						if (is_hex_of(sha, [40])) Ok(sha) else Err(no_sha("GitHub"))
					}
					404 | 422 => Err(no_commit)
					status => Err(Github.status_failure({ url: facts.url, status }))
				}
			}
			Forgejo | Gitlab | Git => match facts.status {
				200 => match first_sha(facts.body) {
					Ok(sha) if is_answer_to(source.ref, sha) => Ok(sha)
					_ => Err(no_sha(source.host.host))
				}
				404 | 409 | 422 => Err(no_commit)
				status => Err(Github.answered({ who: source.host.host, url: facts.url, status }))
			}
		}
	}

	## R-R1: the id of a build of a repository of github.com: `git-` and the first 8 characters of the full sha.
	sha_id : Str -> Str
	sha_id = |sha| "git-${sha8(sha)}"

	## R-R1, R-HO22: the id of a build of a source: `sha_id` for github.com, `git-<prefix>-<first 8 of the sha>` for another host, and `git-<host>-<first 8 of the sha>` for a host with no prefix. So a build of one host never stands for a build of another host.
	build_id : { source : GitRef.Source, sha : Str } -> Str
	build_id = |facts| match facts.source.host.kind {
		Github => GitRef.sha_id(facts.sha)
		Forgejo | Gitlab | Git => "git-${facts.source.host.prefix ?? facts.source.host.host}-${sha8(facts.sha)}"
	}

	## R-R3: the source archive: `<api>/repos/<owner>/<repo>/tarball/<sha>` with the full sha. `<api>` redirects to `codeload.github.com`. A Forgejo host (R-HO21): `<api of the host>/repos/<owner>/<repo>/archive/<sha>.tar.gz`. `api` is as in `commit_url`. A host of the kind `Git` has no URL of an archive (`git archive` makes it): the URL of the repository, for the texts.
	archive_url : { api : Str, source : GitRef.Source, sha : Str } -> Str
	archive_url = |facts| {
		base = repo_api({ api: facts.api, source: facts.source })
		match facts.source.host.kind {
			Github => "${base}/tarball/${facts.sha}"
			Forgejo => "${base}/archive/${facts.sha}.tar.gz"
			Gitlab | Git => GitRef.repo_url(facts.source)
		}
	}

	## R-R2: the note when the commit is the commit of a nightly. The tag of a nightly ends with the first 7 or more digits of its commit, so a nightly is the commit when `sha` starts with the sha of its tag
	## (`Nightlies.parts`). Only a nightly that the host can download counts (`Nightlies.candidates`). The first one in the list wins. The text is the design text:
	## `<first 8 of sha> is <tag>. tln roc install <tag> downloads it.` No such nightly: `Err(None)`.
	nightly_note : { sha : Str, releases : List(Nightlies.Release) } -> Try(Str, [None])
	nightly_note = |facts| match Nightlies.candidates(facts.releases).find_first(|release| is_commit_of(release.id, facts.sha)) {
		Ok(release) => Ok("${sha8(facts.sha)} is ${release.id}. tln roc install ${release.id} downloads it.")
		Err(NotFound) => Err(None)
	}

	## The first line of the design example of R-D4: `Build roc from <owner>/<repo>@<ref> (<first 8 of sha>)`.
	header_line : { source : GitRef.Source, sha : Str } -> Str
	header_line = |facts| "Build roc from ${GitRef.name_text(facts.source)} (${sha8(facts.sha)})"

	## R-D3 (slice 044, question Q4): the target of the LLVM bundle line of the dependency list. The design gives `x86_64-linux-musl`. The others are a proposal (TW24):
	##
	## | Host | Text |
	## | --- | --- |
	## | `LinuxX64`, `LinuxArm64` | `x86_64-linux-musl`, `aarch64-linux-musl` |
	## | `MacosApple`, `MacosX64` | `aarch64-macos`, `x86_64-macos` |
	## | `WindowsX64`, `WindowsArm64` | `x86_64-windows`, `aarch64-windows` |
	llvm_target : Nightlies.Host -> Str
	llvm_target = |host| match host {
		LinuxX64 => "x86_64-linux-musl"
		LinuxArm64 => "aarch64-linux-musl"
		MacosApple => "aarch64-macos"
		MacosX64 => "x86_64-macos"
		WindowsX64 => "x86_64-windows"
		WindowsArm64 => "aarch64-windows"
	}

	## R-DA3: the failure when the download program is `wget` (only `wget` is on `PATH`, or `TALON_DOWNLOADER=wget`): kind `Environment` (exit 18), the message names curl:
	## `tln roc install --git needs curl, but the download program is wget: a source archive has no published hash, and only curl refuses a redirect to http:// (R-DA3)`.
	needs_curl : {} -> Fail
	needs_curl = |_none| Fail.new(Environment, "tln roc install --git needs curl, but the download program is wget: a source archive has no published hash, and only curl refuses a redirect to http:// (R-DA3)")

	## R-DI12: `--offline` and a ref: the commit cannot be found with no request. Kind `Network` (exit 15): `<owner>/<repo>@<ref> needs a request to find its commit, and --offline is set`.
	offline_failure : GitRef.Source -> Fail
	offline_failure = |source| Fail.new(Network, "${GitRef.name_text(source)} needs a request to find its commit, and --offline is set")
}

# The first 8 characters of a sha (R-R1).
sha8 : Str -> Str
sha8 = |sha| Str.from_utf8_lossy(sha.to_utf8().take_first(8))

is_hex : U8 -> Bool
is_hex = |byte| (byte >= '0' and byte <= '9') or (byte >= 'a' and byte <= 'f')

# Lower case hex digits only, with one of the sizes.
is_hex_of : Str, List(U64) -> Bool
is_hex_of = |text, sizes| sizes.contains(text.count_utf8_bytes()) and text.to_utf8().all(is_hex)

# The sizes of a whole sha: SHA-1 and SHA-256.
whole : List(U64)
whole = [40, 64]

# `owner/repo` on a host, as Talon prints it (R-HO1).
on_host : Host, Str -> Str
on_host = |host, repo| Host.name_of({ host, repo, shown: Err(None) })

repo_name : GitRef.Source -> Str
repo_name = |source| on_host(source.host, Host.path_of(source))

# The form of the path of a repository on a host, for a text.
path_form : Host -> Str
path_form = |host| match host.prefix {
	Ok("sourcehut") => "~user/repo"
	Ok("tangled") => "user.example/repo"
	_ => "owner/repo"
}

# R-HO24: the rules of `git check-ref-format` with one level allowed, and no `-` or `+` at the start: `-` is an option of `git`, `+` a forced ref of a refspec.
is_ref_name : Str -> Bool
is_ref_name = |ref| {
	bad_byte = |b| b <= 32 or b == 127 or b == '~' or b == '^' or b == ':' or b == '?' or b == '*' or b == '[' or b == 92
	good_level = |level| !level.is_empty() and !level.starts_with(".") and !level.ends_with(".lock")
	ref.split_on("/").all(good_level) and !ref.to_utf8().any(bad_byte) and !ref.contains("..") and !ref.contains("@{") and !ref.ends_with(".") and ref != "@" and !ref.starts_with("-") and !ref.starts_with("+")
}

# `<api>/repos/<owner>/<repo>`: `api` (the base of the GitHub API of this run) for github.com, the API of the host table for another host.
repo_api : { api : Str, source : GitRef.Source } -> Str
repo_api = |facts| {
	api = match facts.source.host.kind {
		Github => facts.api
		Forgejo | Gitlab | Git => facts.source.host.api
	}
	"${api}/repos/${facts.source.owner}/${facts.source.repo}"
}

# R-HO21: `sha` of the first item of the list of commits of a Forgejo host.
first_sha : Str -> Try(Str, [None])
first_sha = |body| match JsonDoc.parse(body) {
	Ok(Arr([Obj(pairs), ..])) => match pairs.find_first(|(name, _)| name == "sha") {
		Ok((_, Text(sha))) if is_hex_of(sha, whole) => Ok(sha)
		_ => Err(None)
	}
	_ => Err(None)
}

# R-SE12, R-HO21: a typed whole sha must be the answer. A shorter one is not compared: it can be a tag (`20261015`).
is_answer_to : Str, Str -> Bool
is_answer_to = |ref, sha| {
	typed = ref.with_ascii_lowercased()
	!is_hex_of(typed, whole) or typed == sha
}

# R-R2: the tag of a nightly names the start of its commit.
is_commit_of : Str, Str -> Bool
is_commit_of = |tag, sha| match Nightlies.parts(tag) {
	Ok(parts) => sha.starts_with(parts.sha)
	Err(NotNightly) => Bool.False
}

# The owner, the repo and the ref of a parsed operand. A failure is a usage failure (question Q2: no guess).
git_source : Str -> Try(GitRef.Source, Fail)
git_source = |text| {
	parsed = Ref.parse(text, Scope.Roc, Bool.True)?
	at = GitRef.repo_of(parsed)?
	# A nightly tag with no `@` is an id for `tln roc install`, not a git ref (R-R14, Q624).
	match parsed.selector {
		Ok(Nightly(tag)) if text == tag => return Err(Fail.new(Usage, "--git takes owner/repo@ref or @ref; for a nightly use tln roc install ${tag}"))
		_ => {}
	}
	match ref_of(parsed.selector) {
		Ok(ref) => Ok({ host: at.host, owner: at.owner, repo: at.repo, ref })
		Err(NoRef) => Err(GitRef.no_ref({ operand: text, host: at.host, owner: at.owner, repo: at.repo, github: "owner/repo@ref or @ref" }))
	}
}

# R-R11: a sha selector needs no `--git`. A bad selector is a usage failure before any request (R-SL12, Q624 item 1). Any other operand is for the old command.
sha_source : Str -> Try(Try(GitRef.Source, [NotGit]), Fail)
sha_source = |text| {
	parsed = match Ref.parse(text, Scope.Roc, Bool.False) {
		Ok(found) => found
		# A name with no `/` before the `@` is a channel name: `RocInstall` words that failure (R-CH8).
		Err(fail) => return if (is_repo_or_short(text)) Err(fail) else Ok(Err(NotGit))
	}
	match (parsed.selector, GitRef.repo_of(parsed)) {
		(Ok(GitSha(ref)), Ok(at)) => Ok(Ok({ host: at.host, owner: at.owner, repo: at.repo, ref }))
		# `gitlab:acme/roc@dd03c09e` (slice 353j): the text of `--git`, before any request. The old command would read the compiler list of the registry.
		(Ok(GitSha(_)), Err(fail)) if is_repo_or_short(text) => Err(fail)
		_ => Ok(Err(NotGit))
	}
}

# `@sel` (the short form of `roc-lang/roc`) or `owner/repo@sel`.
is_repo_or_short : Str -> Bool
is_repo_or_short = |text| text.starts_with("@") or text.split_first("@").map_ok(|parts| parts.before.contains("/")) ?? Bool.False

ref_of : Try(Selector, [None]) -> Try(Str, [NoRef])
ref_of = |selector| match selector {
	Ok(GitRef(text)) => Ok(text)
	Ok(GitSha(text)) => Ok(text)
	_ => Err(NoRef)
}
