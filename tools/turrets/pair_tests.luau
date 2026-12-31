--!nocheck
-- pair_tests.luau: new turrets that take notice of one another, each pair in the pretend server of harness.luau (real acts, real
-- engine). Run from the repo root: lune run tools/turrets/pair_tests.luau (some 10 seconds)
local process = require("@lune/process")
local H = require("./harness")
local V3 = H.rbx.Vector3.new
local DT = 1 / 30
local passed, failed = 0, 0
local function ok(cond, what, ...)
	if cond then passed += 1 else
		failed += 1
		print("  FAIL " .. what:format(...))
	end
end
local function steps(W, seconds, fn)
	for _ = 1, math.floor(seconds / DT + 0.5) do
		W.Step(DT)
		if fn then fn() end
	end
end

---------------------------------------------------------------- the Tornado Jar takes in what the others leave on the lane
for _, case in ipairs({ { "LogRoller", "L", "Logs" }, { "SnowballRoller", "S", "Balls" }, { "None", "F" }, { "None", "W" }, { "None", "" } }) do
	local other, letter, list = case[1], case[2], case[3]
	local W = H.World({ Wave = 25, Seed = 7, Player = V3(0, 3, 60) })
	W.StartTurrets()
	local mobs = {}
	local dps = W.Catalog.Get("TornadoJar").Stats.Damage * W.Catalog.Get("TornadoJar").Stats.FireRate
	for i = 1, 30 do mobs[i] = W.Spawn({ Health = dps * 1e4, Speed = 0.001, At = V3(((i - 1) % 10) * 3 - 14, 0, -26 - math.floor((i - 1) / 10) * 4) }) end
	local jar = W.Turret1("TornadoJar", { X = 4 })
	local two = list and W.Turret1(other, { X = -4 })
	local seen, ended, burnt = "", 0, 0
	local t = W.Acts:Get(jar)
	local had = {}
	steps(W, 25, function()
		local now = os.clock and W.Now or 0
		if letter == "F" or letter == "W" then -- (somebody else lights or soaks a few of them, for the first 8 seconds)
			local clock = t.At and t.Leg and t.Leg.T0
			if clock and burnt < 40 then
				burnt += 1
				mobs[5][letter == "F" and "BurnUntil" or "SoakUntil"] = clock + 3
				mobs[15][letter == "F" and "BurnUntil" or "SoakUntil"] = clock + 3
			end
		end
		local word = jar.Model:GetAttribute("Act_Mix") or ""
		for c in word:gmatch(".") do if not seen:find(c) then seen ..= c end end
		if two then
			for _, x in ipairs(W.Acts:Get(two)[list]) do had[x] = true end
			for x in pairs(had) do if x.Shot.Left == 0 and not table.find(W.Acts:Get(two)[list], x) then had[x] = nil ended += 1 end end
		end
	end)
	ok(seen == letter, "%s: the tornado took in %q, not %q", other, letter, seen)
	if two then ok(ended >= 3, "%s: they still roll (%d)", other, ended) end
	-- it forgets it again: a tornado can't keep itself alight with its own fire
	if two then W.Remove(two) end
	steps(W, 12)
	ok((jar.Model:GetAttribute("Act_Mix") or "") == "", "%s: 12 s later nothing of it is left (%s)", other, tostring(jar.Model:GetAttribute("Act_Mix")))
	local p = W.Problems()
	ok(#p == 0, "%s: %s", other, table.concat(p, " | "))
end

print(("%d passed, %d failed"):format(passed, failed))
process.exit(failed == 0 and 0 or 1)
