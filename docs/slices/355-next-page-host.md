# 355 The next page of a GitHub list stays on the API base

Phase: P0 (the release list, R-DI2) and P2 (the move of `tln audit`). Status: done (2026-12-26), commit approved by the user. Base: db539f35b. Test agent: this file, the stub `Github.on_base`, the L0 `expect`, 5 L2 cases.

## 1. Scope

Talon sends the GitHub token (R-RG3) with a request of the release list. Some URLs of these requests come from an answer or from a file.

```mermaid
flowchart LR
    A["Link: rel=next<br/>of an answer"] --> C{"on the API base?"}
    B["next line of the<br/>cached meta file"] --> C
    L["Location of a moved<br/>repository (audit)"] --> C
    C -->|"yes"| R["request, with the token"]
    C -->|"no"| S["no request"]
```

| # | Defect (code of db539f35b) | Reproduced by |
| --- | --- | --- |
| 1 | `pages_from!` sends the token to the `next` URL of an answer, with no check | `index/di2-next-other-host` |
| 2 | The same for the `next` of a cached meta file (an edited or damaged file). A 304 gives the same result | `index/di2-next-cached` |
| 3 | The move of `audit_list!` compares with `starts_with(net.api)`: `https://api.github.com.example.org/` passes | `audit/ad18-redirect-lookalike` |

In scope: `cli/lib/Github.roc`. Out of scope: the downloads (`curl`, `wget`), which send no header and no token (R-DA3, R-DI9).

## 2. Other places that send the GitHub token

| Place | URL comes from | Result |
| --- | --- | --- |
| `Github.pages_from!`, page 1 | `net.api` + owner, repo | Safe |
| `Github.pages_from!`, later pages and the move | An answer or a cache file | **The defects above** |
| `Github.tag!` | `net.api` + owner, repo, tag | Safe host |
| `GitInstall.commit!`, `ToolGitFlow` (commit of a ref) | `net.api` + source | Safe host |
| `ToolFlow.default_branch!` | `net.api` + repo name | Safe host |
| `PrivacyGuard` (`repo_url`) | `net.api` + owner, repo | Safe host |
| `PublishFlow.release!` | `net.api` + `GITHUB_REPOSITORY`, `GITHUB_REF` | Safe host |
| `ShareLogin.token_request` | The registry origin of the settings. The token is the OAuth token of R-SH7, sent by design | Not part of this slice |

`Fx.http_get!` follows no redirect: basic-cli 0.28.1 `Http.send!(request, {})` returns the first answer (`max_redirects` is 0 by default). So a 3xx reaches Talon, and the host does not send the token on.

## 3. Proposed rule text

Add to CLI R-DI2 (no new rule id):

> Talon sends a request of the release list only to a URL on the API base: the URL is equal to the base, or starts with the base followed by `/` (a `/` at the end of the base does not count; the compare is byte for byte). This applies to the `next` URL of an answer, to the `next` URL of a cached page and to the `Location` of R-AU2. A `next` URL of an answer that is not on the base stops the command with exit code 15, and nothing is written. A cached page whose `next` URL is not on the base is damaged: it is not cached.

The Q number for Design 9 is not taken: ask for the next free one.

## 4. Behaviour

| Source of the URL | Not on the base | On the base |
| --- | --- | --- |
| `next` of an answer (200) | No request. Exit 15 (`Network`, as the other bad answers of GitHub). Nothing is written (R-DI13) | As today |
| `next` of a cached page, online | The page is not cached: `Fetch` of the URL of that page, with no `If-None-Match`. The 200 writes the files again | As today |
| `next` of a cached page, `--offline` | The page is not cached: page 1 gives `Missing` (question Q355-1) | As today |
| `Location` of a moved repository | No request. `status_failure`: `GitHub answered 301 for <url>`, exit 15 | As today |

The damaged cache today: `cached_page!` gives `Missing` for a page with no `meta` or no body, and `parse_meta` ignores a line that it does not know. No warning. The proposal uses the same treatment.

The API base: `Net.from_env` takes `TALON_GITHUB_API` as it is. The doc of `Settings` says "no `/` at the end", but no code makes it so. It can also have a path (`http://127.0.0.1:41234/api`). With the hook there is no token (R-EV19), but the check of the URL applies in the same way.

## 5. Output (TW24 proposal)

| Case | Text |
| --- | --- |
| `next` of an answer not on the base | `tln: error[network]: GitHub gave a next page outside <base> (host <host>) for <url>` |

`<base>` is `net.api`. `<host>` is the host (and port) of the `next` URL, with no name before `@`, no path and no query. `<url>` is the URL of the request whose answer had the link. The text has no token.

No new text for the cache (silent) and for the move (the text of today).

## 6. Tests

| Layer | Case | Checks | Now | Rules |
| --- | --- | --- | --- | --- |
| L0 | `tests/unit/GithubTest.roc`, the last `expect` (run by `tests/unit/l0-2.roc`) | `Github.on_base`: base, path, trailing `/`, foreign host, look-alike host, `@`, port, `http`, path prefix, relative, empty | Red (stub crash `todo: slice 355`) | R-DI2, R-RG3 |
| L2 | `index/di2-next-other-host` | Answer: foreign host and look-alike host with a token, foreign host with no token. One request each, exit 15, nothing written | Red (the second request has `Authorization`) | R-DI2, R-RG3, R-DI13 |
| L2 | `index/di2-next-cached` | Cache: a young page with a foreign `next`, an old page with an ETag and a look-alike `next`. One unconditional request to the list URL, the files are written again | Red (both hosts get a request with `Authorization`) | R-DI2, R-RG3 |
| L2 | `index/di2-next-cached-offline` | `--offline`, page 1 with a foreign `next`: `missing` | Red (`cached`). Depends on Q355-1 | R-DI2, R-DI12 |
| L2 | `audit/ad18-redirect-lookalike` | 301 to the look-alike host with `GITHUB_TOKEN`: no request, the status failure | Red (the request goes there with the token) | R-CM14, R-DI2, R-RG3 |
| L2 | `channels/ch12-add-next-host` | Q355-2: `tln roc channel add` (page 1 only) with a foreign `next`: exit 15, the text of section 5, one request, nothing written | Red (exit 0, the channel and the cache page are written) | R-CH12, R-DI2, R-RG3, R-DI13 |
| L2 | `index/di2-next-on-base` | 2 pages on `api.github.com` with a token. 2 pages with `TALON_GITHUB_API` that ends with `/` | **Guard**, green | R-DI2, R-RG3, R-EV19 |

Guards that are in the repo already: `index/di-list-flow` (`acme/two`: good next page with a token; `acme/offlinec`: cached `next` offline), `audit/ad10-redirect-host` (move to another host), `audit/ad1-direct` (move on the base).

"No request with `Authorization` goes to another host": each L2 case compares `calls.log` line for line, and the log has each request with its headers. The other hosts have answers in `fx/http/`, so a follow also changes the output.

## 7. Questions (answered 2026-12-26: the user approved the tests; each proposal applies. Q355-2 gets one more case)

| # | Question | Proposal |
| --- | --- | --- |
| Q355-1 | `--offline` and a damaged page: not cached (page 1: no index, exit 15 in most commands. A later page: the list ends before it, with no warning, as a missing page today), or keep the body and only drop the `next`? | Not cached: one treatment, online and offline. The case `di2-next-cached-offline` fixes page 1 |
| Q355-2 | `tln channels add` reads page 1 only (`pages: 1`) and does not follow `next`. Does a foreign `next` of its answer also stop it? | Yes: the answer is bad, and the meta file then gets no such line. Test: `channels/ch12-add-next-host`. |
| Q355-3 | A damaged page: a warning, as for a registry copy that does not decode (Design Q392)? | No: the GitHub page cache gives no warning today |

## 8. Disputes (from the code agent)

## 9. Verify results

Code step, 2026-12-26. Compiler 0.1.0, `OPT=dev`. All network is fake.

| Run | Result |
| --- | --- |
| `scripts/test.sh check fmt l0` | pass. `WARN`: l0 20.1 s, budget 10 s (other agents used the computer) |
| `tests/commands/run.sh index/ audit/ channels/` | 116 passed, 0 failed |
| `scripts/test.sh l2` | pass, 1315 passed, 0 failed. `WARN`: 113.5 s, budget 30 s |
| `scripts/test.sh l3` | pass, 156 passed, 0 failed, 29 skipped |

No test file changed in this step. No dispute.

Revert checks (a copy below `.tmp/`, L2 `index/ audit/ channels/`; L0 `tests/unit/l0-2.roc` for 1 and 5):

| # | Mutant | Cases that fail |
| --- | --- | --- |
| 1 | `on_base` is a plain `starts_with` | L0 (1 expect), `audit/ad18-redirect-lookalike`, `index/di2-next-cached`, `index/di2-next-other-host` |
| 2 | No check of the cached `next` | `index/di2-next-cached`, `index/di2-next-cached-offline` |
| 3 | No check of the `next` of an answer | `index/di2-next-other-host`, `channels/ch12-add-next-host` |
| 4 | No check when `limit` stops the paging | `channels/ch12-add-next-host` |
| 5 | A `/` at the end of the base is not handled | L0 (1 expect), `index/di2-next-on-base` |

Note for the review: a `next` URL with no `://` (a relative URL) is not on the base. Its text has an empty host: `(host )`.
