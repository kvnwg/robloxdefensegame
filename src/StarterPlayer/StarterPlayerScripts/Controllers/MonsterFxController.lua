-- MonsterFxController: what players see and hear when monsters use their powers (user request 2026-12-18, "also i
-- need more monster variance, playing against the same monsters for 100 rounds is so boring"; plan and contract in
-- docs/design-review/monster-variety/, tuning in Data.MonsterFx, what the powers do in Data.MonsterPowers).
-- The client sends nothing. Two inputs:
--  * model attributes on workspace.Enemies.* (times are workspace:GetServerTimeNow()), read once a frame for the
--    monsters whose attributes changed:
--      SlamAt, SlamPos, SlamRadius, SlamSeconds  a red circle on the ground fills to its edge as the boss rears up,
--          its edge flashes white at the end, then the boss slams forward (the landing is the Slam event)
--      ChargeAt, ChargeWindup, ChargeDash, ChargeDir  it rears back and revs with a red glint at its head, a growl and
--          a red light on its face (a boss, or a charge aimed near you, also lays a red lane on the ground); then it
--          dashes low, dust streaming off its feet and a pale streak behind it
--      LeapAt, LeapSeconds  take-off dust and a whoosh; nose up in the air, nose down to land, a squash on landing
--      FuseAt, FuseSeconds  a spark spits at its top and blinks red / white faster and faster with a beep each time, a
--          red circle on the ground shows the blast, it shivers and crouches
--      Burrowed  it is hidden; a mound of dirt pushes along the ground over it, leaving small mounds that sink back,
--          clods kicked up and a low rumble
--      Ward  a see-through bubble round it (the nearest Ward.Bubble.MaxShown), more solid the fuller the shield; a hit
--          flashes it white, at 0 it swells and shatters into shards
--      Enraged  a red ring bursts out, steam, a roar and a shake; then a pulsing red glow, steam rising and a red light
--      Elite  a ring of light on the ground under it and a soft glow, a badge with the kind's icon over its health bar,
--          a gold edge on that bar; Swift: a streak at its feet; Regenerating: "+" signs rise while it heals
--      Born  a summoned minion rises out of the ground; a split copy hops out spinning once
--      (Tank monsters: a dust puff under each heavy step; big ones shake the ground a little near you)
--  * Remotes.MonsterFx batches, one-off moments: MonsterFx.Bursts (heals, wards, blasts, splits, summons, slams,
--    impacts, landings, eruptions) and MonsterFx.Shots (projectiles).
-- Body poses (rearing, leaning, rising, hopping) go through EnemyAnimController's Body joint: it asks
-- BodyPose(model, scale) for the monsters it animates.
-- Budgets: marks that stay on monsters (bubbles, rings, badges, lights, trails) go to the nearest within
-- Data.MonsterPowers.ShowRadius, re-picked every Elite.Refresh seconds; one-off bursts are capped a frame (Kit.Burst);
-- Settings > Performance (player attribute LowFx) lowers every budget.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Enemies = require(RS.Shared.Data.Enemies)
local Elites = require(RS.Shared.Data.Elites)
local WaveMath = require(RS.Shared.Util.WaveMath)
local Kit = require(script.Parent.MonsterFx.Kit)
local Shots = require(script.Parent.MonsterFx.Shots)
local Bursts = require(script.Parent.MonsterFx.Bursts)
local UIKit = require(script.Parent.UIKit)

local MonsterFxController = {}

local Cfg = Kit.Cfg
local Powers = Kit.Powers
local SHOW = Powers.ShowRadius or 160
local WHITE = Kit.WHITE
local UP = Vector3.new(0, 1, 0)
local player = Players.LocalPlayer

local recs = {} -- [model] = rec
local dirty = {} -- [rec] = true: its attributes changed, read next frame
local dirtyList = {}
local slams, charges, fuses, burrows, wards, elites, rages, tanks = {}, {}, {}, {}, {}, {}, {}, {}
local poses = {} -- [model] = rec while a body pose plays (BodyPose)

local WATCH = {}
for _, n in ipairs({
	"SlamAt", "SlamPos", "SlamRadius", "SlamSeconds", "ChargeAt", "ChargeWindup", "ChargeDash", "ChargeDir",
	"LeapAt", "LeapSeconds", "FuseAt", "FuseSeconds", "Burrowed", "Ward", "Enraged", "Elite", "Born", "Dead",
}) do
	WATCH[n] = true
end

local function serverNow(): number
	return workspace:GetServerTimeNow()
end

---------------------------------------------------------------- lights (a few PointLights at most)
local lightsUsed = 0
local function takeLight(): boolean
	local b = Cfg.Budget
	if lightsUsed >= (Kit.Low() and b.LowLights or b.Lights) then
		return false
	end
	lightsUsed += 1
	return true
end
local function newLight(parent: Instance, color: Color3, range: number, brightness: number)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Shadows = false
	l.Parent = parent
	return l
end
local function dropLight(l)
	if l then
		l:Destroy()
		lightsUsed = math.max(0, lightsUsed - 1)
	end
end

---------------------------------------------------------------- monster records
local function init(rec): boolean
	local m = rec.Model
	local root = m.PrimaryPart or m:FindFirstChild("Root")
	if not root or not root:IsA("BasePart") then
		return false
	end
	rec.Root = root
	rec.Id = m:GetAttribute("EnemyId") or m.Name
	rec.Def = Enemies.ById[rec.Id]
	rec.Boss = m:GetAttribute("IsBoss") == true
	rec.S = tonumber(m:GetAttribute("Scale")) or root.Size.X / 2
	rec.H = tonumber(m:GetAttribute("RootHeight")) or root.Size.Y
	rec.Radius = tonumber(m:GetAttribute("Radius")) or rec.S * 1.2
	rec.Flying = rec.Def ~= nil and rec.Def.Flying == true
	local bar = root:FindFirstChild("HealthBar")
	rec.Bar = (bar and bar:IsA("BillboardGui")) and bar or nil
	rec.BarY = rec.Bar and rec.Bar.StudsOffsetWorldSpace.Y or (rec.H * 2 + 1.2)
	rec.Top = math.max(rec.BarY - (rec.Boss and 2 or 1.2), 0.5) -- the top of the monster above its root
	if rec.Def and not rec.Boss and WaveMath.Abilities(rec.Def).Tank then
		tanks[rec] = true
		rec.Last = root.Position
		rec.Walked = 0
	end
	rec.Ready = true
	return true
end

-- The centre and half size of the monster (for bubbles): ground monsters stand on their feet RootHeight under the root.
local function body(rec): (Vector3, number)
	local p = rec.Root.Position
	if rec.Flying then
		return p, math.max(rec.Radius, rec.Top)
	end
	return p + Vector3.new(0, (rec.Top - rec.H) / 2, 0), math.max(rec.Radius, (rec.Top + rec.H) / 2)
end

local function feet(rec): Vector3
	local p = rec.Root.Position
	if rec.Flying then
		local y = Kit.GroundY(p.X, p.Z, p.Y)
		return Vector3.new(p.X, y or (p.Y - rec.H), p.Z)
	end
	return p - Vector3.new(0, rec.H, 0)
end

local function head(rec)
	if rec.Head == nil then
		local h = rec.Model:FindFirstChild("Head", true)
		rec.Head = (h and h:IsA("BasePart")) and h or false
	end
	return rec.Head or nil
end

local function bodyJoint(rec)
	if rec.Joint == nil then
		rec.Joint = false
		for _, d in ipairs(rec.Model:GetDescendants()) do
			if d:IsA("Motor6D") and d:GetAttribute("Anim") == "Body" then
				rec.Joint = d
				break
			end
		end
	end
	return rec.Joint or nil
end

---------------------------------------------------------------- body poses (EnemyAnimController asks BodyPose)
local function smooth(k: number): number
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end

local function slamPose(rec, now: number, s: number): CFrame?
	local P = Cfg.Slam.Pose
	local sl = rec.Slam
	if sl then
		local u = (now - sl.At) / sl.Seconds
		if u < 0 then
			return nil
		end
		if u < P.Up then
			local k = u / P.Up
			k = 1 - (1 - k) * (1 - k)
			local tremble = k > 0.85 and math.sin(now * 46) * 0.014 or 0
			return CFrame.new(0, P.Lift * s * k, P.Shift * s * k) * CFrame.Angles(P.Back * k + tremble, 0, 0)
		end
		local k = math.min((u - P.Up) / (1 - P.Up), 1)
		k = k * k * k -- faster and faster, landing as the slam lands
		local y = P.Lift * s + (-P.Drop * s - P.Lift * s) * k
		return CFrame.new(0, y, P.Shift * s * (1 - k)) * CFrame.Angles(P.Back + (-P.Forward - P.Back) * k, 0, 0)
	end
	if rec.SlamEnd and rec.SlamLast then
		-- back to its normal stance from wherever the slam left it (struck forward, or reared up when cut short)
		local t = now - rec.SlamEnd
		if t >= 0 and t < P.Recover then
			return rec.SlamLast:Lerp(CFrame.identity, smooth(t / P.Recover))
		end
	end
	return nil
end

local function chargePose(rec, now: number, s: number): CFrame?
	local P = Cfg.Charge.Pose
	local ch = rec.Charge
	if ch then
		local t = now - ch.At
		if t < 0 then
			return nil
		end
		if t < ch.Windup then
			local u = t / ch.Windup
			local k = math.min(u / 0.35, 1)
			k = 1 - (1 - k) * (1 - k) -- rears back over the first third
			local snap = u > 1 - P.Snap and (u - (1 - P.Snap)) / P.Snap or 0 -- then snaps forward into the dash
			local rev = math.abs(math.sin(now * 24)) * P.Paw * s * math.min(u * 3, 1) * (1 - snap)
			return CFrame.new(0, rev - P.Low * s * snap, P.Back * s * k * (1 - snap))
				* CFrame.Angles(P.Rear * k * (1 - snap) - P.Lean * snap, 0, 0)
		end
		local bob = math.abs(math.sin(now * 26)) * 0.05 * s
		return CFrame.new(0, -P.Low * s + bob, 0) * CFrame.Angles(-P.Lean, 0, 0)
	end
	if rec.ChargeEnd and rec.ChargeLast then
		local k = (now - rec.ChargeEnd) / P.Recover
		if k >= 0 and k < 1 then
			return rec.ChargeLast:Lerp(CFrame.identity, 1 - (1 - k) * (1 - k))
		end
	end
	return nil
end

local function leapPose(rec, now: number, s: number): CFrame?
	local P = Cfg.Leap.Pose
	local l = rec.Leap
	if l then
		local t = now - l.At
		local u = math.clamp(t / l.Seconds, 0, 1)
		local blend = math.clamp(t / 0.08, 0, 1)
		return CFrame.Angles((P.Up + (-P.Down - P.Up) * smooth(u)) * blend, 0, 0)
	end
	if rec.LandAt then
		local t = now - rec.LandAt
		if t >= 0 and t < P.SquashSeconds then
			local k = math.sin(t / P.SquashSeconds * math.pi)
			return CFrame.new(0, -P.Squash * s * k, 0) * CFrame.Angles(-0.12 * k, 0, 0)
		end
	end
	return nil
end

local function fusePose(rec, now: number, s: number): CFrame?
	local f = rec.Fuse
	if not f then
		return nil
	end
	local P = Cfg.Fuse.Pose
	local u = math.clamp((now - f.At) / f.Seconds, 0, 1)
	local amp = P.Shake * s * (0.35 + 0.65 * u)
	return CFrame.new(math.sin(now * 53 + f.Seed) * amp, -P.Crouch * s * smooth(u * 1.5), math.sin(now * 41 + f.Seed * 2) * amp * 0.6)
		* CFrame.Angles(0, 0, math.sin(now * 37) * 0.05 * u)
end

local function bornPose(rec, now: number, s: number): CFrame?
	local B = Cfg.Born
	local t = now - rec.BornAt
	if rec.BornKind == "Wait" then
		return CFrame.new(0, -B.Rise.Depth * (rec.H or 1) * 2, 0)
	end
	if rec.BornKind == "Hop" then
		local u = t / B.Hop.Seconds
		if u < 0 or u >= 1 then
			return nil
		end
		local y = B.Hop.Height * s * 4 * u * (1 - u)
		if u > 0.85 then
			y -= B.Hop.Squash * s * math.sin((u - 0.85) / 0.15 * math.pi)
		end
		local yaw = math.pi * 2 * (1 - (1 - u) ^ 2.2)
		return CFrame.new(0, y, 0) * CFrame.Angles(0, yaw, 0)
	end
	local u = t / B.Rise.Seconds
	if u < 0 or u >= 1 then
		return nil
	end
	local depth = B.Rise.Depth * (rec.H or 1) * 2
	return CFrame.new(0, -depth * (1 - Kit.BackOut(u)), 0) * CFrame.Angles(0, 0, math.sin(u * math.pi * 3) * 0.14 * (1 - u))
end

local function ragePose(rec, now: number): CFrame?
	local R = Cfg.Enrage.Roar
	local t = now - rec.RageAt
	if t < 0 or t >= R.Seconds then
		return nil
	end
	local k = math.sin(t / R.Seconds * math.pi)
	return CFrame.Angles(R.Back * k + math.sin(now * 50) * 0.02 * k, 0, 0)
end

-- For EnemyAnimController (its Body joint): this monster's power pose as a CFrame in the joint's frame, or nil.
-- s = the monster's scale. Front is -Z; a positive X angle tips the body back. Poses that play together compose.
function MonsterFxController.BodyPose(model: Instance, s: number?): CFrame?
	local rec = poses[model]
	if not rec then
		return nil
	end
	local now = serverNow()
	s = s or rec.S or 1
	local cf = nil
	local function add(x: CFrame?)
		if x then
			cf = cf and cf * x or x
		end
	end
	if rec.Slam or rec.SlamEnd then
		add(slamPose(rec, now, s))
	end
	if rec.Charge or rec.ChargeEnd then
		add(chargePose(rec, now, s))
	end
	if rec.Leap or rec.LandAt then
		add(leapPose(rec, now, s))
	end
	if rec.Fuse then
		add(fusePose(rec, now, s))
	end
	if rec.BornAt then
		add(bornPose(rec, now, s))
	end
	if rec.RageAt then
		add(ragePose(rec, now))
	end
	return cf
end

-- Is any pose still playing? (clears the finished ones)
local function posing(rec, now: number): boolean
	local any = rec.Slam ~= nil or rec.Charge ~= nil or rec.Leap ~= nil or rec.Fuse ~= nil
	local function still(field: string, seconds: number)
		local at = rec[field]
		if at then
			if now < at + seconds then
				any = true
			else
				rec[field] = nil
			end
		end
	end
	still("SlamEnd", Cfg.Slam.Pose.Recover)
	still("ChargeEnd", Cfg.Charge.Pose.Recover)
	still("LandAt", Cfg.Leap.Pose.SquashSeconds)
	still("RageAt", Cfg.Enrage.Roar.Seconds)
	if rec.BornKind == "Wait" and rec.BornAt then
		any = true
	else
		still("BornAt", rec.BornKind == "Hop" and Cfg.Born.Hop.Seconds or Cfg.Born.Rise.Seconds)
	end
	return any
end

local function pose(rec)
	poses[rec.Model] = rec
end

---------------------------------------------------------------- Slam (telegraph)
local function endSlam(rec, replaced: boolean?)
	local sl = rec.Slam
	if not sl then
		return
	end
	for _, k in ipairs({ "Under", "Fill", "Rim", "Edge" }) do
		Kit.FreeRing(sl[k])
	end
	local now = serverNow()
	rec.SlamLast = (not replaced) and rec.S and slamPose(rec, now, rec.S) or nil
	rec.SlamEnd = rec.SlamLast and now or nil
	rec.Slam = nil
	slams[rec] = nil
end

local function startSlam(rec, at: number): boolean
	local m = rec.Model
	local pos = m:GetAttribute("SlamPos")
	local r = tonumber(m:GetAttribute("SlamRadius"))
	local sec = tonumber(m:GetAttribute("SlamSeconds"))
	if typeof(pos) ~= "Vector3" or not r or not sec or sec <= 0 then
		return false -- the rest hasn't arrived yet
	end
	endSlam(rec, true)
	local c = Cfg.Slam
	local sl = { At = at, Pos = pos, R = r, Seconds = sec }
	if Kit.Near(pos, (Cfg.EventRadius or 200) + r) then
		sl.Under, sl.Fill, sl.Rim, sl.Edge = Kit.Ring(), Kit.Ring(), Kit.Ring(), Kit.Ring()
		if sl.Under then
			sl.Under.Color3 = c.Under
			sl.Under.CFrame = Kit.Flat(pos, pos.Y + 0.2)
		end
		if sl.Fill then
			sl.Fill.Color3 = c.Fill
			sl.Fill.CFrame = Kit.Flat(pos, pos.Y + 0.24)
		end
		if sl.Rim then
			sl.Rim.Color3 = c.Rim
			sl.Rim.CFrame = Kit.Flat(pos, pos.Y + 0.28)
		end
		if sl.Edge then
			sl.Edge.Color3 = c.Edge
			sl.Edge.CFrame = Kit.Flat(pos, pos.Y + 0.3)
		end
		-- the riser's hard stop lands with the slam
		local left = math.max(0.3, sec - (serverNow() - at))
		Kit.Sound(c.Rise, pos, { Speed = math.clamp((c.RiseLength or 4) / left, 1.5, 5) })
	end
	rec.Slam = sl
	slams[rec] = true
	pose(rec)
	return true
end

local function stepSlams(now: number)
	local c = Cfg.Slam
	for rec in pairs(slams) do
		local sl = rec.Slam
		if sl and sl.Fill then
			local t = now - sl.At
			local u = math.clamp(t / sl.Seconds, 0, 1)
			if t > sl.Seconds + 0.6 then -- landed and never cleared: hide it
				endSlam(rec)
			else
				local R = sl.R
				local intro = Kit.BackOut(math.clamp(t / 0.16, 0, 1)) -- the circle snaps open
				local fade = math.clamp(t / 0.12, 0, 1)
				local edgeR = R * (0.8 + 0.2 * intro)
				if sl.Under then
					sl.Under.Radius = edgeR
					sl.Under.Transparency = 1 - (1 - c.UnderTransparency) * fade
					sl.Under.Visible = true
				end
				local fr = math.max(R * u, 0.05)
				sl.Fill.Radius = fr
				sl.Fill.Transparency = c.FillFrom + (c.FillTo - c.FillFrom) * u
				sl.Fill.Visible = u > 0.01
				if sl.Rim then
					sl.Rim.Radius = fr + c.RimWidth * 0.5
					sl.Rim.InnerRadius = math.max(0, fr - c.RimWidth * 0.5)
					sl.Rim.Transparency = c.RimTransparency
					sl.Rim.Visible = u > 0.02
				end
				if sl.Edge then
					local left = sl.Seconds - t
					local blink = left <= c.Blink and math.floor(t * c.BlinkHz * 2) % 2 == 0
					sl.Edge.Radius = edgeR
					sl.Edge.InnerRadius = math.max(0, edgeR - c.EdgeWidth * (blink and 1.6 or 1))
					sl.Edge.Color3 = blink and c.BlinkColor or c.Edge
					sl.Edge.Transparency = 1 - (1 - c.EdgeTransparency) * fade
					sl.Edge.Visible = true
				end
			end
		end
	end
end

---------------------------------------------------------------- Charge
local function nearMe(a: Vector3, dir: Vector3, len: number, within: number): boolean
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return false
	end
	local p = hrp.Position - a
	local along = math.clamp(p:Dot(dir), 0, len)
	local off = p - dir * along
	return Vector3.new(off.X, 0, off.Z).Magnitude <= within
end

local function freeLane(lane)
	if lane then
		for _, b in ipairs(lane.Bars) do
			Kit.FreeBox(b)
		end
	end
end

local lanesUsed = 0
local function makeLane(rec, ch)
	local c = Cfg.Charge.Lane
	if lanesUsed >= c.Max then
		return nil
	end
	local cp = rec.Def and WaveMath.Power(rec.Def, "Charge") or Powers.Charge
	local speed = ((rec.Def and rec.Def.Speed) or 10) * ((cp and cp.SpeedMult) or 3)
	local len = math.clamp(speed * ch.Dash, 8, c.MaxLength)
	local start = feet(rec)
	if not rec.Boss and not nearMe(start, ch.Dir, len, c.NearPlayer) then
		return nil
	end
	local bars = {}
	for i = 1, 4 do
		local b = Kit.Box()
		if not b then
			for _, x in ipairs(bars) do
				Kit.FreeBox(x)
			end
			return nil
		end
		bars[i] = b
	end
	lanesUsed += 1
	local w = c.Width * rec.Radius
	local y = start.Y + 0.22
	local a = Vector3.new(start.X, y, start.Z)
	local stop = a + ch.Dir * len
	local base, sweep, h1, h2 = bars[1], bars[2], bars[3], bars[4]
	base.Color3 = c.Color
	base.CFrame = CFrame.lookAt((a + stop) / 2, stop)
	base.Size = Vector3.new(w, 0.1, len)
	sweep.Color3 = c.Color:Lerp(WHITE, 0.45)
	-- the arrowhead: two bars meeting at the end of the lane
	local side = ch.Dir:Cross(UP)
	for k, b in ipairs({ h1, h2 }) do
		local sgn = k == 1 and 1 or -1
		local tail = stop - ch.Dir * w * 0.9 + side * sgn * w * 0.75
		b.Color3 = c.Color:Lerp(WHITE, 0.2)
		b.CFrame = CFrame.lookAt((tail + stop) / 2 + Vector3.new(0, 0.02, 0), stop)
		b.Size = Vector3.new(w * 0.3, 0.12, (stop - tail).Magnitude + w * 0.15)
	end
	return { Bars = bars, A = a, Stop = stop, Len = len, W = w }
end

local function dashFx(rec, on: boolean)
	local fx = rec.DashFx
	if on and not fx then
		local root = rec.Root
		local w = Kit.World()
		fx = {}
		local top = Instance.new("Attachment")
		top.Name = "MonsterFxStreakTop"
		top.Position = Vector3.new(0, rec.Top * 0.6, rec.Radius * 0.5)
		top.Parent = root
		local bottom = Instance.new("Attachment")
		bottom.Name = "MonsterFxStreakBottom"
		bottom.Position = Vector3.new(0, -rec.H * 0.75, rec.Radius * 0.5)
		bottom.Parent = root
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = top, bottom
		tr.Color = ColorSequence.new(Cfg.Charge.Dash.StreakColor)
		tr.Transparency = NumberSequence.new(Cfg.Charge.Dash.StreakTransparency, 1)
		tr.Lifetime = Cfg.Charge.Dash.StreakLife
		tr.LightEmission = 0.4
		tr.FaceCamera = true
		tr.Enabled = false
		tr.Parent = root
		local feetAt = Instance.new("Attachment")
		feetAt.Name = "MonsterFxFeet"
		feetAt.Position = Vector3.new(0, -rec.H + 0.3, rec.Radius * 0.3)
		feetAt.Parent = root
		local e = Instance.new("ParticleEmitter")
		e.Texture = Kit.SMOKE_TEX
		e.Rate = Kit.Low() and Cfg.Charge.Dash.Dust * 0.4 or Cfg.Charge.Dash.Dust
		e.Lifetime = NumberRange.new(0.45, 0.8)
		e.Speed = NumberRange.new(2, 5)
		e.SpreadAngle = Vector2.new(35, 35)
		e.EmissionDirection = Enum.NormalId.Top
		e.Drag = 3
		e.Acceleration = Vector3.new(0, 1.5, 0)
		local s = math.clamp(rec.S, 0.5, 3)
		e.Size = NumberSequence.new(1 * s, 2.6 * s)
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.15, 0.3), NumberSequenceKeypoint.new(1, 1) })
		e.Rotation = NumberRange.new(0, 360)
		e.LightInfluence = 0.8
		e.Color = ColorSequence.new(w.Dust)
		e.Enabled = false
		e.Parent = feetAt
		fx.Atts = { top, bottom, feetAt }
		fx.Trail, fx.Dust = tr, e
		rec.DashFx = fx
	end
	if fx then
		fx.Trail.Enabled = on
		fx.Dust.Enabled = on
		if on then
			fx.Dust.Color = ColorSequence.new(Kit.World().Dust)
		end
	end
end

local function endCharge(rec, replaced: boolean?)
	local ch = rec.Charge
	if not ch then
		return
	end
	if ch.Lane then
		freeLane(ch.Lane)
		lanesUsed = math.max(0, lanesUsed - 1)
	end
	dropLight(ch.Light)
	dashFx(rec, false)
	local now = serverNow()
	rec.ChargeLast = (not replaced) and rec.S and chargePose(rec, now, rec.S) or nil
	rec.ChargeEnd = rec.ChargeLast and now or nil
	rec.Charge = nil
	charges[rec] = nil
end

local function startCharge(rec, at: number): boolean
	local m = rec.Model
	local windup = tonumber(m:GetAttribute("ChargeWindup"))
	local dash = tonumber(m:GetAttribute("ChargeDash"))
	local dir = m:GetAttribute("ChargeDir")
	if not windup or not dash or typeof(dir) ~= "Vector3" then
		return false
	end
	endCharge(rec, true)
	local flat = Vector3.new(dir.X, 0, dir.Z)
	dir = flat.Magnitude > 1e-3 and flat.Unit or Vector3.new(0, 0, -1)
	local ch = { At = at, Windup = windup, Dash = dash, Dir = dir, NextPaw = 0 }
	rec.Charge = ch
	charges[rec] = true
	pose(rec)
	local root = rec.Root
	local pos = root.Position
	if Kit.Near(pos, SHOW) then
		local c = Cfg.Charge
		Kit.Sound(c.Sound, pos, { Volume = rec.Boss and 1.4 or 1 })
		local h = head(rec)
		local adornee = h or root
		local off = h and (dir * rec.Radius * 0.25 + Vector3.new(0, 0.15 * rec.S, 0))
			or (dir * rec.Radius * 0.6 + Vector3.new(0, rec.Top * 0.5, 0))
		if Kit.Seen(pos, rec.Radius) then
			Kit.Glint(adornee, off, c.Glint.Color, c.Glint.Core, c.Glint.Size * math.sqrt(math.max(rec.S, 0.4)), c.Glint.Seconds)
		end
		if takeLight() then
			ch.Light = newLight(adornee, c.EyeLight.Color, c.EyeLight.Range * math.sqrt(math.max(rec.S, 0.5)), c.EyeLight.Brightness)
		end
		ch.Lane = makeLane(rec, ch)
	end
	return true
end

local function stepCharges(now: number)
	local c = Cfg.Charge
	for rec in pairs(charges) do
		local ch = rec.Charge
		local root = rec.Root
		if ch and root and root.Parent then
			local t = now - ch.At
			if t < ch.Windup then
				-- revving: dust kicked back off its feet
				if now >= ch.NextPaw and Kit.Near(root.Position, SHOW) and Kit.Burst() then
					ch.NextPaw = now + c.Paw.Every
					local f = feet(rec)
					Kit.Emit("Dust", f - ch.Dir * rec.Radius * 0.6, c.Paw.Dust, Kit.World().Dust, 0.55 * math.max(rec.S, 0.6),
						(-ch.Dir + Vector3.new(0, 0.7, 0)).Unit)
				end
			elseif not ch.Dashing then
				ch.Dashing = true
				dropLight(ch.Light)
				ch.Light = nil
				if Kit.Near(root.Position, SHOW) then
					dashFx(rec, true)
					Kit.Sound(Cfg.Leap.Sound, root.Position, { Speed = 0.7 })
				end
				ch.LaneOff = now
			end
			local lane = ch.Lane
			if lane then
				local L = c.Lane
				local base, sweep = lane.Bars[1], lane.Bars[2]
				local tr
				if ch.LaneOff then
					tr = L.To + (1 - L.To) * math.clamp((now - ch.LaneOff) / 0.25, 0, 1)
				else
					tr = L.From + (L.To - L.From) * math.clamp(t / ch.Windup, 0, 1)
				end
				base.Transparency = tr
				base.Visible = tr < 0.99
				for k = 3, 4 do
					lane.Bars[k].Transparency = math.max(0, tr - 0.2)
					lane.Bars[k].Visible = tr < 0.99
				end
				-- a bright band runs down the lane, again and again, faster as the dash nears
				if not ch.LaneOff then
					local speed = 1.2 + 2.2 * math.clamp(t / ch.Windup, 0, 1)
					local k = (t * speed) % 1
					local bandLen = math.min(lane.Len * 0.18, 6)
					local centre = lane.A:Lerp(lane.Stop, k * (1 - bandLen / lane.Len) + bandLen / lane.Len / 2)
					sweep.CFrame = CFrame.lookAt(centre + Vector3.new(0, 0.03, 0), centre + Vector3.new(0, 0.03, 0) + (lane.Stop - lane.A).Unit)
					sweep.Size = Vector3.new(lane.W * 0.92, 0.12, bandLen)
					sweep.Transparency = 0.25 + 0.5 * math.abs(k - 0.5)
					sweep.Visible = true
				else
					sweep.Visible = false
				end
			end
		end
	end
end

---------------------------------------------------------------- Leap
local function startLeap(rec, at: number): boolean
	local sec = tonumber(rec.Model:GetAttribute("LeapSeconds"))
	if not sec or sec <= 0 then
		return false
	end
	rec.Leap = { At = at, Seconds = sec }
	rec.LandAt = nil
	pose(rec)
	local p = rec.Root.Position
	Kit.Sound(Cfg.Leap.Sound, p)
	if Kit.Visible(p, 3) and Kit.Burst() then
		local f = feet(rec)
		Kit.EmitRing("Dust", f, 0.8 * rec.Radius, 5, math.max(1, math.floor(Cfg.Leap.TakeoffDust / 5)), Kit.World().Dust,
			math.clamp(rec.S, 0.5, 2.5))
	end
	return true
end

local function endLeap(rec)
	if rec.Leap then
		rec.Leap = nil
		rec.LandAt = serverNow()
	end
end

---------------------------------------------------------------- Fuse
local sparkPool = {}
local fusesShown = 0

local function sparkPart()
	local p = table.remove(sparkPool)
	if p then
		return p
	end
	p = Kit.Part(Vector3.one, Cfg.Fuse.Spark, Enum.Material.Neon, Enum.PartType.Ball)
	p.Name = "FuseSpark"
	local e = Instance.new("ParticleEmitter")
	e.Name = "Spit"
	e.Texture = Kit.SPARK_TEX
	e.Lifetime = NumberRange.new(0.2, 0.45)
	e.Speed = NumberRange.new(4, 9)
	e.SpreadAngle = Vector2.new(60, 60)
	e.EmissionDirection = Enum.NormalId.Top
	e.Acceleration = Vector3.new(0, -30, 0)
	e.Size = NumberSequence.new(0.35, 0)
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Color = ColorSequence.new(Cfg.Fuse.Spark)
	e.Enabled = false
	e.Parent = p
	return p
end

local function endFuse(rec)
	local f = rec.Fuse
	if not f then
		return
	end
	if f.Spark then
		f.Spark.Spit.Enabled = false
		f.Spark.CFrame = Kit.FAR
		table.insert(sparkPool, f.Spark)
		fusesShown = math.max(0, fusesShown - 1)
	end
	dropLight(f.Light)
	Kit.FreeRing(f.Ring)
	Kit.FreeRing(f.Fill)
	rec.Fuse = nil
	fuses[rec] = nil
end

local function startFuse(rec, at: number): boolean
	local sec = tonumber(rec.Model:GetAttribute("FuseSeconds"))
	if not sec or sec <= 0 then
		return false
	end
	endFuse(rec)
	local c = Cfg.Fuse
	local f = { At = at, Seconds = sec, Phase = 0, Beeps = 0, Seed = math.random() * 10 }
	local ex = rec.Def and WaveMath.Power(rec.Def, "Explode")
	f.R = (ex and ex.Radius) or Powers.Explode.Radius or 11
	rec.Fuse = f
	fuses[rec] = true
	pose(rec)
	local p = rec.Root.Position
	if Kit.Near(p, SHOW) and fusesShown < c.Max then
		fusesShown += 1
		local sp = sparkPart()
		local d = c.SparkSize * math.sqrt(math.max(rec.S, 0.5))
		sp.Size = Vector3.new(d, d, d)
		sp.Spit.Rate = Kit.Low() and c.SparkRate * 0.4 or c.SparkRate
		sp.Spit.Enabled = true
		f.Spark = sp
		if takeLight() then
			f.Light = newLight(sp, c.Blink.A, c.Light.Range, c.Light.Brightness)
		end
		f.Ring, f.Fill = Kit.Ring(), Kit.Ring()
		if f.Ring then
			f.Ring.Color3 = c.Ring.Color
		end
		if f.Fill then
			f.Fill.Color3 = c.Ring.Color
		end
		Kit.Sound(c.Hiss, p)
	end
	return true
end

local function stepFuses(now: number, dt: number)
	local c = Cfg.Fuse
	local parts, cfs = {}, {}
	for rec in pairs(fuses) do
		local f = rec.Fuse
		local root = rec.Root
		if f and root and root.Parent then
			local u = math.clamp((now - f.At) / f.Seconds, 0, 1)
			local period = c.Blink.From + (c.Blink.To - c.Blink.From) * u
			f.Phase += dt / math.max(period, 0.02)
			local beat = math.floor(f.Phase)
			local red = (f.Phase - beat) < 0.5
			if beat > f.Beeps then
				f.Beeps = beat
				Kit.Sound(c.Beep, root.Position, { Speed = c.BeepSpeedFrom + (c.BeepSpeedTo - c.BeepSpeedFrom) * u })
			end
			local col = red and c.Blink.A or c.Blink.B
			if f.Spark then
				f.Spark.Color = col
				table.insert(parts, f.Spark)
				table.insert(cfs, CFrame.new(root.Position + Vector3.new(0, rec.Top + 0.25, 0)))
			end
			if f.Light then
				f.Light.Color = col
				f.Light.Brightness = c.Light.Brightness * (red and 1 or 0.6)
			end
			if f.Ring or f.Fill then
				local g = feet(rec)
				local cf = Kit.Flat(g, g.Y + 0.26)
				if f.Ring then
					f.Ring.CFrame = cf
					f.Ring.Radius = f.R
					f.Ring.InnerRadius = math.max(0, f.R - c.Ring.Width)
					f.Ring.Transparency = red and c.Ring.Transparency or (c.Ring.Transparency + 0.35)
					f.Ring.Visible = true
				end
				if f.Fill then
					f.Fill.CFrame = Kit.Flat(g, g.Y + 0.22)
					f.Fill.Radius = f.R
					f.Fill.Transparency = red and (c.Ring.Fill - 0.12 * u) or 0.95
					f.Fill.Visible = true
				end
			end
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

---------------------------------------------------------------- Burrow
local moundPool = {}
local mounds = {} -- trail mounds sinking back { P, Pos, T0, Sink }
local burrowsShown = 0

local function moundPart()
	local p = table.remove(moundPool)
	if not p then
		p = Kit.Part(Vector3.one, WHITE, Enum.Material.Ground, Enum.PartType.Ball)
		p.Name = "Mound"
	end
	local w = Kit.World()
	p.Color = w.Dirt
	p.Material = Kit.Material(w.DirtMaterial)
	return p
end

local function hideModel(rec, hidden: boolean)
	for _, d in ipairs(rec.Model:GetDescendants()) do
		if d:IsA("BasePart") and d ~= rec.Root then
			d.LocalTransparencyModifier = hidden and 1 or 0
		end
	end
	local bar = rec.Bar
	if bar then
		if hidden then
			bar.Enabled = false
		else
			local hp = tonumber(rec.Model:GetAttribute("Health")) or 0
			local max = tonumber(rec.Model:GetAttribute("MaxHealth")) or hp
			bar.Enabled = rec.Boss or rec.Elite ~= nil or (hp < max * 0.999 and hp > 0) -- as EnemyHealthBarController
		end
	end
end

local function endBurrow(rec)
	local b = rec.Burrow
	if not b then
		return
	end
	if b.Lead then
		b.Lead.CFrame = Kit.FAR
		table.insert(moundPool, b.Lead)
		burrowsShown = math.max(0, burrowsShown - 1)
	end
	if rec.Model.Parent and not rec.Model:GetAttribute("Dead") then
		hideModel(rec, false)
	end
	rec.Burrow = nil
	burrows[rec] = nil
end

local function startBurrow(rec)
	if rec.Burrow then
		return
	end
	rec.Burrow = { NextMound = 0, NextKick = 0, NextRumble = 0, NextRay = 0 }
	burrows[rec] = true
	hideModel(rec, true)
end

local function stepBurrows(now: number)
	local c = Cfg.Burrow
	local parts, cfs = {}, {}
	local maxMounds = Kit.Low() and Cfg.Budget.LowMounds or Cfg.Budget.Mounds
	for rec in pairs(burrows) do
		local b = rec.Burrow
		local root = rec.Root
		if rec.Bar and rec.Bar.Enabled then
			rec.Bar.Enabled = false -- a heal under the ground would show it (EnemyHealthBarController)
		end
		if b and root and root.Parent then
			local p = root.Position
			if not Kit.Near(p, SHOW) then
				if b.Lead then
					b.Lead.CFrame = Kit.FAR
					table.insert(moundPool, b.Lead)
					b.Lead = nil
					burrowsShown = math.max(0, burrowsShown - 1)
				end
			else
				if now >= b.NextRay or not b.GY then
					b.NextRay = now + 0.1
					b.GY = Kit.GroundY(p.X, p.Z, p.Y + rec.H * 2 + 6) or b.GY or p.Y
				end
				local g = Vector3.new(p.X, b.GY, p.Z)
				if not b.Lead and burrowsShown < c.Max then
					burrowsShown += 1
					b.Lead = moundPart()
				end
				local d = c.Lead * math.max(rec.Radius, 0.6)
				if b.Lead then
					local wob = 1 + math.sin(now * 9) * 0.05
					b.Lead.Size = Vector3.new(d * wob, d * wob, d * wob)
					table.insert(parts, b.Lead)
					table.insert(cfs, CFrame.new(g - Vector3.new(0, d * 0.3, 0)) * CFrame.Angles(0, now * 2, 0))
				end
				-- small mounds left behind that sink back
				if now >= b.NextMound and #mounds < maxMounds then
					b.NextMound = now + (Kit.Low() and c.LowMoundEvery or c.MoundEvery)
					local mp = moundPart()
					local md = c.MoundSize * math.max(rec.S, 0.4) ^ 0.6 * (0.8 + math.random() * 0.4) * 2
					mp.Size = Vector3.new(md, md, md)
					local off = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * d * 0.4
					table.insert(mounds, { P = mp, Pos = g + off - Vector3.new(0, md * 0.25, 0), T0 = now, Sink = md * 0.7 })
				end
				if now >= b.NextKick and Kit.Burst() then
					b.NextKick = now + c.KickEvery
					Kit.Emit("Dust", g + Vector3.new(0, d * 0.25, 0), c.Kick, Kit.World().Dirt, 0.55 * math.max(rec.S, 0.6))
				end
				if now >= b.NextRumble then
					b.NextRumble = now + c.RumbleEvery
					Kit.Sound(c.Rumble, g, { Volume = rec.Boss and 1.4 or 0.8 })
				end
			end
		end
	end
	-- the trail
	local life = c.MoundLife
	local i = 1
	while i <= #mounds do
		local m = mounds[i]
		local k = (now - m.T0) / life
		if k >= 1 then
			m.P.CFrame = Kit.FAR
			table.insert(moundPool, m.P)
			mounds[i] = mounds[#mounds]
			mounds[#mounds] = nil
		else
			table.insert(parts, m.P)
			table.insert(cfs, CFrame.new(m.Pos - Vector3.new(0, m.Sink * k * k, 0)))
			i += 1
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

---------------------------------------------------------------- Ward bubbles
local bubblePool = {}
local bubblesShown = {} -- [rec] = part
local fillOf = {} -- [bubble part] = the tinted ball inside it (Ward.Bubble.Fill)

local function wardColor(rec): Color3
	if rec.Elite == "Armored" then
		local e = Elites.ById and Elites.ById.Armored
		if e and typeof(e.Color) == "Color3" then
			return e.Color
		end
	end
	return Kit.World().Ward
end

local function bubblePart()
	local p = table.remove(bubblePool)
	if not p then
		p = Kit.Part(Vector3.one, WHITE, Kit.Material(Cfg.Ward.Bubble.Material), Enum.PartType.Ball)
		p.Name = "WardBubble"
		local fill = Cfg.Ward.Bubble.Fill
		if fill then
			local f = Kit.Part(Vector3.one, WHITE, Kit.Material(fill.Material), Enum.PartType.Ball)
			f.Name = "WardFill"
			f.Transparency = 1
			fillOf[p] = f
		end
	end
	return p
end

local function hideFill(p)
	local f = fillOf[p]
	if f then
		f.CFrame = Kit.FAR
	end
end

local function freeBubble(rec)
	local p = bubblesShown[rec]
	if p then
		p.CFrame = Kit.FAR
		hideFill(p)
		table.insert(bubblePool, p)
		bubblesShown[rec] = nil
	end
end

local function shatter(rec)
	local c = Cfg.Ward.Bubble
	local root = rec.Root
	if not root then
		return
	end
	local centre, half = body(rec)
	Kit.Sound(Cfg.Ward.ShatterSound, centre)
	local col = wardColor(rec)
	local p = bubblesShown[rec]
	if p then
		bubblesShown[rec] = nil
		hideFill(p)
		local d0 = p.Size.X
		local t0 = Kit.Clock()
		Kit.Anim(function(now)
			local k = (now - t0) / c.ShatterSeconds
			if k >= 1 then
				p.CFrame = Kit.FAR
				table.insert(bubblePool, p)
				return true
			end
			local d = d0 * (1 + (c.ShatterGrow - 1) * (1 - (1 - k) ^ 2))
			p.Size = Vector3.new(d, d, d)
			p.Color = WHITE:Lerp(col, k)
			p.Transparency = math.min(1, 0.05 + k)
			return false
		end)
	end
	if Kit.Visible(centre, half) then
		Kit.Chunks(centre, c.Shards, {
			Speed = 18, Size = 0.38 * math.max(half / 2, 0.8), Color = col:Lerp(WHITE, 0.35), Material = Enum.Material.Glass,
			Ground = centre.Y - half, Up = 0.55, Life = 0.8, Transparency = 0.2,
		})
		Kit.Emit("Spark", centre, 10, col:Lerp(WHITE, 0.4), math.clamp(half / 2, 0.8, 2))
	end
end

local function wardChanged(rec, old: number?, new: number?)
	rec.WardV = new
	if new and new > 0 then
		wards[rec] = true
		if old and new < old - 0.001 then
			local now = Kit.Clock()
			if now >= (rec.NextCrack or 0) then
				rec.NextCrack = now + Cfg.Ward.Bubble.CrackGap
				rec.CrackAt = now
				if bubblesShown[rec] then
					local centre, half = body(rec)
					local cam = Kit.CamPos()
					local toCam = cam - centre
					local face = toCam.Magnitude > 1e-3 and centre + toCam.Unit * half or centre
					Kit.Emit("Spark", face, Cfg.Ward.Bubble.CrackShards, WHITE, 0.7)
					Kit.Sound(Cfg.Ward.CrackSound, face)
				end
			end
		end
	else
		wards[rec] = nil
		if old and old > 0 then
			shatter(rec)
		end
		freeBubble(rec)
	end
end

-- the nearest shielded monsters get a bubble
local function assignBubbles()
	local c = Cfg.Ward.Bubble
	local max = Kit.Low() and c.LowMaxShown or c.MaxShown
	local cam = Kit.CamPos()
	local list = {}
	for rec in pairs(wards) do
		local root = rec.Root
		if root and root.Parent and not rec.Burrow then
			local d = (root.Position - cam).Magnitude
			if d <= SHOW then
				table.insert(list, { R = rec, D = d })
			end
		end
	end
	table.sort(list, function(a, b)
		return a.D < b.D
	end)
	local keep = {}
	for i = 1, math.min(max, #list) do
		keep[list[i].R] = true
	end
	for rec in pairs(bubblesShown) do
		if not keep[rec] then
			freeBubble(rec)
		end
	end
	for rec in pairs(keep) do
		if not bubblesShown[rec] then
			bubblesShown[rec] = bubblePart()
		end
	end
end

local function stepWards(now: number)
	local c = Cfg.Ward.Bubble
	local parts, cfs = {}, {}
	for rec, p in pairs(bubblesShown) do
		local root = rec.Root
		if root and root.Parent and rec.WardV then
			local centre, half = body(rec)
			local d = (half + c.Pad) * 2
			if math.abs(p.Size.X - d) > 0.05 then
				p.Size = Vector3.new(d, d, d)
			end
			local col = wardColor(rec)
			local tr = c.Empty + (c.Full - c.Empty) * math.clamp(rec.WardV, 0, 1)
			local crack = rec.CrackAt and (now - rec.CrackAt) < c.CrackSeconds
			if crack then
				local k = (now - rec.CrackAt) / c.CrackSeconds
				p.Color = WHITE:Lerp(col, k)
				p.Transparency = math.max(0, tr - 0.35 * (1 - k))
			else
				p.Color = col
				p.Transparency = tr
			end
			table.insert(parts, p)
			table.insert(cfs, CFrame.new(centre) * CFrame.Angles(0, now * 0.6, 0))
			local f = fillOf[p]
			if f then
				local fc = c.Fill
				local fd = d * fc.Scale
				if math.abs(f.Size.X - fd) > 0.05 then
					f.Size = Vector3.new(fd, fd, fd)
				end
				f.Color = p.Color
				f.Transparency = math.clamp(fc.Transparency + (tr - c.Full) * fc.Fade, 0, 1)
				table.insert(parts, f)
				table.insert(cfs, CFrame.new(centre))
			end
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

---------------------------------------------------------------- Elites
local markPool = {}
local marked = {} -- [rec] = mark

local function eliteOf(rec)
	return rec.Elite and Elites.ById and Elites.ById[rec.Elite] or nil
end

local function newMark()
	local m = table.remove(markPool)
	if m then
		return m
	end
	local c = Cfg.Elite
	m = {}
	m.Ring = Instance.new("CylinderHandleAdornment")
	m.Ring.Name = "EliteRing"
	m.Ring.Height = 0.2
	m.Ring.AlwaysOnTop = false
	m.Ring.ZIndex = 0
	m.Ring.Visible = false
	m.Ring.Parent = Kit.Folder()
	m.Glow = Instance.new("CylinderHandleAdornment")
	m.Glow.Name = "EliteGlow"
	m.Glow.Height = 0.14
	m.Glow.AlwaysOnTop = false
	m.Glow.ZIndex = 0
	m.Glow.Visible = false
	m.Glow.Parent = Kit.Folder()
	-- the badge: a dark disc with a ring in the elite's colour and its icon
	local g = Instance.new("BillboardGui")
	g.Name = "EliteBadge"
	g.AlwaysOnTop = true
	g.LightInfluence = 0
	g.MaxDistance = SHOW
	g.Size = UDim2.fromScale(c.Badge.Size, c.Badge.Size)
	g.Enabled = false
	local disc = Instance.new("Frame")
	disc.AnchorPoint = Vector2.new(0.5, 0.5)
	disc.Position = UDim2.fromScale(0.5, 0.5)
	disc.Size = UDim2.fromScale(0.86, 0.86)
	disc.BackgroundColor3 = c.Badge.Back
	disc.BorderSizePixel = 0
	disc.Parent = g
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = disc
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = c.Badge.Stroke
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = disc
	local icon = UIKit.icon(disc, "Speed", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.68, 0.68),
	})
	g.Parent = Kit.Folder()
	m.Badge, m.Stroke, m.Icon = g, stroke, icon
	return m
end

local function freeMark(rec)
	local m = marked[rec]
	if not m then
		return
	end
	marked[rec] = nil
	m.Ring.Visible = false
	m.Ring.Adornee = nil
	m.Glow.Visible = false
	m.Glow.Adornee = nil
	m.Badge.Enabled = false
	m.Badge.Adornee = nil
	dropLight(m.Light)
	m.Light = nil
	if m.Trail then
		m.Trail:Destroy()
		for _, a in ipairs(m.TrailAtts) do
			a:Destroy()
		end
		m.Trail, m.TrailAtts = nil, nil
	end
	table.insert(markPool, m)
end

local function placeBadge(rec, m)
	local bar = rec.Bar
	local c = Cfg.Elite.Badge
	if bar and bar.Enabled then
		-- at the left end of the shown health bar
		m.Badge.StudsOffsetWorldSpace = Vector3.new(0, rec.BarY, 0)
		m.Badge.StudsOffset = Vector3.new(-(bar.Size.X.Scale / 2) - c.Size * 0.3, 0, 0)
	else
		m.Badge.StudsOffsetWorldSpace = Vector3.new(0, rec.BarY, 0)
		m.Badge.StudsOffset = Vector3.zero
	end
end

local function markElite(rec)
	local e = eliteOf(rec)
	if not e then
		return
	end
	local c = Cfg.Elite
	local m = newMark()
	marked[rec] = m
	local col = typeof(e.Color) == "Color3" and e.Color or Color3.fromRGB(255, 214, 72)
	local root = rec.Root
	local r = rec.Radius + c.Ring.Pad
	local y = rec.Flying and -(rec.H) + 0.2 or -rec.H + 0.18
	m.Ring.Adornee = root
	m.Ring.CFrame = CFrame.new(0, y + 0.04, 0) * CFrame.Angles(math.pi / 2, 0, 0)
	m.Ring.Radius = r
	m.Ring.InnerRadius = math.max(0, r - c.Ring.Width)
	m.Ring.Color3 = col
	m.Ring.Transparency = c.Ring.Transparency
	m.Ring.Visible = true
	m.Glow.Adornee = root
	m.Glow.CFrame = CFrame.new(0, y, 0) * CFrame.Angles(math.pi / 2, 0, 0)
	m.Glow.Radius = r - c.Ring.Width * 0.5
	m.Glow.InnerRadius = 0
	m.Glow.Color3 = col
	m.Glow.Transparency = c.Ring.Glow[1]
	m.Glow.Visible = true
	m.Stroke.Color = col
	local key = c.Icons[rec.Elite] or "Warning"
	if m.Icon:IsA("ImageLabel") then
		m.Icon.Image = UIKit.iconImage(key) -- the pack's own colours (the ring round it carries the elite's)
	end
	m.Badge.Adornee = root
	m.Badge.Size = UDim2.fromScale(c.Badge.Size * (rec.Boss and 1.5 or 1), c.Badge.Size * (rec.Boss and 1.5 or 1))
	placeBadge(rec, m)
	m.Badge.Enabled = true
	if takeLight() then
		m.Light = newLight(root, col, c.Light.Range * math.max(rec.S, 1), c.Light.Brightness)
	end
	if rec.Elite == "Swift" then
		-- a streak at its feet
		local a0 = Instance.new("Attachment")
		a0.Name = "MonsterFxSwiftA"
		a0.Position = Vector3.new(0, y + 0.9 * math.max(rec.S, 0.6), 0)
		a0.Parent = root
		local a1 = Instance.new("Attachment")
		a1.Name = "MonsterFxSwiftB"
		a1.Position = Vector3.new(0, y + 0.15, 0)
		a1.Parent = root
		local t = Instance.new("Trail")
		t.Attachment0, t.Attachment1 = a0, a1
		t.Color = ColorSequence.new(col:Lerp(WHITE, 0.3), col)
		t.Transparency = NumberSequence.new(c.Swift.Transparency, 1)
		t.Lifetime = c.Swift.Life
		t.LightEmission = 0.8
		t.FaceCamera = true
		t.Parent = root
		m.Trail, m.TrailAtts = t, { a0, a1 }
	end
end

local function assignMarks()
	local c = Cfg.Elite
	local max = Kit.Low() and c.LowMaxMarks or c.MaxMarks
	local cam = Kit.CamPos()
	local list = {}
	for rec in pairs(elites) do
		local root = rec.Root
		if root and root.Parent and not rec.Burrow then
			local d = (root.Position - cam).Magnitude
			if d <= SHOW then
				table.insert(list, { R = rec, D = d })
			end
		end
	end
	table.sort(list, function(a, b)
		return a.D < b.D
	end)
	local keep = {}
	for i = 1, math.min(max, #list) do
		keep[list[i].R] = true
	end
	for rec in pairs(marked) do
		if not keep[rec] then
			freeMark(rec)
		end
	end
	for rec in pairs(keep) do
		if not marked[rec] then
			markElite(rec)
		else
			placeBadge(rec, marked[rec])
		end
	end
end

local function stepMarks(now: number)
	local g = Cfg.Elite.Ring.Glow
	local hz = Cfg.Elite.Ring.PulseHz
	for rec, m in pairs(marked) do
		local k = 0.5 + 0.5 * math.sin((now + (rec.Seed or 0)) * hz * math.pi * 2)
		m.Glow.Transparency = g[1] + (g[2] - g[1]) * k
	end
end

local function setElite(rec, id: string?)
	if rec.Elite == id then
		return
	end
	freeMark(rec)
	rec.Elite = id
	rec.Regen = id == "Regenerating"
	rec.Seed = math.random() * 3
	rec.LastHp = tonumber(rec.Model:GetAttribute("Health"))
	if id and Elites.ById and Elites.ById[id] then
		elites[rec] = true
		-- the gold edge on its health bar
		local back = rec.Bar and rec.Bar:FindFirstChild("Back")
		local stroke = back and back:FindFirstChildWhichIsA("UIStroke")
		if stroke then
			stroke.Color = Cfg.Elite.BarEdge
			stroke.Thickness = rec.Boss and 2.5 or 2
		end
	else
		elites[rec] = nil
	end
end

local function regenTick(rec)
	local hp = tonumber(rec.Model:GetAttribute("Health")) or 0
	local last = rec.LastHp
	rec.LastHp = hp
	if not last or hp <= last + 0.01 or not rec.Root then
		return
	end
	local now = Kit.Clock()
	if now < (rec.NextRegen or 0) or not Kit.Near(rec.Root.Position, SHOW) then
		return
	end
	rec.NextRegen = now + Cfg.Elite.Regen.Every
	local e = eliteOf(rec)
	local col = (e and typeof(e.Color) == "Color3") and e.Color or Cfg.Heal.Color
	local hc = Cfg.Heal.Plus
	Kit.Plus(rec.Root.Position + Vector3.new(0, rec.Top + 0.4, 0), col, hc.Stroke, hc.Size * 0.85, hc.Rise, hc.Seconds)
end

---------------------------------------------------------------- Enrage
local highlightPool = {}

-- While the wave clock's red alert is on (RunState WaveClockAlert, MonsterAlertController: every monster glows red through
-- walls), the rage glow draws on top of walls too: a Highlight on the boss model wins over the alert's one on the
-- monsters' container, and an Occluded one would hide the boss behind a wall just when every other monster shows.
local function rageDepth()
	local rs = RS:FindFirstChild("RunState")
	return (rs and rs:GetAttribute("WaveClockAlert") == true) and Enum.HighlightDepthMode.AlwaysOnTop
		or Enum.HighlightDepthMode.Occluded
end

local function endRage(rec)
	local r = rec.RageFx
	if r then
		if r.Highlight then
			r.Highlight.Adornee = nil
			r.Highlight.Enabled = false
			table.insert(highlightPool, r.Highlight)
		end
		dropLight(r.Light)
		if r.Steam then
			r.Steam:Destroy()
		end
		if r.Att then
			r.Att:Destroy()
		end
		rec.RageFx = nil
	end
	rages[rec] = nil
end

local function startRage(rec)
	local c = Cfg.Enrage
	local root = rec.Root
	pcall(Bursts.Enrage, rec.Model, root)
	rec.RageAt = serverNow()
	pose(rec)
	local r = {}
	local h = table.remove(highlightPool)
	if not h then
		local count = 0
		for other in pairs(rages) do
			if other.RageFx and other.RageFx.Highlight then
				count += 1
			end
		end
		if count < 2 then
			h = Instance.new("Highlight")
			h.Name = "EnrageGlow"
			h.Parent = Kit.Folder()
		end
	end
	if h then
		h.DepthMode = rageDepth()
		h.FillColor = c.Color
		h.OutlineColor = c.Outline
		h.OutlineTransparency = c.OutlineTransparency
		h.FillTransparency = c.Fill[1]
		h.Adornee = rec.Model
		h.Enabled = true
		r.Highlight = h
	end
	local att = Instance.new("Attachment")
	att.Name = "MonsterFxRage"
	att.Position = Vector3.new(0, rec.Top * 0.75, 0)
	att.Parent = root
	local e = Instance.new("ParticleEmitter")
	e.Texture = Kit.SMOKE_TEX
	e.Rate = Kit.Low() and c.Steam * 0.4 or c.Steam
	e.Lifetime = NumberRange.new(0.9, 1.5)
	e.Speed = NumberRange.new(2, 4)
	e.SpreadAngle = Vector2.new(30, 30)
	e.EmissionDirection = Enum.NormalId.Top
	e.Acceleration = Vector3.new(0, 4, 0)
	local s = math.clamp(rec.S / 2, 1, 3)
	e.Size = NumberSequence.new(0.9 * s, 2.8 * s)
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.75), NumberSequenceKeypoint.new(0.2, 0.5), NumberSequenceKeypoint.new(1, 1) })
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-40, 40)
	e.LightInfluence = 0.3
	e.Color = ColorSequence.new(c.SteamColor)
	e.Parent = att
	r.Att, r.Steam = att, e
	if takeLight() then
		r.Light = newLight(root, c.Color, c.Light.Range * math.max(rec.S / 3, 1), c.Light.Brightness)
	end
	rec.RageFx = r
	rages[rec] = true
end

local function stepRages(now: number)
	local c = Cfg.Enrage
	for rec in pairs(rages) do
		local r = rec.RageFx
		if r then
			local k = 0.5 + 0.5 * math.sin(now * c.PulseHz * math.pi * 2)
			if r.Highlight then
				r.Highlight.FillTransparency = c.Fill[1] + (c.Fill[2] - c.Fill[1]) * k
			end
			if r.Light then
				r.Light.Brightness = c.Light.Brightness * (0.6 + 0.4 * k)
			end
		end
	end
end

---------------------------------------------------------------- Born (split copies hop out, minions rise)
local borns = {} -- [rec] = true while it waits to learn which entrance it gets

local function bornFx(rec)
	local root = rec.Root
	if rec.BornKind ~= "Rise" or not root or not Kit.Visible(root.Position, 3) then
		return
	end
	local B = Cfg.Born
	local f = feet(rec)
	local w = Kit.World()
	Kit.Sound(Cfg.Summon.RiseSound, f)
	if Kit.Burst() then
		Kit.Emit("Dust", f + Vector3.new(0, 0.3, 0), B.Rise.Dust, w.Dust, math.clamp(rec.S, 0.5, 2), UP)
		Kit.Dirt(f + Vector3.new(0, 0.3, 0), 4, 14, 0.5 * math.max(rec.S, 0.6))
	end
end

-- A split copy hops out; a summoned minion rises. The server says which (attribute BornFrom, set with Born); without
-- it, a copy near a split in the last second hops and a minion near a summon rises; nil while neither is known
-- (the model can arrive before the event that made it).
local function bornKind(rec): string?
	local from = rec.Model:GetAttribute("BornFrom")
	if from == "Split" then
		return "Hop"
	elseif from == "Summon" then
		return "Rise"
	end
	local p = rec.Root.Position
	if Bursts.SplitNear(p) then
		return "Hop"
	end
	if Bursts.SummonNear(p) then
		return "Rise"
	end
	return nil
end

local function decideBorn(rec, kind: string)
	borns[rec] = nil
	rec.BornKind = kind
	rec.BornAt = serverNow() -- the whole entrance plays from when it is decided
	pose(rec)
	bornFx(rec)
end

local function startBorn(rec, born: number)
	local B = Cfg.Born
	if serverNow() - born > B.Window then
		return
	end
	local kind = bornKind(rec)
	if kind then
		decideBorn(rec, kind)
	else
		-- it waits under the ground (the start of the rise) until its event comes, at most Born.Wait seconds
		rec.BornKind = "Wait"
		rec.BornAt = serverNow()
		rec.BornWait = Kit.Clock() + (B.Wait or 0.2)
		borns[rec] = true
		pose(rec)
	end
	-- the first frame already posed, so it never shows whole before it starts to rise
	local j = bodyJoint(rec)
	local x = MonsterFxController.BodyPose(rec.Model, rec.S)
	if j and x then
		j.Transform = x
	end
end

local function stepBorns()
	local now = Kit.Clock()
	for rec in pairs(borns) do
		if not rec.Root or not rec.Root.Parent or rec.BornKind ~= "Wait" then
			borns[rec] = nil
		else
			local kind = bornKind(rec)
			if kind then
				decideBorn(rec, kind)
			elseif now >= (rec.BornWait or 0) then
				decideBorn(rec, "Rise")
			end
		end
	end
end

---------------------------------------------------------------- Tank footfalls
local function stepTanks()
	local c = Cfg.Tank
	local cam = Kit.CamPos()
	for rec in pairs(tanks) do
		local root = rec.Root
		if root and root.Parent then
			local p = root.Position
			local last = rec.Last or p
			rec.Last = p
			local d = Vector3.new(p.X - last.X, 0, p.Z - last.Z).Magnitude
			if d < 8 and (p - cam).Magnitude <= c.Radius and not rec.Burrow then
				rec.Walked = (rec.Walked or 0) + d
				local stride = (tonumber(rec.Model:GetAttribute("Stride")) or 5) * math.max(rec.S, 0.5) ^ 0.75 / 2
				if rec.Walked >= stride then
					rec.Walked = rec.Walked % stride
					local f = feet(rec)
					if Kit.Burst() then
						Kit.Emit("Dust", f + Vector3.new(0, 0.2, 0), c.Dust, Kit.World().Dust, 0.55 * math.max(rec.S, 0.8),
							Vector3.new(0, 1, 0))
					end
					if rec.S >= c.BigScale then
						Kit.Shake(f, c.Shake)
						Kit.Sound(c.Sound, f)
					end
				end
			end
		end
	end
end

---------------------------------------------------------------- attribute sync
local function releaseAll(rec)
	endSlam(rec)
	endCharge(rec)
	endLeap(rec)
	endFuse(rec)
	endBurrow(rec)
	freeBubble(rec)
	wards[rec] = nil
	freeMark(rec)
	elites[rec] = nil
	endRage(rec)
end

local function sync(rec)
	local m = rec.Model
	if not rec.Ready and not init(rec) then
		dirty[rec] = true -- its root hasn't arrived yet
		return
	end
	if m:GetAttribute("Dead") then
		releaseAll(rec)
		return
	end
	local again = false
	-- Slam
	local at = tonumber(m:GetAttribute("SlamAt"))
	if at then
		if not rec.Slam or rec.Slam.At ~= at then
			if not startSlam(rec, at) then
				again = true
			end
		end
	elseif rec.Slam then
		endSlam(rec)
	end
	-- Charge
	at = tonumber(m:GetAttribute("ChargeAt"))
	if at then
		if not rec.Charge or rec.Charge.At ~= at then
			if not startCharge(rec, at) then
				again = true
			end
		end
	elseif rec.Charge then
		endCharge(rec)
	end
	-- Leap
	at = tonumber(m:GetAttribute("LeapAt"))
	if at then
		if not rec.Leap or rec.Leap.At ~= at then
			if not startLeap(rec, at) then
				again = true
			end
		end
	elseif rec.Leap then
		endLeap(rec)
	end
	-- Fuse
	at = tonumber(m:GetAttribute("FuseAt"))
	if at then
		if not rec.Fuse or rec.Fuse.At ~= at then
			if not startFuse(rec, at) then
				again = true
			end
		end
	elseif rec.Fuse then
		endFuse(rec)
	end
	-- Burrowed
	if m:GetAttribute("Burrowed") == true then
		startBurrow(rec)
	elseif rec.Burrow then
		endBurrow(rec)
	end
	-- Elite (before Ward: an Armored elite's bubble takes its colour)
	local elite = m:GetAttribute("Elite")
	setElite(rec, type(elite) == "string" and elite ~= "" and elite or nil)
	-- Ward
	local w = tonumber(m:GetAttribute("Ward"))
	if w ~= rec.WardV then
		wardChanged(rec, rec.WardV, w)
	end
	-- Enraged
	local rage = m:GetAttribute("Enraged") == true
	if rage and not rec.RageFx then
		startRage(rec)
	elseif not rage and rec.RageFx then
		endRage(rec)
	end
	-- Born
	local born = tonumber(m:GetAttribute("Born"))
	if born and born ~= rec.BornSeen then
		rec.BornSeen = born
		startBorn(rec, born)
	end
	if again then
		dirty[rec] = true
	end
end

local function track(model: Instance)
	if recs[model] or not model:IsA("Model") then
		return
	end
	local rec = { Model = model }
	recs[model] = rec
	rec.Conn = model.AttributeChanged:Connect(function(name)
		if WATCH[name] then
			dirty[rec] = true
		elseif name == "Health" and rec.Regen then
			regenTick(rec)
		end
	end)
	dirty[rec] = true
end

local function untrack(model: Instance)
	local rec = recs[model]
	if not rec then
		return
	end
	recs[model] = nil
	dirty[rec] = nil
	if rec.Conn then
		rec.Conn:Disconnect()
	end
	pcall(releaseAll, rec)
	tanks[rec] = nil
	borns[rec] = nil
	poses[model] = nil
	if rec.DashFx then
		for _, a in ipairs(rec.DashFx.Atts) do
			a:Destroy()
		end
		rec.DashFx.Trail:Destroy()
		rec.DashFx = nil
	end
end

---------------------------------------------------------------- frame loop
local nextRefresh = 0
local function frame(dt: number)
	Kit.Frame()
	local now = Kit.Clock()
	local snow = serverNow()
	if next(dirty) then
		table.clear(dirtyList)
		for rec in pairs(dirty) do
			table.insert(dirtyList, rec)
		end
		table.clear(dirty)
		for _, rec in ipairs(dirtyList) do
			if recs[rec.Model] then
				local ok, err = pcall(sync, rec)
				if not ok then
					warn("[MonsterFxController] " .. tostring(err))
				end
			end
		end
	end
	if now >= nextRefresh then
		nextRefresh = now + Cfg.Elite.Refresh
		pcall(assignBubbles)
		pcall(assignMarks)
	end
	local steps = {
		function() stepSlams(snow) end,
		function() stepCharges(snow) end,
		function() stepFuses(snow, dt) end,
		function() stepBurrows(now) end,
		function() stepWards(now) end,
		function() stepMarks(now) end,
		function() stepRages(now) end,
		stepTanks,
		stepBorns,
		function() Shots.Step(now) end,
		function() Kit.Step(now, dt) end,
	}
	for _, f in ipairs(steps) do
		local ok, err = pcall(f)
		if not ok then
			warn("[MonsterFxController] " .. tostring(err))
		end
	end
	for model, rec in pairs(poses) do
		if not posing(rec, snow) then
			poses[model] = nil
		end
	end
end

local function onBatch(batch)
	if type(batch) ~= "table" then
		return
	end
	if batch.K then
		Bursts.Handle(batch)
		return
	end
	Bursts.MarkSlams(batch)
	for _, ev in ipairs(batch) do
		Bursts.Handle(ev)
	end
end

local function listen()
	local remotes = RS:WaitForChild("Remotes")
	local function hook(r: Instance): boolean
		if r.Name == "MonsterFx" and (r:IsA("UnreliableRemoteEvent") or r:IsA("RemoteEvent")) then
			(r :: any).OnClientEvent:Connect(onBatch)
			return true
		end
		return false
	end
	local r = remotes:FindFirstChild("MonsterFx")
	if r and hook(r) then
		return
	end
	local conn
	conn = remotes.ChildAdded:Connect(function(c)
		if hook(c) and conn then
			conn:Disconnect()
		end
	end)
end

function MonsterFxController:Start()
	task.spawn(listen)
	task.spawn(function() -- the wave clock's alert: rage glows show through walls while it is on (rageDepth)
		local rs = RS:WaitForChild("RunState", math.huge)
		rs:GetAttributeChangedSignal("WaveClockAlert"):Connect(function()
			local depth = rageDepth()
			for rec in pairs(rages) do
				local h = rec.RageFx and rec.RageFx.Highlight
				if h then h.DepthMode = depth end
			end
		end)
	end)
	task.spawn(function()
		local folder = workspace:WaitForChild("Enemies", math.huge)
		for _, m in ipairs(folder:GetChildren()) do
			track(m)
		end
		folder.ChildAdded:Connect(track)
		folder.ChildRemoved:Connect(untrack)
	end)
	RunService.RenderStepped:Connect(frame)
end

return MonsterFxController
