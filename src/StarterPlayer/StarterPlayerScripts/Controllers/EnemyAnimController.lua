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
-- Walk speed comes from comparing Root positions between updates. Only enemies within RADIUS of the
-- camera are animated (30 Hz within NEAR, 15 Hz beyond); joints snap back to rest when out of range.
-- Monster-kit enemies with model attribute Clips (EnemyModels buildKit) play real animation clips instead:
-- Anim_Walk / Anim_Run / Anim_Idle on an Animator, the walk sped up or slowed to match how fast the monster
-- moves (WalkRef / RunRef studs/s = speed 1 of the walk / run clip), and Anim_Attack / Anim_Attack2 each time the server stamps HitAt. Only the
-- MAX_CLIPS nearest play clips; the others use the procedural joints like every other enemy.
-- Every enemy lunges forward on its body joint when it lands a hit (HitAt): a short wind-up, a fast strike and a slower
-- recovery (hitCurve); arms (Shoulder joints) and any joint with a Chop attribute swing with it.
-- A monster stopped by a hit (EnemyHitReactController.Pose, Data.HitReact) holds its pose: its step, speed and idle
-- motion pause, and its body rocks back a little (Flinch), then settles by the end of the stop. One with NoStop (a
-- Tank, a charge, a leap, a burrow) is never stopped.
-- Monster powers pose the whole body on top of all this (MonsterFxController.BodyPose, 2026-12-18): a boss rearing up
-- and slamming down, a charger rearing back and dashing low, a leaper nose up then nose down, a bomber shivering on
-- its fuse, a summoned minion rising out of the ground, a split copy hopping out, an enraged boss roaring.
local RunService = game:GetService("RunService")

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

-- Monster power poses (MonsterFxController.BodyPose); nothing when the controller is missing
local PowerPose
do
	local mod = script.Parent:FindFirstChild("MonsterFxController")
	local ok, m = pcall(function()
		return mod and require(mod)
	end)
	PowerPose = (ok and type(m) == "table" and type(m.BodyPose) == "function") and m.BodyPose or nil
end

local RADIUS = 150
-- Budget (2026-12-15 perf pass): every animated joint makes the physics step re-place the parts it carries, so a
-- 250 horde spent ~6 ms a frame there. Clips play on the MAX_CLIPS nearest kit monsters; procedural rigs (and kit
-- monsters past MAX_CLIPS) update every tick for the nearest MAX_FULL, every 2nd tick for the next 2 x MAX_FULL
-- (or past NEAR), every 4th for the rest.
local MAX_CLIPS = 36          -- R15 monsters playing clips at once (nearest first)
local MAX_FULL = 32           -- procedural rigs animated every tick (nearest first)
local MAX_SQUASH = 16         -- hop rigs that squash and stretch (resizing the Body rebuilds its geometry)
local RUN_AT = 1.35           -- switch walk -> run clip above this many times WalkRef
local LUNGE_TIME = 0.4        -- seconds of the hit: wind-up, strike (peaks at 0.16 s), recovery
local LUNGE_PITCH = 0.32      -- radians forward at the peak
local FLOAT_LIFT = 0.2        -- studs (x size) a Float rig always hovers above its rest height
local ATTACK_ARM = 1.9        -- radians the arms swing forward at the peak of a hit (joint attribute Chop overrides)
local animCache = {}          -- asset id -> Animation
local NEAR = 70
local TICK = 1 / 30
-- (perf 2026-12-17) monsters the camera can't see (outside its view by VIEW_MARGIN degrees, allowing for their size)
-- rank after every one it can see and update every UNSEEN_DIV-th tick; turning the camera catches them up within
-- 0.27 s (their pending time is played in one step, so they never fall behind)
local UNSEEN_DIV = 8
local VIEW_MARGIN = math.rad(15)
local VIEW_REACH = 4 -- studs of reach per unit of a rig's S (its half width), so a big body poking into view counts
local TAU = math.pi * 2

local EnemyAnimController = {}

local rigs = {} -- model -> rig
local slots = 0

local function setup(model)
	if not model:IsA("Model") or rigs[model] then
		return
	end
	local root = model:WaitForChild("Root", 5)
	local body = model:WaitForChild("Body", 5)
	if not root or not body or not model.Parent then
		return
	end
	slots += 1
	local r = {
		Model = model,
		Root = root,
		Body = body,
		Kind = model:GetAttribute("Rig") or "Walk",
		Heavy = model:GetAttribute("Heavy") == true,
		Squash = model:GetAttribute("Squash") == true,
		S = model:GetAttribute("Scale") or root.Size.X / 2,
		Stride = model:GetAttribute("Stride") or 5,
		Phase = math.random(),
		T0 = math.random() * 10,
		TOff = 0, -- seconds of idle motion paused while stopped by hits
		Slot = slots % 24, -- spreads reduced-rate rigs evenly over 2, 3, 4 or 8 ticks
		Last = root.Position,
		Speed = 0,
		Pending = 0,
		Active = false,
		Joints = {},
	}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("Motor6D") and d:GetAttribute("Anim") then
			local j = {
				M = d,
				C0 = d.C0,
				C1 = d.C1,
				Anim = d:GetAttribute("Anim"),
				Amp = d:GetAttribute("Amp") or 0.5,
				Ph = d:GetAttribute("Ph") or 0,
				Dir = d:GetAttribute("Dir") or 1,
				Freq = d:GetAttribute("Freq"),
				Axis = d:GetAttribute("Axis"),
				Roll = d:GetAttribute("Roll"),
				Lean = d:GetAttribute("Lean"),
				LungePitch = d:GetAttribute("LungePitch"),
				-- swing about X on a hit (attack): arms chop forward unless the kit says otherwise
				Chop = d:GetAttribute("Chop") or (d.Name:find("Shoulder") and ATTACK_ARM or nil),
				ChopAxis = d:GetAttribute("ChopAxis"), -- "Y" / "Z": swing sideways instead (arms held out to the sides)
				-- share of the wind-up the joint does (default 1; 0 = none: a tentacle lying on the ground can't
				-- draw back into it)
				ChopWind = d:GetAttribute("ChopWind"),
			}
			table.insert(r.Joints, j)
			if j.Anim == "Body" then
				r.BodyJoint = j
			end
		end
	end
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
	rigs[model] = r
end

local function stopClips(r)
	for _, t in pairs(r.Tracks) do
		if t and t.IsPlaying then t:Stop(0.2) end
	end
	r.Cur = nil
	r.Mode = nil
end

local function reset(r)
	if r.R15 then
		stopClips(r)
	end
	for _, j in ipairs(r.Joints) do
		j.M.Transform = CFrame.identity
	end
	if r.Squash and r.BodyJoint then
		r.Body.Size = r.BodySize
		r.BodyJoint.M.C1 = r.BodyJoint.C1
		r.Squashed = false
	end
	r.Active = false
end

-- Hop squash & stretch: resize the Body (pivot stays on its bottom).
local function squash(r, sy)
	local sx = 1 / math.sqrt(sy)
	local base = r.BodySize
	r.Body.Size = Vector3.new(base.X * sx, base.Y * sy, base.Z * sx)
	local j = r.BodyJoint
	j.M.C1 = j.C1 + Vector3.new(0, base.Y * (1 - sy) / 2, 0)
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

local function bodyPose(r, j, w, tt, move)
	local s = r.S
	local kind = r.Kind
	if kind == "Walk" then
		local step = math.abs(math.sin(w))
		local breathe = math.sin(tt * 2) * 0.03 * s
		if r.Heavy then
			-- heavy stomp: drops hard on each footfall, leans into the walk
			local bob = (1 - (1 - step) ^ 2) * j.Amp * 1.6 * s * move
			return CFrame.new(0, bob + breathe, 0)
				* CFrame.Angles(-(j.Lean or 0.06) * move, 0, math.sin(w) * (j.Roll or 0.05) * move)
		end
		return CFrame.new(0, step * j.Amp * s * move + breathe, 0)
			* CFrame.Angles(-(j.Lean or 0.04) * move, 0, math.sin(w) * (j.Roll or 0.09) * move)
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
		local pitch = (f - 0.5) * 0.3 * move
		return CFrame.new(0, air * j.Amp * s * move, 0) * CFrame.Angles(pitch, 0, 0)
	elseif kind == "Fly" then
		return CFrame.new(0, math.sin(tt * 2.2) * 0.35 * s, 0)
			* CFrame.Angles(math.sin(tt * 1.7) * 0.06 - 0.12 * move, 0, math.sin(tt * 1.3) * 0.08)
	elseif kind == "Float" then
		-- hovers 0.2..0.65 studs (x size) above its rest height: a ghost / lich / kraken floats clear of the ground
		-- and never sinks into it
		return CFrame.new(0, (FLOAT_LIFT + (0.5 + 0.5 * math.sin(tt * 1.6)) * 0.45) * s, 0)
			* CFrame.Angles(-0.12 * move, 0, math.sin(tt * 1.1) * 0.1)
	elseif kind == "Slither" then
		return CFrame.new(0, math.abs(math.sin(tt * 5)) * j.Amp * s, 0)
			* CFrame.Angles(0, math.sin(tt * 5 + 1.2) * 0.15 * (0.35 + 0.65 * move), 0)
	end
	return nil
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
-- hit: the clip holds.
local function animR15(r, stopped)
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
		want:AdjustSpeed((stopped or r.Model:GetAttribute("Frozen")) and 0 or sp * timeScale)
	end
	local hit = r.Model:GetAttribute("HitAt")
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

local function animate(r, dt, t, pos, now)
	local delta = pos - r.Last
	r.Last = pos
	local hs = Vector3.new(delta.X, 0, delta.Z).Magnitude / math.max(dt, 1e-3)
	if hs > 80 then
		hs = 0 -- teleported (spawn / pivot), not walking
	end
	-- standing from a hit (EnemyHitReactController): the pose holds (speed, step and idle motion pause) and rocks back
	local stopped, flinch = HitReact.Pose(r.Model, now)
	if stopped then
		r.TOff += dt
	else
		r.Speed += (hs - r.Speed) * math.min(1, dt * 8)
	end
	if r.R15 then
		if r.ClipOK then
			if r.Mode ~= "clip" then
				for _, j in ipairs(r.Joints) do
					j.M.Transform = CFrame.identity -- clips drive the joints they animate; the others go back to rest
				end
				r.Mode = "clip"
			end
			return animR15(r, stopped)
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
	local hit = r.Model:GetAttribute("HitAt")
	if hit ~= r.LastHit then
		r.LastHit = hit
		if hit and workspace:GetServerTimeNow() - hit < 1 then r.LungeAt = t end
	end
	local lunge, chop = 0, 0
	if r.LungeAt then
		local u = (t - r.LungeAt) / LUNGE_TIME
		if u >= 1 then r.LungeAt = nil else lunge, chop = hitCurve(u) end
	end
	local s = r.S
	local move = math.clamp(r.Speed / (2.5 * math.max(s, 0.6)), 0, 1)
	local stride = r.Stride * math.max(s, 0.5) ^ 0.75
	r.Phase = (r.Phase + r.Speed * dt * ((stopped or r.Model:GetAttribute("Frozen")) and 0 or timeScale) / stride) % 1
	local w = r.Phase * TAU
	local tt = t + r.T0 - r.TOff
	r.Active = true
	for _, j in ipairs(r.Joints) do
		local a = j.Anim
		local x
		if a == "Swing" then
			x = CFrame.Angles(math.sin(w + j.Ph) * j.Amp * move, 0, 0)
		elseif a == "Skitter" then
			x = CFrame.Angles(0, math.sin(w * 2 + j.Ph) * j.Amp * move, 0)
		elseif a == "Nod" then
			x = CFrame.Angles(math.sin(w * 2 + j.Ph) * j.Amp * move + math.sin(tt * 2) * 0.04, 0, 0)
		elseif a == "Flap" then
			x = CFrame.Angles(0, 0, math.sin(tt * (j.Freq or 6) + j.Ph) * j.Amp * j.Dir)
		elseif a == "Sway" then
			local v = math.sin(tt * (j.Freq or 3) + j.Ph) * j.Amp * (0.4 + 0.6 * move)
			if j.Axis == "X" then
				x = CFrame.Angles(v, 0, 0)
			elseif j.Axis == "Z" then
				x = CFrame.Angles(0, 0, v * j.Dir)
			else
				x = CFrame.Angles(0, v, 0)
			end
		elseif a == "Chomp" then
			x = CFrame.Angles((0.5 - 0.5 * math.cos(tt * (j.Freq or 5) + j.Ph)) * j.Amp, 0, 0)
		elseif a == "Twist" then
			-- the shoulders turn against the hips: left shoulder forward while the right leg is forward
			x = CFrame.Angles(0, -math.sin(w + j.Ph) * j.Amp * move, 0)
		elseif a == "Orbit" then
			x = CFrame.new(0, math.sin(tt * 3 + j.Ph) * 0.3 * s, 0) * CFrame.Angles(0, (tt * j.Amp + j.Ph) % TAU, 0)
		elseif a == "Wiggle" then
			x = CFrame.Angles(0, math.sin(tt * 5 - j.Ph) * j.Amp * (0.35 + 0.65 * move), 0)
		elseif a == "Snap" then
			x = CFrame.Angles(-math.abs(math.sin(tt * 4 + j.Ph)) * j.Amp, 0, 0)
		elseif a == "Body" then
			x = bodyPose(r, j, w, tt, move)
			local power = PowerPose and PowerPose(r.Model, s)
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
		end
		if chop ~= 0 and j.Chop then
			-- attack swing (positive X = an arm forward, a head up, a lid open). An arm held out to the side
			-- swings about Y instead (ChopAxis "Y": negative on the left arm, positive on the right = both forward)
			local c = j.Chop * (chop < 0 and chop * (j.ChopWind or 1) or chop)
			local turn = j.ChopAxis == "Y" and CFrame.Angles(0, c, 0)
				or j.ChopAxis == "Z" and CFrame.Angles(0, 0, c)
				or CFrame.Angles(c, 0, 0)
			x = (x or CFrame.identity) * turn
		end
		if x then
			j.M.Transform = x
			j.Moved = true
		elseif j.Moved then
			j.M.Transform = CFrame.identity
			j.Moved = false
		end
	end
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
		folder.ChildRemoved:Connect(function(m)
			rigs[m] = nil
		end)
	end)

	local acc, tick = 0, 0
	local clipList, procList = {}, {}
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < TICK then
			return
		end
		local step = math.min(acc, 0.25)
		acc = 0
		tick += 1
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local camPos = cam.CFrame.Position
		local look = cam.CFrame.LookVector
		local vp = cam.ViewportSize
		local halfView = math.atan(math.tan(math.rad(cam.FieldOfView) / 2) * math.sqrt(1 + (vp.X / math.max(vp.Y, 1)) ^ 2))
		local cosView = math.cos(math.min(halfView + VIEW_MARGIN, math.rad(89)))
		local t = HitStop.Clock()
		local now = os.clock() -- hit stops run on os.clock (EnemyHitReactController)
		timeScale = HitStop.TimeScale()
		local clips = clipList -- R15 monsters in range: only the nearest MAX_CLIPS play clips (reused each tick)
		table.clear(clips)
		local procs = procList -- procedural rigs in range: the nearest MAX_FULL every tick, the rest share ticks
		table.clear(procs)
		for model, r in pairs(rigs) do
			-- ChildRemoved drops rigs; this is only the fallback for a root taken out of a live model, checked on a
			-- slow rotation (two Parent reads per monster per frame cost ~0.4 ms in a 300 horde)
			if (tick + r.Slot) % 8 == 0 and (not model.Parent or not r.Root.Parent) then
				rigs[model] = nil
			else
				local pos = r.Root.Position
				local dist = (pos - camPos).Magnitude
				if dist > RADIUS then
					if r.Active then
						reset(r)
					end
					r.Last = pos
					r.Pending = 0
				else
					local seen = (pos - camPos):Dot(look) > dist * cosView - (r.S or 2) * VIEW_REACH - 6
					local e = r.Entry -- one entry per rig, reused every tick
					if not e then
						e = { r }
						r.Entry = e
					end
					e[2] = seen and dist or dist + 10000 -- unseen ones after every seen one
					e[3] = pos
					e[4] = seen
					local list = r.R15 and clips or procs
					list[#list + 1] = e
				end
			end
		end
		if #procs > MAX_FULL then
			table.sort(procs, function(a, b) return a[2] < b[2] end)
		end
		for i, c in ipairs(procs) do
			local r = c[1]
			r.SquashOK = i <= MAX_SQUASH and c[2] <= NEAR
			local div = not c[4] and UNSEEN_DIV or (i > MAX_FULL * 3 and 4 or ((i > MAX_FULL or c[2] > NEAR) and 2 or 1))
			if div > 1 and (tick + r.Slot) % div ~= 0 then
				r.Pending += step -- reduced rate: farther away, past the nearest MAX_FULL or out of view
			else
				animate(r, step + r.Pending, t, c[3], now)
				r.Pending = 0
			end
		end
		if #clips > MAX_CLIPS then
			table.sort(clips, function(a, b) return a[2] < b[2] end)
		end
		for i, c in ipairs(clips) do
			local r = c[1]
			r.ClipOK = i <= MAX_CLIPS
			local div = not c[4] and UNSEEN_DIV or r.ClipOK and 1 or (i > MAX_CLIPS + MAX_FULL * 2 and 4 or ((i > MAX_CLIPS + MAX_FULL or c[2] > NEAR) and 2 or 1))
			if div > 1 and (tick + r.Slot) % div ~= 0 then
				r.Pending += step
			else
				animate(r, step + r.Pending, t, c[3], now)
				r.Pending = 0
			end
		end
	end)
end

return EnemyAnimController
