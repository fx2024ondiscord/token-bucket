# Contributing

Bug reports, focused improvements, and documentation fixes are welcome. For larger changes, open an issue first to discuss scope.

## Before opening a pull request

1. Keep the API small and server-safe; do not add hidden background work or Roblox service dependencies without discussion.
2. Add or update deterministic tests. Prefer the injected clock over waiting in tests.
3. Run `./scripts/test.sh` with the Luau CLI installed.
4. Update the README and changelog when behavior or public API changes.
5. Use a concise commit message and explain the user-visible effect in the pull request.

By submitting a contribution, you agree that it may be distributed under this repository's MIT license.
