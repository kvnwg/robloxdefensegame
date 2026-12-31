--!nocheck
-- sides_tests.luau: the sides monsters come from (user, 2026-12-31: "Should early waves come from only one side of the
-- map?" "sure we cna do that"): which side when, seeds, CONTINUE, wave gamble, admin jumps, bosses and flyers, with the
-- game's own RunManager and EnemyService (tools/waves/run_world.luau). From the repo root:
--   lune run tools/waves/sides_tests.luau
local R = require("./run_world")
local rbx = R.rbx
local V3 = rbx.Vector3.new
local passed, bad = 0, 0
local function check(name, ok, why)
	if ok then passed += 1 else bad += 1 print("FAIL " .. name .. (why ~= nil and "  (" .. tostring(why) .. ")" or "")) end
end
local function is(name, got, want) check(name, got == want, "got " .. tostring(got) .. ", want " .. tostring(want)) end
local function clean(W, name)
	local p = W.Problems()
	check(name .. ": no errors", #p == 0, table.concat(p, " | "))
end
local function around(degrees)
	local out = {}
	for i, d in ipairs(degrees or { 3, 92, 182, 266 }) do
		local a = math.rad(d)
		out["Spawn" .. i] = V3(math.sin(a) * 480, 0, -math.cos(a) * 480)
	end
	return out
end
local function copy(t)
	if type(t) ~= "table" then return t end
	local out = {}
	for k, v in pairs(t) do out[k] = copy(v) end
	return out
end
-- a run on a map with four sides; W.Rifts = the rifts that stand, W.From = where each monster came from
local function run(o)
	o.Spawns = o.Spawns or around()
	local before = o.Before
	o.Before = function(W)
		W.Rifts, W.From = {}, {}
		local S = W.req("ServerScriptService/Services/SpawnRifts")
		S.Place = function(p, at)
			W.Rifts[p.Name] = at
			W.RiftColor = W.RiftColor or {}
			W.RiftColor[p.Name] = W.Portals and W.Portals[p.Name] and W.Portals[p.Name].Color
		end
		S.Remove = function(p) W.Rifts[p.Name] = nil end
		S.Clear = function() W.Rifts = {} end
		local E = W.Enemy
		local spawn = E.Spawn
		E.Spawn = function(self, e, part, stats)
			if part then
				W.From[part.Name] = (W.From[part.Name] or 0) + 1
				if e.IsBoss then W.BossFrom = part.Name end
				if e.Flying then W.FlyerFrom = W.FlyerFrom or {} W.FlyerFrom[part.Name] = true end
			end
			return spawn(self, e, part, stats)
		end
		if before then before(W) end
	end
	local W = R.Run(o)
	W.Sides = W.req("ServerScriptService/Services/SpawnSides")
	W.SR = W.req("ReplicatedStorage/Shared/Util/SideRules")
	return W
end
local function rifts(W)
	local n = 0
	for _ in pairs(W.Rifts) do n += 1 end
	return n
end
local function names(t)
	local out = {}
	for k in pairs(t) do table.insert(out, k) end
	table.sort(out)
	return table.concat(out, ",")
end
local function openNames(W)
	local out = W.SR.OpenNames(W.RunState)
	table.sort(out)
	return table.concat(out, ",")
end

---------------------------------------------------------------- the rules alone
do
	local W = run({ NoStart = true, Before = function() end })
	W.SR = W.req("ReplicatedStorage/Shared/Util/SideRules")
	local SR = W.SR
	for _, t in ipairs({ { 1, 1 }, { 25, 1 }, { 26, 2 }, { 50, 2 }, { 51, 3 }, { 75, 3 }, { 76, 4 }, { 100, 4 } }) do
		is("sides on wave " .. t[1], SR.CountFor(nil, t[1], 4), t[2])
	end
	is("a world's own waves", SR.CountFor({ Waves = { SidesOpenAt = { 1, 10 } } }, 12, 4), 2)
	is("never none", SR.CountFor({ Waves = { SidesOpenAt = { 5 } } }, 1, 4), 1)
	is("a map with 2 sides", SR.CountFor(nil, 90, 2), 2)
	is("a map with none", SR.CountFor(nil, 90, 0), 0)
	local list = {}
	for n, p in pairs(around()) do table.insert(list, { Name = n, Position = p }) end
	local first, seconds, orders = {}, 0, {}
	for seed = 1, 400 do
		local o = SR.Order(list, rbx.Random.new(seed))
		orders[SR.Encode(o)] = true
		first[o[1]] = (first[o[1]] or 0) + 1
		local seen = {}
		for _, n in ipairs(o) do seen[n] = true end
		check("every side once", #o == 4 and names(seen) == "Spawn1,Spawn2,Spawn3,Spawn4", SR.Encode(o))
		local function k(n) return tonumber(string.sub(n, 6)) end
		if (k(o[1]) - k(o[2])) % 2 == 1 then seconds += 1 end -- (1-2, 2-3, 3-4, 4-1 are neighbours)
	end
	is("the second side is always a neighbour of the first", seconds, 400)
	for i = 1, 4 do check("side " .. i .. " starts about a quarter of the runs", first["Spawn" .. i] > 60 and first["Spawn" .. i] < 140, first["Spawn" .. i]) end
	local n = 0
	for _ in pairs(orders) do n += 1 end
	is("16 orders", n, 16)
	is("the same seed, the same order", SR.Encode(SR.Order(list, rbx.Random.new(7))), SR.Encode(SR.Order(list, rbx.Random.new(7))))
	is("a saved order stays", SR.Encode(SR.Fix("Spawn3,Spawn2,Spawn1,Spawn4", list, rbx.Random.new(1))), "Spawn3,Spawn2,Spawn1,Spawn4")
	local fixed = SR.Fix("Spawn3,Gone,Spawn3", list, rbx.Random.new(1))
	check("a damaged one is completed", fixed and #fixed == 4 and fixed[1] == "Spawn3", fixed and SR.Encode(fixed))
	is("nothing usable", SR.Fix("Gone", list, rbx.Random.new(1)), nil)
	is("no order saved", SR.Fix(nil, list, rbx.Random.new(1)), nil)
end

---------------------------------------------------------------- the pin on the screen
do
	local W = R.Run({ NoStart = true })
	local SR = W.req("ReplicatedStorage/Shared/Util/SideRules")
	local V2 = function(x, y) return { X = x, Y = y } end
	local function pin(lo, hi, at, front, bearing)
		local x, y, dx, dy = SR.Pin(lo, hi, at.X, at.Y, front, bearing)
		return V2(x, y), V2(dx, dy)
	end
	for _, screen in ipairs({ { 1920, 1080, 210, 120, 215, 235 }, { 874, 402, 72, 72, 190, 128 } }) do
		local lo, hi = V2(screen[3], screen[5]), V2(screen[1] - screen[4], screen[2] - screen[6])
		local at = "a " .. screen[1] .. " screen: "
		local mid = V2((lo.X + hi.X) / 2, (lo.Y + hi.Y) / 2)
		local p, d = pin(lo, hi, V2(mid.X + 20, mid.Y + 5), true, 0)
		check(at .. "in view it stands over the rift", p.X == mid.X + 20 and p.Y == mid.Y + 5 and d.Y == 1)
		p, d = pin(lo, hi, V2(-900, mid.Y), true, -0.9)
		check(at .. "ahead, off to the left", math.abs(p.X - lo.X) < 1 and d.X < -0.99)
		p, d = pin(lo, hi, V2(0, 0), false, math.pi)
		check(at .. "behind you: down", math.abs(p.Y - hi.Y) < 1 and d.Y > 0.99)
		p, d = pin(lo, hi, V2(0, 0), false, math.pi * 0.6)
		check(at .. "behind on the right", p.X > mid.X and p.Y > mid.Y)
		-- turning round once (a 70 degree camera): it never leaves its part of the screen and never jumps
		local last, far = nil, 0
		for i = 0, 720 do
			local a = math.rad(i / 2)
			local front = math.cos(a) > 0.01
			local x = front and screen[1] / 2 + math.tan(a) * screen[2] / 2 / math.tan(math.rad(35)) or 0
			local q = pin(lo, hi, V2(x, screen[2] * 0.47), front, a)
			check(at .. "inside", q.X >= lo.X - 0.01 and q.X <= hi.X + 0.01 and q.Y >= lo.Y - 0.01 and q.Y <= hi.Y + 0.01, i)
			if last then far = math.max(far, math.sqrt((q.X - last.X) ^ 2 + (q.Y - last.Y) ^ 2)) end
			last = q
		end
		check(at .. "no jumps while you turn", far < screen[1] * 0.06, far)
	end
end

---------------------------------------------------------------- a run from wave 1
do
	local W = run({ Count = 40 })
	is("one side in the first break", W.A("SidesOpen"), 1)
	is("one rift", rifts(W), 1)
	is("and it is that side's", names(W.Rifts), openNames(W))
	local at = W.SR.SpotOf(W.RunState, 1)
	check("clients know where", at ~= nil and math.abs(at.Magnitude - 240) < 1, tostring(at))
	is("not where the next one will be", W.SR.SpotOf(W.RunState, 2), nil)
	W.StartWave() W.Wait(4)
	is("every monster comes from it", names(W.From), openNames(W))
	W.Beat() W.Break()
	-- wave 25, then the break before 26
	local first = openNames(W)
	W.Debug("SetWave", 25)
	W.Until(function() return W.A("Wave") == 25 end, 5)
	is("wave 25: still one", W.A("SidesOpen"), 1)
	W.Wait(4)
	is("the same one", names(W.From), first)
	W.Beat() W.Break()
	is("the break before wave 26: two", W.A("SidesOpen"), 2)
	is("two rifts", rifts(W), 2)
	check("the first is one of them", string.find(openNames(W), first, 1, true) ~= nil)
	is("nothing has come from the new one yet", names(W.From), first)
	W.From = {}
	W.StartWave() W.Wait(6)
	is("wave 26 comes from both", names(W.From), openNames(W))
	for name, n in pairs(W.From) do check("about half from " .. name, n >= 8 and n <= 32, n) end
	W.Beat() W.Break()
	W.Debug("SetWave", 51) W.Until(function() return W.A("Wave") == 51 end, 5)
	is("an admin jump to 51 opens the third", rifts(W), 3)
	W.Beat() W.Break()
	W.Debug("SetWave", 99) W.Until(function() return W.A("Wave") == 99 end, 5)
	is("and to 99 all four", names(W.Rifts), "Spawn1,Spawn2,Spawn3,Spawn4")
	W.From = {}
	W.Wait(6)
	is("all four are used", names(W.From), "Spawn1,Spawn2,Spawn3,Spawn4")
	W.Debug("SetWave", 5) W.Until(function() return W.A("Wave") == 5 end, 5)
	is("an admin jump back to 5: one side as in a normal run", names(W.Rifts), first)
	is("and clients lose the others", W.SR.SpotOf(W.RunState, 2), nil)
	W.Run:StopToIdle()
	is("back in the lobby: none", W.A("SidesOpen"), 0)
	is("no spot left", W.SR.SpotOf(W.RunState, 1), nil)
	clean(W, "from wave 1")
end

---------------------------------------------------------------- the gates: dark until their side opens
do
	local LIT = rbx.Color3.new(0.7, 0.3, 1)
	local W = run({ Before = function(W)
		W.Portals, W.Lights = {}, {}
		local map = W.Gates.Parent
		local gates = rbx.Instance.new("Folder")
		gates.Name, gates.Parent = "Gates", map
		for name, at in pairs(around()) do
			local g = rbx.Instance.new("Model")
			g.Name, g.Parent = "Gate_" .. name, gates
			local p = rbx.Instance.new("Part")
			p.Name, p.Color, p.Material, p.Position = "Portal", LIT, rbx.Enum.Material.Neon, at
			p.Parent = g
			g.PrimaryPart = p
			rawset(g, "CFrame", rbx.CFrame.new(at.X, at.Y, at.Z)) -- (the bench reads a model's pivot from this)
			local l = rbx.Instance.new("Light") -- (the bench knows no PointLight as a Light)
			l.Enabled, l.Parent = true, p
			W.Portals[name], W.Lights[name] = p, l
		end
	end })
	local function litNames()
		local out = {}
		for name, p in pairs(W.Portals) do
			local on = p.Color == LIT
			check("light and colour agree at " .. name, W.Lights[name].Enabled == on)
			check("the clients know a dark one, " .. name, (p.Parent:GetAttribute("Closed") == true) ~= on)
			if on then out[name] = true end
		end
		return names(out)
	end
	is("only the open side's gate is lit", litNames(), openNames(W))
	W.Debug("SetWave", 99) W.Until(function() return W.A("Wave") == 99 end, 5)
	is("all lit", litNames(), "Spawn1,Spawn2,Spawn3,Spawn4")
	for name in pairs(W.Rifts) do check("the rift has its gate's lit colour, " .. name, W.RiftColor[name] == LIT, tostring(W.RiftColor[name])) end
	W.Debug("SetWave", 3) W.Until(function() return W.A("Wave") == 3 end, 5)
	is("one again", litNames(), openNames(W))
	W.Run:StopToIdle()
	is("no run: as the map was built", litNames(), "Spawn1,Spawn2,Spawn3,Spawn4")
	clean(W, "gates")
end

---------------------------------------------------------------- bosses, flyers and ghosts
do
	for _, wave in ipairs({ 10, 20, 40, 60 }) do
		local W = run({ Wave = wave - 1, Count = 60, Seed = wave })
		W.StartWave() W.Wait(5)
		check("the boss of wave " .. wave .. " comes from an open side", W.BossFrom ~= nil and string.find(openNames(W), W.BossFrom, 1, true) ~= nil,
			tostring(W.BossFrom) .. " of " .. openNames(W))
		for name in pairs(W.FlyerFrom or {}) do check("flyers too, wave " .. wave, string.find(openNames(W), name, 1, true) ~= nil, name) end
		is("only open sides, wave " .. wave, names(W.From), openNames(W))
		clean(W, "boss " .. wave)
	end
	-- a flyers' route and the ground route of one side start at the same distance
	local W = run({ Wave = 25 })
	for _, p in ipairs(W.Sides:Open()) do
		check("flyers start over the rift", (W.Enemy:GetRoute(p, true)[1] - W.Enemy:GetRoute(p, false)[1]).Magnitude < 12)
	end
end

---------------------------------------------------------------- CONTINUE
do
	local W = run({ Wave = 49, Seed = 3 })
	is("an admin start at 50 has two", W.A("SidesOpen"), 2)
	W.StartWave() W.Wait(1) W.Beat() W.Break()
	local order = W.A("SideOrder")
	is("wave 50 cleared: three open for 51", W.A("SidesOpen"), 3)
	check("the checkpoint keeps the order", W.Cp() and W.Cp().Sides and W.Cp().Sides.Order == order, W.Cp() and W.Cp().Sides and W.Cp().Sides.Order)
	for seed = 11, 16 do
		local V = run({ Save = copy(W.Save), Continue = true, Seed = seed })
		is("CONTINUE: the same order", V.A("SideOrder"), order)
		is("CONTINUE: wave 51's three", V.A("SidesOpen"), 3)
		is("CONTINUE: their rifts", names(V.Rifts), openNames(V))
		clean(V, "continue")
	end
	-- a checkpoint from before the sides
	local old = copy(W.Save)
	old.Checkpoints["1"].Sides = nil
	local V = run({ Save = old, Continue = true })
	is("an old checkpoint: as many as its wave has", V.A("SidesOpen"), 3)
	is("a whole order", #V.SR.Decode(V.A("SideOrder")), 4)
	-- a new run after it draws anew and starts with one
	V.Run:StopToIdle() V.Wait(1)
	rbx.task.spawn(function() V.Run:StartRun({}) end)
	V.Break(10)
	is("a new run: one side", V.A("SidesOpen"), 1)
	is("and one rift", rifts(V), 1)
	clean(V, "old checkpoint")
	clean(W, "checkpoint")
end

---------------------------------------------------------------- the wave gamble
do
	local W = run({ Wave = 24 })
	W.StartWave() W.Wait(1) W.Beat() W.Break() -- (the checkpoint of wave 25)
	W.Debug("SetWave", 24) W.Until(function() return W.A("Wave") == 24 end, 5)
	W.Beat() W.Break()
	is("before the jump: one", W.A("SidesOpen"), 1)
	check("24 to 29", W.Jump().Ok and W.A("GambleWave") == 29)
	is("the jump opens wave 29's second side, in the break", W.A("SidesOpen"), 2)
	W.Wait(0.3)
	is("the checkpoint moved for leaving has it", W.Cp().Sides.Open, 2)
	local gone, order = copy(W.Save), W.A("SideOrder")
	W.From = {}
	W.StartWave() W.Wait(3)
	W.Die() W.Break(6)
	is("lost: back before wave 14", W.Rules.NextWave(W.RunState), 14)
	is("the side that opened stays open", W.A("SidesOpen"), 2)
	is("its rift too", rifts(W), 2)
	W.From = {}
	W.StartWave() W.Wait(1) W.Beat() W.Break()
	is("still", W.A("SidesOpen"), 2)
	local V = run({ Save = gone, Continue = true, Seed = 99 })
	is("left in the jump: CONTINUE has the same two", V.A("SidesOpen") .. " " .. V.A("SideOrder"), "2 " .. order)
	is("at the same wave", V.Rules.NextWave(V.RunState), 14)
	clean(W, "gamble") clean(V, "gamble, left")
end

---------------------------------------------------------------- co-op, and the other worlds' angles
do
	local W = run({ NoStart = true })
	rbx.task.spawn(function() W.Run:StartRun({ PartySize = 3 }) end)
	check("a co-op run starts", W.Break(20))
	is("co-op", W.A("IsCoop"), true)
	is("one side too", W.A("SidesOpen"), 1)
	for _, p in ipairs(W.Problems()) do -- (the bench has no roll station model)
		check("co-op: no errors", string.find(p, "Co-op shop model", 1, true) ~= nil, p)
	end
	for _, w in ipairs(W.req("ReplicatedStorage/Shared/Data/Worlds").List) do
		is(w.Id .. " has a side for every opening", #w.Map.SpawnAngles, #W.SR.OpenAt(w))
	end
end

print(("sides_tests: %d passed, %d failed"):format(passed, bad))
if bad > 0 then error("failed", 0) end
