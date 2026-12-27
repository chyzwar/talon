import core.Codec
import core.Http
import core.Io
import core.Loaded
import core.Remote
import core.Stored
import core.Writer
import Api

## The requests of the browser to the routes under `/api/`.
Load :: [].{

	problem : Http.Error -> Api.Problem
	problem = |e| match e {
		HttpErr(Status(res)) => if (res.status == 404) Absent else Broken
		HttpErr(Network(_)) => Offline
		HttpErr(Timeout) => Offline
		_ => Broken
	}

	## S-115: the time (ms) of the last automatic load of this tab.
	last_load : Stored(I64)
	last_load = Stored.session("talon.reload", Codec.json({}))

	## S-115: at most one automatic load in 60 s. A time later than now: the clock went back.
	may_reload : Try(I64, [None]), I64 -> Bool
	may_reload = |last, now| match last {
		Err(None) => Bool.True
		Ok(at) => at > now or now - at >= 60_000
	}

	## S-114, S-115: two answers did not decode. `NewVersion`: the layout loads the page again. The time is stored before that.
	unreadable! : Io(s) => Try(Api.Problem, [Canceled])
	unreadable! = |io| {
		now = io.now!()
		last = match io.load!(Load.last_load) {
			Ok(at) => Ok(at)
			Err(Missing) | Err(Invalid(_)) => Err(None)
			Err(Canceled) => return Err(Canceled)
			Err(Failed(_)) => return Ok(Outdated)
		}
		if !Load.may_reload(last, now) {
			return Ok(Outdated)
		}
		match io.store!(Load.last_load, now) {
			Ok(_) => Ok(NewVersion)
			Err(Canceled) => Err(Canceled)
			Err(_) => Ok(Outdated)
		}
	}

	## S-113: an answer that does not decode is asked for again, past the browser cache.
	ask! : Str, Io(s) => Try(Try(a, Api.Problem), [Canceled]) where [a.Json.Encodable(err), a.Json.Parseable([InvalidJson(Str)])]
	ask! = |path, io| match Http.get(path).send!(io, Http.as_json({})) {
		Ok(v) => Ok(Ok(v))
		Err(Canceled) => Err(Canceled)
		Err(HttpErr(Decode(_))) => match Http.get(path).web({ cache: Reload }).send!(io, Http.as_json({})) {
			Ok(v) => Ok(Ok(v))
			Err(Canceled) => Err(Canceled)
			Err(HttpErr(Decode(_))) => Ok(Err(Load.unreadable!(io)?))
			Err(e) => Ok(Err(Load.problem(e)))
		}
		Err(e) => Ok(Err(Load.problem(e)))
	}

	## The state of a load for the page. A load that its page canceled (S-123) is `Loading`: the page starts it again when it comes back.
	state : Loaded(Str, a, Api.Problem), Str -> Remote(a, Api.Problem)
	state = |cache, key| match cache.at(key) {
		Failed(Canceled) => Loading
		other => other
	}

	## The page must start the load. A problem stays until the user asks again.
	pending : Loaded(Str, a, Api.Problem), Str -> Bool
	pending = |cache, key| match Load.state(cache, key) {
		Ready(_) | Failed(_) => Bool.False
		_ => Bool.True
	}

	## The cache with a problem that the server gave.
	failed : Loaded(Str, a, Api.Problem), Str, Api.Problem, I64 -> Loaded(Str, a, Api.Problem)
	failed = |cache, key, e, at| {
		c = cache.started(key, at)
		c.finished(key, c.last_run(), Err(e), at)
	}

	## The task of an effect that only writes a value.
	put! : a, Writer(a) => Try({}, [Canceled])
	put! = |v, w| {
		w.write!(|_| v)
		Ok({})
	}

	flat : Try(Try(a, Api.Problem), [Canceled]) -> Try(a, Api.Problem)
	flat = |answer| match answer {
		Ok(r) => r
		Err(Canceled) => Err(Canceled)
	}

	home! : Str, Io({}), Writer(Loaded(Str, Api.Home, Api.Problem)) => Try({}, [Canceled])
	home! = |key, io, w| (Writer.load(Ok(key), |_, i| Load.flat(Load.ask!("/api/home", i))))(io, w)

	found! : Str, Io({}), Writer(Loaded(Str, Api.Found, Api.Problem)) => Try({}, [Canceled])
	found! = |key, io, w| (Writer.load(Ok(key), |_, i| Load.flat(Load.ask!("/api/search${if (key == "?") "" else key}", i))))(io, w)

	pkg! : Str, Io({}), Writer(Loaded(Str, Api.Pkg, Api.Problem)) => Try({}, [Canceled])
	pkg! = |key, io, w| (Writer.load(Ok(key), |_, i| Load.flat(Load.ask!("/api${key}", i))))(io, w)

	## S-122: the wait (ms) before each request for a README. The sum is more than the 60 s after which a parse that died is `TooBig`.
	waits : List(U64)
	waits = [0, 500, 1_000, 2_000, 4_000, 8_000, 15_000, 15_000, 15_000]

	## S-122: asks the README route until it has an answer. `key` is the path of the page. An error is as `Loading`, but an answer that
	## this tab cannot read ends it (S-114, S-115). S-123: after a cancel the state is `Loading`, so a return starts again.
	readme! : Str, Io({}), Writer(Loaded(Str, Api.Readme, Api.Problem)) => Try({}, [Canceled])
	readme! = |key, io, w| (Writer.load(Ok(key), |_, i| Load.wait_readme!(key, i)))(io, w)

	wait_readme! : Str, Io({}) => Try(Api.Readme, Api.Problem)
	wait_readme! = |key, io| {
		var $answer = Err(Broken)
		for ms in Load.waits {
			io.sleep!(ms)?
			$answer = Load.flat(Load.ask!("/api/readme${key}", io))
			match $answer {
				Ok(Loading) | Err(Offline) | Err(Broken) | Err(Absent) => {}
				_ => break
			}
		}
		match $answer {
			Ok(Loading) => Ok(Failed)
			other => other
		}
	}

	## S-118: the README that the page shows: its own value, or the answer of the README route when the page has `Loading`.
	shown_readme : Api.Readme, Remote(Api.Readme, Api.Problem) -> Api.Readme
	shown_readme = |page, answer| match (page, answer) {
		(Loading, Ready(r)) => r
		(Loading, Failed(_)) => Failed
		_ => page
	}
}
