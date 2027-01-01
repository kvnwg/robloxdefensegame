--!nocheck
-- show_tests.luau: runs the client side of the new turrets in the pretend client of world.luau: the real TurretShowController,
-- TurretFx, the shows and the real EnemyAnimController. Run from the repo root:
--   lune run tools/turrets/show_tests.luau        all of it (3 minutes), or in 6 parts (each half a minute):
--   for i in 1 2 3 4 5 6; do lune run tools/turrets/show_tests.luau $i/6; done
--   lune run tools/turrets/show_tests.luau <Id> [Id ...]    G for these turrets only (J: only the crowds)
--   A. messages: unknown turrets and names are skipped, one bad message doesn't stop the rest
--   B. the first three shows with their act's messages: no warning, everything comes down again, no Instance made once warm
--   C. one BulkMoveTo a frame for all turrets; far ones less often, ones out of view not at all
--   D. what a rarity may show: cubes, sounds, shaking, the screen; Settings > Performance
--   E. held monsters: every pose ends, "Gone" never stays hidden, one that died in there never shows again, shrugs
--   F. turrets that go in the middle of a throw
--   G. the real acts (Services.Acts, in harness.luau) fight, the shows get every message they send (replay.luau): each has a
--      handler, none warns, and what the server hits with is where the client draws it
--   H. the example builders copy from TURRET-BUILD.md
--   I. a carried monster is where the show says and comes down where the server puts it; actors and ropes
--   J. many shows at once (crowd.luau): the budget is kept, yours are complete, no part of a show is missing, nothing is left lying about
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local W = require("./world")
local V, CF = roblox.Vector3.new, roblox.CFrame.new
local Rarities = W.Shared("Data", "Rarities")
local Cfg = W.Shared("Data", "TurretShow")
local Rules = W.Shared("Data", "TurretActRules")

local PART, PARTS = (process.args[1] or "1/1"):match("^(%d+)/(%d+)$")
PART, PARTS = tonumber(PART), tonumber(PARTS)
local ONLY = not PART and {} or nil -- (Ids: only their part of G)
for _, id in ipairs(ONLY and process.args or {}) do ONLY[id] = true end
PART, PARTS = PART or 1, PARTS or 1
local pass, fail = 0, 0
local function check(name, cond, detail)
	if cond then pass += 1 return end
	fail += 1
	print("FAIL " .. name .. (detail ~= nil and (": " .. tostring(detail)) or ""))
end
local function run(seconds, fn)
	for _ = 1, math.ceil(seconds * 60) do
		if fn then fn() end
		W.Step(1 / 60)
	end
end
local function warned() -- the warnings since the last call
	local list = table.concat(W.Warns, " | ")
	table.clear(W.Warns)
	return list
end
local realPrint = print

W.Start()
local Stage = W.Require("TurretFx.Stage")
W.Camera.CFrame = CF(0, 14, -34) * roblox.CFrame.Angles(0, math.pi, 0) * roblox.CFrame.Angles(math.rad(-14), 0, 0)

---------------------------------------------------------------- each show's messages, as its act sends them
local SEND = {}
function SEND.RockGoat(m, A)
	W.Send(m, "Butt", V(0, 0, -14), A.Windup)
	run(A.Windup)
	W.Send(m, "Rock", V(0, 3, -3), 0.4, 3.5, { V(0, 0, -14), V(1, 0, -26), V(8, 0, -30) }, 1.6)
	run(0.4)
	W.Send(m, "Thump", V(0, 1.4, -14), 3)
	run(2.6)
end
local ball = 0
function SEND.SnowballRoller(m, A)
	ball += 1
	local g = W.Monster(V(0, 0, -20))
	W.Send(m, "Roll", ball, V(0, 2.3, -3), 0.45, { V(0, 0, -4), V(0, 0, -30) }, A.Speed)
	run(0.8)
	W.Send(m, "Pick", ball, { g, false }, A.Radius + 2 * A.Wider)
	run(0.3)
	W.Send(m, "Pick", ball, {}, A.Radius + 5 * A.Wider) -- (a message between got lost)
	run(0.2)
	if ball % 2 == 0 then W.Send(m, "Burst", ball, V(0, 1, -20), A.Burst, 5) end -- (every other one gets lost: it ends by itself)
	run(2)
	g:Destroy()
end
function SEND.DiscoBall(m, A)
	m:SetAttribute("Act_Ball", V(0, A.Hang, -18))
	m:SetAttribute("Act_Drop", W.Now + 1.5)
	for i = 1, 5 do
		W.Send(m, "Beat", i % 2 == 1 and 4)
		if i == 3 then
			m:SetAttribute("Act_Ball", V(5, A.Hang, -20))
			W.Send(m, "Drop", V(2, 0, -19), {})
		end
		run(A.Every)
	end
end

---------------------------------------------------------------- A
do
	local m = W.Place("RockGoat", CF(0, 0, 0))
	run(0.1)
	print = function() end
	W.Remote.OnClientEvent:Fire(W.Now, { { 9999, "Rock", 1 }, { m:GetAttribute("ShowId"), "NoSuchThing", 1 }, { m:GetAttribute("ShowId"), "Rock" } })
	print = realPrint
	check("bad arguments are told once", #W.Warns == 1, #W.Warns)
	warned()
	W.Remote.OnClientEvent:Fire(W.Now, { { m:GetAttribute("ShowId"), "Rock" }, { m:GetAttribute("ShowId"), "Butt", V(0, 0, -9), 0.3 } })
	check("not again", #W.Warns == 0, #W.Warns)
	local n = #W.Sounds
	run(0.1)
	check("the message after a bad one is played", W.Sounds[n] and W.Sounds[n].Name == "GoatSnort")
	m:SetAttribute("ShowId", 777)
	W.Send(m, "Butt", V(0, 0, -9), 0.3)
	check("a new ShowId is followed", W.Sounds[#W.Sounds] and #W.Sounds == n + 1, #W.Sounds - n)
	run(1)
	m:Destroy()
	run(0.1)
	W.Send(m, "Butt", V(0, 0, -9), 0.3)
	check("a turret that went is skipped", warned() == "")
end

---------------------------------------------------------------- B
for _, id in ipairs({ "RockGoat", "SnowballRoller", "DiscoBall" }) do
	for _, mutation in ipairs({ "", "Golden" }) do
		local m, item = W.Place(id, CF(0, 0, 0))
		m:SetAttribute("Mutation", mutation)
		run(0.1)
		for _ = 1, 3 do SEND[id](m, item.Act) end
		run(1.5)
		local before = W.Made
		for _ = 1, 3 do SEND[id](m, item.Act) end
		run(1.5)
		local monsters = id == "SnowballRoller" and 3 or 0
		-- (a goblin the test itself makes)
		local g = W.Made
		W.Monster(V(0, 0, 0)):Destroy()
		local perMonster = W.Made - g
		check(id .. " " .. mutation .. ": no Instances once warm", g - before == monsters * perMonster, g - before - monsters * perMonster)
		local throws, cubes = W.Pools.Counts()
		check(id .. " " .. mutation .. ": all back in the pools", throws == 0 and cubes == 0, throws .. " throws, " .. cubes .. " cubes")
		check(id .. " " .. mutation .. ": no warnings", #W.Warns == 0, warned())
		m:Destroy()
		run(0.2)
	end
end
do -- a golden goat throws a golden boulder, a plain one a stone one
	local function colour(mutation)
		local m, item = W.Place("RockGoat", CF(0, 0, 0))
		m:SetAttribute("Mutation", mutation)
		run(0.1)
		W.Send(m, "Rock", V(0, 3, -3), 0.4, 3.5, { V(0, 0, -14), V(1, 0, -26) }, 1.6)
		run(0.2)
		local metal, n = 0, 0
		for _, p in ipairs(W.Workspace:GetDescendants()) do
			if p.Name == "Boulder" and p:IsA("BasePart") and not p:IsDescendantOf(m) and p.CFrame.Position.Magnitude < 100 then
				n += 1
				if p.Material == roblox.Enum.Material.Metal then metal += 1 end
			end
		end
		run(2.5)
		m:Destroy()
		run(0.1)
		return n > 0 and metal / n
	end
	check("golden boulder", colour("Golden") == 1)
	check("plain boulder", colour("") == 0)
end

---------------------------------------------------------------- C
do
	local list = {}
	for i = 1, 12 do list[i] = W.Place(({ "RockGoat", "SnowballRoller", "DiscoBall" })[i % 3 + 1], CF((i - 6.5) * 5, 0, i % 2 * 6)) end
	run(0.3)
	local b = W.Bulk
	run(1)
	check("one BulkMoveTo a frame", W.Bulk - b <= 60, W.Bulk - b)
	local mv = W.Moved
	run(1)
	local near = W.Moved - mv
	local cam = W.Camera.CFrame
	W.Camera.CFrame = CF(0, 40, -170) * roblox.CFrame.Angles(0, math.pi, 0)
	run(0.2)
	mv = W.Moved
	run(1)
	local far = W.Moved - mv
	W.Camera.CFrame = CF(0, 14, -80) -- looks away (one just behind the camera is still posed: what it throws may be in view)
	run(0.2)
	mv = W.Moved
	run(1)
	print(string.format("12 idle turrets: %d parts moved a frame near, %d far, %d out of view", near / 60, far / 60, (W.Moved - mv) / 60))
	check("far ones less often", far < near * 0.4 and far > 0, far .. " of " .. near)
	check("not when out of view", W.Moved == mv, W.Moved - mv)
	W.Camera.CFrame = cam
	run(0.2)
	for _, m in ipairs(list) do m:Destroy() end
	run(0.2)
	check("12 turrets: no warnings", #W.Warns == 0, warned())
end

---------------------------------------------------------------- D
do
	local last = 0
	for _, r in ipairs(Rarities.List) do
		local m, item = W.Place("RockGoat", CF(0, 0, 0), { Rarity = r.Id })
		local s = Stage.new(m, item, {})
		local look = Rules.ShowByTier[r.Id]
		local got = s:Room(1000, 5) + s:Room(1000, 5)
		check(r.Id .. " cubes", got == look.Cubes and got > last, got)
		last = got
		W.Player:SetAttribute("LowFx", true)
		local low = Stage.new(m, item, {})
		check(r.Id .. " cubes, Performance", low:Room(1000, 5) == math.floor(look.Cubes * Cfg.LowShare))
		check(r.Id .. " screen, Performance", low:Screen() == false)
		W.Player:SetAttribute("LowFx", false)
		local n = #W.Shakes
		s:Shake(1, 0.3)
		check(r.Id .. " shake", (#W.Shakes > n) == (r.Order >= 6), #W.Shakes - n)
		check(r.Id .. " screen", s:Screen() == (r.Id == "Infinite"))
		-- the lens: only what may draw over the screen; it fades in, is over in time, and then there is none for a while
		local Lens = W.Require("TurretFx.Lens")
		s.At = W.Now
		local on = s:Lens(1, { Grey = 0.5, Bars = 0.1 })
		check(r.Id .. " lens", (on == true) == (r.Id == "Infinite"), on)
		if on then
			local k0, _ = Lens.Now(W.Now)
			local k1, look1 = Lens.Now(W.Now + 0.5)
			local _, look2 = Lens.Now(W.Now + 1)
			check("the lens fades in and ends", k0 == 0 and k1 == 1 and look1.Grey == 0.5 and look2 == nil)
			check("no second one right after it", s:Lens(1, {}) == false)
			run(0.5)
			local cc = W.Camera:FindFirstChild("TurretLens")
			check("it drains the colour", cc and cc.Enabled and cc.Saturation < -0.45, cc and cc.Saturation)
			run(0.7)
			check("and is off again", cc and not cc.Enabled)
		end
		m:SetAttribute("Owner", 12345)
		local other = Stage.new(m, item, {})
		n = #W.Shakes
		other:Shake(1, 0.3)
		check(r.Id .. " of another player shakes nothing", #W.Shakes == n and not other:Screen())
		n = #W.Sounds
		s:Sound("GoatButt")
		check(r.Id .. " sound", #W.Sounds == n + 1 and W.Sounds[#W.Sounds].Volume <= look.Volume + 1e-6)
		s:Sound("GoatButt", W.Camera.CFrame.Position + V(0, 0, look.Reach + 5))
		check(r.Id .. " not heard far off", #W.Sounds == n + 1)
		m:Destroy()
	end
end

---------------------------------------------------------------- E
do
	local function shown(m)
		for _, p in ipairs(m:GetDescendants()) do
			if p:IsA("BasePart") and p.LocalTransparencyModifier ~= 0 then return false end
		end
		return true
	end
	local function hold(m, kind, seconds)
		m:SetAttribute("HoldUntil", W.Now + seconds)
		m:SetAttribute("HoldKind", kind)
	end
	for _, kind in ipairs({ "Dance", "Slip", "Sleep", "Stuck", "Float", "Shake", "Bell", "Dizzy", "Freeze", "Upside", "SomethingNew" }) do
		local m = W.Monster(V(0, 0, -10))
		run(0.2)
		local body = m:FindFirstChild("Body")
		local at, turned = body.CFrame, 0
		hold(m, kind, 1)
		run(0.9, function()
			local r = at.Rotation:Inverse() * body.CFrame.Rotation
			local _, a = r:ToAxisAngle()
			turned = math.max(turned, math.abs(a), (body.CFrame.Position - at.Position).Magnitude)
		end)
		check(kind .. " is seen", turned > (kind == "Freeze" and 0.01 or 0.06), turned)
		run(0.6)
		check(kind .. " ends", W.Held.Of(m) == nil and (body.CFrame.Position - at.Position).Magnitude < 0.6, (body.CFrame.Position - at.Position).Magnitude)
		m:Destroy()
	end

	local m = W.Monster(V(0, 0, -10))
	run(0.1)
	hold(m, "Gone", 1)
	run(0.1)
	check("Gone hides", not shown(m))
	run(1.1)
	check("shown when the time has passed", shown(m))
	run(1)
	check("nothing left of it", W.Held.Of(m) == nil)

	hold(m, "Gone", 1.5)
	run(0.3)
	m:SetAttribute("HoldKind", nil)
	m:SetAttribute("HoldUntil", W.Now)
	run(0.05)
	check("shown when the server lets it go", shown(m))
	run(1)

	hold(m, "Gone", 30)
	run(Cfg.Held.GoneMax + 0.1)
	check("shown after GoneMax, whatever the server says", shown(m))
	run(1)

	hold(m, "Gone", 1)
	run(0.2)
	hold(m, "Dance", 1)
	run(0.1)
	check("shown when another hold takes over", shown(m))
	run(1.5)

	hold(m, "Gone", 1)
	run(0.2)
	m:SetAttribute("Dead", true)
	m.Parent = nil
	run(0.1)
	check("one that died in there stays hidden", not shown(m) and W.Held.Of(m) == nil)

	-- shrunk (TurretFx.Tiny): small, its feet on the ground, and as big as before when the time is up
	for _, size in ipairs({ 1, 3 }) do
		local t = W.Monster(V(0, 0, -10), 0, { Size = size })
		run(0.2)
		local leg, head = t:FindFirstChild("Leg"), t:FindFirstChild("Head")
		local function sole() return leg.CFrame.Position.Y - leg.Size.Y / 2 end
		local tall, low = head.CFrame.Position.Y, sole()
		t:SetAttribute("TinyTo", 0.36)
		t:SetAttribute("TinyUntil", W.Now + 1.5)
		run(1)
		check("tiny: " .. size .. " is small", math.abs(head.CFrame.Position.Y / tall - 0.36) < 0.05, head.CFrame.Position.Y / tall)
		check("tiny: its feet are on the ground", math.abs(sole() - low) < 0.15 * size, sole())
		check("tiny: its walk knows", t:GetAttribute("TinyNow") and math.abs(t:GetAttribute("TinyNow") - 0.36) < 0.01, t:GetAttribute("TinyNow"))
		hold(t, "Slip", 0.4)
		run(0.3)
		check("tiny: held while it is small, near the ground", head.CFrame.Position.Y < 0.6 * tall and head.CFrame.Position.Y > -0.1, head.CFrame.Position.Y)
		run(1)
		check("tiny: big again", math.abs(head.CFrame.Position.Y / tall - 1) < 0.06 and t:GetAttribute("TinyNow") == nil and next(W.Tiny.List) == nil, head.CFrame.Position.Y / tall)
		t:SetAttribute("TinyUntil", W.Now + 9)
		run(0.6)
		t:SetAttribute("TinyUntil", nil)
		run(0.6)
		check("tiny: the server ends it", math.abs(head.CFrame.Position.Y / tall - 1) < 0.06, head.CFrame.Position.Y / tall)
		t:Destroy()
	end

	local s = W.Monster(V(0, 0, -10))
	run(0.2)
	local body, x, most = s:FindFirstChild("Body"), nil, 0
	x = body.CFrame.Position.X
	s:SetAttribute("ShrugAt", W.Now)
	run(0.3, function() most = math.max(most, math.abs(body.CFrame.Position.X - x)) end)
	check("a shrug is seen", most > 0.05, most)
	run(0.3)
	check("and ends", W.Held.Of(s) == nil)
	local p = #W.Puffs
	s:SetAttribute("BurnUntil", W.Now + 1)
	run(1)
	local fires = #W.Puffs - p
	run(1)
	check("burning is seen, and ends", fires > 0 and #W.Puffs - p <= fires + 1, fires .. ", " .. #W.Puffs - p)
	s:Destroy()
	check("held monsters: no warnings", #W.Warns == 0, warned())
end

---------------------------------------------------------------- F
for _, id in ipairs({ "RockGoat", "SnowballRoller", "DiscoBall" }) do
	local m, item = W.Place(id, CF(0, 0, 0))
	run(0.1)
	if id == "RockGoat" then
		W.Send(m, "Rock", V(0, 3, -3), 0.4, 3.5, { V(0, 0, -14), V(1, 0, -26) }, 1.6)
	elseif id == "SnowballRoller" then
		W.Send(m, "Roll", 1, V(0, 2.3, -3), 0.45, { V(0, 0, -4), V(0, 0, -30) }, 24)
	else
		m:SetAttribute("Act_Ball", V(0, item.Act.Hang, -18))
		W.Send(m, "Beat", 3)
		run(1.2)
		W.Send(m, "Drop", V(0, 0, -18), {})
	end
	run(0.3)
	m:Destroy()
	run(4)
	local throws, cubes = W.Pools.Counts()
	check(id .. " goes in the middle of it", throws == 0 and cubes == 0 and #W.Warns == 0, warned())
	local lit = 0
	for _, b in ipairs(W.Workspace:GetDescendants()) do if b.ClassName == "Beam" and b.Enabled then lit += 1 end end
	check(id .. ": its lights are out", lit == 0, lit)
end

-- sold with something in the air (0.2 s) or lying around (1.4 s): a second later all of it is gone
for id, send in pairs({
	BananaMonkey = function(m) W.Send(m, "Toss", 1, 0.12, 0.6, V(0, 0, -18), false) end,
	PopcornPot = function(m) W.Send(m, "Toss", 1, 0.6, { V(0, 0, -18), V(3, 0, -19), V(-3, 0, -17) }) end,
	PaintPopper = function(m, monster) W.Send(m, "Spit", 1, monster, 0.3, V(0, 1, -18)) W.Send(m, "Splat", 1, monster) end,
}) do
	for _, after in ipairs({ 0.2, 1.4 }) do
		local monster, m = W.Monster(V(0, 0, -18)), W.Place(id, CF(0, 0, 0))
		run(0.1)
		send(m, monster)
		run(after)
		local out = W.Pools.Counts()
		check(id .. " has something out", out > 0, out)
		m:Destroy()
		run(1.2)
		local throws, cubes = W.Pools.Counts()
		check(string.format("%s sold after %.1f s: nothing stays behind", id, after), throws == 0 and cubes == 0 and #W.Warns == 0, throws .. ", " .. cubes .. " " .. warned())
		monster:Destroy()
		run(0.2)
	end
end

---------------------------------------------------------------- G
do
	local fs = require("@lune/fs")
	local Replay = require("./replay")
	local function flat(a, b) return math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2) end
	-- the drawn thing of that name nearest to a point, not one of the turret's own
	local function drawn(name, model, at)
		local best = math.huge
		for _, p in ipairs(W.Workspace:GetDescendants()) do
			if p.Name == name and p:IsA("BasePart") and p.CFrame.Position.Y > -500 and not p:IsDescendantOf(model) then best = math.min(best, flat(p.CFrame.Position, at)) end
		end
		return best
	end
	local Eye = W.Require("TurretFx.Eye")
	local function inPicture(at) return Eye.Sees(V(at.X, 1, at.Z), 0) end -- (what is outside it isn't drawn)
	local WHERE = { -- how far the server's thing is from the client's, now
		RockGoat = function(R)
			local most = 0
			for _, r in ipairs(R.Act.Rocks) do if r.Landed and r.Ends > W.Now - 1e6 + 0.05 and inPicture(r.At) then most = math.max(most, drawn("Boulder", R.Model, r.At)) end end
			return most, 0.6
		end,
		SnowballRoller = function(R)
			local most = 0
			for _, b in ipairs(R.Act.Balls) do
				local d = (W.Now - 1e6 - b.From) * R.Act.A.Speed
				local at = d > 0 and d < b.Length and W.Shared("Util", "ActPath").At(b.Way, d)
				if at and inPicture(at) then most = math.max(most, drawn("Snowball", R.Model, at)) end
			end
			return most, 1
		end,
		DiscoBall = function(R)
			local core = R.Model:FindFirstChild("MirrorCore", true)
			for _, p in ipairs(R.Model:GetDescendants()) do if p.Name == "MirrorCore" then core = p end end
			return R.Act.Sent and R.Now > 5 and flat(core.CFrame.Position, R.Act.Spot) or 0, 5
		end,
	}
	local BY_WAVE = { GenieLamp = 3, PopUpBook = 6 } -- those with something else every wave, and after how many it starts again
	W.Camera.CFrame = CF(26, 22, -48) * roblox.CFrame.Angles(0, math.pi - 0.5, 0) * roblox.CFrame.Angles(math.rad(-22), 0, 0)
	local acts = fs.readDir("src/ServerScriptService/Services/Acts")
	table.sort(acts)
	for n, f in ipairs(acts) do
		local id = f:match("^(%w+)%.lua$")
		if ONLY and not ONLY[id] or n % PARTS ~= PART % PARTS then continue end -- (each part takes its share of the turrets)
		local show = fs.isFile("src/StarterPlayer/StarterPlayerScripts/Controllers/TurretShows/" .. id .. ".lua") and W.Require("TurretShows." .. id)
		if not show then print("(" .. id .. " has an act and no show yet)") continue end
		-- (the third time a lone boss: what does it do with what is too heavy? The fourth: every wave something else)
		for i, high in ipairs(BY_WAVE[id] and { 9, 0, 9, 9 } or { 9, 0, 9 }) do
			local step, R = Replay(W, id, { Height = high, Mobs = i == 3 and 1 or 30, Boss = i == 3, Health = i == 4 and 8 or nil, Next = i == 4 and 18 / BY_WAVE[id] or nil })
			local most, limit, t0 = 0, 0, W.Now
			local away = false
			local busy, moved = 0, W.Moved -- (the most parts moved in one frame)
			run(18, function()
				busy, moved = math.max(busy, W.Moved - moved), W.Moved
				R.Now = W.Now - t0
				if WHERE[id] then -- (asked before the server's next step: both are at the same moment)
					local d, l = WHERE[id](R)
					most, limit = math.max(most, d), l
				end
				step(1 / 60)
				if i == 2 and not WHERE[id] and (R.Now > 7 and R.Now < 8.5) ~= away then -- (and what if you look the other way in the middle of it)
					away = not away
					W.Camera.CFrame *= roblox.CFrame.Angles(0, math.pi, 0)
				end
			end)
			local n = 0
			for name, times in pairs(R.Got) do
				n += times
				check(id .. " handles " .. name, show.On and show.On[name] ~= nil, "no On." .. name)
			end
			check(id .. " sends something", n > 0)
			check(id .. " replay: no warnings", #W.Warns == 0, warned())
			check(id .. " replay: no server errors", #R.Problems() == 0, table.concat(R.Problems(), " | "))
			check(id .. " is drawn where it hits", most <= limit, string.format("%.2f studs off", most))
			print(string.format("%s from %d studs up%s: %d messages, %d killed, at most %d parts moved in a frame%s", id, high, i == 3 and ", a boss" or i == 4 and ", every wave" or "", n, R.Killed, busy, WHERE[id] and string.format(", at most %.2f studs off", most) or ""))
			R.Stop()
			run(4)
			local throws, cubes = W.Pools.Counts()
			local actors, ropes = W.Actors.Counts()
			local pets = W.Require("TurretFx.Pets").Counts()
			check(id .. " replay: all back in the pools", throws == 0 and cubes == 0 and actors == 0 and ropes == 0 and pets == 0, throws .. ", " .. cubes .. ", " .. actors .. ", " .. ropes .. ", " .. pets)
		end
	end
end

---------------------------------------------------------------- G2: nobody ever sees a garden gnome move
do
	local Replay = require("./replay")
	local here = CF(33, 19, -44) * roblox.CFrame.Angles(0, math.pi - 0.75, 0) * roblox.CFrame.Angles(math.rad(-20), 0, 0)
	W.Camera.CFrame = here
	local step, R = Replay(W, "GardenGnomes", { Height = 9, Mobs = 40, Health = 6 })
	local function inView(at, cam)
		local d = at - cam.Position
		return d.Magnitude < 200 and d.Unit:Dot(cam.LookVector) > math.cos(math.rad(45))
	end
	-- (out of the picture they are put away: TurretFx.Eye; what counts is one that is drawn in two frames, one after the other)
	local was, last, moved, caught, t0 = {}, {}, 0, 0, W.Now
	run(16, function()
		local t = W.Now - t0
		local before = W.Camera.CFrame
		W.Camera.CFrame = t % 4 > 2.4 and here * roblox.CFrame.Angles(0, math.pi, 0) or here
		R.Look(W.Camera.CFrame)
		step(1 / 60)
		for _, d in ipairs(W.Workspace:GetDescendants()) do
			if d.Name == "GnomeCoat" then
				local at, old, seen = d.CFrame.Position, was[d], last[d]
				last[d] = at
				if at.Y < -500 then continue end
				if old and (at - old).Magnitude > 0.01 then
					moved += 1
					if seen.Y > -500 and (inView(at, before) or inView(old, before)) then caught += 1 end -- (it moved in the frame before: that one's camera)
				end
				was[d] = at
			end
		end
	end)
	check("gnomes get about", moved > 3, moved)
	check("nobody ever sees one move", caught == 0, caught .. " of " .. moved)
	check("gnomes: no warnings", #W.Warns == 0, warned())
	R.Stop()
	run(4)
end

---------------------------------------------------------------- H
do
	local Example = require("./example")
	W.AddShow(Example.Id, Example.Show)
	W.Camera.CFrame = CF(0, 14, -34) * roblox.CFrame.Angles(0, math.pi, 0) * roblox.CFrame.Angles(math.rad(-14), 0, 0)
	local m = W.Place(Example.Id, CF(0, 0, 0))
	run(0.1)
	local sounds = #W.Sounds
	for _ = 1, 3 do
		W.Send(m, "Cork", V(0, 2.8, -2.2), V(2, 1.7, -18), 0.6)
		run(0.6)
		W.Send(m, "Bang", V(2, 1.7, -18), 4)
		run(0.6)
	end
	run(2)
	local throws, cubes = W.Pools.Counts()
	check("the example in the document: no warnings", #W.Warns == 0, warned())
	check("the example in the document: it is heard", #W.Sounds - sounds == 6, #W.Sounds - sounds)
	check("the example in the document: all back in the pools", throws == 0 and cubes == 0, throws .. ", " .. cubes)
	m:Destroy()
end

---------------------------------------------------------------- H2: the film of Instant Replay (TurretFx.Replay)
do
	local Replay = W.Require("TurretFx.Replay")
	W.Camera.CFrame = CF(0, 14, -34) * roblox.CFrame.Angles(0, math.pi, 0) * roblox.CFrame.Angles(math.rad(-14), 0, 0)
	local goat = W.Place("RockGoat", CF(0, 0, 0))
	run(2)
	local _, pictures = Replay.Counts()
	check("nobody films: no film", pictures == 0, pictures)
	local film, monster = W.Place("InstantReplay", CF(12, 0, 0)), W.Monster(V(0, 0, -20))
	W.Send(film, "Echo", { monster, monster }, 0.6, 0.1)
	run(0.3)
	local lit = Replay.Counts()
	check("two echoes of one monster", lit > 2 and lit <= 2 * Cfg.Replay.Body, lit)
	run(1.2)
	check("and they go", Replay.Counts() == 0, (Replay.Counts()))
	W.Send(goat, "Rock", V(0, 3, -3), 0.4, 3.5, { V(0, 0, -14), V(1, 0, -26) }, 1.6)
	run(2.2)
	W.Send(film, "Replay", 2.4, 0.5, 1.8, V(0, 0, -14))
	run(0.4)
	check("not before the clapperboard shuts", Replay.Counts() == 0, (Replay.Counts()))
	local most = 0
	run(1.2, function() most = math.max(most, (Replay.Counts())) end)
	check("the rock flies again in light", most > 0 and most < 40, most) -- (the goat's rock: neither the projector's own things nor what stands still)
	W.Send(film, "Flash", V(0, 0, -14))
	run(1.5)
	local left, on = Replay.Counts()
	check("the reel ends, filming goes on", left == 0 and on > 20 and on < 40, left .. ", " .. on)
	film:Destroy()
	run(1.5)
	left, on = Replay.Counts()
	check("it is gone: no film, no light", left == 0 and on == 0, left .. ", " .. on)
	goat:Destroy()
	monster:Destroy()
	check("film: no warnings", #W.Warns == 0, warned())
	run(1)
end

---------------------------------------------------------------- H3: every boss of the game as a pet (TurretFx.Pets, Boss on a Leash)
do
	local Bosses, Pets = require("./bosses"), W.Require("TurretFx.Pets")
	local S = W.Shared("Data", "TurretShow").Pets
	local n, bad, few = 0, {}, {}
	W.Camera.CFrame = CF(0, 14, -34) * roblox.CFrame.Angles(0, math.pi, 0)
	for _, w in ipairs(W.Shared("Data", "Worlds").List) do
		for _, b in ipairs(w.Bosses) do
			for _, id in ipairs(b.EnemyIds or { b.EnemyId }) do
				if not few[id] then
					few[id] = true
					n += 1
					Bosses.Add(W, id)
					local p = Pets.New(id)
					local function fits(size)
						local neck = p:Solve()
						local at = neck.Position
						local wide, high = p.Extent.X * p.Drawn, p.Extent.Y * p.Drawn
						if at ~= at or at.Magnitude > 40 * size or p.Girth <= 0.3 or p.Girth > 8 * size
							or wide > S.Wide * S.Over * size * 1.06 or high > S.High * S.Over * size * 1.06 then table.insert(bad, id) end
					end
					p.CF = CF(0, 0, 0)
					for _, pose in ipairs({ { Sit = 1 }, { Go = 1, Run = 0.3 }, { Limp = 1 }, { Paws = 1.5, Nod = 0.5, Size = 3 } }) do
						p.Sit, p.Go, p.Run, p.Limp, p.Paws, p.Nod, p.Size = 0, 0, 0, 0, 0, 0, 1
						for k, v in pairs(pose) do p[k] = v end
						fits(p.Size)
						W.Step(1 / 30)
					end
					Pets.Free(p)
				end
			end
		end
	end
	print(n .. " bosses can be pets")
	check("every boss can be a pet (" .. n .. ")", n > 40 and #bad == 0, table.concat(bad, " "))
	check("a boss this client hasn't got: none", Pets.New("NoSuchBoss") == nil)
	-- one after the other on one chain, each in the middle of everything
	local dog, leash = W.Place("BossOnALeash", CF(0, 0, 0))
	run(0.2)
	check("no boss yet: eyes in the door", Pets.Counts() == 0 and #W.Warns == 0, warned())
	local at = V(0, 0, -74)
	for i, id in ipairs({ "TuskMatriarch", "SlimeMonarch", "GreatSandWyrm", "VerdantColossus", "FrostWatcher", "MagmaCrab" }) do
		dog:SetAttribute("Act_Boss", id)
		run(0.1)
		check(id .. " is there", Pets.Counts() == 1, Pets.Counts())
		if i % 2 == 0 then
			W.Send(dog, "Big", V(4, 0, -40), 2.26)
			run(1.8)
			W.Send(dog, "Roar")
			run(0.4)
			W.Send(dog, "Slam", V(4, 0, -40))
			run(0.9)
		else
			W.Send(dog, "Sic", at)
			run(1)
			W.Send(dog, "Clang")
			run(0.5)
			W.Send(dog, "Round", 180, 214, 130)
			run(1.1)
		end
		if i < 4 then
			W.Send(dog, "Home")
			run(1.2)
		end
	end
	check("the leash: no warnings", #W.Warns == 0, warned())
	-- somebody else is it: what the rest of us see
	local act = leash.Act.Pilot
	for _, id in ipairs({ "TuskMatriarch", "SlimeMonarch", "GreatSandWyrm", "VerdantColossus", "FrostWatcher", "MagmaCrab" }) do
		dog:SetAttribute("Act_Boss", id)
		local here = V(0, 0, -18)
		dog:SetAttribute("Act_Dog", here)
		W.Send(dog, "Out", here, act.Leap)
		run(act.Leap + 0.1)
		for kind, to in ipairs({ V(10, 0, -44), V(-8, 0, -20), V(4, 0, -50) }) do
			local secs = act.Fly[1] + act.Fly[2] * (to - here).Magnitude
			W.Send(dog, "Throw", to, secs)
			for i = 1, 8 do
				dog:SetAttribute("Act_Dog", here:Lerp(to, i / 8))
				run(secs / 8)
			end
			W.Send(dog, "Catch", to, kind)
			run(kind == 3 and act.True.Wait or act.Bound)
			W.Send(dog, "Thump", to, kind, 12)
			run(0.3)
			here = to
		end
		W.Send(dog, "Throw", V(20, 0, -30), 0.9)
		run(0.9)
		W.Send(dog, "Miss", V(20, 0, -30))
		run(0.5)
		dog:SetAttribute("Act_Dog", nil)
		W.Send(dog, "Out")
		run(1.2)
		check(id .. " fetches, and goes home", Pets.Counts() == 1 and #W.Warns == 0, warned())
	end
	dog:Destroy()
	run(3)
	local actors, ropes = W.Actors.Counts()
	check("the leash: all gone", Pets.Counts() == 0 and actors == 0 and ropes == 0, Pets.Counts() .. ", " .. actors .. ", " .. ropes)
end

---------------------------------------------------------------- I
do
	local function hold(m, seconds)
		m:SetAttribute("HoldUntil", W.Now + seconds)
		m:SetAttribute("HoldKind", "Gone")
	end
	local function visible(m)
		for _, p in ipairs(m:GetDescendants()) do
			if p:IsA("BasePart") and p.LocalTransparencyModifier ~= 0 then return false end
		end
		return true
	end
	local turret, item = W.Place("RockGoat", CF(0, 0, 0))
	local s = Stage.new(turret, item, {})
	for _, first in ipairs({ "message", "attribute" }) do
		local m = W.Monster(V(0, 0, -10))
		run(0.2)
		local body = m:FindFirstChild("Body")
		local function fly(k) return CF(0, 6 + 4 * k, -10 + 8 * k) end
		s.At = W.Now
		if first == "message" then
			s:Carry(m, 1, fly)
			run(0.1)
			check("a carry waits for the server's word", (body.CFrame.Position - V(0, 6, -10)).Magnitude > 2)
			hold(m, 1.6)
		else
			hold(m, 1.6)
			run(0.1)
			check("hidden until the message comes", not visible(m))
			s:Carry(m, 1, fly)
		end
		run(0.4)
		local k = (W.Now - s.At) / 1
		local off = (body.CFrame.Position - fly(k).Position).Magnitude
		check(first .. " first: it is where the show has it", visible(m) and off < 0.6, off)
		run(0.75)
		check("hidden when the show is over and it isn't back yet", not visible(m))
		W.Go(m, V(5, 0, -3), 0)
		m:SetAttribute("HoldKind", nil)
		m:SetAttribute("HoldUntil", W.Now)
		run(0.05)
		check("it lies where the server put it", visible(m) and (body.CFrame.Position - V(5, body.CFrame.Position.Y, -3)).Magnitude < 2.5, body.CFrame.Position)
		run(1)
		check("and stands up again", W.Held.Of(m) == nil and body.CFrame.UpVector.Y > 0.9, body.CFrame.UpVector.Y)
		m:Destroy()
	end
	local m = W.Monster(V(0, 0, -10))
	run(0.1)
	hold(m, 0.5)
	s.At = W.Now
	s:Carry(m, 0.5, function() error("on purpose") end)
	run(0.1)
	check("a carry that breaks hides it and is told once", #W.Warns == 1 and not visible(m), #W.Warns)
	warned()
	run(1.5)
	check("and it comes back all the same", visible(m))
	m:Destroy()

	-- actors: groups move, everything goes back
	local show = { Props = { Bird = function(k)
		k:Box(nil, "Body", 0, 0, 0, 1, 1, 1, k.C.White)
		k:Group("Wing", nil, 0.5, 0, 0)
		k:Box("Wing", "Feather", 1, 0, 0, 1, 0.2, 1, k.C.Red)
	end } }
	local st = Stage.new(turret, item, show)
	local before = W.Made
	for round = 1, 2 do
		local a = st:Actor("Bird", 2)
		a.CF = CF(3, 4, 5)
		a.Groups.Wing.CF = roblox.CFrame.Angles(0, 0, math.pi / 2)
		run(0.1)
		local found
		for _, p in ipairs(W.Workspace:GetDescendants()) do if p.Name == "Feather" and p:IsA("BasePart") then found = p end end
		local want = V(3 + 0.5 * 2 * st.Scale, 4 + 0.5 * 2 * st.Scale, 5)
		check("a group of an actor turns about its pivot, " .. round, found and (found.CFrame.Position - want).Magnitude < 0.01, found and found.CFrame.Position)
		check("and is as big as asked", math.abs(found.Size.X - 2 * st.Scale) < 0.01, found.Size.X)
		st:Free(a)
		if round == 1 then before = W.Made end
	end
	check("the second one is the first one again", W.Made == before, W.Made - before)
	local list = {}
	for i = 1, Cfg.MaxActors + 20 do list[i] = st:Actor("Bird") or nil end
	check("not more than the cap", (W.Actors.Counts()) == Cfg.MaxActors, (W.Actors.Counts()))
	st:Rope("line", { V(0, 0, 0), V(0, 3, 0), V(4, 3, 0) }, 0.4, 0.2)
	run(0.1)
	local ropes, long = 0, 0
	for _, p in ipairs(W.Workspace:GetDescendants()) do
		if p.Name == "ShowRope" and p.CFrame.Position.Y > -500 then ropes, long = ropes + 1, math.max(long, p.Size.Z) end
	end
	check("a rope has a block a piece", ropes == 2 and math.abs(long - 4) < 0.4, ropes .. ", " .. long)
	st:Clear()
	run(0.1)
	local a, r = W.Actors.Counts()
	check("they go with the turret", a == 0 and r == 0, a .. ", " .. r)
	turret:Destroy()
	run(0.2)
	check("carried things: no warnings", #W.Warns == 0, warned())
end

---------------------------------------------------------------- J: many shows at once (TurretFx.Eye, TurretFx.Director)
do
	local Replay, Crowd = require("./replay"), require("./crowd")
	local Kit = W.Require("MonsterFx.Kit")
	local B = Cfg.Budget
	local stages, refused = {}, {}
	local new = Stage.new
	Stage.new = function(...)
		local s = new(...)
		stages[s] = true
		return s
	end
	for _, what in ipairs({ "Actor", "Throw", "Rope" }) do
		local fn = Stage[what]
		Stage[what] = function(s, a, points, ...)
			local out = fn(s, a, points, ...)
			local got = out
			if what == "Rope" then got = s.Ropes[a] or not points end
			if not got and not s.Gone then refused[s.Item.Id .. " " .. a] = true end
			return out
		end
	end
	local moved = 0
	W.OnBulk = function(parts) for _, p in ipairs(parts) do if p.Name ~= "Chunk" then moved += 1 end end end
	local function names(t)
		local l = {}
		for k, v in pairs(t) do table.insert(l, tostring(k) .. (v == true and "" or " " .. tostring(v))) end
		table.sort(l)
		return table.concat(l, ", ")
	end
	-- (how far a group of a turret is from where its show has it, in steps that can just be seen there)
	local Eye = W.Require("TurretFx.Eye")
	local function off(s)
		local most = 0
		for _, g in ipairs(s.List) do
			if g.Drawn == 1 and g.DrawnLong == 1 and g.Parts[1] and Eye.Sees(g.World.Position, 0.1) then
				local at = (g.World * g.Off[1]).Position
				most = math.max(most, (g.Parts[1].CFrame.Position - at).Magnitude / Eye.Small(s.Hitbox.Position))
			end
		end
		return most
	end

	-- who, seconds, budget it must keep to, o = { Low, Phone, Pilot = the turret you are on, Ground = nobody has a wall }
	local function fight(who, seconds, budget, o)
		local label = (who .. (o.Low and ", Performance" or "") .. (o.Pilot and ", on the " .. o.Pilot or ""))
		table.clear(stages)
		table.clear(refused)
		W.Player:SetAttribute("LowFx", o.Low or nil)
		Crowd.Camera(W, who)
		local id, options = Crowd.Fight(W, who, { Alive = 60 })
		local step, R = Replay(W, id, options)
		local mean, over, frames, worst, t0 = 0, 0, 0, 0, W.Now
		local cheaper, mine, jumps, far, was, playing = {}, {}, {}, 0, {}, {}
		while W.Now - t0 < seconds do
			step(1 / 60)
			moved = 0
			W.Step(1 / 60)
			if o.Pilot and W.Now - t0 > 0.5 then
				for s in pairs(stages) do if s.Own and s.Item.Id == o.Pilot then s.Model:SetAttribute("MannedBy", W.Player.UserId) end end
			end
			for s in pairs(stages) do
				local d = s.Duty
				if d.Level > 0 and W.Now - t0 > 1.5 then
					local t = s.Own and mine or cheaper
					t[s.Item.Id] = math.max(t[s.Item.Id] or 0, d.Level)
				end
				-- (it changes between two shows, or after Wait seconds)
				if was[s] and was[s] ~= d.Level and playing[s] and W.Now - d.Since < B.Wait and d.Level > 0 then jumps[s.Item.Id] = true end
				was[s], playing[s] = d.Level, next(s.Plays) ~= nil
				if s.Shown and d.Level == 0 and not d.Rest then far = math.max(far, off(s)) end
			end
			mean += (moved - mean) * 1 / 15
			if W.Now - t0 > 5 then
				frames += 1
				worst = math.max(worst, mean)
				if moved > budget * 1.15 then over += 1 end
			end
		end
		print(string.format("%s: up to %.0f parts a frame (mean of a quarter of a second), budget %d, %d of %d frames over it by more than 15%%; made cheaper: %s; of yours: %s",
			label, worst, budget, over, frames, names(cheaper), names(mine)))
		-- (several big ones that begin in the same moment go over it for a quarter of a second)
		check(label .. ": the budget is kept", worst <= budget * 1.15 and over <= frames * 0.05, string.format("%.0f, %d frames over", worst, over))
		check(label .. ": no part of a show is missing", next(refused) == nil, names(refused))
		check(label .. ": a show keeps what it began with", next(jumps) == nil, names(jumps))
		check(label .. ": what is drawn is where the show has it", far < 1.01, string.format("%.2f steps off", far))
		check(label .. ": no warnings", #W.Warns == 0, warned())
		check(label .. ": no server errors", #R.Problems() == 0, table.concat(R.Problems(), " | "))
		R.Stop()
		run(5)
		local throws, cubes = W.Pools.Counts()
		local actors, ropes = W.Actors.Counts()
		check(label .. ": all back in the pools", throws + cubes + actors + ropes == 0, table.concat({ throws, cubes, actors, ropes }, ", "))
		local left = {}
		for _, p in ipairs(Kit.Folder():GetDescendants()) do
			if p:IsA("BasePart") and p.Name ~= "Anchor" and p.CFrame.Position.Y > -500 and p.Transparency < 1 then left[p.Name] = (left[p.Name] or 0) + 1 end
		end
		check(label .. ": nothing is left lying about", next(left) == nil, names(left))
		W.Player:SetAttribute("LowFx", nil)
		return mine, cheaper
	end

	if PART == 2 % PARTS or ONLY and ONLY.J then
		local mine = fight("a", 16, B.Desktop, {})
		check("your own six are always complete", next(mine) == nil, names(mine))
		local mine = fight("a", 16, B.Low, { Low = true, Pilot = "MoonWinch" })
		check("the one you are on is complete, on Performance too", next(mine) ~= nil and mine.MoonWinch == nil, names(mine))
	end
	if PART == 3 % PARTS or ONLY and ONLY.J then
		local mine, cheaper = fight("b", 16, B.Desktop, {})
		check("among four players yours are complete, others' cheaper", next(mine) == nil and next(cheaper) ~= nil, names(mine))
	end
	if PART == 1 % PARTS or ONLY and ONLY.J then
		-- with nothing to spend at all, what hits is still drawn where it hits
		local most = B.Desktop
		B.Desktop = 0
		local ball, worst = 0, 0
		table.clear(stages)
		local id, options = "SnowballRoller", { Height = 9, Mobs = 30 }
		local step, R = Replay(W, id, options)
		W.Camera.CFrame = CF(26, 22, -48) * roblox.CFrame.Angles(0, math.pi - 0.5, 0) * roblox.CFrame.Angles(math.rad(-22), 0, 0)
		run(12, function()
			for _, b in ipairs(R.Act.Balls) do
				local d = (W.Now - 1e6 - b.From) * R.Act.A.Speed
				if d > 0 and d < b.Length then
					local at, near = W.Shared("Util", "ActPath").At(b.Way, d), math.huge
					for _, p in ipairs(Kit.Folder():GetDescendants()) do
						if p.Name == "Snowball" and p:IsA("BasePart") then near = math.min(near, math.sqrt((p.CFrame.Position.X - at.X) ^ 2 + (p.CFrame.Position.Z - at.Z) ^ 2)) end
					end
					ball, worst = ball + 1, math.max(worst, near)
				end
			end
			step(1 / 60)
		end)
		local level, every = 0, 0
		for s in pairs(stages) do
			level = math.max(level, s.Duty.Level)
			s.Duty.Own = false -- (somebody else's now)
		end
		run(3, function() step(1 / 60) end)
		for s in pairs(stages) do every = math.max(every, s.Duty.Every) end
		check("somebody else's is posed in every third frame then", every == 3, every)
		for _ = 1, 120 do step(1 / 30) W.Step(1 / 30) end
		every = 0
		for s in pairs(stages) do every = math.max(every, s.Duty.Every) end
		check("but on a phone with 30 frames a second in every second one", every == 2, every)
		check("your own never go below their last step", level == B.OwnMost, level)
		check("a cheap ball rolls where it hits", ball > 60 and worst < 1, string.format("%d looks, %.2f studs off", ball, worst))
		R.Stop()
		run(4)
		B.Desktop = most
	end
	W.OnBulk = nil
end

print(string.format("%d passed, %d failed", pass, fail))
process.exit(fail == 0 and 0 or 1)
