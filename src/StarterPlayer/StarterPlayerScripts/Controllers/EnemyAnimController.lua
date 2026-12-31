-- EnemyAnimController: cheap client-side walk animation for enemies.
-- EnemyModels builds every enemy as an anchored, invisible Root (moved by the server) with Motor6D joints
-- tagged with attributes (Anim, Amp, Ph, Dir, Freq). Here those joints are animated by setting Motor6D.Transform
-- locally (the property animation clips drive; never replicated). Writing Transform costs about 0.4 µs against 13 µs
-- for C0 (measured 2026-12-15: a C0 change re-solves the joint like an edit, and a 300 horde of procedural rigs spent
-- ~23 ms a frame on C0 writes). An Animator only drives Transform on joints of tracks it is playing, so a kit monster
-- that isn't playing clips keeps the values written here:
--   Body    per-rig pose: Walk (bob + waddle, heavier for bosses), Hop (arcs + squash & stretch),
--           Fly / Float (hover + sway), Slither (small wave)
--   Swing   legs / arms about X        Skitter  bug legs about Y      Nod   heads
--   Flap    wings about Z (Dir = side)  Sway     tails / ears (about Y, or Axis "X" / "Z"; Freq, default 3)
--   Orbit   swarm members / shards      Wiggle   serpent segments      Snap  crab claws
--   Chomp   a lid / jaw opening and closing about X (0..Amp, Freq default 5)
--   Twist   a biped's waist turning against its hips as it walks (about Y)
-- Optional joint attributes: Chop (radians a joint swings about X on a hit; Shoulder joints default to ATTACK_ARM),
-- and on the Body joint Roll / Lean (walk waddle and forward lean) and LungePitch (how far the whole body tips
-- forward on a hit; a biped bends at the waist instead, with Chop on its Twist joint), all radians.
-- Walking (2026-12-19, user: "half the time i see the monsters gliding instead of walking"; Util.MonsterGait, tuning
-- in Data.Fx.MonsterWalk): every monster that moves on screen steps, with its legs in time with its speed.
--  * Speed: read from the Root's replicated position (MonsterGait.Observe). Each move counts over the time since the
--    last move seen, so the bursts in which positions arrive don't read as 0 (or as a teleport, for a charge or the Rush
--    speed-up); a pause as short as a hit stop keeps the speed.
--  * Who updates how often (keep in step with MonsterGait.Plan): in view within Radius, every joint: the nearest
--    MaxFull within Near every tick (30 Hz), the next 2 x MaxFull every 2nd tick, the rest every MidDiv-th. In view past
--    Radius out to FarRadius x Size (FarCut): the joints that walk only (legs and arms, wings, a hopper's hop, a flyer's
--    or floater's hover, a serpent's wave), every FarDiv-th tick; until 2026-12-19 they slid along in their rest pose
--    past 150 studs, and monsters come out of rifts 240 studs out. At low frame rates (under 30 fps every frame is a
--    tick, and fewer come) a monster in view still updates MinSeenHz times a second. Out of view within UnseenRadius
--    (where its shadow can reach the screen): the walking joints every UnseenDiv-th tick; out of view farther: nothing
--    until the camera turns to it. Past FarCut: rest pose. Bosses get every joint wherever they are. Turning the camera
--    catches a monster up at once (absolute clocks, no backlog).
--  * Legs never alias (MonsterGait.Step): the walk cycle moves at most 1 / MinSamples of a cycle an update, and the
--    legs take bigger steps instead (up to MaxStrideBoost); a nod or a bob (twice a cycle) fades out when it can't be
--    drawn; wings beat at most a third of a beat an update.
--  * Legs don't step in place: with no new position for StallSeconds (MonsterGait.StallFor) the walk cycle holds
--    mid-stride (the server holds the monster still; a clip monster's walk clip holds too), and the first new position
--    walks it on that tick.
--  * A joint is written only when it moved (SkipRadians; a body by SkipStuds x Size): a monster standing in a hit stop
--    writes its body alone, one standing still far away nothing.
-- Monster-kit enemies with model attribute Clips (EnemyModels buildKit) play real animation clips instead:
-- Anim_Walk / Anim_Run / Anim_Idle on an Animator, the walk sped up or slowed to match how fast the monster
-- moves (WalkRef / RunRef studs/s = speed 1 of the walk / run clip), and Anim_Attack / Anim_Attack2 each time the server
-- stamps HitAt. Only the MaxClips nearest in view play clips; the others use the procedural joints like every other enemy.
-- Every enemy lunges forward on its body joint when it lands a hit (HitAt): a short wind-up, a fast strike and a slower
-- recovery (hitCurve); arms (Shoulder joints) and any joint with a Chop attribute swing with it.
-- A monster stopped by a hit (EnemyHitReactController.Pose, Data.HitReact) holds its pose: its step, speed and idle
-- motion pause, and its body rocks back a little (Flinch), then settles by the end of the stop. One with NoStop (a
-- Tank, a charge, a leap, a burrow) is never stopped. One this client holds that the server keeps moving (the clocks
-- disagree at the edge of its immunity) walks on at once (SlipStuds, EnemyHitReactController.Release): every tick
-- checks a held monster's position, whatever its tier, and a stop that ends between its updates gets one right then.
-- Monster powers pose the whole body on top of all this (MonsterFxController.BodyPose, 2026-12-18): a boss rearing up
-- and slamming down, a charger rearing back and dashing low, a leaper nose up then nose down (its legs hold their stride
-- in the air), a bomber shivering on its fuse, a summoned minion rising out of the ground, a split copy hopping out, an
-- enraged boss roaring. A burrowed monster (underground) isn't animated.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")

local Gait = require(RS:WaitForChild("Shared"):WaitForChild("Util"):WaitForChild("MonsterGait"))
local WALK = require(RS:WaitForChild("Shared"):WaitForChild("Data"):WaitForChild("Fx")).MonsterWalk or {}
local CFG = Gait.Config(WALK) -- the numbers MonsterGait reads, checked once
local observe = Gait.Observe

-- Hit-stop: animation time comes from HitStopController's visual clock (runs slow during a hit-stop).
local HitStop = require(script.Parent.HitStopController)
local timeScale = 1

-- Hit reaction (stopped by a hit); a stand-in that never stops if the controller is missing
local HitReact
do
	local mod = script.Parent:FindFirstChild("EnemyHitReactController")
	local ok, m = pcall(function()
		return mod and require(mod)
	end)
	HitReact = (ok and type(m) == "table" and m.Pose) and m or { Pose = function() return false, 0 end, Flinch = {} }
end
local FLINCH = HitReact.Flinch or {}
local release = type(HitReact.Release) == "function" and HitReact.Release or function() end

-- Monster power poses (MonsterFxController.BodyPose); nothing when the controller is missing
local PowerPose
do
	local mod = script.Parent:FindFirstChild("MonsterFxController")
	local ok, m = pcall(function()
		return mod and require(mod)
	end)
	PowerPose = (ok and type(m) == "table" and type(m.BodyPose) == "function") and m.BodyPose or nil
end

-- Held monsters (dancing, slipping, asleep ...: TurretFx.Held); nothing when it is missing
local Held
do
	local folder = script.Parent:FindFirstChild("TurretFx")
	local ok, m = pcall(function()
		return folder and require(folder:FindFirstChild("Held"))
	end)
	Held = ok and type(m) == "table" and m or { Of = function() return nil end }
end

local function num(v, default: number): number
	return type(v) == "number" and v or default
end

-- Who updates how often (Data.Fx.MonsterWalk; the 2026-12-15 perf pass set the near tiers: every animated joint makes
-- the physics step re-place the parts it carries, so a 250 horde spent ~6 ms a frame there)
local RADIUS = CFG.Radius
local NEAR = CFG.Near
local MAX_FULL = CFG.MaxFull
local MID_DIV = CFG.MidDiv
local MAX_CLIPS = num(WALK.MaxClips, 36)
local MAX_SQUASH = num(WALK.MaxSquash, 16)
local FAR_DIV = CFG.FarDiv
local UNSEEN_DIV = CFG.UnseenDiv
local UNSEEN_RADIUS = CFG.UnseenRadius
local VIEW_MARGIN = math.rad(num(WALK.ViewMarginDeg, 15))
local VIEW_REACH = num(WALK.ViewReach, 4) -- studs of reach per unit of a rig's S (its half width)
local SKIP = num(WALK.SkipRadians, 0.002)
local SKIP_STUDS = num(WALK.SkipStuds, 0.004)
local SLIP_STUDS = num(WALK.SlipStuds, 0.15)
local SLIP_SECONDS = num(WALK.SlipSeconds, 0.05)
local MAX_CATCH_UP = num(WALK.MaxCatchUp, 0.5)
-- MonsterGait's per-update rules (StallFor, Step, DoubleShare, Turn, OnTick) run inline below with these numbers: they
-- run for every monster update (thousands a second in a horde), and a call into another module costs more than the
-- rule itself (2026-12-19 profiler: the gliding fix cost +25-33%). Keep them in step with MonsterGait, which
-- tools/anim/gait_test.luau checks.
local STALL_SECONDS = CFG.StallSeconds
local STALL_MULT = CFG.StallMult
local MIN_SAMPLES = CFG.MinSamples
local MAX_BOOST = CFG.MaxStrideBoost
local TURN_CAP = 2 * math.pi / MIN_SAMPLES -- a wing beat moves at most this far an update (MonsterGait.Turn)
local Angles = CFrame.Angles
local RUN_AT = 1.35           -- switch walk -> run clip above this many times WalkRef
local LUNGE_TIME = 0.4        -- seconds of the hit: wind-up, strike (peaks at 0.16 s), recovery
local LUNGE_PITCH = 0.32      -- radians forward at the peak
local FLOAT_LIFT = 0.2        -- studs (x size) a Float rig always hovers above its rest height
local ATTACK_ARM = 1.9        -- radians the arms swing forward at the peak of a hit (joint attribute Chop overrides)
local TICK = 1 / 30
local TAU = math.pi * 2
local animCache = {}          -- asset id -> Animation

-- joint kinds (Anim attribute) as numbers; 0 = still (Anim "None"), animated only by its Chop
local K_BODY, K_SWING, K_SKITTER, K_NOD, K_FLAP, K_SWAY, K_CHOMP, K_TWIST, K_ORBIT, K_WIGGLE, K_SNAP = 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11
local CODES = {
	Body = K_BODY, Swing = K_SWING, Skitter = K_SKITTER, Nod = K_NOD, Flap = K_FLAP, Sway = K_SWAY, Chomp = K_CHOMP,
	Twist = K_TWIST, Orbit = K_ORBIT, Wiggle = K_WIGGLE, Snap = K_SNAP,
}
-- the axis each kind turns about (1 = X, 2 = Y, 3 = Z); Sway reads its Axis attribute
local AXIS = { [K_SWING] = 1, [K_SKITTER] = 2, [K_NOD] = 1, [K_FLAP] = 3, [K_SWAY] = 2, [K_CHOMP] = 1, [K_TWIST] = 2,
	[K_WIGGLE] = 2, [K_SNAP] = 1 }

local function rot(axis: number, a: number): CFrame
	if axis == 1 then
		return Angles(a, 0, 0)
	elseif axis == 2 then
		return Angles(0, a, 0)
	end
	return Angles(0, 0, a)
end

-- Turns about one axis, built once per half SkipRadians step and kept (2026-12-19 perf, "without raising the animation
-- cost"): most joint writes are a turn about one axis, and building a new CFrame for each (a call, a new value for the
-- garbage collector) cost about as much as the write itself. A joint's angle is rounded to the nearest half step (at
-- most a quarter of the change it is already allowed to skip off: 0.03 degrees; a whole step rounded some barely
-- moving legs into the sim's gliding count). Turns past half a turn either way are built each time.
-- turns[axis][step] = CFrame, filled as angles come up (a few thousand; at most 2 x pi / step an axis).
local TURN_STEP = (SKIP > 0 and SKIP or 0.002) / 2
local TURN_KEYS = math.floor(math.pi / TURN_STEP)
local turns = { {}, {}, {} }
local function newTurn(axis: number, k: number): CFrame
	local cf = rot(axis, k * TURN_STEP)
	if k <= TURN_KEYS and k >= -TURN_KEYS then
		turns[axis][k] = cf
	end
	return cf
end

local EnemyAnimController = {}

local rigs = {} -- model -> rig
local slots = 0

local function watch(r, attr: string, key: string)
	local m = r.Model
	r[key] = m:GetAttribute(attr)
	table.insert(r.Conns, m:GetAttributeChangedSignal(attr):Connect(function()
		r[key] = m:GetAttribute(attr)
	end))
end

local function setup(model)
	if not model:IsA("Model") or rigs[model] then
		return
	end
	local root = model:WaitForChild("Root", 5)
	local body = model:WaitForChild("Body", 5)
	if not root or not body or not model.Parent or rigs[model] then
		return
	end
	slots += 1
	local kind = model:GetAttribute("Rig") or "Walk"
	local s = model:GetAttribute("Scale") or root.Size.X / 2
	local pos = root.Position
	local r = {
		Model = model,
		Root = root,
		Body = body,
		Kind = kind,
		Heavy = model:GetAttribute("Heavy") == true,
		Squash = model:GetAttribute("Squash") == true,
		S = s,
		Stride = model:GetAttribute("Stride") or 5,
		Phase = math.random(),
		T0 = math.random() * 10,
		TOff = 0, -- seconds of idle motion paused while stopped by hits
		Slot = slots % 24, -- spreads reduced-rate rigs evenly over 2, 4 or 8 ticks
		G = Gait.NewSpeed(pos.X, pos.Z, os.clock()), -- speed reading (MonsterGait.Observe)
		Speed = 0,
		Gap = 1 / 30, -- seconds between new positions (a running average, kept every tick)
		Boost = 1, -- legs' stride boost while the walk is drawn slower than it steps
		Double = 1, -- share of the twice-a-cycle motion (nod, bob) that can be drawn
		GaitMult = 1, -- 2 when bug legs swing twice a cycle
		Active = false,
		Joints = {},
		GJoints = {}, -- the joints that walk (drawn far away too)
		Conns = {},
	}
	r.StrideLen = math.max(r.Stride * math.max(s, 0.5) ^ 0.75, 0.1) -- studs a walk cycle (MonsterGait.Step)
	r.MoveDiv = 2.5 * math.max(s, 0.6) -- studs/s at which the legs swing fully
	r.FarCut = Gait.FarCut(s, CFG)
	r.Reach = s * VIEW_REACH + 6
	-- far away a walker only swings its legs and arms (the bob waits); a hopper hops, a flyer and a floater hover and
	-- a serpent waves: their body pose is how they move
	r.BodyGait = kind ~= "Walk"
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("Motor6D") and d:GetAttribute("Anim") then
			local code = CODES[d:GetAttribute("Anim")] or 0
			-- swing about X on a hit (attack): arms chop forward unless the kit says otherwise
			local chop = d:GetAttribute("Chop") or (d.Name:find("Shoulder") and ATTACK_ARM or nil)
			if code ~= 0 or chop then
				local axis = AXIS[code] or 1
				local axisName = d:GetAttribute("Axis")
				local dir = d:GetAttribute("Dir") or 1
				local sway = 1
				if code == K_SWAY then
					axis = axisName == "X" and 1 or axisName == "Z" and 3 or 2
					sway = axis == 3 and dir or 1 -- about Z the two sides mirror (Dir)
				end
				local chopAxis = d:GetAttribute("ChopAxis") -- "Y" / "Z": swing sideways instead (arms held out to the sides)
				local freq = d:GetAttribute("Freq") or (code == K_FLAP and 6 or code == K_CHOMP and 5 or 3)
				local j = {
					M = d,
					C1 = d.C1,
					K = code,
					Amp = d:GetAttribute("Amp") or 0.5,
					Ph = d:GetAttribute("Ph") or 0,
					Dir = dir,
					SwayDir = sway,
					Freq = freq,
					Rate = math.abs(freq), -- wing beat speed (MonsterGait.Turn)
					Ax = axis,
					Roll = d:GetAttribute("Roll"),
					Lean = d:GetAttribute("Lean"),
					LungePitch = d:GetAttribute("LungePitch"),
					Chop = chop,
					CAx = chopAxis == "Y" and 2 or chopAxis == "Z" and 3 or 1,
					-- share of the wind-up the joint does (default 1; 0 = none: a tentacle lying on the ground can't
					-- draw back into it)
					ChopWind = d:GetAttribute("ChopWind"),
					-- written far away too: the body, legs and arms, wings, a serpent's segments, a floater's or a
					-- serpent's swaying arms and tail
					G = code == K_BODY or code == K_SWING or code == K_SKITTER or code == K_FLAP or code == K_WIGGLE
						or (code == K_SWAY and (kind == "Float" or kind == "Slither")),
					V = 0, -- last angle written (single-axis joints)
					C = 0, -- last attack swing written
					W = (r.T0 * freq) % TAU, -- wing beat (Flap): each monster's wings start at their own point
				}
				table.insert(r.Joints, j)
				if j.G then
					table.insert(r.GJoints, j)
				end
				if code == K_BODY then
					r.BodyJoint = j
				elseif code == K_SKITTER then
					r.GaitMult = 2
				end
			end
		end
	end
	-- the most of a walk cycle one update may move (MonsterGait.Step: bug legs swing twice a cycle, so half)
	r.StepCap = 1 / (MIN_SAMPLES * math.max(r.GaitMult, 1))
	if r.Squash then
		r.BodySize = body.Size
	end
	if model:GetAttribute("Clips") == true then
		r.R15 = true
		r.Animator = model:FindFirstChildWhichIsA("Animator", true)
		r.WalkRef = model:GetAttribute("WalkRef") or 10
		r.RunRef = model:GetAttribute("RunRef") or r.WalkRef * 2.4
		r.Tracks = {}
	end
	-- attributes read every update are cached (each read costs ~0.3 µs; 300 monsters at 30 Hz add up)
	watch(r, "HitAt", "HitAt")
	watch(r, "Frozen", "Frozen") -- a CATACLYSM's time stop (EnemyService:Freeze)
	watch(r, "LeapAt", "Leap") -- in the air on a leap (monster powers)
	watch(r, "Burrowed", "Burrowed") -- underground (monster powers): nothing to draw
	watch(r, "TinyNow", "Tiny") -- shrunk by a turret (TurretFx.Tiny): how small it is on this client, or nil
	rigs[model] = r
end

local function drop(model)
	local r = rigs[model]
	if not r then
		return
	end
	rigs[model] = nil
	for _, c in ipairs(r.Conns) do
		c:Disconnect()
	end
end

local function stopClips(r)
	for _, t in pairs(r.Tracks) do
		if t and t.IsPlaying then t:Stop(0.2) end
	end
	r.Cur = nil
	r.Mode = nil
end

-- every joint back to its rest pose (only those not already there)
local function rest(r)
	for _, j in ipairs(r.Joints) do
		if j.Moved or j.V ~= 0 or j.C ~= 0 then
			j.M.Transform = CFrame.identity
		end
		j.Moved, j.V, j.C, j.LY = false, 0, 0, nil
	end
end

-- Hop squash & stretch: resize the Body (pivot stays on its bottom).
local function squash(r, sy)
	local sx = 1 / math.sqrt(sy)
	local base = r.BodySize * (r.Tiny or 1)
	r.Body.Size = Vector3.new(base.X * sx, base.Y * sy, base.Z * sx)
	local j = r.BodyJoint
	j.M.C1 = (r.Tiny and j.C1.Rotation + j.C1.Position * r.Tiny or j.C1) + Vector3.new(0, base.Y * (1 - sy) / 2, 0)
end

local function reset(r)
	if r.R15 then
		stopClips(r)
	end
	rest(r)
	if r.Squash and r.BodyJoint and r.Squashed then
		squash(r, 1)
		r.Squashed = false
	end
	r.Active = false
	r.WakeAt, r.StopX, r.Held = nil, nil, false
end

-- Hit timing, u = 0..1 over LUNGE_TIME. Returns the body lunge (-0.15..1) and the joint swing (-0.3..1, times Chop):
-- a wind-up (arms draw back, the body rocks back a little), a fast strike that peaks at u = 0.4, a slower recovery.
local function hitCurve(u)
	if u < 0.2 then
		local k = math.sin(u / 0.2 * math.pi / 2)
		return -0.15 * k, -0.3 * k
	elseif u < 0.4 then
		local k = (u - 0.2) / 0.2
		k = 1 - (1 - k) * (1 - k)
		return -0.15 + 1.15 * k, -0.3 + 1.3 * k
	end
	local k = (u - 0.4) / 0.6
	k = 1 - k * k * (3 - 2 * k)
	return k, k
end

-- The body's walk pose: lifted y studs and turned rx, ry, rz radians (CFrame.new(0, y, 0) * CFrame.Angles(rx, ry, rz)),
-- as numbers so an update that changes nothing builds no CFrame. full = every joint (near); false = far away: a
-- walker's breathing waits.
local function bodyPose(r, j, w, tt, move, full): (number?, number, number, number)
	local s = r.S
	local kind = r.Kind
	if kind == "Walk" then
		local step = math.abs(math.sin(w)) * r.Double -- the bob comes twice a cycle: it fades when it can't be drawn
		local breathe = full and math.sin(tt * 2) * 0.03 * s or 0
		if r.Heavy then
			-- heavy stomp: drops hard on each footfall, leans into the walk
			local bob = (1 - (1 - step) ^ 2) * j.Amp * 1.6 * s * move
			return bob + breathe, -(j.Lean or 0.06) * move, 0, math.sin(w) * (j.Roll or 0.05) * move
		end
		return step * j.Amp * s * move + breathe, -(j.Lean or 0.04) * move, 0, math.sin(w) * (j.Roll or 0.09) * move
	elseif kind == "Hop" then
		local f = r.Phase -- 0..1 per hop
		local air = math.sin(f * math.pi)
		if r.Squash then
			if r.SquashOK then
				local sy = 1 + (air - 0.3) * 0.3 * move + math.sin(tt * 3) * 0.04 * (1 - move)
				squash(r, sy)
				r.Squashed = true
			elseif r.Squashed then
				squash(r, 1)
				r.Squashed = false
			end
		end
		-- a hop drawn slower than it hops goes higher instead (Boost), as the legs of a walker take bigger steps
		return air * j.Amp * s * move * r.Boost, (f - 0.5) * 0.3 * move, 0, 0
	elseif kind == "Fly" then
		return math.sin(tt * 2.2) * 0.35 * s, math.sin(tt * 1.7) * 0.06 - 0.12 * move, 0, math.sin(tt * 1.3) * 0.08
	elseif kind == "Float" then
		-- hovers 0.2..0.65 studs (x size) above its rest height: a ghost / lich / kraken floats clear of the ground
		-- and never sinks into it
		return (FLOAT_LIFT + (0.5 + 0.5 * math.sin(tt * 1.6)) * 0.45) * s, -0.12 * move, 0, math.sin(tt * 1.1) * 0.1
	elseif kind == "Slither" then
		return math.abs(math.sin(tt * 5)) * j.Amp * s, 0, math.sin(tt * 5 + 1.2) * 0.15 * (0.35 + 0.65 * move), 0
	end
	return nil, 0, 0, 0
end

local function track(r, key)
	local t = r.Tracks[key]
	if t == nil then
		t = false
		local id = r.Model:GetAttribute("Anim_" .. key)
		if id and r.Animator then
			local a = animCache[id]
			if not a then
				a = Instance.new("Animation")
				a.AnimationId = id
				animCache[id] = a
			end
			local ok, tr = pcall(function()
				return r.Animator:LoadAnimation(a)
			end)
			if ok and tr then
				t = tr
				if key == "Attack" or key == "Attack2" then
					t.Priority = Enum.AnimationPriority.Action
					t.Looped = false
				elseif key == "Idle" then
					t.Priority = Enum.AnimationPriority.Idle
				else
					t.Priority = Enum.AnimationPriority.Movement
				end
			end
		end
		r.Tracks[key] = t
	end
	return t or nil
end

-- R15 monster: pick walk / run / idle by ground speed, match the clip speed, attack on HitAt. stopped = standing from a
-- hit: the clip holds; stalled = held still by the server: a walk or run clip holds (the idle plays on).
local function animR15(r, stopped, stalled)
	local f = r.Speed / math.max(r.WalkRef, 0.1)
	local moving = r.Speed > 0.6
	local runT = track(r, "Run")
	local walkT = track(r, "Walk")
	local idleT = track(r, "Idle")
	local want
	if moving then
		want = (runT and f > RUN_AT) and runT or walkT
	else
		want = idleT or walkT
	end
	if want ~= r.Cur then
		if r.Cur then r.Cur:Stop(0.3) end
		if want then want:Play(0.3) end
		r.Cur = want
	end
	if want then
		local sp
		if want == idleT then
			sp = 1
		elseif moving then
			sp = math.clamp(want == runT and r.Speed / math.max(r.RunRef, 0.1) or f, 0.5, 2.2)
		else
			sp = 0
		end
		-- a CATACLYSM's time stop (model attribute Frozen, EnemyService:Freeze) or a hit stop holds the clip mid-step
		want:AdjustSpeed((stopped or r.Frozen or (stalled and want ~= idleT)) and 0 or sp * timeScale)
	end
	local hit = r.HitAt
	if hit and hit ~= r.LastHit then
		r.LastHit = hit
		if workspace:GetServerTimeNow() - hit < 1 then
			local alt = r.AltHit and track(r, "Attack2")
			local at = alt or track(r, "Attack")
			r.AltHit = not r.AltHit
			if at then
				at:Play(0.08)
				at:AdjustSpeed(timeScale)
			end
		end
	end
	r.Active = true
end

-- Moved more than SlipStuds + its speed x SlipSeconds since this client's stop began: the server isn't holding it.
local function slipped(r, x: number, z: number, speed: number): boolean
	local dx, dz = x - r.StopX, z - r.StopZ
	local lim = SLIP_STUDS + speed * SLIP_SECONDS
	return dx * dx + dz * dz > lim * lim
end

-- One update of a monster. t = visual clock (HitStopController), pos = its Root, now = os.clock; full = every joint
-- (false: only the joints that walk; no lunge, flinch or attack swing).
local function animate(r, t, pos, now, full)
	local dtv = r.LastT and math.clamp(t - r.LastT, 0, MAX_CATCH_UP) or 0 -- visual seconds since its last update
	r.LastT = t
	local px, pz = pos.X, pos.Z
	local g = r.G
	local speed
	if g.Speed == 0 and g.Stand and px == g.X and pz == g.Z then
		-- standing where it stood: MonsterGait.Observe would only note the sample's time and answer 0
		g.S = now
		speed = 0
	else
		speed = observe(g, now, px, pz, CFG)
	end
	r.Speed = speed
	-- standing from a hit (EnemyHitReactController): the pose holds (step and idle motion pause) and rocks back. If the
	-- server keeps it moving all the same (the clocks disagree at the edge of its immunity), the stop is this client's
	-- alone: it walks on (no sliding in a still pose). The positions and the hit come in one stream, in order, so the
	-- server's stop shows as the position standing still from the hit on.
	local stopped, flinch, stopAt, stopUntil = HitReact.Pose(r.Model, now)
	if stopped then
		r.WakeAt = stopUntil -- its walk goes on then, even between its updates
		if r.StopX == nil or stopAt ~= r.StopAt then
			r.StopAt, r.StopX, r.StopZ = stopAt, px, pz
		elseif slipped(r, px, pz, speed) then
			release(r.Model, now)
			stopped, flinch = false, 0
			r.WakeAt, r.StopX = nil, nil
		end
	elseif r.StopX or r.WakeAt then
		r.StopX = nil
		r.WakeAt = nil
	end
	if stopped then
		r.TOff += dtv
	end
	-- no new position for a while: the server holds the monster (a hit stop this client missed, a swing at a wall), so
	-- its legs hold mid-stride instead of stepping in place, and ease to rest once its speed falls (MonsterGait.Observe).
	-- MonsterGait.StallFor: StallSeconds, or StallMult x the usual time between new positions if longer.
	local movedAt = r.MovedAt
	local stalled = false
	if movedAt then
		local hold = STALL_MULT * r.Gap
		if hold < STALL_SECONDS then
			hold = STALL_SECONDS
		end
		stalled = now - movedAt > hold
	end
	r.Held = stalled
	local hold = Held.Of(r.Model)
	if r.R15 then
		if r.ClipOK and not hold then
			if r.Mode ~= "clip" then
				rest(r) -- clips drive the joints they animate; the others go back to rest
				r.Mode = "clip"
			end
			return animR15(r, stopped, stalled)
		elseif r.Mode == "clip" then
			-- at once: a fading clip would keep driving Transform and hide the procedural pose for its fade
			for _, tr in pairs(r.Tracks) do
				if tr and tr.IsPlaying then tr:Stop(0) end
			end
			r.Cur = nil
			r.Mode = nil
		end
	end
	-- hit lunge (procedural): a quick forward dip each time the server stamps HitAt
	local hit = r.HitAt
	if hit ~= r.LastHit then
		r.LastHit = hit
		if hit and workspace:GetServerTimeNow() - hit < 1 then r.LungeAt = t end
	end
	local lunge, chop = 0, 0
	if r.LungeAt then
		local u = (t - r.LungeAt) / LUNGE_TIME
		if u >= 1 then
			r.LungeAt = nil
		elseif full then
			lunge, chop = hitCurve(u)
		end
	end
	if not full then
		flinch = 0
	end
	local s = r.S
	local move = speed / r.MoveDiv -- speed is never negative (MonsterGait.Observe)
	if move > 1 then
		move = 1
	end
	-- the walk cycle moves on with the ground covered, except while the monster stands from a hit, is held still by the
	-- server (stalled), is held in a CATACLYSM's time stop or is in the air on a leap
	if not (stopped or stalled or r.Frozen or r.Leap) then
		-- MonsterGait.Step: at most StepCap of a cycle an update, the legs take bigger steps instead (Boost)
		local adv = speed * dtv / (r.StrideLen * (r.Tiny or 1)) -- (tiny legs, quick little steps)
		local cap = r.StepCap
		local boost = 1
		if adv > cap then
			boost = adv / cap
			if boost > MAX_BOOST then
				boost = MAX_BOOST
			end
			adv = cap
		end
		r.Phase = (r.Phase + adv) % 1
		local k = dtv * 6
		if k > 1 then
			k = 1
		end
		r.Boost += (boost - r.Boost) * k
		-- MonsterGait.DoubleShare: the twice-a-cycle motion (nod, bob) fades out when it can't be drawn
		local share = 2 - adv * 2 * MIN_SAMPLES
		if share > 1 then
			share = 1
		elseif share < 0 then
			share = 0
		end
		r.Double += (share - r.Double) * k
	end
	local w = r.Phase * TAU
	local tt = t + r.T0 - r.TOff
	local dtt = r.LastTT and tt - r.LastTT or 0
	r.LastTT = tt
	local amp = move * r.Boost
	r.Active = true
	for _, j in ipairs(full and r.Joints or r.GJoints) do
		local code = j.K
		if code == K_BODY then
			local y, rx, ry, rz
			if full or r.BodyGait then
				y, rx, ry, rz = bodyPose(r, j, w, tt, move, full)
			end
			local power = PowerPose and PowerPose(r.Model, s)
			if hold then power = Held.Body(hold, s, power) end
			if power or lunge ~= 0 or flinch > 0 or (chop ~= 0 and j.Chop) then
				-- a power's pose, a lunge, a flinch or an attack swing on top: written every update while it plays
				local x = y and Angles(rx, ry, rz) + Vector3.new(0, y, 0) or nil
				if power then
					x = power * (x or CFrame.identity) -- the power's pose carries the walk pose
				end
				if lunge ~= 0 then
					x = (x or CFrame.identity) * CFrame.new(0, 0, -0.35 * s * lunge)
						* CFrame.Angles(-(j.LungePitch or LUNGE_PITCH) * lunge, 0, 0)
				end
				if flinch > 0 then
					-- rocked back by a hit: shifts back and tips back (long bodies less, as with their lunge)
					local pitch = (FLINCH.Pitch or 0.16) * (j.LungePitch or LUNGE_PITCH) / LUNGE_PITCH
					x = (x or CFrame.identity) * CFrame.new(0, 0, (FLINCH.Back or 0.15) * s * flinch)
						* CFrame.Angles(pitch * flinch, 0, 0)
				end
				if chop ~= 0 and j.Chop then
					x = (x or CFrame.identity) * rot(j.CAx, j.Chop * (chop < 0 and chop * (j.ChopWind or 1) or chop))
				end
				j.M.Transform = x
				j.Moved = true
				j.LY = nil -- the plain walk pose is written again when it ends
			elseif y then
				-- written only when it moved or turned enough to see (a standing walker's breathing is tiny)
				local ly = j.LY
				if not ly or math.abs(y - ly) > SKIP_STUDS * s or math.abs(rx - j.LX) > SKIP
					or math.abs(ry - j.LR) > SKIP or math.abs(rz - j.LZ) > SKIP then
					-- = CFrame.new(0, y, 0) * CFrame.Angles(rx, ry, rz), built with one CFrame instead of three
					j.M.Transform = Angles(rx, ry, rz) + Vector3.new(0, y, 0)
					j.LY, j.LX, j.LR, j.LZ = y, rx, ry, rz
					j.Moved = true
				end
			elseif j.Moved then
				j.M.Transform = CFrame.identity
				j.Moved = false
				j.LY = nil
			end
		elseif code == K_ORBIT then
			local x = CFrame.new(0, math.sin(tt * 3 + j.Ph) * 0.3 * s, 0) * CFrame.Angles(0, (tt * j.Amp + j.Ph) % TAU, 0)
			if chop ~= 0 and j.Chop then
				x = x * rot(j.CAx, j.Chop * (chop < 0 and chop * (j.ChopWind or 1) or chop))
			end
			j.M.Transform = x
			j.Moved = true
		else
			local v = 0
			if code == K_SWING then
				v = math.sin(w + j.Ph) * j.Amp * amp
			elseif code == K_SKITTER then
				v = math.sin(w * 2 + j.Ph) * j.Amp * amp
			elseif code == K_NOD then
				v = math.sin(w * 2 + j.Ph) * j.Amp * move * r.Double + math.sin(tt * 2) * 0.04
			elseif code == K_FLAP then
				-- MonsterGait.Turn: at most a third of a beat an update (TURN_CAP)
				local turn = j.Rate * dtt
				if turn > TURN_CAP then
					turn = TURN_CAP
				elseif turn < 0 then
					turn = 0
				end
				j.W = (j.W + turn) % TAU
				v = math.sin(j.W + j.Ph) * j.Amp * j.Dir
			elseif code == K_SWAY then
				v = math.sin(tt * j.Freq + j.Ph) * j.Amp * (0.4 + 0.6 * move) * j.SwayDir
			elseif code == K_CHOMP then
				v = (0.5 - 0.5 * math.cos(tt * j.Freq + j.Ph)) * j.Amp
			elseif code == K_TWIST then
				-- the shoulders turn against the hips: left shoulder forward while the right leg is forward
				v = -math.sin(w + j.Ph) * j.Amp * amp
			elseif code == K_WIGGLE then
				v = math.sin(tt * 5 - j.Ph) * j.Amp * (0.35 + 0.65 * move)
			elseif code == K_SNAP then
				v = -math.abs(math.sin(tt * 4 + j.Ph)) * j.Amp
			end
			if hold and (code == K_SWING or code == K_SKITTER or code == 0) then v = Held.Joint(hold, j, v) end
			-- attack swing (positive X = an arm forward, a head up, a lid open). An arm held out to the side swings
			-- about Y instead (ChopAxis "Y": negative on the left arm, positive on the right = both forward)
			local c = 0
			if chop ~= 0 and j.Chop then
				c = j.Chop * (chop < 0 and chop * (j.ChopWind or 1) or chop)
			end
			if math.abs(v - j.V) > SKIP or math.abs(c - j.C) > SKIP then
				j.V, j.C = v, c
				local ax = j.Ax
				if c ~= 0 then
					if j.CAx == ax then
						v += c
					else
						j.M.Transform = rot(ax, v) * rot(j.CAx, c)
						j.Moved = true
						continue
					end
				end
				-- rot(ax, v) from the kept turns (most joints of most monsters are written here every update)
				local k = math.floor(v / TURN_STEP + 0.5)
				j.M.Transform = turns[ax][k] or newTurn(ax, k)
				j.Moved = true
			end
		end
	end
end

-- An update a monster must get this tick whatever its tier: its hit stop ended between its updates (WakeAt), or this
-- client holds it in a stop while its position arrives moved (the server didn't stop it): checked every tick, so it
-- slides a tick or two at most instead of a tier's wait (animate lets the stop go). Only called for a monster with
-- WakeAt or StopX set.
local function due(r, pos, now): boolean
	local wake = r.WakeAt
	if wake and now >= wake then
		return true
	end
	return r.StopX ~= nil and slipped(r, pos.X, pos.Z, r.Speed)
end

function EnemyAnimController:Start()
	task.spawn(function()
		local folder = workspace:WaitForChild("Enemies", 60)
		if not folder then
			return
		end
		for _, m in ipairs(folder:GetChildren()) do
			task.spawn(setup, m)
		end
		folder.ChildAdded:Connect(function(m)
			task.spawn(setup, m)
		end)
		folder.ChildRemoved:Connect(drop)
	end)

	local acc, tick = 0, 0
	local tickHz = 1 / TICK -- ticks a second, measured: under 30 fps every frame is a tick, and fewer come
	local nearList, clipList = {}, {}
	local function byDist(a, b)
		return a[2] < b[2]
	end
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < TICK then
			return
		end
		tickHz += (1 / math.max(acc, 1 / 60) - tickHz) * 0.1
		acc = 0
		tick += 1
		-- a monster in view is updated at least MinSeenHz times a second while the frame rate allows (at Studio's
		-- 15 fps, every 2.5th tick instead of every 4th: its legs keep stepping instead of jumping a pose every 0.27 s)
		local seenCap = Gait.SeenCap(tickHz, CFG)
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local camCF = cam.CFrame
		local camPos = camCF.Position
		local look = camCF.LookVector
		local cx, cy, cz = camPos.X, camPos.Y, camPos.Z
		local lx, ly, lz = look.X, look.Y, look.Z
		local vp = cam.ViewportSize
		local halfView = math.atan(math.tan(math.rad(cam.FieldOfView) / 2) * math.sqrt(1 + (vp.X / math.max(vp.Y, 1)) ^ 2))
		local cosView = math.cos(math.min(halfView + VIEW_MARGIN, math.rad(89)))
		local t = HitStop.Clock()
		local now = os.clock() -- hit stops and speed readings run on os.clock (EnemyHitReactController, MonsterGait)
		timeScale = HitStop.TimeScale()
		local near = nearList -- procedural rigs in view within RADIUS: ranked when there are more than MAX_FULL
		table.clear(near)
		local clips = clipList -- R15 rigs in view within RADIUS: only the nearest MAX_CLIPS play clips
		table.clear(clips)
		-- the tiers' update rates this tick (MonsterGait.Plan; capped by seenCap)
		local div2 = math.min(2, seenCap)
		local midDiv = math.min(MID_DIV, seenCap)
		local farDiv = math.min(FAR_DIV, seenCap)
		for model, r in pairs(rigs) do
			-- ChildRemoved drops rigs; this is only the fallback for a root taken out of a live model, checked on a
			-- slow rotation (two Parent reads per monster per frame cost ~0.4 ms in a 300 horde)
			if (tick + r.Slot) % 8 == 0 and (not model.Parent or not r.Root.Parent) then
				drop(model)
			elseif not r.Burrowed then
				local pos = r.Root.Position
				local px, pz = pos.X, pos.Z
				if px ~= r.PX or pz ~= r.PZ then
					-- a new position came: when, and how far apart they come (the stall check in animate). Legs held
					-- for want of one walk on at once (an update this tick, whatever its tier).
					if r.MovedAt then
						r.Gap += (math.min(now - r.MovedAt, 0.5) - r.Gap) * 0.2
					end
					r.PX, r.PZ, r.MovedAt = px, pz, now
					if r.Held then
						r.WakeAt = now
					end
				end
				local dx, dy, dz = px - cx, pos.Y - cy, pz - cz
				local dist = math.sqrt(dx * dx + dy * dy + dz * dz)
				local farCut = r.FarCut
				local seen = dist <= farCut and dx * lx + dy * ly + dz * lz > dist * cosView - r.Reach
				if not seen and (dist > UNSEEN_RADIUS or dist > farCut) then
					-- not drawn: too far to see its legs (rest pose, once), or out of view where its shadow can't reach
					-- the screen (its pose waits until the camera turns to it; its clips stop: only the nearest MaxClips
					-- in view play them)
					if dist > farCut then
						if r.Active then
							reset(r)
						end
					elseif r.Mode == "clip" then
						reset(r)
					end
				elseif seen and dist <= RADIUS then
					local e = r.Entry -- one entry per rig, reused every tick
					if not e then
						e = { r }
						r.Entry = e
					end
					e[2] = dist
					e[3] = pos
					if r.R15 then
						clips[#clips + 1] = e
					else
						near[#near + 1] = e
					end
				else
					-- in view past RADIUS: it still walks (legs only); out of view within UnseenRadius: legs only and
					-- seldom (MonsterGait.Plan). (tick + Slot) % div < 1 is MonsterGait.OnTick.
					r.SquashOK = false
					r.ClipOK = false
					if (tick + r.Slot) % (seen and farDiv or UNSEEN_DIV) < 1
						or ((r.WakeAt or r.StopX) and due(r, pos, now)) then
						animate(r, t, pos, now, r.Heavy)
					end
				end
			end
		end
		if #near > MAX_FULL then
			table.sort(near, byDist)
		end
		for i, e in ipairs(near) do
			local r, dist = e[1], e[2]
			r.SquashOK = i <= MAX_SQUASH and dist <= NEAR
			local div = (i <= MAX_FULL and dist <= NEAR) and 1 or (i <= MAX_FULL * 3 and div2 or midDiv)
			if (tick + r.Slot) % div < 1 or ((r.WakeAt or r.StopX) and due(r, e[3], now)) then
				animate(r, t, e[3], now, true)
			end
		end
		if #clips > MAX_CLIPS then
			table.sort(clips, byDist)
		end
		for i, e in ipairs(clips) do
			local r, dist = e[1], e[2]
			r.ClipOK = i <= MAX_CLIPS
			r.SquashOK = false
			local k = i - MAX_CLIPS -- rank among the clip rigs drawn with joints
			local div = r.ClipOK and 1 or ((k <= MAX_FULL and dist <= NEAR) and 1 or (k <= MAX_FULL * 3 and div2 or midDiv))
			if (tick + r.Slot) % div < 1 or ((r.WakeAt or r.StopX) and due(r, e[3], now)) then
				animate(r, t, e[3], now, true)
			end
		end
	end)
end

return EnemyAnimController
