--!strict

-- A keyed token-bucket rate limiter for server-side Luau.
-- Inject `clock` for deterministic tests; production defaults to os.clock.

export type Options = {
	capacity: number,
	refillPerSecond: number,
	clock: (() -> number)?,
}

export type Limiter = {
	tryConsume: (self: Limiter, key: string, cost: number?) -> (boolean, number, number),
	getRemaining: (self: Limiter, key: string) -> number,
	reset: (self: Limiter, key: string?) -> (),
	prune: (self: Limiter, idleForSeconds: number) -> number,
}

type Bucket = {
	tokens: number,
	updatedAt: number,
	lastSeenAt: number,
}

type InternalLimiter = Limiter & {
	_capacity: number,
	_refillPerSecond: number,
	_clock: () -> number,
	_buckets: { [string]: Bucket },
}

local RateLimiter = {}
RateLimiter.__index = RateLimiter

local function assertPositiveFinite(value: number, name: string)
	assert(value == value and value > 0 and value < math.huge, name .. " must be a positive finite number")
end

function RateLimiter.new(options: Options): Limiter
	assert(type(options) == "table", "options must be a table")
	assertPositiveFinite(options.capacity, "capacity")
	assertPositiveFinite(options.refillPerSecond, "refillPerSecond")

	local clock = options.clock or os.clock
	assert(type(clock) == "function", "clock must be a function")

	local self: InternalLimiter = setmetatable({
		_capacity = options.capacity,
		_refillPerSecond = options.refillPerSecond,
		_clock = clock,
		_buckets = {},
	}, RateLimiter) :: any

	return self
end

local function currentBucket(self: InternalLimiter, key: string, now: number): Bucket
	local bucket = self._buckets[key]
	if bucket == nil then
		bucket = { tokens = self._capacity, updatedAt = now, lastSeenAt = now }
		self._buckets[key] = bucket
		return bucket
	end

	-- Clamp backward-moving clocks so they cannot create extra refill time.
	local effectiveNow = math.max(now, bucket.updatedAt)
	local elapsed = effectiveNow - bucket.updatedAt
	bucket.tokens = math.min(self._capacity, bucket.tokens + elapsed * self._refillPerSecond)
	bucket.updatedAt = effectiveNow
	bucket.lastSeenAt = effectiveNow
	return bucket
end

-- Returns (allowed, remainingTokens, retryAfterSeconds).
-- A denied request does not consume tokens. `cost` defaults to 1.
function RateLimiter.tryConsume(self: InternalLimiter, key: string, cost: number?): (boolean, number, number)
	assert(type(key) == "string" and #key > 0, "key must be a non-empty string")
	local amount = cost or 1
	assertPositiveFinite(amount, "cost")
	assert(amount <= self._capacity, "cost cannot exceed capacity")

	local bucket = currentBucket(self, key, self._clock())
	if bucket.tokens >= amount then
		bucket.tokens -= amount
		return true, bucket.tokens, 0
	end

	local retryAfter = (amount - bucket.tokens) / self._refillPerSecond
	return false, bucket.tokens, retryAfter
end

-- Returns the current refilled balance. Querying a new key creates its bucket.
function RateLimiter.getRemaining(self: InternalLimiter, key: string): number
	assert(type(key) == "string" and #key > 0, "key must be a non-empty string")
	return currentBucket(self, key, self._clock()).tokens
end

-- Reset one key, or all keys when no key is supplied.
function RateLimiter.reset(self: InternalLimiter, key: string?)
	if key ~= nil then
		self._buckets[key] = nil
	else
		table.clear(self._buckets)
	end
end

-- Remove buckets idle for at least `idleForSeconds`; returns the number removed.
function RateLimiter.prune(self: InternalLimiter, idleForSeconds: number): number
	assert(idleForSeconds == idleForSeconds and idleForSeconds >= 0 and idleForSeconds < math.huge,
		"idleForSeconds must be finite and non-negative")

	local now = self._clock()
	local removed = 0
	for key, bucket in self._buckets do
		if now - bucket.lastSeenAt >= idleForSeconds then
			self._buckets[key] = nil
			removed += 1
		end
	end
	return removed
end

return RateLimiter
