--!strict

local RateLimiter = require("../src")

local passed = 0
local function test(name: string, callback: () -> ())
	local ok, message = pcall(callback)
	if not ok then
		error(`FAIL: {name}\n{message}`, 0)
	end
	passed += 1
	print(`PASS: {name}`)
end

local function expectEqual(actual: any, expected: any, label: string?)
	assert(actual == expected, `{label or "value"}: expected {expected}, got {actual}`)
end

local function expectError(callback: () -> ())
	local ok = pcall(callback)
	assert(not ok, "expected call to fail")
end

local now = 0
local function newLimiter(capacity: number?, refillPerSecond: number?)
	now = 0
	return RateLimiter.new({
		capacity = capacity or 2,
		refillPerSecond = refillPerSecond or 1,
		clock = function()
			return now
		end,
	})
end

test("starts full; denies excess without consuming tokens", function()
	local limiter = newLimiter()
	expectEqual(limiter:tryConsume("user"), true)
	expectEqual(limiter:tryConsume("user"), true)
	local allowed, remaining, retryAfter = limiter:tryConsume("user")
	expectEqual(allowed, false)
	expectEqual(remaining, 0)
	expectEqual(retryAfter, 1)
end)

test("refills over time and clamps at capacity", function()
	local limiter = newLimiter()
	limiter:tryConsume("user", 2)
	now = 1.5
	expectEqual(limiter:getRemaining("user"), 1.5)
	now = 20
	expectEqual(limiter:getRemaining("user"), 2)
end)

test("isolates keys and resets one or all keys", function()
	local limiter = newLimiter()
	limiter:tryConsume("a", 2)
	expectEqual(limiter:getRemaining("b"), 2)
	limiter:reset("a")
	expectEqual(limiter:getRemaining("a"), 2)
	limiter:tryConsume("b", 2)
	limiter:reset()
	expectEqual(limiter:getRemaining("b"), 2)
end)

test("reports retry delay for weighted costs", function()
	local limiter = newLimiter(3, 2)
	limiter:tryConsume("user", 3)
	local allowed, remaining, retryAfter = limiter:tryConsume("user", 2)
	expectEqual(allowed, false)
	expectEqual(remaining, 0)
	expectEqual(retryAfter, 1)
end)

test("does not mint tokens if the clock moves backward", function()
	local limiter = newLimiter()
	limiter:tryConsume("user", 2)
	now = 5
	expectEqual(limiter:getRemaining("user"), 2)
	limiter:tryConsume("user", 2)
	now = 3
	expectEqual(limiter:getRemaining("user"), 0)
	now = 4
	expectEqual(limiter:getRemaining("user"), 0)
end)

test("prunes keys idle for the requested duration", function()
	local limiter = newLimiter()
	limiter:tryConsume("user")
	now = 9
	expectEqual(limiter:prune(10), 0)
	now = 10
	expectEqual(limiter:prune(10), 1)
end)

test("rejects invalid capacity, refill rates, keys, and costs", function()
	expectError(function() RateLimiter.new({ capacity = 0, refillPerSecond = 1 }) end)
	expectError(function() RateLimiter.new({ capacity = 1, refillPerSecond = math.huge }) end)
	local limiter = newLimiter()
	expectError(function() limiter:tryConsume("") end)
	expectError(function() limiter:tryConsume("user", 0) end)
	expectError(function() limiter:tryConsume("user", 3) end)
	expectError(function() limiter:prune(-1) end)
end)

print(`\n{passed} tests passed.`)
