--!nocheck
-- film.luau: plays a turret's real show in the pretend client of world.luau, with goblins that the real EnemyAnimController and
-- TurretFx.Held pose, and writes what is on screen at a few moments for preview.js (view "film"). From the repo root:
--   lune run tools/turrets/film.luau out.json RockGoat [second second ...]
-- A scene below stands in for the server's act: it sends the messages, moves the goblins and writes their HoldKind.
--   lune run tools/turrets/film.luau out.json Real:RockGoat [second second ...]
-- "Real:<Id>" needs no scene: the turret's own act fights a small horde (replay.luau). For every new turret.
-- "Real:<Id>:<wall height>:<view>": 0 = on the ground, 9 if left out; view "close" looks at the crowd in front of the wall, "top"
-- at the turret itself, "phone" is a player 45 studs off with a phone's view.
-- PILOT=Average (or Idle, Perfect) before it: a robot pilots it its own way (docs/design-review/piloting/PLAN.md) and the pictures are the pilot's
-- own screen (cockpit.luau; PHONE=1: on a phone). PILOT=Average SEEN=1: what somebody else sees of that.
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local W = require("./world")
local Crowd = require("./crowd")
local ShowMath = W.Shared("Util", "ShowMath")
local ActPath = W.Shared("Util", "ActPath")
local V, CF = roblox.Vector3.new, roblox.CFrame.new
local PI = math.pi

local function hold(m, kind, seconds)
	m:SetAttribute("HoldUntil", W.Now + seconds)
	m:SetAttribute("HoldKind", kind)
end

-- { Scene = what preview.js builds, At = seconds to draw, Setup() -> fn(t, dt) }
local SCENES = {}

-- goblins that walk at the wall
local function crowd(spots, from, gap)
	local list = {}
	for i, x in ipairs(spots) do list[i] = { M = W.Monster(V(0, 0, 0)), X = x, Z = from - i * gap } end
	return list
end

SCENES.RockGoat = {
	At = { 0.28, 0.42, 0.52, 0.8, 1.25, 1.75 },
	Scene = { wall = { -18, 18, 9, 1.8, 6 }, cam = { 25, 13, -29 }, at = { 0, 5.4, -9.5 }, fov = 38, hero = { -8, 9, 5, 0.3 } },
	Setup = function()
		local goat, item = W.Place("RockGoat", CF(0, 9, 4.4))
		local A = item.Act
		local list = crowd({ -0.4, 2.4, -3.4, 0.6, 3.6, -2.2, 1.8 }, -7, 3.4)
		local from, way = V(0, 11.6, 2.4), { V(0.2, 0, -13), V(0.6, 0, -32) }
		local air, high = 0.42, 3.5
		local roll = 2 * ActPath.Length(way) / A.RollSpeed
		local wound, thrown
		return function(t, dt)
			if t >= 0.1 and not wound then
				wound = t
				W.Send(goat, "Butt", way[1], A.Windup)
			end
			if wound and not thrown and t >= wound + A.Windup then
				thrown = t
				W.Send(goat, "Rock", from, air, high, way, roll)
			end
			for _, g in ipairs(list) do
				if thrown and t > thrown + air and not g.Hit then
					local u = math.min((t - thrown - air) / roll, 1)
					local at = way[1]:Lerp(way[2], u * (2 - u))
					if (at - V(g.X, 0, g.Z)).Magnitude < A.Radius + 1 then
						g.Hit = true
						hold(g.M, "Slip", 1.1)
					end
				end
				if not g.Hit then g.Z += 5 * dt end
				W.Go(g.M, V(g.X, 0, g.Z), PI)
			end
		end
	end,
}

SCENES.SnowballRoller = {
	At = { 0.16, 0.42, 0.9, 1.4, 1.85, 2.24 },
	Scene = { cam = { 38, 17, -40 }, at = { 0, 3, -24 }, fov = 50, hero = { -7, 0, 2, 0.3 }, light = { 0, 2, -14, 38 } },
	Setup = function()
		local turret, item = W.Place("SnowballRoller", CF(0, 0, 0))
		local A = item.Act
		local list = crowd({ 0, 1.2, -1, 3.8, 0.5, -5, 1, -1.2, 0.4 }, -8, 3)
		local from, way = V(0, 2.3, -3.1), { V(0, 0, -4.4), V(0, 0, -4.4 - 36) }
		local falls, r, picked, sent, burst = 0.25 + math.sqrt(2.3 / 60), A.Radius, 0, nil, false
		return function(t, dt)
			if t >= 0.1 and not sent then
				sent = t
				W.Send(turret, "Roll", 1, from, falls, way, A.Speed)
			end
			local d = sent and (t - sent - falls) * A.Speed or -1
			local z = way[1].Z - math.max(d, 0)
			for _, g in ipairs(list) do
				if d >= 0 and not g.In and not burst and (V(g.X, 0, g.Z) - V(0, 0, z)).Magnitude < r + 0.8 then
					g.In = true
					picked += 1
					r = math.min(r + A.Wider, A.RadiusMax)
					hold(g.M, "Gone", 2)
					W.Send(turret, "Pick", 1, { g.M }, r)
				end
				if g.In and not burst then g.Z, g.X = z, 0 elseif not g.In then g.Z += 5 * dt end
				if not (g.In and burst) then W.Go(g.M, V(g.X, 0, g.Z), PI) end
			end
			if not burst and d >= 36 then
				burst = true
				local n = 0
				for _, g in ipairs(list) do
					if g.In then
						n += 1
						W.Go(g.M, V(math.cos(n * 1.9) * 4, 0, z + math.sin(n * 1.9) * 4), PI + n)
						g.M:SetAttribute("HoldKind", nil)
						g.M:SetAttribute("HoldUntil", W.Now)
					end
				end
				W.Send(turret, "Burst", 1, V(0, r, z), A.Burst + A.BurstGrow * picked, picked)
			end
		end
	end,
}

-- the five coats of TurretFx.Coats beside a bare one, each on a small and a big goblin; the last ones are hit (white) and are bare again
SCENES.Coats = {
	At = { 0.9, 1.02, 1.3 },
	Scene = { cam = { 3, 6.5, -17 }, at = { 0.4, 2.2, 0 }, fov = 40, light = { 0, 2, 0, 20 } },
	Setup = function()
		local list = {}
		for i, coat in ipairs({ "None", "Frosted", "Iced", "Tarred", "Wet", "Burning" }) do
			for k = 0, 1 do
				local m = W.Monster(V(0, 0, 0), 0, { Size = k == 0 and 1 or 1.6 })
				table.insert(list, { M = m, X = (i - 3.5) * -3.2 - k * 1.2, Z = k * 4.6, Coat = coat })
			end
		end
		return function(t)
			for _, e in ipairs(list) do
				W.Go(e.M, V(e.X, 0, e.Z), 0.25)
				if t > 0.1 and not e.On then
					e.On = true
					if e.Coat == "Wet" then e.M:SetAttribute("SoakUntil", W.Now + 1.1)
					elseif e.Coat == "Burning" then e.M:SetAttribute("BurnUntil", W.Now + 1.1)
					elseif e.Coat ~= "None" then e.M:SetAttribute("Coat", ("%s %.1f"):format(e.Coat, W.Now + 1.1)) end
				end
				if t > 1 and not e.Hit then
					e.Hit = true
					e.M:SetAttribute("Health", 50)
				end
			end
		end
	end,
}

-- one of the ways ice breaks, or another set-off (TurretFx.SetOffs), close by: WHAT=Row (Chip, Ring, Split, Flare, Gust, Bolt, Steam, Food), ICED=1
SCENES.SetOffs = {
	At = { 0.98, 1.06, 1.12, 1.2, 1.3, 1.42 },
	Scene = { cam = { 11, 9, -17 }, at = { 0, 1.6, 0 }, fov = 46, light = { 0, 2, 0, 24 } },
	Setup = function()
		local what, iced = process.env.WHAT or "Row", process.env.ICED ~= nil
		local ice = ({ Row = true, Chip = true, Ring = true, Split = true })[what]
		local turret = W.Place(process.env.BY or "LogRoller", CF(0, 0, 30))
		local list = {}
		for i, at in ipairs({ { 0, 5 }, { -0.4, 0.5 }, { 0.5, -4 }, { -5, 2 }, { 5, 3 }, { 4.6, -3 }, { -4.6, -4.5 } }) do
			list[i] = { M = W.Monster(V(0, 0, 0), 0, { Size = i == 2 and 1.3 or 1 }), X = at[1], Z = at[2] }
		end
		local n = (what == "Ring" or what == "Row") and 3 or what == "Flare" and 2 or 1
		local first = n == 1 and 2 or 1
		return function(t)
			for i, e in ipairs(list) do
				W.Go(e.M, V(e.X, 0, e.Z), 0)
				if t > 0.1 and not e.On then
					e.On = true
					if i >= first and i < first + n then
						if ice then e.M:SetAttribute("Coat", (iced and "Iced %.1f" or "Frosted %.1f"):format(W.Now + 6))
						elseif what == "Flare" then e.M:SetAttribute("Coat", ("Tarred %.1f"):format(W.Now + 6))
						elseif what == "Bolt" or what == "Steam" then e.M:SetAttribute("SoakUntil", W.Now + 6)
						else e.M:SetAttribute("BurnUntil", W.Now + 6) end
					end
				end
			end
			if t > 1 and not list.Sent then
				list.Sent = true
				local points = {}
				for i = first, first + n - 1 do
					table.insert(points, list[i].M.PrimaryPart.Position)
					if ice or what == "Flare" then list[i].M:SetAttribute("Coat", nil) end
					if what == "Flare" then list[i].M:SetAttribute("BurnUntil", W.Now + 6) end
					list[i].M:SetAttribute("Health", 50)
				end
				if what == "Gust" then points = { list[5].M.PrimaryPart.Position, list[6].M.PrimaryPart.Position } end
				local from = what == "Gust" and list[2].M.PrimaryPart.Position or what == "Ring" and V(0, 2, 0.5) or V(0, 2, 30)
				W.Send(turret, "Combo", ice and "Shards" or what, ice and what or nil, from, points, iced and 11 or 6)
			end
		end
	end,
}

-- what each kind of hot thing from a Forge leaves behind, side by side (HOW=Row, Chip, Ring, Split or Fist: that one); somebody walks into the
-- furrow: TurretFx.SetOffs Embers
SCENES.Embers = {
	At = { 1.06, 1.3, 1.9, 2.8, 3.7, 4.3 },
	Scene = { cam = { 16, 17, -33 }, at = { 0, 0.5, -1 }, fov = 46, light = { 0, 3, 0, 40 } },
	Setup = function()
		local turret = W.Place(process.env.BY or "LogRoller", CF(0, 0, 34))
		local list = {}
		for i, at in ipairs({ { -13, -3 }, { -2, 4 }, { 11, 9 }, { 4, -12 }, { 13, -9 }, { -7, 12 } }) do list[i] = { M = W.Monster(V(0, 0, 0)), X = at[1], Z = at[2] } end
		local sent = 0
		local function send(how, points, wide) if (process.env.HOW or how) == how then W.Send(turret, "Combo", "Embers", how, nil, points, wide) end end
		return function(t, dt)
			for i, e in ipairs(list) do
				if i == 1 and t > 1.5 then e.X += 5 * dt end
				if i == 1 and e.X > -10.5 and not e.On then
					e.On = true
					e.M:SetAttribute("BurnUntil", W.Now + 3)
				end
				W.Go(e.M, V(e.X, 0, e.Z), i == 1 and PI / 2 or 0)
			end
			if t > 0.7 and sent < 4 and t > 0.7 + sent * 0.1 then -- (a log comes down the lane)
				send("Row", { V(-9, 0, 12 - sent * 6), V(-9, 0, 6 - sent * 6) })
				sent += 1
			end
			if t > 1 and not list.Sent then
				list.Sent = true
				send("Chip", { V(-2, 0, 3), V(-2, 0, 3), V(0, 0, -6), V(0, 0, -6) })
				send("Ring", { V(11, 0, 9), V(11, 0, 9) }, 7.5)
				send("Split", { V(5, 0, -7), V(4, 0, -19) })
				send("Fist", { V(13, 0, -9), V(13, 0, -9) })
			end
		end
	end,
}

SCENES.DiscoBall = {
	At = { 0.1, 1.2, 2.9, 3.15, 3.5, 4.1 },
	Scene = { wall = { -18, 18, 9, 3, 6 }, cam = { 34, 19, -48 }, at = { 0, 9, -14 }, fov = 44, hero = { -11, 9, 6, 0.3 }, light = { 0, 4, -12, 46 } },
	Setup = function()
		local turret, item = W.Place("DiscoBall", CF(0, 9, 6))
		local A = item.Act
		local floor = V(0, 0, -22)
		local list, dropped, beat = {}, false, 0.1
		for i = 1, 14 do
			list[i] = { M = W.Monster(V(0, 0, 0), 0, { Size = i == 5 and 1.6 or 1 }), X = ({ -8, -3.5, 1, 6, 0, 9, -10, -5, 4.5, 8, -1, 3, 13, -14 })[i],
				Z = ({ -24, -20, -25, -21, -31, -28, -32, -36, -36, -37, -40, -17, -24, -27 })[i] }
		end
		turret:SetAttribute("Act_Ball", floor + V(0, A.Hang, 0))
		turret:SetAttribute("Act_Drop", W.Now + 3)
		return function(t, dt)
			if t >= beat then
				beat += A.Every
				W.Send(turret, "Beat", 6)
			end
			if t >= 3 and not dropped then
				dropped = true
				for _, g in ipairs(list) do hold(g.M, "Dance", A.Dance) end
				W.Send(turret, "Drop", floor, { list[1].M, list[2].M })
			end
			for _, g in ipairs(list) do
				if not dropped then g.Z += 3 * dt end
				W.Go(g.M, V(g.X, 0, g.Z), PI)
			end
		end
	end,
}

-- every way of being held, side by side (and a boar on its hind legs is left to Studio)
SCENES.Held = {
	At = { 0.1, 0.4, 0.75, 1.3, 1.62, 1.8 },
	Scene = { cam = { 0, 9, -25 }, at = { 0, 2.2, 1 }, fov = 34, light = { 0, 2, 0, 20 } },
	Setup = function()
		local kinds = { "Dance", "Dance", "Dance", "Dance", "Float", "Gone", "Slip", "Sleep", "Stuck", "Bell", "Dizzy", "Shake" }
		local list, on = {}, false
		for i, k in ipairs(kinds) do list[i] = { M = W.Monster(V(0, 0, 0)), Kind = k, X = (2.5 - (i - 1) % 6) * 3.9, Z = i > 6 and -3 or 4 } end
		return function(t)
			for _, g in ipairs(list) do W.Go(g.M, V(g.X, 0, g.Z), 0) end
			if not on then
				on = true
				for _, g in ipairs(list) do hold(g.M, g.Kind, 1.5) end
			end
		end
	end,
}

---------------------------------------------------------------- the camera takes it down
local out, name = process.args[1], process.args[2]
-- "Castle:Kitchen" = a small castle with special rooms (tools/castle/rooms_scenes.luau: Kitchen, Forge, Windmill, WaterSpout, StormSpire, Observatory,
-- IceHouse, TarKettle, Four, Eight).
--   FALL="3=0.4,5=0,8=1" with it: at those seconds its first special room (or number ROOM of its parts) has that share of its health
local home = name:match("^Castle:(%w+)$")
home = home and require("../castle/rooms_scenes")(require("../castle/rules"), home)
if home then name = "Real:" .. home.Turrets[1].Id end
local real, high, view = name:match("^Real:(%w+):?(%d*):?(%w*)$")
high = tonumber(high) or 9
local wall = high > 0 and { -18, 18, high, 0, 6 } or nil
local VIEWS = {
	close = { cam = { 19, 12, -37 }, at = { -1, 2.5, -10 }, fov = 46 },
	top = { cam = { 9, high + 6, -14 }, at = { 0, high + 2.5, 2 }, fov = 46, hero = { -7, high, 3, 0.3 } },
	phone = { cam = { 12, 7, -43 }, at = { 0, high * 0.55 + 1, 0 }, fov = 62 },
}
local scene = SCENES[name] or real and { At = { 2, 3, 4, 5, 6, 7 }, Real = real, Scene = VIEWS[view]
	or { cam = { 33 + high * 0.4, 13 + high * 0.7, -40 - high * 0.45 }, at = { 0, 1 + high * 0.45, -14 }, fov = 44, hero = { -11, high, 3, 0.3 } } }
	or error("no scene " .. tostring(name))
local at = {}
for i = 3, #process.args do table.insert(at, tonumber(process.args[i])) end
if #at == 0 then at = scene.At end

local S = scene.Scene
if real then S.wall, S.light = wall, { 0, 4, -14, 46 } end
if home then
	local x, y, z = table.unpack(home.View.at)
	S.wall, S.boxes, S.hero, S.light = nil, home.Boxes, home.View.hero, { x, 8, z - 6, home.View.wide or 46 }
	S.cam, S.at, S.fov = home.View.cam, home.View.at, home.View.fov
end
-- TOWER="x0,x1,height,z0,depth": it stands on that instead of the wall.  AT="x,y,z,yaw": where it stands (on the side of the tower: -90 or 90)
-- WITH="CastleGiant,x,y,z,yaw;...": more turrets of the player
-- BACK="x0,x1,height,z0,depth": one more structure, behind it (what does the pilot's camera do?)
local function fields(text)
	local list = {}
	for i, v in ipairs((text or ""):split(",")) do list[i] = tonumber(v) or v end
	return text and list or nil
end
local tower, stand, with = fields(process.env.TOWER), fields(process.env.AT), {}
for _, e in ipairs(process.env.WITH and process.env.WITH:split(";") or {}) do table.insert(with, fields(e)) end
if tower then S.wall, S.hero = tower, { (tower[1] + tower[2]) / 2 - 2, tower[3], tower[4] + tower[5] / 2, 0.3 } end
S.back = fields(process.env.BACK)
if process.env.HERO then S.hero = fields(process.env.HERO) end
-- LOOK="x,y,z,fov" (the point to look at and how wide): closer to where it happens
local look = process.env.LOOK and process.env.LOOK:split(",")
-- NIGHT=1: by night (RunState IsNight, and a dark sky in the picture)
S.night = process.env.NIGHT ~= nil or nil
if S.night then W.RunState:SetAttribute("IsNight", true) end
if look then S.at, S.fov = { tonumber(look[1]), tonumber(look[2]), tonumber(look[3]) }, tonumber(look[4]) or S.fov end
-- CAM="x,y,z": the camera stands there (CAM="9,19,24" = what the player on the wall sees)
local stands = process.env.CAM and process.env.CAM:split(",")
if stands then S.cam = { tonumber(stands[1]), tonumber(stands[2]), tonumber(stands[3]) } end
W.Camera.CFrame = roblox.CFrame.lookAt(V(table.unpack(S.cam)), V(table.unpack(S.at)))
W.Camera.FieldOfView = S.fov
-- CROWD=b: many turrets at once (crowd.luau) instead of this one, seen from the wall.  PHONE=1: on a phone.  LOW=1: Settings > Performance
if process.env.LOW then W.Player:SetAttribute("LowFx", true) end
if process.env.PHONE and not process.env.PILOT then
	W.Touch()
	W.Camera.ViewportSize = roblox.Vector2.new(844, 390)
end
if process.env.CROWD then
	Crowd.Camera(W, process.env.CROWD)
	local eye, to = W.Camera.CFrame.Position, Crowd.AT
	S.cam, S.at, S.fov, S.wall, S.hero = { eye.X, eye.Y, eye.Z }, { to.X, to.Y, to.Z }, 70, { -76, 76, 9, 0, 40 }, { 3, 9, eye.Z - 14, 0.3 }
end
local onStep, pilot
local how, seen, phone = process.env.PILOT, process.env.SEEN ~= nil, process.env.PHONE ~= nil
local Cockpit = how and require("./cockpit")
if how and not seen then
	Cockpit.Open(W, { Size = phone and roblox.Vector2.new(844, 390) or roblox.Vector2.new(1280, 720), Touch = phone })
end
if how then S.hero = nil end
if real then
	-- RUN="26": the player runs about so many studs in front of the wall
	-- AWAY="1-2.5,4-5.5": in these seconds the camera looks the other way (Garden Gnomes), and the server is told so
	local away = {}
	for a, b in (process.env.AWAY or ""):gmatch("([%d.]+)%-([%d.]+)") do table.insert(away, { tonumber(a), tonumber(b) }) end
	local here = W.Camera.CFrame
	local there = here * CF(0, 0, 0) * roblox.CFrame.Angles(0, PI, 0)
	local step, R = require("./replay")(W, real, process.env.CROWD and select(2, Crowd.Fight(W, process.env.CROWD)) or { Height = high, Health = tonumber(process.env.HEALTH),
		Boss = process.env.BOSS ~= nil, Mobs = tonumber(process.env.MOBS or process.env.BOSS), Gap = tonumber(process.env.GAP),
		From = tonumber(process.env.FROM), Wave = tonumber(process.env.WAVE), Seed = tonumber(process.env.SEED), State = process.env.STATE, Run = tonumber(process.env.RUN),
		Junk = process.env.JUNK and process.env.JUNK:split(","), Waves = tonumber(process.env.WAVES), Ask = process.env.ASK,
		Castle = home, Tower = tower, Back = S.back, At = stand, With = with, Lane = tonumber(process.env.LANE), Speed = tonumber(process.env.SPEED),
		Next = tonumber(process.env.NEXT), Over = tonumber(process.env.OVER), Night = S.night, Combos = process.env.COMBOS ~= nil,
		Coat = process.env.COAT and { process.env.COAT:match("^(%a+)"), tonumber(process.env.COAT:match(",(.+)$")) } or nil, Pilot = how and (seen and how or true) or nil, Lag = how and 0.05 or nil })
	local body, seat = {}, how and R.Item.Act.Pilot.Seat
	if how then -- the pilot, on their place
		for _, e in ipairs({ { 0, 1, 0, 1.9, 2, 1, "22304f" }, { 0, 3, 0, 2, 2, 1, "ff8a2b" }, { -1.5, 3, 0, 1, 2, 1, "f2c095" }, { 1.5, 3, 0, 1, 2, 1, "f2c095" },
			{ 0, 4.6, 0, 1.2, 1.2, 1.2, "f2c095" }, { 0, 5.3, 0, 1.3, 0.4, 1.3, "5a3018" } }) do
			local p = W.New("Part")
			p.Size, p.Color, p.Material, p.Parent = V(e[4], e[5], e[6]), roblox.Color3.fromHex(e[7]), roblox.Enum.Material.SmoothPlastic, W.Workspace.Map
			table.insert(body, { p, CF(e[1], e[2], e[3]) })
		end
	end
	local falls, room = {}, tonumber(process.env.ROOM)
	for a, b in (process.env.FALL or ""):gmatch("([%d.]+)=([%d.]+)") do table.insert(falls, { tonumber(a), tonumber(b) }) end
	for i, p in ipairs(home and home.Parts or {}) do room = room or p.Room and i or nil end
	local rides = how and R.Item.Act.Rider and (seen and Cockpit.Body(W, R.Model, R.Item) or true) -- (the shot themselves)
	local calm = tonumber(process.env.CALM) or 1.5 -- (seconds before the pilot gets on)
	onStep = function(t, dt)
		if how then
			if not seen and not pilot and t >= calm then pilot = Cockpit.On(W, R, how, { Touch = phone, Seed = tonumber(process.env.SEED) }) end
			if pilot then pilot.Step(dt) elseif seen and t >= calm then R.Model:SetAttribute("MannedBy", 1) end
			local hb = R.Model.PrimaryPart
			local head = R.Model:FindFirstChild("Head")
			local look = head and head.PrimaryPart and head.PrimaryPart.CFrame.LookVector or hb.CFrame.LookVector
			local k = R.Item.ModelScale or 1
			local foot = hb.CFrame.Position - V(0, hb.Size.Y / 2, 0)
			local at = roblox.CFrame.lookAt(foot, foot + V(look.X, 0, look.Z)) * CF(seat.X * k, seat.Y * k, seat.Z * k)
			if rides then
				local root = rides ~= true and rides() or pilot and pilot.Body()
				if root then at = root * CF(0, -3, 0) end
			end
			local stage = W.Require("TurretShowController").StageOf(R.Model)
			if stage and stage.Rider then at = stage.Rider end -- (its show takes them along)
			for _, e in ipairs(body) do e[1].CFrame = at * e[2] end
		end
		if process.env.SAY and R.Got[process.env.SAY] ~= R.Said then -- (SAY="Squeak": when those messages came)
			R.Said = R.Got[process.env.SAY]
			local what = {} -- (its numbers and words)
			for i = 3, 10 do
				local v = R.Last and R.Last[i]
				if type(v) == "number" or type(v) == "string" then table.insert(what, type(v) == "number" and string.format("%.3g", v) or v) end
			end
			print(string.format("%s at %.2f (%s)", process.env.SAY, t, table.concat(what, " ")))
		end
		for i, r in ipairs(process.env.SAY and R.Rooms or {}) do -- (and when a special room does its thing)
			for _, name in ipairs({ "Cook", "Spit", "Strike", "GazeAt", "Beat", "Blow" }) do
				local v = r[1]:GetAttribute(name)
				r.Was = r.Was or {}
				if v ~= r.Was[name] then
					r.Was[name] = v
					print(string.format("room %d %s at %.2f (%s)", i, name, t, tostring(v)))
				end
			end
		end
		if #away > 0 then
			local off = false
			for _, a in ipairs(away) do off = off or t >= a[1] and t < a[2] end
			W.Camera.CFrame = off and there or here
			R.Look(W.Camera.CFrame)
		end
		for _, f in ipairs(home and falls or {}) do
			if not f.Done and t >= f[1] then
				f.Done = true
				R.Health(room, f[2])
			end
		end
		step(dt)
		scene.R = R
	end
else
	W.Combos = name == "Coats" or name == "SetOffs"
	W.Start()
	onStep = scene.Setup()
end

local numbers, parts, frames = {}, {}, {} -- numbers[part][its material]: a part that is used again can be of another one
local function comps(cf) return { cf:GetComponents() } end
local function shot()
	local list = {}
	for _, d in ipairs(W.Workspace:GetDescendants()) do
		if d:IsA("BasePart") and d.CFrame.Position.Y > -500 then
			local t = 1 - (1 - d.Transparency) * (1 - d.LocalTransparencyModifier)
			if t < 0.99 and d.Name ~= "Anchor" then
				local of, stuff = numbers[d] or {}, d.Material.Name
				numbers[d] = of
				if not of[stuff] then
					table.insert(parts, { k = d.ClassName == "Part" and d.Shape.Name or d.ClassName, cf = comps(d.CFrame), s = { 1, 1, 1 }, c = d.Color:ToHex(), m = stuff, t = 0, r = d.Reflectance })
					of[stuff] = #parts - 1
				end
				table.insert(list, { of[stuff], comps(d.CFrame), { d.Size.X, d.Size.Y, d.Size.Z }, d.Color:ToHex(), t })
			end
		end
	end
	local rings, beams, puffs = {}, {}, {}
	for _, d in ipairs(W.Workspace:GetDescendants()) do
		if d.ClassName == "CylinderHandleAdornment" and d.Visible then
			local p = d.CFrame.Position
			table.insert(rings, { p.X, p.Y, p.Z, d.Radius, d.InnerRadius or 0, d.Color3:ToHex(), d.Transparency, d.AlwaysOnTop == true })
		elseif d.ClassName == "Beam" and d.Enabled then
			local a, b = d.Attachment0.CFrame.Position, d.Attachment1.CFrame.Position
			table.insert(beams, { { a.X, a.Y, a.Z }, { b.X, b.Y, b.Z }, d.Width0, d.Width1, d.Color.Keypoints[1].Value:ToHex(), d.Transparency.Keypoints[1].Value, d.Transparency.Keypoints[2].Value })
		end
	end
	for i, p in ipairs(W.Puffs) do
		local k = (W.Now - p.At) / p.Life
		if k >= 0 and k < 1 and not p.Spark then
			for n = 1, math.min(p.N, 6) do -- (a guess at Roblox's particles: soft balls drifting off)
				local a = i * 2.4 + n * 2.1
				local far = (1 - (1 - k) ^ 2) * p.To * 0.9
				table.insert(puffs, { p.Pos.X + math.cos(a) * far, p.Pos.Y + 0.3 + (n % 3) * 0.35 * p.To * k, p.Pos.Z + math.sin(a) * far, p.Size + (p.To - p.Size) * k, p.Color:ToHex(), 0.45 + 0.55 * k })
			end
		end
	end
	local lens = nil -- (the whole picture: TurretFx.Lens)
	if W.Require then
		local k, look = W.Require("TurretFx.Lens").Now(W.Now)
		if look then
			local t = look.Tint
			lens = { k = k, grey = look.Grey or 0, dark = look.Dark or 0, contrast = look.Contrast or 0, bars = look.Bars or 0, run = look.Strip and W.Require("TurretFx.Lens").Run(W.Now - W.Require("TurretFx.Lens").Since(), look.Strip) or nil, tint = t and t:ToHex() or "ffffff" }
		end
	end
	if lens then -- (its name on a bone)
		local L = W.Require("TurretFx.Lens")
		local _, look = L.Now(W.Now)
		if look.Tag then
			local T, down, turn = W.Shared("Data", "TurretShow").Lens.Tag, L.Hang(W.Now - L.Since(), L.Long())
			lens.tag = { name = look.Tag.Name, sub = look.Tag.Sub, down = down, turn = turn, x = L.TagX(), y = T.Y, w = T.Wide, h = T.High, links = T.Links,
				bone = T.Bone:ToHex(), edge = T.Edge:ToHex(), ink = T.Ink:ToHex(), subc = T.Sub:ToHex(), chain = T.Chain:ToHex() }
		end
	end
	local frame = { parts = list, rings = rings, beams = beams, puffs = puffs, lens = lens, shares = home and next(scene.R.Shares) and table.clone(scene.R.Shares) or nil }
	if how and not seen then
		frame.see = pilot and W.Shared("Data", "Manning").SeeThrough.Alpha or 0
		frame.cam, frame.gui = { cf = comps(W.Camera.CFrame), fov = W.Camera.FieldOfView }, Cockpit.Gui(W)
	end
	table.insert(frames, frame)
end

-- COST=1: how many parts are moved a frame (from the third second on), all in all and by every turret and special room of a castle
local start, n = W.Now, 1
local cost = process.env.COST and {}
while n <= #at do
	onStep(W.Now - start, 1 / 60)
	local before = W.Moved
	W.Step(1 / 60)
	if cost and W.Now - start > 3 then table.insert(cost, W.Moved - before) end
	if W.Now - start >= at[n] then
		shot()
		n += 1
	end
end
fs.writeFile(out, serde.encode("json", { turrets = {}, film = { scene = S, parts = parts, frames = frames, touch = phone } }))
if cost then
	table.sort(cost)
	local all = 0
	for _, c in ipairs(cost) do all += c end
	print(string.format("moved a frame: %.0f on average, %d in the worst of a hundred, %d at most (budget %d)", all / #cost, cost[math.ceil(#cost * 0.99)], cost[#cost],
		W.Shared("Data", "TurretShow").Budget[process.env.LOW and "Low" or phone and "Phone" or "Desktop"]))
end
local loud = {}
for _, s in ipairs(W.Sounds) do loud[s.Name] = (loud[s.Name] or 0) + 1 end
print(name, #frames .. " pictures", #parts .. " parts", #W.Warns .. " warnings", "sounds " .. serde.encode("json", loud))
if scene.R then
	print("the act: " .. scene.R.Killed .. " killed", "messages " .. serde.encode("json", scene.R.Got), table.concat(scene.R.Problems(), " | "))
end
