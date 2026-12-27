# Slice 358: a fine-grained token of gitlab.com

Phase: P1. Status: red tests written. Decision: Q769, option A. Rules: R-HO23, R-HO34 (changed), R-HO11. Base: 3a843b5bf.

## 1. The defect

Measured on gitlab.com on 2026-12-27 with a fine-grained personal access token:

| Request | Answer |
| --- | --- |
| `GET /api/v4/namespaces?per_page=1` | 403, `error` = `insufficient_granular_scope` |
| The release list of a public project | 200, with the rate limit of the user |

The token does what Talon needs, but `tln login gitlab` refuses it. This replaces the last paragraph of section 6 of `353j-gitlab.md`.

## 2. Behavior

Only the whole value of the member `error` of a JSON body counts.

| Answer of a GitLab host | At `tln login` | Other request with a token |
| --- | --- | --- |
| 403, `error` = `insufficient_granular_scope` | **Good**: the token is stored, exit 0, the normal lines | Exit 15, text T1 |
| 403, other JSON (also `insufficient_scope`) | Refused, as now | As now |
| 403, not JSON | As now | As now |
| 401, 200, other status | As now | As now |

| Item | Value |
| --- | --- |
| Check request | No change: one `GET <api>/namespaces?per_page=1` |
| Second try | None, also with no token (R-HO11) |
| Request with no token | As now |
| Forgejo and GitHub | No change |
| `HostApi.stop` (limit, web page) | Comes before, as now |
| `.roc-version` hint | As now: a failure of a hint does not stop a command (R-DI8) |
| GitLab's `error_description` | Never in our output |

## 3. Texts (TW24)

| # | Where | Text |
| --- | --- | --- |
| T1 | A request with a token | `gitlab.com refused the token from <source>: it is a fine-grained token with no permission for this request. <next>`. Source and `<next>` as in T5 of 353j |
| T2 | Second line before the prompt (proposal) | `It needs the scope read_api only. A fine-grained token needs no permission for public projects.` |

Source of T2: <https://docs.gitlab.com/auth/tokens/fine_grained_access_tokens_rest/>, read on 2026-12-27. Its section "Publicly accessible endpoints" says that a fine-grained token needs no explicit scope for these endpoints when the target is public. The two API requests that Talon sends with a token are in that list:

| Request | Permission for a private project |
| --- | --- |
| `GET /projects/:id/releases` | `Release: Read` |
| `GET /projects/:id/repository/files/:file_path/raw` | `Repository: Read` |

Private projects are out of scope (353j section 1), so T2 does not name these permissions. Not measured: if the GitLab form lets a person make a fine-grained token with no permission.

## 4. Code (contract)

| Function | Change |
| --- | --- |
| `Login.verdict` | Takes `body : Str` in place of `is_json : Bool` (stub done, old behavior). New result `FineGrained` for the first row of section 2 |
| `Login.no_permission` | New: the failure T1 (stub done: it gives the text of `no_scope`) |
| `LoginFlow`, step 7 | `FineGrained` is good |
| `HostApi.ask!` | `FineGrained` with a token gives `no_permission` |
| `Login.lead` | T2 |

## 5. Tests

| Test | Rules | Checks |
| --- | --- | --- |
| `LoginTest`, verdict rows | R-HO34, R-HO23 | Each row of section 2, and bodies that only look like the word |
| `LoginTest`, `no_permission` | R-HO34, R-HO11 | T1 for a variable and for `hosts.json` |
| `LoginTest`, texts (changed) | R-HO34 | T2 |
| L2 `hosts/gl-login-fine` (new) | R-HO34, R-HO23, R-HO11, R-OUT1 | Login, `--json`, `hosts.json`, one request. Another 403 stays refused |
| L2 `hosts/gl-fine-stops` (new) | R-HO34, R-HO11, R-HO9 | T1 for both sources, one request, no wait file. No token: as now |
| L2 `hosts/gl-login-prompt` (changed `stderr`) | R-HO34 | T2 |

## Questions

None.
