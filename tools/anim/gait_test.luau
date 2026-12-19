--!nocheck
-- gait_test.luau: checks Util.MonsterGait (EnemyAnimController's walk reading and leg step) against the reading it
-- replaced, in the ways a monster's position reaches a client. Run from the repo root:
--   lune run tools/anim/gait_test.luau
-- Exits 1 if a check fails. User 2026-12-19: "half the time i see the monsters gliding instead of walking".
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")

local function load(path)
	return luau.load(fs.readFile(path), { debugName = path })()
end
local Gait = load("src/ReplicatedStorage/Shared/Util/MonsterGait.lua")
-- Data.Fx.MonsterWalk, read from the data module (Fx.lua has Color3 / Vector3 values: give it stand-ins)
local CFG
do
	local src = fs.readFile("src/ReplicatedStorage/Shared/Data/Fx.lua")
	local env = setmetatable({
		Color3 = { fromRGB = function() return {} end, new = function() return {} end },
		Vector3 = { new = function() return {} end },
		ColorSequence = { new = function() return {} end }, ColorSequenceKeypoint = { new = function() return {} end },
		NumberSequence = { new = function() return {} end }, NumberSequenceKeypoint = { new = function() return {} end },
		NumberRange = { new = function() return {} end }, Enum = setmetatable({}, { __index = function() return setmetatable({}, { __index = function() return {} end }) end }),
	}, { __index = _G })
	local walk = luau.load(src, { debugName = "Fx", environment = env })().MonsterWalk
	assert(type(walk) == "table", "Data.Fx.MonsterWalk missing")
	CFG = Gait.Config(walk) -- as EnemyAnimController passes it
end

local fails = 0
local function check(ok, what)
	print((ok and "  ok   " or "  FAIL ") .. what)
	if not ok then fails += 1 end
end

------------------------------------------------------------------------------------------ the reading it replaced
-- EnemyAnimController before 2026-12-19: this update's move over this update's time, over 80 studs/s = a teleport (0),
-- eased at 8/s, frozen while the client holds a hit stop.
local function oldNew(x)
	return { X = x, Speed = 0 }
end
local function oldObserve(o, dt, x, stopped)
	local hs = math.abs(x - o.X) / math.max(dt, 1e-3)
	o.X = x
	if hs > 80 then hs = 0 end
	if not stopped then
		o.Speed += (hs - o.Speed) * math.min(1, dt * 8)
	end
	return o.Speed
end

------------------------------------------------------------------------------------------ a monster reaching a client
-- spec: Speed (studs/s, or a function of server time), Every (server frames between moves: 2 = GameConfig.Horde.FarMove),
-- Batch (seconds: arrivals bunch to multiples of it; 0 = every frame), Jitter (seconds of random extra delay), Fps (client
-- frame rate), Div (the monster updates every Div-th 30 Hz tick), Stops ({ {from, to}, ... } server seconds standing),
-- Seconds, Teleport ({ at, studs }).
local function simulate(spec)
	-- a small seeded generator (Lune has no Random)
	local seed = spec.Seed or 7
	local function rand()
		seed = (seed * 1103515245 + 12345) % 2147483648
		return seed / 2147483648
	end
	local serverDt = 1 / 60
	local seconds = spec.Seconds or 6
	local latency = 0.08
	local function speedAt(ts)
		local v = type(spec.Speed) == "function" and spec.Speed(ts) or spec.Speed
		for _, s in ipairs(spec.Stops or {}) do
			if ts >= s[1] and ts < s[2] then return 0 end
		end
		return v
	end
	-- server positions (x along a line) every frame, sent every Every frames
	local arrivals = {} -- { at, x, ts }
	local x, last = 0, 0
	local frame = 0
	local ts = 0
	while ts < seconds + 1 do
		x += speedAt(ts) * serverDt
		if spec.Teleport and ts < spec.Teleport[1] and ts + serverDt >= spec.Teleport[1] then
			x += spec.Teleport[2]
		end
		frame += 1
		ts += serverDt
		if frame % (spec.Every or 1) == 0 then
			local at = ts + latency + (spec.Jitter or 0) * rand()
			if (spec.Batch or 0) > 0 then
				at = math.ceil(at / spec.Batch) * spec.Batch
			end
			at = math.max(at, last)
			last = at
			table.insert(arrivals, { at, x, ts })
		end
	end
	-- the client: Heartbeat frames, a 30 Hz tick (acc reset each tick), this monster on every Div-th tick
	local fps = spec.Fps or 60
	local div = spec.Div or 1
	local acc, tick, slot = 0, 0, spec.Slot or 3
	local ai, shown = 1, 0
	local g = Gait.NewSpeed(0, 0, 0)
	local o = oldNew(0)
	local lastSample = 0
	local out = {}
	local t = 0
	while t < seconds do
		t += 1 / fps
		while arrivals[ai] and arrivals[ai][1] <= t do
			shown = arrivals[ai][2]
			ai += 1
		end
		acc += 1 / fps
		if acc >= 1 / 30 - 1e-9 then
			acc = 0
			tick += 1
			if (tick + slot) % div == 0 then
				local dt = t - lastSample
				lastSample = t
				-- the client holds a hit stop while the server stands (it learns of the hit a latency later)
				local clientStopped = false
				for _, s in ipairs(spec.Stops or {}) do
					if spec.StopsAreHits and t - latency >= s[1] and t - latency < s[2] then clientStopped = true end
				end
				local new = Gait.Observe(g, t, shown, 0, CFG)
				local old = oldObserve(o, dt, shown, clientStopped)
				table.insert(out, { T = t, New = new, Old = old, True = speedAt(t - latency), Dt = dt, Stopped = clientStopped })
			end
		end
	end
	return out
end

-- share of samples (after warm-up, walking, not held in a stop) whose reading is under `frac` of the true speed
local function share(rows, key, frac, from)
	local n, low = 0, 0
	for _, r in ipairs(rows) do
		if r.T >= (from or 1) and r.True > 0 and not r.Stopped then
			n += 1
			if r[key] < frac * r.True then low += 1 end
		end
	end
	return n > 0 and low / n or 0
end
-- how much the reading wobbles while walking steadily: the spread (standard deviation) of reading / true speed
local function wobble(rows, key, from)
	local n, s, s2 = 0, 0, 0
	for _, r in ipairs(rows) do
		if r.T >= (from or 1) and r.True > 0 and not r.Stopped then
			local q = r[key] / r.True
			n += 1
			s += q
			s2 += q * q
		end
	end
	if n == 0 then return 0 end
	local m = s / n
	return math.sqrt(math.max(s2 / n - m * m, 0))
end
local function mean(rows, key, from, to)
	local n, s = 0, 0
	for _, r in ipairs(rows) do
		if r.T >= (from or 1) and r.T < (to or math.huge) and r.True > 0 then
			n += 1
			s += r[key] / r.True
		end
	end
	return n > 0 and s / n or 0
end

print("Speed reading. low = share of walking samples read under half the true speed (legs at under half pace or")
print("still); wobble = spread of reading / true speed (legs speeding up and slowing down); mean = new reading / true")
print(string.format("  %-58s %7s %7s %8s %8s %6s", "case", "old low", "new low", "old wob", "new wob", "mean"))
local cases = {
	{ "goblin 17.6 st/s, every frame, 60 fps, every tick", { Speed = 17.6 } },
	{ "goblin, far (server moves every 2nd frame), every 2nd tick", { Speed = 17.6, Every = 2, Div = 2 } },
	{ "goblin, positions batched every 0.1 s", { Speed = 17.6, Batch = 0.1 } },
	{ "Rush goblin 35 st/s, far, jitter 0.05 s, every 2nd tick", { Speed = 35, Every = 2, Jitter = 0.05, Div = 2 } },
	{ "Rush goblin 35 st/s, batched every 0.1 s, every 4th tick", { Speed = 35, Every = 2, Batch = 0.1, Div = 4 } },
	{ "Rush goblin 35 st/s, batched every 0.1 s, every tick", { Speed = 35, Every = 2, Batch = 0.1 } },
	{ "Rush boar 49 st/s, batched every 0.15 s", { Speed = 49, Every = 2, Batch = 0.15 } },
	{ "Rush boar 49 st/s, batched every 0.15 s, every 2nd tick", { Speed = 49, Every = 2, Batch = 0.15, Div = 2 } },
	{ "charging boar 74 st/s, every frame", { Speed = 74 } },
	{ "charging Swift boar 111 st/s, every frame", { Speed = 111 } },
	{ "charging boar 74 st/s, far, jitter 0.03 s", { Speed = 74, Every = 2, Jitter = 0.03 } },
	{ "goblin, Studio's 15 fps, every 4th tick", { Speed = 17.6, Fps = 15, Div = 4 } },
	{ "Rush goblin, Studio's 15 fps, batched 0.1 s", { Speed = 35, Fps = 15, Every = 2, Batch = 0.1 } },
}
local worstNew = 0
for _, c in ipairs(cases) do
	local rows = simulate(c[2])
	local so, sn = share(rows, "Old", 0.5), share(rows, "New", 0.5)
	local wo, wn = wobble(rows, "Old"), wobble(rows, "New")
	local mn = mean(rows, "New")
	worstNew = math.max(worstNew, sn)
	print(string.format("  %-58s %6.0f%% %6.0f%% %8.2f %8.2f %6.2f", c[1], so * 100, sn * 100, wo, wn, mn))
	check(sn <= 0.02, c[1] .. ": new reading under half speed at most 2% of samples")
	check(math.abs(mn - 1) <= 0.12, c[1] .. ": new reading within 12% of the true speed on average")
	check(wn <= 0.15, c[1] .. ": new reading wobbles at most 15%")
end

print("\nHit stops: walking 17.6 st/s, stopped 0.2 s of every 0.6 s (steady fire)")
do
	local stops = {}
	for s = 1, 6, 0.6 do table.insert(stops, { s, s + 0.2 }) end
	local rows = simulate({ Speed = 17.6, Stops = stops, StopsAreHits = true, Seconds = 6 })
	-- reading in the walking part right after each stop
	local n, sum, minAfter = 0, 0, math.huge
	for _, r in ipairs(rows) do
		if r.T > 1.5 and r.True > 0 and not r.Stopped then
			n += 1
			sum += r.New / r.True
			minAfter = math.min(minAfter, r.New / r.True)
		end
	end
	print(string.format("  new reading while walking between stops: mean %.2f, lowest %.2f of the true speed", sum / n, minAfter))
	check(minAfter >= 0.75, "after a hit stop the reading stays at 75%+ of the walking speed")
	local fast = 0
	for _, r in ipairs(rows) do
		if r.T > 1.5 and r.New > 1.25 * 17.6 then fast += 1 end
	end
	check(fast == 0, "no overshoot past 125% after a stop")
end

print("\nStarting and stopping")
do
	local rows = simulate({ Speed = function(ts) return (ts >= 1 and ts < 3) and 17.6 or 0 end, Seconds = 5 })
	local up, down
	for _, r in ipairs(rows) do
		if not up and r.T > 1 and r.New >= 0.8 * 17.6 then up = r.T - 1.08 end
		if not down and r.T > 3.08 and r.New < 1 then down = r.T - 3.08 end
	end
	print(string.format("  from standing to 80%% of 17.6 st/s: %.2f s; from walking to under 1 st/s: %.2f s", up or -1, down or -1))
	check(up and up <= 0.3, "a monster setting off reaches 80% of its speed within 0.3 s")
	check(down and down <= 0.6, "a monster that stops reads under 1 st/s within 0.6 s")
end

print("\nTeleports")
do
	local rows = simulate({ Speed = 17.6, Teleport = { 2, 240 }, Seconds = 4 })
	local maxNew = 0
	for _, r in ipairs(rows) do maxNew = math.max(maxNew, r.New) end
	print(string.format("  highest reading across a 240-stud jump: %.1f st/s", maxNew))
	check(maxNew < 17.6 * 1.25, "a jump is not read as walking")
end

------------------------------------------------------------------------------------------ the leg step
print("\nLeg step: how fast the legs appear to step (cycles/s) against the true cadence")
print("  (a change in phase over half a cycle in one update reads as going backwards; near a whole cycle as still)")
local function apparent(adv, rate)
	local w = adv % 1
	if w > 0.5 then w -= 1 end
	return w * rate
end
print(string.format("  %-52s %8s %8s %8s %6s", "case", "true Hz", "old Hz", "new Hz", "boost"))
local stepCases = {
	-- name, speed, stride, update Hz, mult (2 = bug legs)
	{ "goblin 17.6 st/s, stride 5, 30 updates/s", 17.6, 5, 30, 1 },
	{ "goblin at 15 updates/s (2nd tick)", 17.6, 5, 15, 1 },
	{ "goblin at 7.5 updates/s (4th tick)", 17.6, 5, 7.5, 1 },
	{ "Rush goblin 35 st/s at 15 updates/s", 35, 5, 15, 1 },
	{ "Rush goblin 35 st/s at 7.5 updates/s", 35, 5, 7.5, 1 },
	{ "Rush boar 49 st/s, stride 4, at 15 updates/s", 49, 4, 15, 1 },
	{ "charging boar 74 st/s, stride 4, at 30 updates/s", 74, 4, 30, 1 },
	{ "beetle 14 st/s, bug stride 1.6, at 15 updates/s", 14, 1.6, 15, 2 },
	{ "goblin, Studio 15 fps, 4th tick (3.75 updates/s)", 17.6, 5, 3.75, 1 },
}
for _, c in ipairs(stepCases) do
	local name, v, stride, rate, mult = c[1], c[2], c[3], c[4], c[5]
	local trueHz = v / stride * mult
	local oldHz = apparent(v / rate / stride * mult, rate)
	local _, boost, adv = Gait.Step(0, v, stride, 1 / rate, CFG, mult)
	local newHz = apparent(adv * mult, rate)
	print(string.format("  %-52s %8.2f %8.2f %8.2f %6.2f", name, trueHz, oldHz, newHz, boost))
	-- the new step never aliases: it is drawn at least MinSamples times a swing and goes forwards
	check(newHz > 0 and adv * mult <= 1 / CFG.MinSamples + 1e-9, name .. ": legs step forwards, 3+ updates a swing")
	check(newHz >= math.min(trueHz, rate / CFG.MinSamples) - 1e-6, name .. ": as fast as it can be drawn")
end
check(Gait.DoubleShare(0.1, CFG) == 1 and Gait.DoubleShare(1 / 3, CFG) == 0, "a nod fades out when it can't be drawn")
check(math.abs(Gait.Turn(30, 1 / 7.5, CFG) - 2 * math.pi / 3) < 1e-9, "wings beat at most a third of a beat per update")

------------------------------------------------------------------------------------------ legs hold when nothing comes
print("\nStall")
check(Gait.StallFor(1 / 60, CFG) == CFG.StallSeconds, "positions every frame: legs hold after StallSeconds without one")
check(math.abs(Gait.StallFor(0.1, CFG) - 0.1 * CFG.StallMult) < 1e-9, "a network that batches every 0.1 s: waits longer")
check(Gait.StallFor(1 / 30, CFG) < 0.2, "a 0.2 s hit stop this client missed: the legs hold for its second half")

------------------------------------------------------------------------------------------ who gets which update
print("\nPlan")
local cut1 = Gait.FarCut(1, CFG)
check(cut1 == CFG.FarRadius, "a Size 1 monster walks out to FarRadius")
check(Gait.FarCut(0.2, CFG) == CFG.FarRadius, "a small one (a bat, a rat) walks out to FarRadius too")
check(Gait.FarCut(6, CFG) == CFG.FarRadius * CFG.FarScale.Max, "a boss walks the whole map")
local function plan(...) return table.concat({ tostring(select(1, Gait.Plan(...))), tostring(select(2, Gait.Plan(...))), tostring(select(3, Gait.Plan(...))) }, " ") end
check(plan(40, true, 1, cut1, CFG) == "1 true false", "near, in view, among the nearest: every tick, every joint")
check(plan(100, true, 1, cut1, CFG) == "2 true false", "in view past Near: every 2nd tick")
check(plan(100, true, 200, cut1, CFG) == "4 true false", "in view past the nearest 96: every 4th tick")
check(plan(240, true, nil, cut1, CFG) == "4 false false", "in view past Radius (a rift): it still walks, legs only")
check(plan(30, false, nil, cut1, CFG) == "8 false false", "out of view close by (its shadow can show): legs only, every 8th tick")
check(plan(100, false, nil, cut1, CFG) == "0 false false", "out of view past UnseenRadius: waits")
check(plan(240, false, nil, cut1, CFG) == "0 false false", "out of view and far: waits")
check(plan(cut1 + 1, true, nil, cut1, CFG) == "0 false true", "past FarCut: back to rest")
-- low frame rates: a monster in view still updates MinSeenHz times a second
check(Gait.SeenCap(30, CFG) == 5 and Gait.SeenCap(24, CFG) == 4, "at 60 fps (24-30 ticks a second) no tier is capped")
check(Gait.SeenCap(15, CFG) == 2.5, "at 15 fps a monster in view updates at least every 2.5th tick (6 times a second)")
check(Gait.SeenCap(5, CFG) == 1, "at 5 fps every tick")
check(plan(240, true, nil, cut1, CFG, Gait.SeenCap(15, CFG)) == "2.5 false false", "15 fps, in view past Radius: every 2.5th tick")
check(plan(100, true, 200, cut1, CFG, Gait.SeenCap(15, CFG)) == "2.5 true false", "15 fps, in view past the nearest 96: every 2.5th tick")
check(plan(100, true, 40, cut1, CFG, Gait.SeenCap(15, CFG)) == "2 true false", "15 fps, the next 64: every 2nd tick as before")
check(plan(30, false, nil, cut1, CFG, Gait.SeenCap(15, CFG)) == "8 false false", "15 fps, out of view: not raised")
check(plan(240, true, nil, cut1, CFG, Gait.SeenCap(30, CFG)) == "4 false false", "30 fps: the far tier as it was")

------------------------------------------------------------------------------------------ the numbers
print("\nConfig")
local none = Gait.Config(nil)
check(none.MinSamples == 3 and none.StallSeconds == 0.1 and none.FarScale.Max == 3, "no data: the defaults")
local odd = Gait.Config({ MinSamples = 1, MaxStrideBoost = 0.5, HoldSeconds = "x", FarScale = 2 })
check(odd.MinSamples == 2 and odd.MaxStrideBoost == 1 and odd.HoldSeconds == 0.3 and odd.FarScale.Min == 1,
	"numbers out of range or not numbers: kept in range or the default")
check(select(1, Gait.Step(0, 12, 5, 1 / 30, nil)) == select(1, Gait.Step(0, 12, 5, 1 / 30, none)), "no config: the defaults")

------------------------------------------------------------------------------------------ which ticks
print("\nOnTick")
local function count(div, from, to)
	local n = 0
	for k = from, to do
		if Gait.OnTick(k, div) then n += 1 end
	end
	return n
end
local same = true
for div = 1, 8 do
	for k = 0, 200 do
		if Gait.OnTick(k, div) ~= (k % div == 0) then same = false end
	end
end
check(same, "a whole div: the same ticks as n % div == 0")
check(count(2.5, 1, 100) == 40 and count(2.5, 1, 5) == 2, "div 2.5: 2 updates in every 5 ticks")
check(count(10 / 3, 1, 100) == 30, "div 3.33 (20 fps): 3 updates in every 10 ticks")
check(count(0.5, 1, 10) == 10, "div under 1: every tick")
local gaps, last = {}, nil
for k = 1, 30 do
	if Gait.OnTick(k, 2.5) then
		if last then gaps[k - last] = true end
		last = k
	end
end
check(gaps[2] and gaps[3] and not gaps[1] and not gaps[4], "div 2.5: updates 2 or 3 ticks apart, never bunched")

print(string.format("\n%s (%d failed)", fails == 0 and "ALL PASSED" or "FAILED", fails))
process.exit(fails == 0 and 0 or 1)
