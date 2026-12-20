# Tests

`run.luau` is a standalone deterministic test runner and does not require TestEZ or Roblox services. From the repository root, run:

```sh
./scripts/test.sh
```

The runner uses an injected fake clock to verify burst capacity, refill, denial and retry delays, key isolation, reset, idle pruning, backward-clock handling, and invalid inputs. The official Luau CLI is required; see the [Luau releases](https://github.com/luau-lang/luau/releases) for binaries.
