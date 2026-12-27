import Fail
import Fx

## R-RG9 (Design Q601): the one place of the first-request fall back of the built-in default registry to `direct`.
## Each first registry request of a run (the short-name read, the full-name read, the closure query, the compiler list) calls `decide!` on its failure.
Fallback :: [].{

	## What a run that fell back is: the registry URL and the cause, for the note `registry-direct`.
	Fell : { registry : Str, cause : Str }

	## The failure of a first registry request. `Fail.fallback` is `Ok` only for the built-in default and a failure that is a no answer or a 5xx (`Registry.no_answer`, `Registry.refuse`).
	## Then: the warning on stderr (also with `--quiet`, R-FL4) and `Ok(Fell)`: the run goes on in `direct`. Else `Err(fail)`: the failure stops the command (exit 15).
	## The text of the warning is a proposal (CLI 3, R-OUT2).
	## Slice 357 (R-RG9 row 4, R-FL9, R-DT4): `log` is the N of `log:N` (`--snapshot` or `[resolution] snapshot`). `direct` has no log, so with `Ok` there is no fall back: the failure stops the command. Each caller must give it.
	decide! : Fx, Fail, { origin : Str, log : Try(U64, [None]) } => Try(Fallback.Fell, Fail)
	decide! = |fx, fail, asked| match fail.fallback {
		Ok(cause) if asked.log.is_err() => {
			fx.err!("warning: the default registry ${asked.origin} does not answer (${cause}): this run uses GitHub (direct)\n")
			Ok({ registry: asked.origin, cause })
		}
		_ => Err(fail)
	}
}
