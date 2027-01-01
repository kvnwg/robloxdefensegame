-- TurretFx Held: a monster that something holds has to look held (user request 2026-12-31: turrets make monsters dance, slip,
-- fall asleep ...). The server writes the kind and until when on the monster (Data.TurretShow.Attr); this poses it:
--   Dance (to a beat all dancers share, four styles), Slip (on its back, feet in the air), Sleep, Stuck (pulls at its feet),
--   Float (hangs in the air, paddling), Shake, Bell (dazed), Dizzy, Freeze, Upside (falls up, bumps its head, falls down); a
--   kind it doesn't know looks Stuck.
--   Gone: eaten, lifted, binned. The model is hidden and comes back with a tumble and a puff where the server puts it. It is
--   shown again when the time passes, the attribute goes, or after GoneMax seconds, whatever happens (not when it dies in there).
--   A show may draw it meanwhile (Held.Carry, s:Carry): hanging on a hook, flying through the air, half in a mouth. It is the
--   monster itself, bent there from its Root, which the server leaves where it was until it comes back.
--   ShrugAt: it shook a hold off (a short shake), so it doesn't look like a bug.
-- Also small flames on burning monsters, drips on soaked ones, shrunk ones (TurretFx.Tiny) and coats (TurretFx.Coats). EnemyAnimController asks Of / Body / Joint for every
-- monster it poses; monsters nothing holds cost one table look-up there.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Show = require(RS.Shared.Data.TurretShow)
local ShowMath = require(RS.Shared.Util.ShowMath)
local Kit = require(script.Parent.Parent.MonsterFx.Kit)
local Tiny = require(script.Parent.Tiny)
local Coats = require(script.Parent.Coats)

local CFG, ATTR = Show.Held, Show.Attr
local ANG, CF = CFrame.Angles, CFrame.new
local sin, cos, rad, abs, clamp = math.sin, math.cos, math.rad, math.abs, math.clamp
local PI = math.pi
local DUST = Color3.fromRGB(235, 228, 214)

local Held = {}
local active = {} -- monster -> { Kind, From, Until, ... }
local marked = {} -- burning or soaked monsters
local count = 0
local carries = setmetatable({}, { __mode = "k" }) -- monster -> { Fn, From, D }: where a show has it while it is gone

---------------------------------------------------------------- the poses
-- Body(h, t, s, now) -> CFrame of the body about its joint, which is h.Feet above the soles (0 for most monsters: they turn
-- about their feet) and h.Mid under the middle of the body; y up, -Z its front, + X angle tips it back.
-- Joint(h, j, v, t, now) -> the angle of a leg or arm. t = seconds since it began, s = the monster's size.
local POSES = {}

-- turned about the middle of the body instead of the joint
local function about(h, turn: CFrame): CFrame
	return CF(0, h.Mid, 0) * turn * CF(0, -h.Mid, 0)
end

POSES.Dance = {
	Body = function(h, _, s, now)
		local whole, part = ShowMath.Beat(now, CFG.BeatsPerSecond)
		local bounce = abs(sin(PI * part)) * 0.42 * s
		local side = whole % 2 == 0 and 1 or -1
		local ease = 1 - (1 - math.min(part * 2.2, 1)) ^ 2 -- snaps to the beat, then holds
		if h.Quad then -- a boar or a bear dances on its hind legs
			return CF(0, 0.8 * h.Long + bounce * 0.6, 0) * ANG(0, side * rad(20) * (2 * ease - 1), 0) * ANG(rad(58), 0, 0)
		end
		local style = h.Style
		if style == 1 then -- the twist
			return CF(0, bounce, 0) * ANG(0, side * rad(38) * (2 * ease - 1), side * rad(9))
		elseif style == 2 then -- a spin every fourth beat
			local spin = whole % 4 == 3 and ease or 0
			return CF(0, bounce * (spin > 0 and 1.5 or 1), 0) * ANG(0, spin * 2 * PI, side * rad(11))
		elseif style == 3 then -- side to side
			return CF(side * (2 * ease - 1) * 0.55 * s, bounce * 0.8, 0) * ANG(0, 0, -side * (2 * ease - 1) * rad(16))
		end
		return CF(0, bounce * 1.3, 0) * ANG(-rad(20) * sin(2 * PI * part), side * rad(12), 0) -- jumps and nods
	end,
	Joint = function(h, j, _, _, now)
		local b = now * CFG.BeatsPerSecond * PI
		if j.Chop and j.Chop ~= 0 then return 2.6 + 0.6 * sin(b * 2 + j.Ph + h.Style) end -- arms up
		return 0.5 * sin(b + j.Ph)
	end,
}

POSES.Slip = {
	Body = function(h, t, s, now)
		local left = h.Until - now
		local k = math.min(t / 0.28, 1)
		k = 1 - (1 - k) ^ 2
		local up = clamp(left / 0.3, 0, 1) -- gets up again at the end
		local hop = sin(PI * math.min(t / 0.34, 1)) * 0.9 * s
		k *= up
		return CF(0, hop - (h.Feet - 0.55 * s) * k, -h.Mid * 0.6 * k) * ANG(rad(86) * k, 0, 0) * ANG(0, h.Turn * k, 0) -- (lies where it stood)
	end,
	Joint = function(_, j, _, t) return 0.75 * sin(t * 15 + j.Ph * 1.3) end,
}

POSES.Sleep = {
	Body = function(h, t, s)
		local breath = 1 + 0.06 * sin(t * 2.2)
		local side = h.Turn > 0 and 1 or -1
		return CF(side * h.Mid * 0.6, -(h.Feet - 0.6 * s * breath), 0) * ANG(0, 0, rad(82) * side)
	end,
	Joint = function() return 0.12 end,
}

POSES.Stuck = {
	Body = function(_, t, s)
		local tug = abs(sin(t * 5))
		return CF(0, -0.12 * s, -0.12 * s * tug) * ANG(-rad(10) - rad(12) * tug, 0, rad(7) * sin(t * 9))
	end,
	Joint = function(_, j, _, t) return 0.35 * sin(t * 10 + j.Ph) end,
}

POSES.Float = {
	Body = function(h, t, s)
		return CF(0, (0.9 + 0.18 * sin(t * 2.6)) * s, 0) * about(h, ANG(rad(24) * sin(t * 1.7 + h.Style), t * 1.6 * h.Turn, rad(20) * sin(t * 2.1)))
	end,
	Joint = function(_, j, _, t) return 0.7 * sin(t * 7 + j.Ph) end,
}

POSES.Shake = {
	Body = function(_, t, s) return CF(0.09 * s * sin(t * 55), 0, 0) * ANG(0, 0, rad(4) * sin(t * 47)) end,
	Joint = function(_, j, _, t) return 0.2 * sin(t * 40 + j.Ph) end,
}

POSES.Bell = {
	Body = function(_, t) return ANG(rad(7) * sin(t * 6), 0, rad(11) * sin(t * 8)) end,
	Joint = function(_, j, v) return j.Chop and j.Chop ~= 0 and 2.5 or v * 0.3 end, -- hands to its ears
}

POSES.Dizzy = {
	Body = function(_, t, s) return CF(0.2 * s * cos(t * 4), 0, 0.2 * s * sin(t * 4)) * ANG(rad(13) * sin(t * 4), 0, rad(13) * cos(t * 4)) end,
	Joint = function(_, j, _, t) return 0.25 * sin(t * 4 + j.Ph) end,
}

POSES.Freeze = {
	Body = function(_, t, s) return CF(0.025 * s * sin(t * 60), 0, 0) end,
	Joint = function(_, j) return j.V end, -- stiff as it was
}

-- down is up: it falls up, turning over, stands there on its head's height with its feet to the sky, and falls down again
POSES.Upside = {
	Whole = true, After = "Land", -- (no easing in and out: it starts and ends on the ground; then it lies there for a moment)
	Body = function(h, t, s, now)
		local U = CFG.Upside
		local fall = U.Fall * math.max(h.Until - h.From, 0.05)
		local up, down = clamp(t / fall, 0, 1), clamp((h.Until - now) / fall, 0, 1)
		local high = math.min(up * up, 1 - (1 - down) ^ 2)
		local since = t - fall
		if since > 0 and down >= 1 then -- (a bounce, then it drifts there)
			high -= 0.09 * abs(sin(since * 9)) * math.max(1 - since * 2, 0) + 0.02 * (1 + sin(since * 4 + h.Style))
		end
		local over = up * up * (3 - 2 * up)
		return CF(0, (U.High - h.Style * 0.5) * high, 0) * about(h, ANG(PI * over * (h.Turn > 0 and 1 or -1) + rad(14) * sin(t * 6 + h.Style) * over, 0, rad(16) * sin(t * 4.3 + h.Style) * over))
	end,
	Joint = function(_, j, _, t) return 0.95 * sin(t * 13 + j.Ph * 1.3) end,
}

-- the same in a globe that somebody holds and shakes: they fly about in it as it goes (Held.Domes: the shows put theirs there, { At, R = a round of the
-- ground, Mob = where it has thrown them (a Vector3), Turned = how far they have tumbled })
Held.Domes = {}
POSES.Globe = {
	Whole = true, After = "Land",
	Body = function(h, t, _, now)
		local G = CFG.Globe
		local up, down = clamp(t / G.Rise, 0, 1), clamp((h.Until - now) / G.Fall, 0, 1)
		local high = math.min(up * up, 1 - (1 - down) ^ 2)
		local root, dome = h.Model.PrimaryPart, nil
		for d in pairs(Held.Domes) do
			local p = root and root.Position - d.At
			if p and p.X * p.X + p.Z * p.Z <= d.R * d.R then dome = d break end
		end
		local own = 0.7 + 0.15 * h.Style -- (each of them a bit differently)
		local side = h.Turn > 0 and 1 or -1
		local turned, at = 0, CFrame.identity
		if dome then
			turned = dome.Turned * own * side
			at = CF(h.Hang:VectorToObjectSpace(root.CFrame:VectorToObjectSpace(dome.Mob * high * own)))
		end
		return at * CF(0, (G.High - 1.7 * h.Style) * high, 0) * about(h, ANG(PI * up * side + turned, turned * 0.4, rad(18) * sin(t * 5 + h.Style) * high))
	end,
	Joint = function(_, j, _, t) return 1.05 * sin(t * 17 + j.Ph * 1.3) end,
}

-- it comes back: thrown up and over, and lands on its feet
POSES.Back = {
	Body = function(h, t, s)
		local k = math.min(t / CFG.BackSeconds, 1)
		return CF(0, 4 * k * (1 - k) * CFG.BackHigh * s, 0) * about(h, ANG(-((1 - k) ^ 1.6) * 2 * PI, 0, 0))
	end,
	Joint = function(_, j, v, t) return math.max(1 - t / CFG.BackSeconds, 0) * 0.8 * sin(t * 18 + j.Ph) + v * 0.3 end,
}

-- it was dropped where it comes back: flat on its back, then up again
POSES.Land = {
	Body = function(h, t, s)
		local k = math.max(1 - t / CFG.LandSeconds, 0) ^ 0.7
		local hop = math.max(0.5 - math.abs(t / CFG.LandSeconds - 0.25), 0) * 0.5 * s -- (a little bounce)
		return CF(0, hop - (h.Feet - 0.55 * s) * k, -h.Mid * 0.6 * k) * ANG(rad(86) * k, 0, 0) * ANG(0, h.Turn * k, 0)
	end,
	Joint = function(_, j, v, t) return math.max(1 - t / CFG.LandSeconds, 0) * 0.9 * sin(t * 20 + j.Ph) + v * 0.3 end,
}

---------------------------------------------------------------- carried by a show
-- fn(k, t, h) -> where the middle of the monster is in the world (a CFrame: -Z its front, y up), or nil: hidden. k = 0 to 1 over
-- `seconds` from server time `from`, t = seconds since then, h = its measures (Size, Mid = its middle over its feet). It only
-- counts while the server has it as Gone; past `seconds` it is hidden until it comes back.
function Held.Carry(model, from: number, seconds: number, fn)
	carries[model] = { Fn = fn, From = from, D = math.max(seconds, 1e-3) }
end

-- its body's pose for that, about the joint (h.Hang = where the joint is seen from the Root)
local function carried(h, now: number): CFrame?
	local c = carries[h.Model]
	if not c or h.Kind ~= "Gone" then return nil end
	local t = now - c.From
	if t > c.D then return nil end
	local ok, at = pcall(c.Fn, math.clamp(t / c.D, 0, 1), math.max(t, 0), h)
	if not ok then
		carries[h.Model] = nil
		warn("[TurretShow] carry: " .. tostring(at))
		return nil
	end
	local root = at and h.Model.PrimaryPart
	return root and h.Hang:Inverse() * root.CFrame:ToObjectSpace(at) * h.Hang or nil
end

---------------------------------------------------------------- for EnemyAnimController
-- The hold on a monster, or nil.
function Held.Of(model)
	return active[model]
end

local function weight(h, now: number): number
	if h.Kind == "Back" or h.Kind == "Land" or h.Pose and h.Pose.Whole then return 1 end
	return math.min(clamp((now - h.From) / CFG.In, 0, 1), clamp((h.Until - now) / CFG.Out, 0, 1))
end

-- Its body's pose; carry = a power's pose it goes on (or nil).
function Held.Body(h, s: number, carry: CFrame?): CFrame?
	local now = workspace:GetServerTimeNow()
	if h.Kind == "Gone" and not h.Hidden then
		h.W = 1
		return carried(h, now) or carry
	end
	local cf = carry
	if h.Pose then
		h.W = weight(h, now)
		local pose = h.Pose.Body(h, now - h.From, s, now)
		if h.W < 1 then pose = CFrame.identity:Lerp(pose, h.W) end
		cf = cf and cf * pose or pose
	end
	if h.Shrug then
		local t = now - h.Shrug
		if t < CFG.ShrugSeconds and t > -1 then
			local fade = 1 - math.max(t, 0) / CFG.ShrugSeconds
			local jerk = CF(sin(t * 60) * CFG.ShrugBy * s * fade, 0, 0) * ANG(0, 0, sin(t * 60) * rad(8) * fade)
			cf = cf and cf * jerk or jerk
		end
	end
	return cf
end

-- A joint's angle (v = what its walk or idle gives). Only legs and arms are bent.
function Held.Joint(h, j, v: number): number
	if h.Kind == "Gone" and not h.Hidden then return 0.8 * sin(workspace:GetServerTimeNow() * 16 + j.Ph) end -- (carried: it kicks)
	if not h.Pose then return v end
	local now = workspace:GetServerTimeNow()
	return v + (h.Pose.Joint(h, j, v, now - h.From, now) - v) * (h.W or 1)
end

---------------------------------------------------------------- hiding
local function hide(h, on: boolean)
	if h.Hidden == on then return end
	h.Hidden = on
	for _, d in ipairs(h.Model:GetDescendants()) do
		if d:IsA("BasePart") or d:IsA("Decal") then
			d.LocalTransparencyModifier = on and 1 or 0
		elseif d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("Light") then
			if on and d.Enabled then
				d.Enabled = false
				table.insert(h.Off, d)
			end
		end
	end
	if not on then
		for _, d in ipairs(h.Off) do d.Enabled = true end
		table.clear(h.Off)
	end
end

local function puff(h)
	local root = h.Model.PrimaryPart or h.Model:FindFirstChild("Root")
	if root and Kit.Visible(root.Position, 4) then
		Kit.Emit("Dust", root.Position - Vector3.new(0, h.Mid * 0.5, 0), 7, DUST, math.clamp(h.Size, 0.6, 2.4))
	end
end

---------------------------------------------------------------- what the server says
-- a record for a monster: its measures, read when something holds it
local slots = 0
local function record(model)
	slots += 1
	local size = tonumber(model:GetAttribute("Scale")) or 1
	local high = tonumber(model:GetAttribute("RootHeight")) or 1.5 * size -- the Root over the ground
	local tiny = tonumber(model:GetAttribute("TinyNow")) or 1 -- (shrunk: its joints hang lower)
	local feet, hang, body = high, CFrame.identity, nil
	local arms, legs = 0, 0
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("Motor6D") then
			local anim = d:GetAttribute("Anim")
			if anim == "Body" then feet, hang, body = high + d.C0.Position.Y, d.C0, d end
			if string.find(d.Name, "Shoulder") then arms += 1 elseif anim == "Swing" then legs += 1 end
		end
	end
	size, high = size * tiny, high * tiny
	if model:GetAttribute("Rig") == "Fly" then feet, high = size, size end -- (it only sags a little: it stays in the air)
	return { Model = model, Off = {}, Hang = hang, Body = body, Size = size, Style = slots % 4 + 1, Turn = slots % 2 == 0 and 0.5 or -0.5, Feet = feet,
		Mid = math.max(high - feet, 0), Long = tonumber(model:GetAttribute("Radius")) or size, Quad = arms == 0 and legs >= 4 }
end

-- (its body back at its Root: EnemyAnimController may not pose it right away)
local function unbend(h)
	if h.Bent and h.Body then h.Body.Transform = CFrame.identity end
	h.Bent = nil
end

local function drop(model)
	local h = active[model]
	if h then
		unbend(h)
		if not (h.Hidden and model:GetAttribute("Dead")) then hide(h, false) end -- (killed while it was gone: it died in there)
		active[model] = nil
		count -= 1
	end
end

local function finish(h, now: number)
	if h.Kind == "Gone" then
		-- (it was seen to the end: it was dropped there; else it pops up again)
		local kind = h.Seen and now - h.Seen < 0.12 and "Land" or "Back"
		hide(h, false)
		unbend(h)
		h.Kind, h.Pose, h.From, h.Until, h.Seen = kind, POSES[kind], now, now + CFG[kind .. "Seconds"], nil
		carries[h.Model] = nil
		if kind == "Back" then puff(h) end
		return
	end
	local after = h.Pose and h.Pose.After
	if after and now >= h.Until - 0.1 then
		h.Kind, h.Pose, h.From, h.Until = after, POSES[after], now, now + CFG[after .. "Seconds"]
		return
	end
	h.Kind, h.Pose = nil, nil
	if not h.Shrug or now - h.Shrug > CFG.ShrugSeconds then drop(h.Model) end
end

-- One of a monster's attributes changed (or it just came).
function Held.Read(model)
	local now = workspace:GetServerTimeNow()
	local kind, til, shrug = model:GetAttribute(ATTR.Kind), model:GetAttribute(ATTR.Until), model:GetAttribute(ATTR.Shrug)
	local on = type(kind) == "string" and type(til) == "number" and til > now
	local h = active[model]
	local shook = type(shrug) == "number" and now - shrug < CFG.ShrugSeconds
	if not h then
		if not on and not shook then return end
		h = record(model)
		active[model] = h
		count += 1
	end
	if shook then h.Shrug = shrug end
	if on then
		if h.Kind ~= kind then
			if h.Kind == "Gone" then hide(h, false) end
			h.Kind, h.From = kind, now
			h.Pose = kind ~= "Gone" and (kind ~= "Back" and kind ~= "Land" and POSES[kind] or POSES[CFG.Unknown]) or nil
			if kind == "Gone" and not carried(h, now) then
				if not carries[model] then puff(h) end
				hide(h, true)
			end
		end
		h.Until = til
	elseif h.Kind and h.Kind ~= "Back" and h.Kind ~= "Land" then
		finish(h, now)
	end
end

---------------------------------------------------------------- burning and soaked
local FIRE, DROP = Color3.fromRGB(255, 140, 40), Color3.fromRGB(120, 200, 255)
local function readMarks(model)
	local now = workspace:GetServerTimeNow()
	local burn, soak = model:GetAttribute(ATTR.Burn), model:GetAttribute(ATTR.Soak)
	burn = type(burn) == "number" and burn > now and burn or nil
	soak = type(soak) == "number" and soak > now and soak or nil
	marked[model] = (burn or soak) and { Burn = burn, Soak = soak } or nil
end

local function stepMarks(now: number)
	local n = Kit.Low() and math.floor(CFG.Marks * Show.LowShare) or CFG.Marks
	for model, m in pairs(marked) do
		local burn, soak = m.Burn and m.Burn > now, m.Soak and m.Soak > now
		local root = model.Parent and model.PrimaryPart
		if not root or not (burn or soak) then
			marked[model] = nil
		elseif n > 0 then
			local h = active[model]
			local pos = root.Position
			if not (h and h.Hidden) and Kit.Near(pos, CFG.MarkRadius) and Kit.Seen(pos) then
				n -= 1
				local size = clamp(tonumber(model:GetAttribute("Scale")) or 1, 0.6, 2.5)
				if burn then Kit.Emit("Fire", pos + Vector3.new(0, 0.3 * size, 0), 3, FIRE, size, Vector3.yAxis) end
				if soak then Kit.Emit("Spark", pos, 2, DROP, size, -Vector3.yAxis) end
			end
		end
	end
end

---------------------------------------------------------------- the loop
local markAcc = 0
function Held.Step(dt: number)
	if count > 0 then
		local now = workspace:GetServerTimeNow()
		for model, h in pairs(active) do
			if not model.Parent then
				drop(model)
			elseif h.Kind and (now >= h.Until or (h.Kind == "Gone" and now - h.From > CFG.GoneMax)) then
				finish(h, now)
			elseif h.Kind == "Gone" then
				-- drawn by a show, or hidden; posed every frame (EnemyAnimController may take turns with it)
				local at = carried(h, now)
				hide(h, at == nil)
				if at then
					h.Seen = now
					h.Bent = true
					if h.Body then h.Body.Transform = at end
				end
			elseif not h.Kind and now - (h.Shrug or 0) > CFG.ShrugSeconds then
				drop(model)
			end
		end
	end
	Tiny.Step(workspace:GetServerTimeNow())
	Coats.Step(dt, Held.Of)
	markAcc += dt
	if markAcc >= 1 / CFG.MarkHz then
		markAcc = 0
		if next(marked) then stepMarks(workspace:GetServerTimeNow()) end
	end
end

local watching = {} -- monster -> connections
function Held.Watch(model)
	if watching[model] or not model:IsA("Model") then return end
	local list = {}
	watching[model] = list
	for _, name in ipairs({ ATTR.Kind, ATTR.Until, ATTR.Shrug }) do
		table.insert(list, model:GetAttributeChangedSignal(name):Connect(function() Held.Read(model) end))
	end
	for _, name in ipairs({ ATTR.Burn, ATTR.Soak }) do
		table.insert(list, model:GetAttributeChangedSignal(name):Connect(function() readMarks(model) end))
	end
	table.insert(list, model:GetAttributeChangedSignal(ATTR.Tiny):Connect(function() Tiny.Read(model) end))
	if Coats.On then
		for _, name in ipairs({ ATTR.Coat, ATTR.Burn, ATTR.Soak }) do
			table.insert(list, model:GetAttributeChangedSignal(name):Connect(function() Coats.Read(model) end))
		end
		Coats.Read(model)
	end
	Held.Read(model)
	readMarks(model)
	Tiny.Read(model)
end

function Held.Unwatch(model)
	for _, c in ipairs(watching[model] or {}) do c:Disconnect() end
	watching[model] = nil
	marked[model] = nil
	Tiny.Drop(model)
	Coats.Drop(model)
	drop(model)
end

function Held.Start()
	Coats.Start()
	task.spawn(function()
		local folder = workspace:WaitForChild("Enemies", math.huge)
		folder.ChildAdded:Connect(Held.Watch)
		folder.ChildRemoved:Connect(Held.Unwatch)
		for _, m in ipairs(folder:GetChildren()) do Held.Watch(m) end
	end)
	RunService.Heartbeat:Connect(Held.Step)
end

return Held
