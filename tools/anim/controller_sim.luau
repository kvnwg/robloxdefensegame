--!nocheck
-- controller_sim.luau: runs the real EnemyAnimController (the file in src/) in a made-up Grasslands wave-40 fight and
-- counts what it costs and how often a moving monster's legs stand still on screen. Run from the repo root:
--   lune run tools/anim/controller_sim.luau                 the controller in src/ only
--   lune run tools/anim/controller_sim.luau --old <rev>     and the one in git revision <rev>, side by side
--                                                           (3aa3c9c = before the 2026-12-19 gliding fix)
--   ... --why                                               where the gliding ones are (kind, distance band)
--   ... --set SkipRadians=0.004,FarDiv=5                    try other Data.Fx.MonsterWalk numbers (new controller)
--   ... --timing                                            time only: skip the leg measurements (they make garbage,
--                                                           and collecting it lands in the controller's time); run it a
--                                                           few times and compare the lowest us/frame
--   ... --repeat 5                                          run each scenario 5 times (old and new in turn) and show the
--                                                           lowest us/frame and est ms/s
--   ... --new <file>                                        "new" is that file instead of the controller in src/
--                                                           (--old takes a file too)
--   ... --only 6,7,8                                        those scenarios only (numbered from 1 as listed below)
--   ... --timing --stub-cframe                              time with CFrames that cost about what Roblox's do (below)
-- What it models (none of it is Studio; it is a fair stand-in):
--   * 300 monsters of the wave-40 cast (goblins, boars, bats, slimes, beetles, bears, rats, shamans, sappers) with the
--     joints their kits give them, walking in from rifts 240 studs out along the four lanes, at Grasslands speeds
--     (x1.6), the Rush speed-up (x2 more than 100 studs from the player) when the defence is winning.
--   * The server moves monsters 60 times a second, far ones (150+ studs from the player) every 2nd frame; what a frame
--     changes (positions, hits) reaches the client together and in order, 0.08 s later with up to 0.03 s of jitter,
--     in bursts every Burst seconds in one scenario.
--   * Turrets hit every monster within 120 studs of the centre 10 times a second; the server stops a hit monster
--     (Util.HitReactRules), the client runs the same rule on the hits it sees a latency later (so the two disagree at
--     the edge of the immunity, as in the game). Bears are Tanks (never stopped).
--   * The client runs at 60 frames a second (15 in one scenario); the camera stands behind the player at the plaza
--     looking up one lane.
--   * Studio scenarios (6-9, added 2026-12-19 for the profiler's "+25-33%"): 33 frames a second, as Studio ran. Under
--     60 fps a tick (1/30 s) comes every 2nd frame, so 16.5 ticks a second, and the MinSeenHz raise (MonsterGait.SeenCap)
--     puts the MidDiv and FarDiv tiers on every 2.75th tick instead of every 4th: the 60 fps scenarios never show it.
--     6: lane view, 110 alive (many walking in 150-400 studs up the lane: the far band); 7: camera 50 studs up over the
--     plaza (all it sees within Radius); 8: 300 monsters jostling 5-45 studs round the player (a third standing, the
--     rest drifting 0.3-3 studs/s, those within 9 studs swinging at the player once a second), no turret; 9: camera 70
--     studs up (monsters 150-200 studs out in view as well).
-- Counts: Transform writes a second (each makes the physics step re-place the parts the joint carries), monsters
-- updated a second, and among monsters moving on screen within 400 studs: the share whose legs (wings for flyers, the
-- hop for hoppers) didn't visibly move in the last 0.25 s ("gliding"), and how fast the legs appear to step against
-- how fast they should; among monsters standing on screen (a hit stop, the base): the share whose legs still step
-- ("inplace"); how often a stop this client made is let go because the monster kept moving (slip/s; "bad" = while
-- the server held it still); and the controller's own time in this Lune run (us/frame), and a second's worth of it
-- with each joint write costing Roblox's 0.4 us and each attribute read 0.3 us (est ms/s).
-- Costs here against Roblox's: Vector3 is Luau's native vector, as in Roblox; CFrame is plain Luau
-- (tools/anim/luau_math.luau), which does the whole maths in Luau at several times Roblox's cost (--stub-cframe for
-- ones that do no maths, about Roblox's cost; --lune-math for Lune's own, 10-20 times Roblox's). Luau code itself runs
-- a little slower than in Roblox: the stand-in globals need a custom environment, where math.sin and the like are
-- ordinary calls, not Roblox's fast built-in ones. So the time is a guide to old against new (compare both CFrame
-- modes), not the number the script profiler will show.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local mag = function(v) return v.Magnitude end
local dot = function(a, b) return a:Dot(b) end
local NATIVE = not table.find(process.args, "--lune-math")
if NATIVE then
	-- native-vector Vector3 and plain-Luau CFrame (tools/anim/luau_math.luau): closer to Roblox's costs than Lune's
	-- userdata
	local L = luau.load(fs.readFile("tools/anim/luau_math.luau"), { debugName = "luau_math" })()
	CFrame, Vector3, mag, dot = L.CFrame, L.Vector3, L.mag, L.dot
end
-- A native vector has no .Magnitude or :Dot here (Lune freezes its metatable): a controller's `(...).Magnitude`,
-- `Vector3.new(...).Magnitude` and `(...):Dot(...)` become vector.magnitude / vector.dot, a native call as in Roblox.
local function nativeSource(src)
	if not NATIVE then
		return src
	end
	src = src:gsub("Vector3%.new(%b())%.Magnitude", "vector.magnitude(Vector3.new%1)")
	src = src:gsub("(%b())%.Magnitude", "vector.magnitude%1")
	src = src:gsub("(%b()):Dot(%b())", function(a, b)
		return "vector.dot(" .. a .. ", " .. b:sub(2, -2) .. ")"
	end)
	return src
end
-- Roblox runs every script in a safe environment, where math.sin and the like are fast built-in calls. Here the code
-- runs in a custom environment (for the stand-in game, workspace and clock), where each global is a table lookup
-- through metatables and no call is a fast one: that charged both controllers about 3x for every math call (measured
-- 2026-12-19: math.sin + math.abs 0.25 us against 0.08 us), so the number of math calls outweighed everything else.
-- Each loaded source gets the globals code uses as locals, looked up once at load (0.15 us: closer, still a bit slow).
local GLOBALS = { "math", "os", "table", "string", "ipairs", "pairs", "next", "type", "select", "tostring", "tonumber",
	"setmetatable", "getmetatable", "rawget", "rawset", "pcall", "error", "assert", "CFrame", "Vector3", "vector",
	"workspace", "game", "script", "task", "require" }
local GLOBALS_LINE = "local " .. table.concat(GLOBALS, ", ") .. " = " .. table.concat(GLOBALS, ", ") .. "; "
local function fastGlobals(src)
	return GLOBALS_LINE .. src -- in front of the first line (code or a comment), so error line numbers stay right
end
-- --stub-cframe (timing only): the controllers get CFrames that do no maths, each made with one small allocation, about
-- what a Roblox CFrame costs (a native call and a userdata). tools/anim/luau_math.luau's CFrames do the whole maths in
-- Luau, several times Roblox's cost, which overcharges code that makes many (the old controller makes one or more for
-- every joint write). The two bracket Roblox: compare old against new with both.
local StubCF
local stubMade = 0 -- CFrames the stubs made (est ms/s charges each CFRAME_US)
do
	local mt = {}
	local function make()
		stubMade += 1
		return setmetatable({}, mt)
	end
	mt.__mul = make
	mt.__add = make
	StubCF = { new = make, Angles = make, fromOrientation = make, identity = make() }
end
-- what a joint write costs in Roblox (measured 2026-12-15) on top of this mock's, for the estimate column
local WRITE_US = 0.4
-- ... an attribute read (GetAttribute; ~0.3 us, measured in Studio for EnemyAnimController's attribute cache), and with
-- --stub-cframe a CFrame made (a native call and a new userdata: taken as 0.2 us, between a Vector3 and a property
-- write; not measured)
local ATTR_US = 0.3
local CFRAME_US = 0.2

local CONTROLLER = "src/StarterPlayer/StarterPlayerScripts/Controllers/EnemyAnimController.lua"

local function argValue(name)
	for i, a in ipairs(process.args) do
		if a == name then return process.args[i + 1] end
	end
	return nil
end

------------------------------------------------------------------------------------------ small mocks
local function Signal()
	local s = { fns = {} }
	function s:Connect(fn)
		table.insert(s.fns, fn)
		local idx = #s.fns
		return { Disconnect = function() s.fns[idx] = false end, Connected = true }
	end
	function s:Fire(...)
		for _, f in ipairs(s.fns) do
			if f then f(...) end
		end
	end
	return s
end

local function rng(seed)
	local x = seed
	return function()
		x = (x * 1103515245 + 12345) % 2147483648
		return x / 2147483648
	end
end

------------------------------------------------------------------------------------------ the cast
-- joints: { name, Anim, Amp, extra attrs }. Kits: tools/voxel/kits.py, MonsterKitPrep PROC / EXTRA defaults.
local function biped(armSwing, legSwing)
	return {
		{ "Root", "Body", 0.12, { Roll = 0.09, Lean = 0.04, LungePitch = 0.1 } },
		{ "Neck", "Nod", 0.08, {} },
		{ "Waist", "Twist", 0.08, { Chop = -0.38 } },
		{ "LeftShoulder", "Swing", armSwing, { Ph = math.pi } },
		{ "RightShoulder", "Swing", armSwing, { Ph = 0 } },
		{ "LeftHip", "Swing", legSwing, { Ph = 0 } },
		{ "RightHip", "Swing", legSwing, { Ph = math.pi } },
	}
end
local function quad(swing)
	return {
		{ "Root", "Body", 0.1, { Roll = 0.03, Lean = 0.02, LungePitch = 0.2 } },
		{ "Neck", "Nod", 0.08, { Chop = -0.45 } },
		{ "LeftShoulder", "Swing", swing, { Ph = 0, Chop = 0 } },
		{ "RightShoulder", "Swing", swing, { Ph = math.pi, Chop = 0 } },
		{ "LeftHip", "Swing", swing, { Ph = math.pi } },
		{ "RightHip", "Swing", swing, { Ph = 0 } },
		{ "Tail", "Sway", 0.35, {} },
	}
end
local CAST = {
	-- id, weight, Rig, Size, Speed (studs/s before x1.6), Stride (studs per cycle at Size 1), joints, Tank
	{ "Goblin", 10, "Walk", 1, 10, 4.5, biped(0.4, 0.5) },
	{ "Boar", 6, "Walk", 0.8, 14, 5, quad(0.55) },
	{ "Bat", 5, "Fly", 0.5, 12, 5, {
		{ "Root", "Body", 0.1, {} },
		{ "LeftWing", "Flap", 0.8, { Freq = 12, Dir = -1 } }, { "RightWing", "Flap", 0.8, { Freq = 12, Dir = 1 } },
		{ "LeftEar", "Sway", 0.2, {} }, { "RightEar", "Sway", 0.2, {} },
	} },
	{ "Slime", 4, "Hop", 1, 8, 3.6, { { "Root", "Body", 0.56, {} }, { "Neck", "Sway", 0.15, { Axis = "Z", Freq = 5 } } } },
	{ "Beetle", 3, "Walk", 1.1, 9, 1.5, {
		{ "Root", "Body", 0.04, { Roll = 0.02, Lean = 0, LungePitch = 0.12 } }, { "Neck", "Nod", 0.08, { Chop = -0.5 } },
		{ "LeftHip", "Skitter", 0.32, { Ph = 0 } }, { "RightHip", "Skitter", 0.32, { Ph = math.pi } },
		{ "LeftShoulder", "Skitter", 0.3, { Ph = math.pi, Chop = 0.5 } }, { "RightShoulder", "Skitter", 0.3, { Ph = 0, Chop = 0.5 } },
	} },
	{ "Bear", 3, "Walk", 1.6, 8, 5, quad(0.45), true },
	{ "Rat", 6, "Walk", 0.8, 14, 5, quad(0.55) },
	{ "Shaman", 2, "Walk", 1, 8, 4.5, biped(0.4, 0.5) },
	{ "Sapper", 3, "Walk", 0.9, 11, 4.5, biped(0.4, 0.5) },
}
local WORLD_SPEED = 1.6
local LANES = { math.rad(3), math.rad(92), math.rad(182), math.rad(266) }

------------------------------------------------------------------------------------------ one run
local function run(source, label, scenario)
	local R = rng(scenario.Seed or 11)
	local sim = { now = 0, writes = 0, c1 = 0, updates = 0, releases = 0, falseReleases = 0, attrs = 0 }
	-- shared modules
	local function loadModule(path, env)
		return luau.load(fastGlobals(fs.readFile(path)), { debugName = path, environment = env })()
	end
	local baseEnv = {
		CFrame = STUB_CF and StubCF or CFrame, Vector3 = Vector3,
		Color3 = roblox.Color3, ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
		NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange, Enum = roblox.Enum,
		UDim2 = roblox.UDim2, Vector2 = roblox.Vector2,
	}
	setmetatable(baseEnv, { __index = _G })
	local HitReactData = loadModule("src/ReplicatedStorage/Shared/Data/HitReact.lua", baseEnv)
	local Rules = loadModule("src/ReplicatedStorage/Shared/Util/HitReactRules.lua", baseEnv)
	local function moduleObj(path, name)
		return { __path = path, Name = name }
	end
	local tree = {
		Shared = { Util = { MonsterGait = moduleObj("src/ReplicatedStorage/Shared/Util/MonsterGait.lua", "MonsterGait") },
			Data = { Fx = moduleObj("src/ReplicatedStorage/Shared/Data/Fx.lua", "Fx") } },
	}
	local function wrap(t)
		return setmetatable({}, { __index = function(_, k)
			if k == "WaitForChild" or k == "FindFirstChild" then
				return function(_, child) local v = t[child]; return type(v) == "table" and not v.__path and wrap(v) or v end
			end
			local v = t[k]
			return type(v) == "table" and not v.__path and wrap(v) or v
		end })
	end
	local RS = wrap(tree)
	local heartbeat = Signal()
	-- the client's hit stops (EnemyHitReactController stand-in, same rule as the server's)
	local client = {} -- [model] = { StopUntil, ImmuneUntil, StopAt, NoStop }
	local hitReact = { Flinch = HitReactData.Flinch or {} }
	function hitReact.Pose(model, now)
		local c = client[model]
		if not c or c.NoStop or now >= c.StopUntil then return false, 0, nil, nil end
		local u = math.clamp((now - c.StopAt) / math.max(c.StopUntil - c.StopAt, 1e-3), 0, 1)
		sim.updates += 1
		return true, math.sin(math.min(u / 0.3, 1) * math.pi / 2) * (1 - u), c.StopAt, c.StopUntil
	end
	local serverOf = {} -- [model] = monster (for judging releases)
	function hitReact.Release(model, now)
		local c = client[model]
		if c and now < c.StopUntil then
			c.StopUntil = now
			sim.releases += 1
			-- a false release: the position on screen (a latency behind) is one the server is holding still
			local m = serverOf[model]
			if m then
				local shownAt = now - 0.08
				for _, w in ipairs(m.StopLog) do
					if shownAt >= w[1] + 0.03 and shownAt < w[2] then
						sim.falseReleases += 1
						break
					end
				end
			end
		end
	end
	local poseCalls = 0
	local realPose = hitReact.Pose
	hitReact.Pose = function(model, now)
		poseCalls += 1 -- once per update in both controllers
		return realPose(model, now)
	end
	local hitStop = { Clock = function() return sim.now end, TimeScale = function() return 1 end }
	local controllersFolder = {
		HitStopController = { __mock = hitStop },
		FindFirstChild = function(_, name)
			if name == "EnemyHitReactController" then return { __mock = hitReact } end
			return nil
		end,
	}
	local folder = { ChildAdded = Signal(), ChildRemoved = Signal(), kids = {} }
	function folder.GetChildren() return folder.kids end
	local cam = { FieldOfView = 70, ViewportSize = roblox.Vector2.new(1920, 1080), CFrame = CFrame.new() }
	local ws = {
		CurrentCamera = cam,
		WaitForChild = function(_, name) return name == "Enemies" and folder or nil end,
		GetServerTimeNow = function() return sim.now end,
	}
	local env = setmetatable({
		game = { GetService = function(_, name)
			if name == "RunService" then return { Heartbeat = heartbeat } end
			if name == "ReplicatedStorage" then return RS end
			error("no service " .. name)
		end },
		workspace = ws,
		script = { Parent = controllersFolder },
		require = function(obj)
			if type(obj) == "table" and obj.__mock then return obj.__mock end
			if type(obj) == "table" and obj.__path then
				local mod = loadModule(obj.__path, baseEnv)
				if obj.Name == "Fx" and scenario.Set and type(mod.MonsterWalk) == "table" then
					for k, v in pairs(scenario.Set) do mod.MonsterWalk[k] = v end
				end
				return mod
			end
			error("require of an unknown module")
		end,
		task = { spawn = function(f, ...) f(...) end, defer = function(f, ...) f(...) end },
		-- plain copies with the sim's clock and dice (a metatable hop on every math call charged both controllers)
		os = (function()
			local o = table.clone(os)
			o.clock = function() return sim.now end
			return o
		end)(),
		math = (function()
			local m = table.clone(math)
			m.random = function(a, b)
				local u = R()
				if a and b then return a + math.floor(u * (b - a + 1)) end
				return u
			end
			return m
		end)(),
		Instance = { new = function() return {} end },
	}, { __index = baseEnv })
	-- Lune's luau.load swaps a custom environment's metatable for its own globals: copy the Roblox types in
	for k, v in pairs(baseEnv) do
		if rawget(env, k) == nil then rawset(env, k, v) end
	end
	local controller = luau.load(fastGlobals(nativeSource(source)), { debugName = label, environment = env })()

	-- monsters
	local totalW = 0
	for _, c in ipairs(CAST) do totalW += c[2] end
	local monsters = {}
	local function newMonster(i)
		local pick, acc = R() * totalW, 0
		local kind
		for _, c in ipairs(CAST) do
			acc += c[2]
			if pick <= acc then kind = c break end
		end
		local attrs = { Rig = kind[3], Scale = kind[4], Stride = kind[6], Heavy = false, Squash = false, Clips = false }
		local sigs = {}
		local m = { Kind = kind, Attrs = attrs }
		local root = { Size = Vector3.new(2, 2, 2) }
		local body = { Size = Vector3.new(2, 2, 2) }
		local motors, legs = {}, nil
		for _, jd in ipairs(kind[7]) do
			local a = { Anim = jd[2], Amp = jd[3] }
			for k, v in pairs(jd[4]) do a[k] = v end
			local state = { T = CFrame.identity, Changed = 0, Hist = {} }
			local motor = setmetatable({}, {
				__index = function(_, k)
					if k == "Transform" then return state.T end
					if k == "IsA" then return function(_, cls) return cls == "Motor6D" end end
					if k == "GetAttribute" then return function(_, n) return a[n] end end
					if k == "Name" then return jd[1] end
					if k == "C1" then return state.C1 or CFrame.new() end
					return nil
				end,
				__newindex = function(_, k, v)
					if k == "Transform" then
						state.T = v
						sim.writes += 1
					elseif k == "C1" then
						state.C1 = v
						sim.c1 += 1
					end
				end,
			})
			table.insert(motors, motor)
			-- the joint that shows walking: a leg (Swing / Skitter), a wing, else the body (a hopper's hop)
			local anim = jd[2]
			if not legs and (anim == "Swing" and jd[1]:find("Hip") or anim == "Skitter" or anim == "Flap") then
				legs = { State = state, Axis = anim == "Skitter" and "Y" or anim == "Flap" and "Z" or "X" }
			end
			if anim == "Body" then m.BodyState = state end
		end
		if not legs then legs = { State = m.BodyState, Axis = "BodyY" } end
		m.Legs = legs
		m.Model = setmetatable({}, { __index = function(_, k)
			if k == "IsA" then return function(_, c) return c == "Model" end end
			if k == "WaitForChild" then return function(_, n) return n == "Root" and root or n == "Body" and body or nil end end
			if k == "GetAttribute" then return function(_, n) sim.attrs += 1; return attrs[n] end end
			if k == "GetAttributeChangedSignal" then
				return function(_, n) sigs[n] = sigs[n] or Signal(); return sigs[n] end
			end
			if k == "GetDescendants" then return function() return motors end end
			if k == "FindFirstChildWhichIsA" then return function() return nil end end
			if k == "Parent" then return folder end
			return nil
		end })
		m.SetAttr = function(n, v) attrs[n] = v; if sigs[n] then sigs[n]:Fire() end end
		root.Parent = m.Model
		m.Root = root
		client[m.Model] = { StopUntil = 0, ImmuneUntil = 0, StopAt = 0, NoStop = kind[8] == true }
		m.Server = { StopUntil = 0, ImmuneUntil = 0 }
		m.StopLog = {}
		serverOf[m.Model] = m
		m.Lane = LANES[(i % #LANES) + 1]
		m.Side = (R() - 0.5) * 30
		if scenario.Crowd then
			-- a crowd round the player: one monster per ~20 square studs from 5 to 45 studs out (the crowd keeps ~4 studs
			-- between neighbours), each jostled about its spot
			local a, d = R() * math.pi * 2, math.sqrt(25 + R() * (45 * 45 - 25))
			local p0 = scenario.Player or Vector3.new(0, 3, 20)
			m.Home = Vector3.new(p0.X + math.cos(a) * d, 2, p0.Z + math.sin(a) * d)
			m.HomeDist = d
			m.Off = Vector3.new(0, 0, 0)
			m.Vel = Vector3.new(0, 0, 0)
			m.NextAttack = R()
		end
		m.R = scenario.Spawn and scenario.Spawn(R, i) or (60 + R() * 180)
		m.DieAt = scenario.DieAt and scenario.DieAt(R) or (40 + R() * 160)
		m.Speed = kind[5] * WORLD_SPEED
		m.Queue = {} -- positions on their way to the client
		m.Shown = nil
		m.Slot = math.floor(R() * 12)
		m.NextHit = R() * 0.1
		m.Trail = {}
		return m
	end
	local function place(m)
		if m.Home then
			return m.Home + m.Off
		end
		local s, c = math.sin(m.Lane), math.cos(m.Lane)
		return Vector3.new(s * m.R + c * m.Side, 2, -c * m.R + s * m.Side)
	end
	for i = 1, scenario.Count or 300 do
		local m = newMonster(i)
		m.Shown = place(m)
		m.Root.Position = m.Shown
		monsters[i] = m
		table.insert(folder.kids, m.Model)
	end
	controller:Start()

	local player = scenario.Player or Vector3.new(0, 3, 20)
	cam.CFrame = scenario.Camera or CFrame.lookAt(player + Vector3.new(0, 9, 14), player + Vector3.new(0, 0, -60))
	local camPos = cam.CFrame.Position
	local look = cam.CFrame.LookVector
	local halfView = math.atan(math.tan(math.rad(cam.FieldOfView) / 2) * math.sqrt(1 + (1920 / 1080) ^ 2))
	local cosView = math.cos(halfView)

	local serverDt, clientDt = 1 / 60, 1 / (scenario.Fps or 60)
	local latency, jitter, burst = 0.08, 0.03, scenario.Burst or 0
	local serverT, frame, lastAt = 0, 0, 0
	local seconds, warm = scenario.Seconds or 12, 3
	local stats = { Frames = 0, Cpu = 0, Moving = 0, Glide = 0, Standing = 0, InPlace = 0, Cad = { 0, 0, 0 }, CadN = 0, Why = {} }
	local writes0, updates0, c10, attrs0, made0
	local function legSignal(m)
		local st = m.Legs.State
		local t = st.T
		local ax = m.Legs.Axis
		if ax == "X" then return t.LookVector.Y elseif ax == "Y" then return t.LookVector.X
		elseif ax == "Z" then return t.UpVector.X end
		return t.Position.Y
	end
	local rushOn = scenario.Rush ~= false
	while sim.now < seconds do
		-- server frames up to the client's time
		while serverT + serverDt <= sim.now + 1e-9 do
			serverT += serverDt
			frame += 1
			-- what the server changes in a frame reaches the client together and in order (one replication stream):
			-- a latency, some jitter, never before the frame before it; in bursts when the network batches
			local at = math.max(lastAt, serverT + latency + jitter * R())
			if burst > 0 then at = math.ceil(at / burst - 1e-9) * burst end
			lastAt = at
			for _, m in ipairs(monsters) do
				local sv = m.Server
				if m.Home then
					-- the crowd (no turret left): pushed about by its neighbours (Horde.Separation) while it presses in. Some
					-- stand pinned for a while, the others drift up to 3 studs/s and turn every third of a second or so
					-- (never more than 1.5 studs from their spot); the ones within reach of the player swing once a
					-- second (HitAt).
					if R() < 3 * serverDt then
						if R() < 0.3 then
							m.Vel = Vector3.new(0, 0, 0)
						else
							local a, v = R() * math.pi * 2, 0.3 + R() * 2.7
							m.Vel = Vector3.new(math.cos(a) * v, 0, math.sin(a) * v)
						end
					end
					local off = m.Off + m.Vel * serverDt
					if off.X * off.X + off.Z * off.Z > 1.5 * 1.5 then
						m.Vel = -m.Vel
						off = m.Off
					end
					m.Off = off
					if m.HomeDist <= 9 and serverT >= m.NextAttack then
						m.NextAttack = serverT + 1
						table.insert(m.Queue, { At = at, HitAt = serverT })
					end
					table.insert(m.Queue, { At = at, Pos = place(m) })
					continue
				end
				-- turrets: every monster within 120 studs of the centre is hit 10 times a second
				if m.R <= 120 and serverT >= m.NextHit then
					m.NextHit = serverT + 0.1
					local su, iu = Rules.TryStop(HitReactData, serverT, sv.ImmuneUntil, false, m.Kind[8] == true)
					if su then
						sv.StopUntil, sv.ImmuneUntil = su, iu
						table.insert(m.StopLog, { serverT, su })
						if #m.StopLog > 8 then table.remove(m.StopLog, 1) end
					end
					-- the client sees the hit (its Health drop) with the frame's other changes
					table.insert(m.Queue, { At = at, Hit = true })
				end
				local standing = scenario.StandAt and m.R <= scenario.StandAt
				if serverT >= sv.StopUntil and not standing then
					local p = place(m)
					local dPlayer = mag(Vector3.new(p.X, player.Y, p.Z) - player)
					local v = m.Speed * ((rushOn and dPlayer > 100) and 2 or 1)
					m.R -= v * serverDt
				end
				if m.R <= m.DieAt and not standing then
					-- killed: a new one comes out of the rift
					m.R = 240
					m.DieAt = scenario.DieAt and scenario.DieAt(R) or (40 + R() * 160)
					table.insert(m.Queue, { At = at, Pos = place(m), Jump = true })
				else
					local p = place(m)
					local far = mag(Vector3.new(p.X, player.Y, p.Z) - player) > 150
					if not far or (frame + m.Slot) % 2 == 0 then
						table.insert(m.Queue, { At = at, Pos = p })
					end
				end
			end
		end
		-- arrivals
		for _, m in ipairs(monsters) do
			local q = m.Queue
			local keep = {}
			for _, u in ipairs(q) do
				if u.At <= sim.now then
					if u.HitAt then
						m.SetAttr("HitAt", u.HitAt)
					elseif u.Hit then
						local c = client[m.Model]
						local su, iu = Rules.TryStop(HitReactData, sim.now, c.ImmuneUntil, false, c.NoStop)
						if su then c.StopUntil, c.ImmuneUntil, c.StopAt = su, iu, sim.now end
					else
						m.Shown = u.Pos
					end
				else
					table.insert(keep, u)
				end
			end
			m.Queue = keep
			m.Root.Position = m.Shown
		end
		if sim.now >= warm and not writes0 then
			writes0, updates0, c10 = sim.writes, poseCalls, sim.c1
			attrs0, made0 = sim.attrs, stubMade
		end
		local cpu0 = os.clock()
		heartbeat:Fire(clientDt)
		if sim.now >= warm then
			stats.Cpu += os.clock() - cpu0
			stats.Frames += 1
		end
		-- measure: monsters moving on screen within 400 studs
		if sim.now >= warm and not TIMING then
			for _, m in ipairs(monsters) do
				local tr = m.Trail
				table.insert(tr, { T = sim.now, P = m.Shown, S = legSignal(m) })
				while #tr > 0 and tr[1].T < sim.now - 1 do table.remove(tr, 1) end
				local off = m.Shown - camPos
				local dist = mag(off)
				local seen = dot(off, look) > dist * cosView
				if seen and dist <= 400 and #tr > 10 and tr[1].T <= sim.now - 0.95 then
					-- moving on screen: covered 3+ studs/s over the last 0.25 s (not a respawn jump)
					local back
					for k = #tr, 1, -1 do
						if tr[k].T <= sim.now - 0.25 then back = tr[k] break end
					end
					local moved = back and mag(m.Shown - back.P) or 0
					local recent
					for k = #tr, 1, -1 do
						if tr[k].T <= sim.now - 0.1 then recent = tr[k] break end
					end
					local movedNow = recent and mag(m.Shown - recent.P) or 0
					-- standing on screen (moved under 0.05 studs in the last 0.15 s): do its legs still step? (a leg crossing
					-- its middle; legs easing back to rest don't cross it)
					local back2
					for k = #tr, 1, -1 do
						if tr[k].T <= sim.now - 0.15 then back2 = tr[k] break end
					end
					if back2 and mag(m.Shown - back2.P) < 0.05 and (m.Legs.Axis == "X" or m.Legs.Axis == "Y") then
						stats.Standing += 1
						local pos, neg = false, false
						for k = #tr, 1, -1 do
							if tr[k].T < sim.now - 0.15 then break end
							if tr[k].S > 0.03 then pos = true elseif tr[k].S < -0.03 then neg = true end
						end
						if pos and neg then stats.InPlace += 1 end
					end
					if back and moved > 0.75 and moved < 40 and movedNow > 0.3 then
						stats.Moving += 1
						local lo, hi = math.huge, -math.huge
						for k = #tr, 1, -1 do
							if tr[k].T < sim.now - 0.25 then break end
							lo, hi = math.min(lo, tr[k].S), math.max(hi, tr[k].S)
						end
						local still = (hi - lo) < (m.Legs.Axis == "BodyY" and 0.02 or 0.01)
						if still then
							stats.Glide += 1
							local band = dist <= 150 and "0-150" or dist <= 250 and "150-250" or "250-400"
							local key = m.Kind[1] .. " " .. band
							stats.Why[key] = (stats.Why[key] or 0) + 1
						end
						-- how fast the legs appear to step: swings across their middle in the last second
						local mean = 0
						for _, e in ipairs(tr) do mean += e.S end
						mean /= #tr
						local cross, prev = 0, nil
						for _, e in ipairs(tr) do
							local sgn = e.S > mean + 1e-4 and 1 or (e.S < mean - 1e-4 and -1 or 0)
							if sgn ~= 0 then
								if prev and sgn ~= prev then cross += 1 end
								prev = sgn
							end
						end
						local apparent = cross / 2 / (tr[#tr].T - tr[1].T)
						local speed = mag(m.Shown - tr[1].P) / (tr[#tr].T - tr[1].T)
						local stride = m.Kind[6] * math.max(m.Kind[4], 0.5) ^ 0.75
						local want = m.Legs.Axis == "Z" and 12 / (2 * math.pi) or speed / stride * (m.Legs.Axis == "Y" and 2 or 1)
						if want > 0.5 and speed < 120 then
							local q = apparent / want
							stats.CadN += 1
							if q < 0.2 then stats.Cad[1] += 1 elseif q < 0.5 then stats.Cad[2] += 1 else stats.Cad[3] += 1 end
						end
					end
				end
			end
		end
		sim.now += clientDt
	end
	local span = seconds - warm
	return {
		Label = label,
		Writes = (sim.writes - writes0) / span,
		C1 = (sim.c1 - c10) / span,
		Updates = (poseCalls - updates0) / span,
		Glide = stats.Moving > 0 and stats.Glide / stats.Moving or 0,
		InPlace = stats.Standing > 0 and stats.InPlace / stats.Standing or 0,
		StandingN = stats.Standing,
		Slow = stats.CadN > 0 and stats.Cad[1] / stats.CadN or 0,
		Mid = stats.CadN > 0 and stats.Cad[2] / stats.CadN or 0,
		Good = stats.CadN > 0 and stats.Cad[3] / stats.CadN or 0,
		Releases = sim.releases / span,
		FalseReleases = sim.falseReleases / span,
		Why = stats.Why,
		MovingN = stats.Moving,
		-- the controller's own time in this Lune run (mocks included): a rough guide to its script cost, old vs new
		CpuFrame = stats.Frames > 0 and stats.Cpu / stats.Frames * 1e6 or 0,
		CpuSecond = stats.Cpu / span * 1e3,
		-- the same with each joint write costing what it costs in Roblox
		EstSecond = stats.Cpu / span * 1e3 + ((sim.writes - writes0) * WRITE_US + (sim.attrs - attrs0) * ATTR_US
			+ (stubMade - made0) * CFRAME_US) / span * 1e-3,
	}
end

------------------------------------------------------------------------------------------ scenarios
local SCENARIOS = {
	{ "strong defence: walking in, Rush on, camera at the plaza looking up a lane", {} },
	{ "same, positions arriving in bursts every 0.1 s", { Burst = 0.1 } },
	{ "struggling defence: half the horde standing at the base, no Rush", {
		Rush = false, StandAt = 30, Spawn = function(R, i) return i % 2 == 0 and 20 + R() * 10 or 60 + R() * 180 end,
		DieAt = function() return -1 end,
	} },
	{ "camera turned away from the lanes (looking at the base)", {
		Camera = CFrame.lookAt(Vector3.new(0, 12, 20), Vector3.new(60, 0, 80)),
	} },
	{ "Studio's 15 fps", { Fps = 15 } },
	-- The three setups the script profiler measured on 2026-12-19 (Studio held 31-37 fps: the controller ticks on every
	-- 2nd frame then, ~16 ticks a second, where the MinSeenHz cap shortens the MidDiv and FarDiv tiers). The base view
	-- twice: how high Studio's camera stood isn't known, and from 70 up monsters 150-200 studs out come into view.
	{ "Studio lane: 33 fps, 110 alive, camera looking up a lane", { Fps = 33, Count = 110 } },
	{ "Studio base view, low: 33 fps, 110 alive, camera 50 up looking down at the plaza", {
		-- every monster it sees is within Radius (the far ones are out of view)
		Fps = 33, Count = 110, Camera = CFrame.lookAt(Vector3.new(0, 50, 1), Vector3.new(0, 0, 0)),
	} },
	{ "Studio crowd: 33 fps, 300 jostling round the player, no turret, lane view", { Fps = 33, Crowd = true } },
	{ "Studio base view, high: 33 fps, 110 alive, camera 70 up (sees 150-200 studs out)", {
		Fps = 33, Count = 110, Camera = CFrame.lookAt(Vector3.new(0, 70, 1), Vector3.new(0, 0, 0)),
	} },
}

local oldRev = argValue("--old")
WHY = table.find(process.args, "--why") ~= nil
TIMING = table.find(process.args, "--timing") ~= nil
STUB_CF = table.find(process.args, "--stub-cframe") ~= nil
assert(TIMING or not STUB_CF, "--stub-cframe needs --timing (the legs can't be measured on CFrames that do no maths)")
local sources = { { "new", fs.readFile(argValue("--new") or CONTROLLER) } }
if oldRev and fs.isFile(oldRev) then
	table.insert(sources, 1, { "old file", fs.readFile(oldRev) })
elseif oldRev then
	local res = (process.exec or process.spawn)("git", { "show", oldRev .. ":" .. CONTROLLER })
	assert(res.ok, "git show failed: " .. tostring(res.stderr))
	table.insert(sources, 1, { "old " .. oldRev, res.stdout })
end
local only = argValue("--only")

local overrides = argValue("--set")
if overrides then
	local set = {}
	for pair in overrides:gmatch("[^,]+") do
		local k, v = pair:match("^%s*([%w_]+)%s*=%s*(.-)%s*$")
		assert(k and tonumber(v), "--set wants Key=number pairs, got " .. pair)
		set[k] = tonumber(v)
	end
	for _, sc in ipairs(SCENARIOS) do sc[2].Set = set end
	print("MonsterWalk overrides (new controller): " .. overrides)
end

local REPEAT = math.max(1, tonumber(argValue("--repeat")) or 1)
local bad = 0
print(string.format("%-80s %-12s %9s %9s %8s %14s %7s %8s %8s %11s %9s %9s", "scenario", "controller", "writes/s", "updates/s",
	"gliding", "inplace (n)", "legs<.2", "legs.2-.5", "legs>.5", "slip/s(bad)", "us/frame", "est ms/s"))
for si, sc in ipairs(SCENARIOS) do
	if only and not string.find("," .. only .. ",", "," .. si .. ",", 1, true) then
		continue
	end
	local results = {}
	for rep = 1, REPEAT do
		for k, src in ipairs(sources) do
			local ok, res = pcall(run, src[2], src[1], sc[2])
			if not ok then
				results[k] = { false, res }
			elseif results[k] == nil then
				results[k] = { true, res }
			elseif results[k][1] then
				-- the lowest time of the runs (the other numbers are the same every run: the sim is seeded)
				local best = results[k][2]
				best.CpuFrame = math.min(best.CpuFrame, res.CpuFrame)
				best.EstSecond = math.min(best.EstSecond, res.EstSecond)
			end
		end
	end
	for k, src in ipairs(sources) do
		local ok, res = results[k][1], results[k][2]
		if not ok then
			print("ERROR", src[1], sc[1], res)
			bad += 1
		else
			print(string.format("%-80s %-12s %9.0f %9.0f %7.1f%% %6.1f%% %6d %6.1f%% %8.1f%% %7.1f%% %6.1f(%3.1f) %9.0f %9.1f", sc[1],
				res.Label, res.Writes, res.Updates, res.Glide * 100, res.InPlace * 100, res.StandingN, res.Slow * 100,
				res.Mid * 100, res.Good * 100, res.Releases, res.FalseReleases, res.CpuFrame, res.EstSecond))
			if WHY then
				local keys = {}
				for k, n in pairs(res.Why) do table.insert(keys, { k, n }) end
				table.sort(keys, function(x, y) return x[2] > y[2] end)
				for i = 1, math.min(6, #keys) do
					print(string.format("      %-24s %5.1f%% of moving", keys[i][1], keys[i][2] / res.MovingN * 100))
				end
			end
			if src[1] == "new" and res.Glide > 0.03 then
				print("  FAIL: moving monsters with still legs on screen: " .. string.format("%.1f%%", res.Glide * 100))
				bad += 1
			end
		end
	end
end
process.exit(bad == 0 and 0 or 1)
