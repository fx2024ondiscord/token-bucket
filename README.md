# Token Bucket for Luau

[![CI](https://github.com/fx2024ondiscord/token-bucket/actions/workflows/ci.yml/badge.svg)](https://github.com/fx2024ondiscord/token-bucket/actions/workflows/ci.yml) [![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

A small, typed, keyed token-bucket rate limiter for Roblox server code. Each key receives an independent bucket. It has no Roblox service dependencies, yields, tasks, or background loops.

## Features

- Burst capacity with steady token refill.
- Independent buckets per string key (for example, a player's `UserId`).
- Optional cost per request and exact retry delay on denial.
- Injectable clock for deterministic tests.
- Explicit reset and idle-bucket pruning.
- Strict Luau types; no runtime dependencies.

## Install

### Use from source

Until the package is published to the Wally registry, clone the repository and map `src` into your Rojo project's server tree. The included [`default.project.json`](default.project.json) maps it to `ServerScriptService.Packages.TokenBucket`; merge that tree into your own Rojo project or copy `src` into the corresponding location.

```sh
git clone https://github.com/fx2024ondiscord/token-bucket.git
```

### Wally (after registry publication)

Once the package is available in the registry under this scope, add this to your `wally.toml`:

```toml
[dependencies]
token-bucket = "fx2024ondiscord/token-bucket@0.1.0"
```

Then run `wally install`. The tagged source is also available in the [v0.1.0 GitHub release](https://github.com/fx2024ondiscord/token-bucket/releases/tag/v0.1.0).

## Usage

```luau
local RateLimiter = require(game.ServerScriptService.Packages.TokenBucket)

local requests = RateLimiter.new({
    capacity = 5,         -- burst allowance per key
    refillPerSecond = 1,  -- one new token per second
})

local function handleRequest(player: Player)
    local allowed, remaining, retryAfter = requests:tryConsume(tostring(player.UserId))
    if not allowed then
        warn(`Rate limited; retry in {retryAfter} seconds`)
        return
    end

    print(`Allowed; {remaining} tokens remain`)
    -- Still validate the request and enforce game rules on the server.
end
```

Consume more than one token for an expensive action:

```luau
local allowed, remaining, retryAfter = requests:tryConsume(tostring(player.UserId), 2)
```

`tryConsume` returns `(allowed, remainingTokens, retryAfterSeconds)`. A denied call does not consume tokens. `retryAfterSeconds` is `0` when allowed. Refill is lazy: a bucket refills the next time its key is accessed.

## API

- `RateLimiter.new({ capacity, refillPerSecond, clock? })` creates an independent limiter. Capacity and refill rate must be positive finite numbers. The optional clock is a `() -> number` function; production defaults to `os.clock`.
- `limiter:tryConsume(key, cost?)` returns whether the request is allowed, remaining tokens, and retry delay. The key must be a non-empty string; cost defaults to `1` and cannot exceed capacity.
- `limiter:getRemaining(key)` returns the current, refilled balance. Querying a new key initializes its bucket at full capacity.
- `limiter:reset(key?)` resets one key or all keys if omitted.
- `limiter:prune(idleForSeconds)` removes buckets idle for at least the requested duration and returns the number removed.

## Memory management

Buckets are held in memory until reset or pruned. If keys may be unbounded, call `limiter:prune(300)` periodically from your server code. The library intentionally does not create a background task.

## Security and limitations

Use this on the **server**. Client-side checks are not a security boundary. This limiter is local to one server process; it is not shared across Roblox servers and is not a substitute for validating request data, permissions, or game-specific rules. For distributed/global limits, use a suitable server-side shared store and account for its failure modes.

## Development

Run `./scripts/test.sh` to type-check the module and execute deterministic tests with the official Luau CLI. The CI workflow runs the same checks. See [CONTRIBUTING.md](CONTRIBUTING.md) for contribution guidance and [CHANGELOG.md](CHANGELOG.md) for version history.

## License

MIT. See [LICENSE](LICENSE).
