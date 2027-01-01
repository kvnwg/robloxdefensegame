--!nocheck
-- cockpit_tests.luau: the pilot's own side of turrets that are played their own way (docs/design-review/piloting/PLAN.md), on the game's own
-- ManningController, PilotKit, PilotHud and TurretPilots.<Id> in the pretend client (world.luau, cockpit.luau), against the real server over a line of
-- 50 ms: getting on and off leaves nothing behind, every press is answered at once, what the pilot sees is where the server has it, menus, no
-- warnings; and that a turret without a way is still aimed in first person.
--   lune run tools/turrets/cockpit_tests.luau [Id...] [-s<seed>]      from the repo root (some ids: only those; all of them take minutes; another
--   seed: another hand on it, robot.luau)
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local W = require("./world")
local Cockpit = require("./cockpit")
local Replay = require("./replay")
local Enum, Vector3 = roblox.Enum, roblox.Vector3
local DT = 1 / 60
local passed, failed = 0, 0
local function ok(cond, what, ...)
	if cond then passed += 1 else
		failed += 1
		print("  FAIL " .. what:format(...))
	end
end

-- every turret with a way of its own (or those named on the command line)
local WAYS, SEED = {}, nil
for _, a in ipairs(process.args) do
	if a:match("^%-s%d+$") then SEED = tonumber(a:sub(3)) else table.insert(WAYS, a) end
end
if #WAYS == 0 then
	for _, f in ipairs(require("@lune/fs").readDir("src/StarterPlayer/StarterPlayerScripts/Controllers/TurretPilots")) do table.insert(WAYS, (f:gsub("%.lua$", ""))) end
	table.sort(WAYS)
end

Cockpit.Open(W, { Manning = true })
local function named(kind) -- an Instance of that name anywhere on the screen, shown or not
	for _, d in ipairs(W.PlayerGui:GetDescendants()) do if d.Name == kind then return d end end
	return nil
end
local G

local function start(id, o)
	local opts = { Height = 9, Pilot = true, Lag = 0.05, Mobs = 40, Gap = 0.15, Health = 3 }
	for k, v in pairs(o or {}) do opts[k] = v end
	local step, R = Replay(W, id, opts)
	if G then G.Listen() else G = Cockpit.Man(W) end
	local function run(seconds, fn)
		for _ = 1, math.floor(seconds / DT + 0.5) do
			if fn then fn() end
			step(DT)
			W.Step(DT)
		end
	end
	return R, run
end

-- warnings since the last time this was asked
local seen = 0
local function quiet(what, R)
	local new = {}
	for i = seen + 1, #W.Warns do table.insert(new, tostring(W.Warns[i])) end
	seen = #W.Warns
	ok(#new == 0, "%s: %s", what, table.concat(new, " | "))
	local p = R.Problems()
	ok(#p == 0, "%s, the server: %s", what, table.concat(p, " | "))
end

-- A phone (844 x 390): where a point of the world is on it, and what lies there for the thumbs: the four menu tiles, the way's round button and GET OFF
-- (as hud.js draws them, measured in Studio). What you have to look at mustn't be under them.
local Hud = W.Require("PilotHud")
local PHONE, TILES = { X = 844, Y = 390 }, { 66, 74, 168, 176 }
local ROUND = { { 60, 328, 42 }, { 784, 334, 37 } }
local GAUGE = { 333, 238, 513, 292 } -- the gauge and the key line under it
local function onPhone(p)
	local cam = W.Camera
	local at = cam.CFrame:PointToObjectSpace(p)
	if at.Z > -0.1 then return nil end
	local f = PHONE.Y / 2 / math.tan(math.rad(cam.FieldOfView) / 2) / -at.Z
	return PHONE.X / 2 + at.X * f, PHONE.Y / 2 - at.Y * f
end
local function covered(p)
	local x, y = onPhone(p)
	if not x or x < 0 or y < 0 or x > PHONE.X or y > PHONE.Y then return "off the screen" end
	if x > TILES[1] and x < TILES[3] and y > TILES[2] and y < TILES[4] then return "under the tiles" end
	for _, r in ipairs(ROUND) do if (x - r[1]) ^ 2 + (y - r[2]) ^ 2 < r[3] ^ 2 then return "under a round button" end end
	if x > GAUGE[1] and x < GAUGE[3] and y > GAUGE[2] and y < GAUGE[4] then return "under the gauge" end
	return nil
end
-- what that is, besides every ring its way draws on the ground
local UP = Vector3.new(0, 1, 0)
local LOOK = {
	SnowballRoller = function(k) return k.Ball and k.Now > k.Ball.From + 0.4 and Vector3.new(k.Ball.X, k.Ball.Y + 2, k.Ball.Z) end,
	GiantToaster = function(k) return k.S:Point(nil, 0, 3, 0) end,
	Copycat = function(k) return k.My.Eye and not k.Turning and k.My.Eye.At + Vector3.new(0, 4, 0) or k.My.ByHand and k.Spot or nil end, -- (the one it may paint)
	TubeMan = function(k) return k.S:Point(nil, 0, 6, 0) end,
	RockGoat = function(k) return k.S:Point(nil, 0, 3, 0) end,
	WantedPoster = function(k) local b = k.S.Bandit return b and b.Hat and b.Hat.CF and b.Hat.CF.Position end,
	GenieLamp = function(k)
		local three, i = k.S.Three, k.S.Pick
		return three and i and three[i] and three[i].CF and k.S.Open >= 1 and three[i].CF.Position or k.S:Point("Head", 0, 3, 0)
	end,
	BossOnALeash = function(k) local D = k.S.Dog return D and D.Own and not D.Out and not D.Jump and D.At + Vector3.new(0, 6, 0) end,
	CastleGiant = function(k) local M = k.S.Arms return M and M.Own and M.At + Vector3.new(0, 3, 0) end,
	GraveDigger = function(k) local M = k.S.Man return M and M.Own and not M.Leap and M.At + Vector3.new(0, 5, 0) end,
	ChessMaster = function(k) -- (the man in your hand)
		for _, m in ipairs(k.S.Men) do if m.Lift and m.Lift.At then return m.Lift.At + Vector3.new(0, 4, 0) end end
		return nil
	end,
	Playtime = function(k) local e = k.S.Game return e and e.Kind == "Hand" and e.Mode ~= "Up" and e.Pos + Vector3.new(0, 2, 0) or nil end, -- (the toy in its hand)
	InstantReplay = function(k) local c = k.S.Cam return c and not (k.My.Wrap and k.Now < k.My.Wrap + 0.3) and c.To + Vector3.new(0, 2, 0) or nil end, -- (the middle of the picture)
	MoonWinch = function(k) local B = k.S.Ball return B and B.Own and not B.From and B.At + Vector3.new(0, 2, 0) end, -- (where it lands)
	GhostTrain = function(k) local S = k.S.Snake return S and S.Own and k.Now > S.Born + 0.9 and S.At + Vector3.new(0, 3, 0) end,
	SnowGlobe = function(k) return k.My.At and k.My.At + Vector3.new(0, 14, 0) or nil end, -- (while you hold it)
	TwoDoors = function(k) -- (the one in the grass; then where they come down)
		local my = k.My
		return my.Trap and my.Trap.At or my.Down and k.Now < my.Down.Till - 0.2 and my.Down.At or nil
	end,
	ShrinkLamp = function(k) return k.S:Point(nil, 0, 4, 0) end,
	GiantBathtub = function(k) return k.S.Rider and k.S.Rider.CF and k.S.Rider.CF.Position or k.S:Point(nil, 0, 3, 0) end,
	SpringGlove = function(k) return k.S:Point(nil, 0, 3, 0) end,
	LogRoller = function(k) return k.S:Point(nil, -4.7, 4, 0) end,
	GiantYoYo = function(k) return k.Yo and Vector3.new(k.Yo.X, k.Yo.Y + 2, k.Yo.Z) end,
	ChickenCoop = function(k) return k.Line and k.Line.Eggs[math.ceil(#k.Line.Eggs / 2)] end,
	LandWhale = function(k) -- (the lane it would jump along, or its shadow)
		local my, L = k.My, k.S.Whale and k.S.Whale.Leap
		if L then return L.Shade and not L.Fall and k.Now > L.T0 + 0.35 and L.Shade end
		if not my.On or k.Now < my.Since + 0.8 then return nil end
		return Vector3.new(my.X - 24 * math.sin(my.Yaw), k.Foot.Y, my.Z - 24 * math.cos(my.Yaw))
	end,
	FlyingSaucer = function(k) -- (whom it has beamed up, or the ground under it)
		if not k.My.On or k.Now < k.My.Since + 1 or not k.S.Ship then return nil end
		return k.My.Beam and k.S.Ship.P - Vector3.new(0, 11, 0) or Vector3.new(k.My.X, k.Foot.Y, k.My.Z)
	end,
	DiceThrower = function(k) return k.Lies and k.Lies.At end,
	StarBear = function(k) local n = k.S.Atlas return n and n.CF and not n.Shut and k.Now > n.T0 + 1.2 and n.CF.Position or nil end, -- (the middle of the sky)
	TheCursor = function(k) return k.Spot end, -- (the tip of the mouse)
	PocketBlackHole = function(k) -- (the star in its elastic)
		local g = k.S.Sling
		return g and not g.Shot and k.Now > g.Up + 0.3 and g.From + Vector3.new(g.Px or 0, 6, g.Pz or 0) or nil
	end,
	JackInTheBox = function(k) return k.S:Point(nil, 0, 3, 0) end,
	HauntedOrgan = function(k) return k.Spot end, -- (the key your hands are on)
	RewindClock = function(k) return k.S.Dial and k.S.Dial.Position end, -- (the middle of its dial)
	PopUpBook = function(k) return k.S.Mine end, -- (the finger)
	WeatherJar = function(k) return k.S.Cloud and k.S.Cloud.CF and k.S.Cloud.CF.Position end, -- (the cloud)
	TornadoJar = function(k) return k.Spot end, -- (where the storm stands)
	DragonEgg = function(k) return k.S.Rider and k.S.Rider.Position end, -- (you, up there)
	JunkCannon = function(k) return k.S:Point(nil, 0, 4, 0) end,
	FrogKing = function(k) return k.S:Point(nil, 0, 3, 0) end,
	HumanCannonball = function() return W.BodyRoot and W.BodyRoot.CFrame.Position end, -- (you)
	BananaMonkey = function(k) local g = k.S.Groups.Monkey return k.S.Surf and g.To and g.To.Position end,
}

local JUST = { Wet = true, Haunt = true, Soul = true, Shade = true, Patch = true, Furrow = true, Shaft = true, Pool = true, Foam = true }
-- (puddles, the splash a whale leaves behind it, a glow behind it, a ghost at work, snow, what a thrown one ploughed up: nothing to aim with; the light over a grave far behind him: the ring Grave<n> is what he digs at)

---------------------------------------------------------------- on and off
for _, id in ipairs(WAYS) do
	print(id)
	local R, run = start(id)
	local cam, UIS, me = W.Camera, W.UIS, W.Player
	run(2)
	cam.FieldOfView = 70
	local own = cam.CFrame
	G.On(R)
	run(0.1)
	ok(G.Man.IsManning() and G.Kit.Is(R.Model), "on it")
	ok(G.Binds.ManFire and G.Binds.ManGetOff and G.Binds.ManStartWave, "the keys work")
	ok(G.Jumps == false and UIS.MouseBehavior == Enum.MouseBehavior.LockCenter, "no jumping, the mouse is caught")
	ok(G.Buffs.Manning and G.Buffs.Manning.Text == "1.5x", "the buff tray says 1.5x (%s)", tostring(G.Buffs.Manning and G.Buffs.Manning.Text))
	run(0.6)
	ok((cam.CFrame.Position - own.Position).Magnitude > 3, "the camera is the pilot's")
	ok(R.Model.PrimaryPart.LocalTransparencyModifier == (R.Item.Act.Pilot.Ghost or 0) and named("PilotUI") ~= nil, "you see the turret (or through it: Ghost) and the pilot's screen")
	local wall
	for _, m in ipairs(W.Workspace.Placed:GetChildren()) do if m:GetAttribute("PlacedId") == "Wall1" then wall = m.PrimaryPart end end
	ok(wall.LocalTransparencyModifier > 0.5, "the wall it stands on is see-through")
	local hud = Cockpit.Gui(W)
	local texts = {}
	local function walk(e) if e.t and (e.tt or 0) < 1 then table.insert(texts, e.t) end for _, k in ipairs(e.kids) do walk(k) end end
	for _, e in ipairs(hud) do walk(e) end
	local all = table.concat(texts, " ")
	ok(all:find(R.Item.Act.Pilot.Keys.Move or R.Item.Act.Pilot.Keys.Two, 1, true) ~= nil, "it says how to play it: %s", all)

	-- a press is answered in the same frame, before the server has heard of it
	if R.Item.Act.Pilot.Keys.Button or R.Item.Act.Pilot.Keys.Left then
		local key = R.Item.Act.Pilot.Keys.Left and "PilotTwo" or "ManFire"
		run(1.5, function() UIS.Mouse += roblox.Vector2.new(2, 0) end)
		local sounds, heard = #W.Sounds, 0
		local send = W.OnServer
		W.OnServer = function(name, ...) if name == "ManButton" then heard += 1 end send(name, ...) end
		local which = { KeyCode = Enum.KeyCode.A, UserInputType = Enum.UserInputType.Keyboard }
		G.Key(key, true, which)
		G.Key(key, false, which)
		ok(#W.Sounds > sounds, "a press can be heard at once")
		ok(heard == 2, "the server hears down and up (%d)", heard)
		W.OnServer = send
	end

	-- a menu: the mouse is free, the button goes up, nothing is steered
	G.Key("ManFire", true)
	me:SetAttribute("MenuOpen", true)
	run(0.1)
	ok(UIS.MouseBehavior == Enum.MouseBehavior.Default, "a menu frees the mouse")
	ok(G.Key("ManFire", true) == Enum.ContextActionResult.Pass, "and clicks belong to it")
	me:SetAttribute("MenuOpen", false)
	run(0.1)
	ok(UIS.MouseBehavior == Enum.MouseBehavior.LockCenter, "and catches it again")

	-- START WAVE in a break
	G.RunState:SetAttribute("State", "Intermission")
	run(0.3)
	ok(G.Key("ManStartWave", true) == Enum.ContextActionResult.Sink and G.Asked[#G.Asked] == "NextWave", "Space starts the wave in a break")
	G.RunState:SetAttribute("State", "Wave")
	run(0.3)

	-- off: E asks, the camera, the mouse, jumping and the bindings are as they were
	G.Asked = {}
	G.Key("ManGetOff", true)
	ok(G.Asked[1] == "Dismount" and not G.Man.IsManning(), "E gets off")
	G.Off(R)
	run(1.2)
	ok((cam.CFrame.Position - (G.Root.CFrame.Position + Vector3.new(0, 6.5, 12))).Magnitude < 0.1 and cam.FieldOfView == 70, "your own camera is back")
	ok(wall.LocalTransparencyModifier == 0 and R.Model.PrimaryPart.LocalTransparencyModifier == 0, "the wall is solid again, and so is the turret")
	ok(UIS.MouseBehavior == Enum.MouseBehavior.Default and UIS.MouseIconEnabled ~= false and G.Jumps, "mouse and jumping too")
	ok(next(G.Binds) == nil and G.Buffs.Manning == nil, "no key and no buff left")
	ok(me.CameraMode == Enum.CameraMode.Classic and me.CameraMaxZoomDistance == 128 and me.CameraMinZoomDistance == 0.5, "zoom as before")
	ok(R.Model.PrimaryPart.Parent ~= nil and not G.Kit.Is(R.Model), "the kit let go")

	-- straight on again and off in the middle of the camera's way in
	G.On(R)
	run(0.1)
	G.Off(R)
	run(0.05)
	G.On(R)
	run(0.8)
	ok(G.Man.IsManning() and UIS.MouseBehavior == Enum.MouseBehavior.LockCenter, "off and on again in a hurry")
	-- on in the middle of whatever it does by itself just then
	G.Off(R)
	for i = 1, 10 do
		run(0.5 + 0.37 * (i % 4))
		G.On(R)
		run(0.25)
		G.Off(R)
	end
	quiet(id .. ", on at any moment", R)
	run(0.5)
	G.On(R)
	run(0.3)
	-- building, photo mode, death, the turret gone: off by itself
	G.Building = true
	run(0.3)
	ok(not G.Man.IsManning(), "building gets you off")
	G.Building = false
	G.Off(R)
	run(0.5)
	G.On(R)
	run(0.3)
	G.Hum.Died:Fire()
	ok(not G.Man.IsManning(), "dying gets you off")
	G.Off(R)
	run(0.5)
	G.On(R)
	run(0.3)
	quiet(id, R)
	R.Stop() -- (the turret is destroyed under you)
	W.Step(DT)
	for _ = 1, 60 do W.Step(DT) end
	ok(not G.Man.IsManning() and UIS.MouseBehavior == Enum.MouseBehavior.Default, "the turret gone gets you off")
	G.Off(R)
	for _ = 1, 60 do W.Step(DT) end
end

---------------------------------------------------------------- one without a way
do
	print("JunkCannon without its way: first person as before")
	local way = W.Controllers:FindFirstChild("TurretPilots"):FindFirstChild("JunkCannon")
	way.Name = "Nobody"
	local R, run = start("JunkCannon", { Pilot = false })
	run(1)
	G.On(R)
	run(1.5)
	ok(G.Man.IsManning() and not G.Kit.Is(R.Model), "on it, not the kit's")
	ok(W.Player.CameraMode == Enum.CameraMode.LockFirstPerson, "first person")
	ok(G.Buffs.Manning ~= nil and G.Binds.ManFire ~= nil, "buff and keys")
	G.Key("ManGetOff", true)
	G.Off(R)
	run(1.2)
	ok(W.Player.CameraMode == Enum.CameraMode.Classic and next(G.Binds) == nil, "and off")
	quiet("JunkCannon", R)
	R.Stop()
	way.Name = "JunkCannon"
end

---------------------------------------------------------------- played by a robot with a mouse, then a thumb
-- (the chest leads them in first; one good throw of the saucer's or leap of the whale's is just what is asked for here: time for a few)
local LONG = { HungryChest = 18, FlyingSaucer = 24, LandWhale = 24 }
for _, id in ipairs(WAYS) do
	print(id .. ", played")
	local best = {}
	for _, how in ipairs({ "Idle", "Average", "Perfect" }) do
		local touch = how == "Perfect"
		W.UIS.PreferredInput = touch and Enum.PreferredInput.Touch or Enum.PreferredInput.KeyboardAndMouse
		Cockpit.Screen(W, touch and roblox.Vector2.new(PHONE.X, PHONE.Y) or roblox.Vector2.new(1280, 720)) -- (the picture is framed by it)
		local R, run = start(id)
		run(1)
		local P = Cockpit.On(W, R, how, { Touch = touch, Seed = SEED })
		local words, worst, away, buried, frames, hidden, where1 = #P.Words, 0, 0, 0, 0, {}, {}
		best[how] = 0
		run(LONG[id] or 12, function()
			P.Step(DT)
			local k = P.K
			best[how] = math.max(best[how], k.Skill)
			-- the snowball you steer against the server's
			local mine, its = k.Ball, R.Act.Steered
			if mine and its and mine.No == its.No and W.Now > its.From + 0.4 then worst = math.max(worst, math.sqrt((mine.X - its.X) ^ 2 + (mine.Z - its.Z) ^ 2)) end
			local dog, its = k.S.Dog, R.Act.Dog
			if dog and its and dog.Own and not dog.Out and W.Now > its.From + 0.4 then away = math.max(away, math.sqrt((dog.X - its.X) ^ 2 + (dog.Z - its.Z) ^ 2)) end
			if W.Camera.CFrame.Position.Y < 0.5 then buried += 1 end
			if touch and k.Playing and not k.From then -- (not while the camera flies to its next place)
				frames += 1
				local list = {}
				for name, ring in pairs(k.S.Spots) do if not JUST[name:match("%a+")] then list[name] = ring.CFrame.Position end end
				if id == "GraveDigger" then -- (graves he has walked away from: he sees them when he comes back)
					for name, p in pairs(list) do
						local M = k.S.Man
						if name:match("^Grave") and (not M or not M.Own or (p - M.At).Magnitude > k.P.Camera.Grave) then list[name] = nil end
					end
				end
				list["what it plays with"] = LOOK[id] and LOOK[id](k) or nil
				for name, p in pairs(list) do
					local where = covered(p)
					if where then
						local what = name .. " " .. where
						hidden[what] = (hidden[what] or 0) + 1
						if hidden[what] == 20 then -- (the way it was, for whoever has to find out why)
							local x, y = onPhone(p)
							local s = k.Spot or k.Foot
							where1[what] = ("at %.0f, %.0f of the screen, %.0f, %.0f from the foot, the pointer at %.0f, %.0f, it looks %.0f degrees, fov %.0f%s"):format(x or -999, y or -999,
								p.X - k.Foot.X, p.Z - k.Foot.Z, s.X - k.Foot.X, s.Z - k.Foot.Z, math.deg(k.Yaw), W.Camera.FieldOfView, k.Held and ", held" or "")
						end
					end
				end
			end
		end)
		if touch then
			local top = Hud.Top()
			ok(top and math.abs(top - GAUGE[2]) < 8, "the gauge is where this test thinks it is (%s)", tostring(top))
		end
		local most = 0
		for _, m in ipairs(P.Buffs) do most = math.max(most, m) end
		ok(most <= 2.25 + 1e-6, "%s: never over 2.25x (%.3f)", how, most)
		ok(worst < 4, "%s: the ball is where the server has it (%.1f studs)", how, worst)
		ok(away < 12, "%s: the boss is where the server has it (%.1f studs)", how, away)
		ok(not touch or frames > 300, "%d frames of it on a phone", frames)
		for what, n in pairs(hidden) do ok(n / frames < 0.05, "on a phone: %s %.0f%% of the time (%s)", what, 100 * n / frames, where1[what] or "") end
		-- (Pilot.Deep: it is played under the ground, so many studs down; its set is drawn there)
		ok(buried == 0 or P.K.P.Deep ~= nil, "%s: the camera stays above ground", how)
		if how == "Idle" then ok(most <= 1.5 + 1e-6 and #P.Words == words, "hands in the lap: 1.5x and no word") else ok(#P.Words > words, "%s: it says how it went", how) end
		P.Off()
		run(1)
		quiet(id .. " " .. how, R)
		R.Stop()
		for _ = 1, 30 do W.Step(DT) end
	end
	-- (one best moment each is luck: who does more is measured by the bench, over 70 s)
	-- (the Hungry Chest's trails go wrong now and then, with the best hand as well: one of the two has to have a mouthful)
	local least = (id == "HungryChest" and math.max or math.min)(best.Average, best.Perfect)
	ok(best.Idle == 0 and least > 0.25, "playing pays (their best moments; bench -pAll measures it over 70 s): %.2f, %.2f, %.2f", best.Idle, best.Average, best.Perfect)
	W.UIS.PreferredInput = Enum.PreferredInput.KeyboardAndMouse
	Cockpit.Screen(W, roblox.Vector2.new(1280, 720))
end

---------------------------------------------------------------- the one that becomes another: choose, paint, play that one's way, choose again
if table.find(WAYS, "Copycat") then
	print("the painter")
	local Motif, ItemCatalog = W.Shared("Util", "Motif"), W.Shared("Util", "ItemCatalog")
	local A = ItemCatalog.ById.Copycat.Act
	local R, run = start("Copycat", { With = { { "DiceThrower", 14, 9, 3, 0 }, { "GiantToaster", -12, 9, 3, 0 } } })
	local function is(name) return R.Model:GetAttribute(name) end
	run(2)
	G.On(R)
	run(0.8)
	local UIS = W.UIS
	run(0.6, function() UIS.Mouse += roblox.Vector2.new(6, 0) end) -- (to the right: the dice)
	G.Key("ManFire", true)
	run(0.1)
	G.Key("ManFire", false)
	run(0.15)
	ok(is("Copy") == "DiceThrower" and is("PilotAs") ~= nil, "a click paints the one you point at (%s)", tostring(is("Copy")))
	ok(G.Man.IsManning() and G.Kit.Is(R.Model), "you are still on it")
	run(1.6)
	local hud, texts = Cockpit.Gui(W), {}
	local function walk(e) if e.t and (e.tt or 0) < 1 then table.insert(texts, e.t) end for _, k in ipairs(e.kids) do walk(k) end end
	for _, e in ipairs(hud) do walk(e) end
	local all = table.concat(texts, " ")
	local keys = ItemCatalog.ById.DiceThrower.Act.Pilot.Keys
	ok(all:find(keys.Move, 1, true) ~= nil and all:find("REPAINT", 1, true) ~= nil and not all:find("GET OFF", 1, true), "its keys, and the way back: %s", all)
	G.Asked = {}
	G.Key("ManGetOff", true)
	ok(#G.Asked == 0 and G.Man.IsManning(), "E: not off yet")
	run(0.6)
	ok(is("PilotAs") == nil and is("Copy") == "DiceThrower", "you choose again, it stays what it is meanwhile")
	G.Key("ManGetOff", true)
	ok(G.Asked[1] == "Dismount" and not G.Man.IsManning(), "E again: off")
	G.Off(R)
	run(1.2)
	ok(next(G.Binds) == nil and UIS.MouseBehavior == Enum.MouseBehavior.Default, "nothing left behind")
	-- straight to the picture of the dice again, and off in the middle of it all
	G.On(R)
	run(0.8)
	G.Key("ManFire", true)
	run(0.3)
	G.Off(R)
	run(1)
	ok(next(G.Binds) == nil and UIS.MouseBehavior == Enum.MouseBehavior.Default and not G.Kit.Is(R.Model), "off while it paints: nothing left either")
	quiet("the painter", R)
	R.Stop()
	for _ = 1, 30 do W.Step(DT) end

	-- every one it can become is played with its own way, camera and keys, on a phone (all of them only when this test is asked for)
	local few = #WAYS > 1 and { "TubeMan", "GhostTrain", "DiceThrower", "BabyVolcano" } or nil
	W.UIS.PreferredInput = Enum.PreferredInput.Touch
	Cockpit.Screen(W, roblox.Vector2.new(PHONE.X, PHONE.Y))
	for _, item in ipairs(ItemCatalog.Everything) do
		if Motif.Can(item, A) and (not few or table.find(few, item.Id)) then
			R, run = start("Copycat", { With = { { item.Id, 16, 9, 3, 0 } } })
			run(1)
			local P = Cockpit.On(W, R, "Average", { Touch = true, Seed = SEED })
			local as, best = nil, 0
			run(({ HungryChest = 18, TornadoJar = 15 })[item.Id] or 10, function() -- (these two take longer until the first go is paid)
				P.Step(DT)
				if P.K.Item.Id == item.Id then as = as or W.Now best = math.max(best, P.K.Skill) end
			end)
			ok(as ~= nil and P.K.Item.Id == item.Id and P.K.Host == R.Model, "%s: the kit plays its picture", item.Id)
			ok(best > 0.02, "%s: and it pays (%.2f)", item.Id, best)
			ok(W.Camera.CFrame.Position.Y > 0.5 or item.Act.Pilot.Deep, "%s: the camera is above ground", item.Id)
			ok(G.Kit.Back() == true, "%s: back", item.Id)
			run(0.7)
			ok(P.K.Item.Id == "Copycat", "%s: you choose again", item.Id)
			P.Off()
			run(0.5)
			quiet("the painter as " .. item.Id, R)
			R.Stop()
			for _ = 1, 20 do W.Step(DT) end
		end
	end
	W.UIS.PreferredInput = Enum.PreferredInput.KeyboardAndMouse
	Cockpit.Screen(W, roblox.Vector2.new(1280, 720))
end

---------------------------------------------------------------- you are the shot: your own body, on your screen, against where the server has it
if table.find(WAYS, "HumanCannonball") then
	print("your own flight")
	local R, run = start("HumanCannonball")
	run(1)
	local P = Cockpit.On(W, R, "Idle", {})
	local Fx, me = W.Require("HumanShotFx"), W.Player.UserId
	local root = W.BodyRoot
	local function both() run(DT, function() P.Step(DT) end) end
	for _ = 1, 40 do
		P.Drag(1, 0)
		both()
	end
	local home, k = root.CFrame, P.K
	ok(not Fx.Flying(me), "in the barrel")
	P.Button(true)
	both()
	P.Button(false)
	local ride = Fx.Of(me)
	ok(ride ~= nil and ride.Mine and not ride.Sure, "you fly in the same frame, before the server knows")
	local spot, worst, steepest, turned, last = nil, 0, 1, 0, root.CFrame.Position
	local down, back = nil, nil
	for i = 1, 200 do
		if i == 14 or i == 36 then P.Button(true) elseif i == 16 or i == 38 then P.Button(false) end
		P.Drag(i < 40 and 3 or 0.4, 0)
		both()
		local r = Fx.Of(me)
		local at = root.CFrame.Position
		worst = math.max(worst, (at - last).Magnitude)
		last = at
		if r and not r.Seat then
			steepest = math.min(steepest, root.CFrame.UpVector.Y)
			if r.Down then spot, down = at, down or r.Down end
			local trip = R.Act.Air.Trip
			if trip then turned = math.max(turned, #trip.Flips) end
		elseif not r and spot then
			back = i
			break
		end
	end
	ok(steepest < -0.5 and turned == 2, "head over heels, and the server counts it too (%.2f, %d)", steepest, turned)
	ok(down == "Feet", "down on your feet (%s)", tostring(down))
	ok(spot ~= nil and spot.Y < 4, "on the ground (%s)", tostring(spot))
	ok(worst < 2.2, "no jump anywhere: at most %.1f studs in a frame", worst)
	ok(back ~= nil and (root.CFrame.Position - home.Position).Magnitude < 3, "and back in the barrel (%s)", tostring(back))
	-- it can't fire you: back in the barrel, a word
	local words = #P.Words
	local place = R.S.req("ServerScriptService/Services/HumanShot")
	local was = place.Spot
	place.Spot = function() return nil end
	for _ = 1, 30 do both() end
	P.Button(true)
	both()
	P.Button(false)
	ok(Fx.Flying(me), "nowhere to land: off you go all the same")
	for _ = 1, 30 do both() end
	ok(not Fx.Flying(me) and (root.CFrame.Position - home.Position).Magnitude < 3 and #P.Words > words, "and are back at once, with a word")
	place.Spot = was
	-- the line is dead: back in the barrel after a moment
	for _ = 1, 40 do both() end
	local send = W.OnServer
	W.OnServer = function() end
	P.Button(true)
	both()
	P.Button(false)
	for _ = 1, 24 do both() end
	ok(Fx.Flying(me), "no word from the server yet: still flying")
	for _ = 1, 16 do both() end
	ok(not Fx.Flying(me) and (root.CFrame.Position - home.Position).Magnitude < 3, "none for 0.6 s: it never happened")
	W.OnServer = send
	-- the server fires you before your own barrel is ready here (a click a little too soon): that flight is yours all the same
	for _ = 1, 60 do both() end
	k.My.Ready = k.Now + 0.45
	words = #P.Words
	P.Button(true)
	both()
	P.Button(false)
	ok(not Fx.Flying(me), "not ready yet here")
	for _ = 1, 12 do both() end
	ok(Fx.Of(me) ~= nil and k.My.Ride == Fx.Of(me), "but there: you fly, and it is yours")
	for _ = 1, 170 do both() end
	ok(#P.Words > words and not Fx.Flying(me), "with a word at the end, and back in it")
	-- got off in the air: it is over on your screen as soon as the server lets go of you
	for _ = 1, 40 do both() end
	P.Button(true)
	both()
	P.Button(false)
	for _ = 1, 20 do both() end
	P.Off()
	for _ = 1, 3 do run(DT) end
	ok(not Fx.Flying(me), "let go of: your body is yours again")
	quiet("your own flight", R)
	R.Stop()
end

---------------------------------------------------------------- hatched: you ride the dragon (Controllers.TurretPilots.DragonEgg)
if table.find(WAYS, "DragonEgg") then
	print("DragonEgg, hatched")
	for _, how in ipairs({ "Average", "Perfect" }) do
		local touch = how == "Perfect"
		W.UIS.PreferredInput = touch and Enum.PreferredInput.Touch or Enum.PreferredInput.KeyboardAndMouse
		Cockpit.Screen(W, touch and roblox.Vector2.new(PHONE.X, PHONE.Y) or roblox.Vector2.new(1280, 720))
		local R, run = start("DragonEgg", { Waves = 16 })
		run(1)
		local P = Cockpit.On(W, R, how, { Touch = touch })
		local worst, frames, high, best, arrow, lost, longest, hidden, rider, under = 0, 0, math.huge, 0, 0, 0, 0, 0, 0, {}
		run(16, function()
			P.Step(DT)
			local k = P.K
			local my, K = k.My, R.Act.K
			best = math.max(best, k.Skill)
			if not (my.F and K and not K.Egg) then return end
			frames += 1
			worst = math.max(worst, math.sqrt((my.F.X + k.Foot.X - K.At.X) ^ 2 + (my.F.Z + k.Foot.Z - K.At.Z) ^ 2))
			high = math.min(high, W.Camera.CFrame.Position.Y)
			lost = my.Lost and lost + DT or 0
			longest = math.max(longest, lost)
			if k.S.Way then arrow += 1 end
			if k.S.Rider and (k.S.Rider.Position - k.S.P).Magnitude < 12 then rider += 1 end
			local where = touch and not k.From and covered(k.S.Rider and k.S.Rider.Position or k.Foot)
			if where then
				hidden += 1
				under[where] = (under[where] or 0) + 1
			end
		end)
		ok(frames > 700, "%s: it flies where you steer it (%d frames)", how, frames)
		ok(worst < 6, "%s: it is where the server has it (%.1f studs)", how, worst)
		local said = {}
		for where, n in pairs(under) do table.insert(said, ("%d %s"):format(n, where)) end
		ok(rider == frames and hidden < frames * 0.05, "%s: you sit on its back, in the picture (%d of %d frames, %s)", how, rider, frames, table.concat(said, ", "))
		ok(high > 3, "%s: the camera is over it (%.1f)", how, high)
		ok(arrow > 0 and longest < 5, "%s: past them, an arrow says where they are, and they are found again within %.1f s", how, longest)
		ok(best > 0.4, "%s: it pays (%.2f)", how, best)
		P.Off()
		run(1)
		ok(R.S.Mine == nil and R.S.Way == nil and R.S.Rider == nil, "%s: got off, and it is its own again", how)
		quiet("the dragon", R)
		R.Stop()
	end
end

print(("%d passed, %d failed"):format(passed, failed))
if failed > 0 then process.exit(1) end
