-- TurretFx Pets: a boss of the game as a turret's animal (Stage s:Pet): its real model, from the copy the server keeps in
-- ReplicatedStorage.BossPets (Services.BossPets), scaled to fit Data.TurretShow Pets and posed here through the joints every monster
-- has (their attribute Anim; see EnemyAnimController). A baked boss is about 10 parts and only its Root is moved.
-- A show writes these on a pet p, every Step; then p:Solve() says where its neck and head are:
--   p.CF       where it stands: the middle under its feet, facing -Z (nil: not drawn)
--   p.Size     1 = about Pets.Wide x High x Long studs; p:SizeFor(studs) = the size at which it is so high
--   p.Run, p.Go   how many strides it has run, and how much of a gallop it is (0 stands, 1 at full speed); one that walks upright
--              runs on all fours
--   p.Sit      0 to 1: it sits like a dog
--   p.Paws     radians its arms (front legs) are lifted forward
--   p.Nod, p.Turn   radians its head is up / to the left
--   p.Wag      0 to 1: tail, ears and wings
--   p.Limp     0 to 1: legs and arms hang out, whichever way it lies
-- p.Name = the boss's name, p.Girth = half as wide as its neck (studs), p.Tall, p.Long = studs, at the size it is drawn, p.Real = how
-- high the boss itself is. One without arms or legs (a slime, a chest, an eye) has its "neck" round its belly.
local RS = game:GetService("ReplicatedStorage")
local Cfg = require(RS.Shared.Data.TurretShow).Pets
local ItemModels = require(RS.Shared.Util.ItemModels)
local Kit = require(script.Parent.Parent.MonsterFx.Kit)

local Pets = {}
Pets.__index = Pets
local ANG, CF, V3 = CFrame.Angles, CFrame.new, Vector3.new
local FAR, NONE = Kit.FAR, CFrame.identity
local min = math.min
local TAU = 2 * math.pi
local live = {}

local function name(j, what: string): boolean return string.find(j.Name, what, 1, true) ~= nil end

---------------------------------------------------------------- making one
-- the box round everything that is seen of it, in its root's space (only: just these parts)
local function bounds(m, root, only): (Vector3, Vector3)
	local lo, hi = V3(math.huge, math.huge, math.huge), V3(-math.huge, -math.huge, -math.huge)
	for _, p in ipairs(only or m:GetDescendants()) do
		if p:IsA("BasePart") and p.Transparency < 1 then
			local cf, h = root.CFrame:ToObjectSpace(p.CFrame), p.Size / 2
			local r, u, b = cf.RightVector * h.X, cf.UpVector * h.Y, cf.LookVector * h.Z
			local e = V3(math.abs(r.X) + math.abs(u.X) + math.abs(b.X), math.abs(r.Y) + math.abs(u.Y) + math.abs(b.Y), math.abs(r.Z) + math.abs(u.Z) + math.abs(b.Z))
			lo, hi = lo:Min(cf.Position - e), hi:Max(cf.Position + e)
		end
	end
	return lo, hi
end

-- it fits into the box; a thin one (a flag, long arms) may stand out of it a little
local function fit(size): number
	local x, y, z = Cfg.Wide / size.X, Cfg.High / size.Y, Cfg.Long / size.Z
	return math.min(Cfg.Over * math.min(x, y, z), 0.9 * (x * y * z) ^ (1 / 3))
end

-- nil: this client hasn't got that boss (yet)
-- duty = its stage's (TurretFx.Director)
function Pets.New(id: string, mutation: string?, paint, duty)
	local folder = RS:FindFirstChild("BossPets")
	local made = folder and folder:FindFirstChild(id)
	if not made or not made.PrimaryPart then return nil end
	local n = 0
	for _, d in ipairs(made:GetDescendants()) do if d:IsA("BasePart") then n += 1 end end
	if n < (made:GetAttribute("Parts") or 1) then return nil end
	local m = made:Clone()
	local root = m.PrimaryPart
	local lo, hi = bounds(m, root)
	local size = hi - lo
	local p = setmetatable({ Duty = duty or { Moved = 0 }, Id = id, Model = m, Root = root, Name = made:GetAttribute("BossName") or id, Lo = lo, Mid = (lo + hi) / 2,
		Fit = fit(size), Extent = size, Real = size.Y, Scale0 = m:GetScale(), Drawn = 0, Parts = n,
		Size = 1, Run = 0, Go = 0, Sit = 0, Paws = 0, Nod = 0, Turn = 0, Wag = 0, Limp = 0, Joints = {}, Seen = {}, T0 = Kit.Clock() }, Pets)
	-- its joints, from the root outwards
	local byPart, list = {}, {}
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("Motor6D") and d.Part0 and d.Part1 then
			local j = { M = d, Anim = d:GetAttribute("Anim"), Amp = d:GetAttribute("Amp") or 0.4, Ph = d:GetAttribute("Ph") or 0, Dir = d:GetAttribute("Dir") or 1,
				Freq = d:GetAttribute("Freq") or 3, Axis = d:GetAttribute("Axis"), T = NONE }
			j.At = root.CFrame:ToObjectSpace(d.Part1.CFrame * d.C1).Position
			byPart[d.Part1] = j
			table.insert(list, j)
		end
	end
	for _, j in ipairs(list) do
		j.Outer = byPart[j.M.Part0]
		if name(j.M, "Neck") then p.Neck = j
		elseif name(j.M, "Waist") then p.Waist = j
		elseif j.Anim == "Body" then p.Body = j
		elseif name(j.M, "Tail") then p.Tail = j
		elseif name(j.M, "Shoulder") then j.Arm = true
		elseif j.Anim == "Swing" or j.Anim == "Skitter" then j.Leg = true end
		if j.Arm then p.Shoulder = j elseif j.Leg then p.Hip = j end
	end
	p.Joints = list
	p.Legs = p.Hip and math.max(p.Hip.At.Y - lo.Y, 0) or 0
	-- (on two legs its arms are above them, on four in front of them)
	p.Upright = p.Shoulder ~= nil and p.Hip ~= nil and p.Shoulder.At.Y - p.Hip.At.Y > 1.2 * math.abs(p.Hip.At.Z - p.Shoulder.At.Z)
	-- one that stands on four: from its hips to its shoulders
	p.Back = p.Shoulder and p.Hip and math.max(p.Hip.At.Z - p.Shoulder.At.Z, 0.1) or size.Z * 0.5
	-- how wide its neck is: the narrower of what is over it and under it
	p.Round = min(size.X, size.Z) * 0.5
	if p.Neck and (p.Shoulder or p.Hip) then
		local over, under = {}, {}
		local function sort(part, bone)
			if bone == p.Neck.M.Part1 then table.insert(over, part) elseif bone == p.Neck.M.Part0 then table.insert(under, part) end
		end
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("WeldConstraint") then sort(d.Part0, d.Part1) sort(d.Part1, d.Part0) end
		end
		sort(p.Neck.M.Part1, p.Neck.M.Part1)
		sort(p.Neck.M.Part0, p.Neck.M.Part0)
		local a, b = bounds(m, root, over)
		local c, d = bounds(m, root, under)
		p.Round = math.clamp(min(b.X - a.X, d.X - c.X) * (p.Upright and 0.42 or 0.5), size.Y * 0.08, size.Y * 0.24)
	elseif p.Tail then
		p.Round = size.X * 0.36 -- (a serpent, below its head)
	else
		p.Belly = true
	end
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			if d.Transparency < 1 then
				table.insert(p.Seen, d)
				if paint then d.Color = paint(d.Color) end
				ItemModels.TintPart(d, mutation or "")
			end
		end
	end
	root.Anchored, root.CFrame = true, FAR
	m.Parent = Kit.Folder()
	live[p] = true
	return p
end

function Pets.SizeFor(p, studs: number): number return studs / (p.Extent.Y * p.Fit) end

function Pets.Free(p)
	if not live[p] then return end
	live[p] = nil
	p.Model:Destroy()
end

---------------------------------------------------------------- posing it
local function resize(p)
	local want = p.Fit * math.max(p.Size, 0.02)
	local was = p.Drawn
	if want == was or math.abs(want - was) <= Cfg.Step * was and p.Last ~= want then
		p.Last = want -- (a small change waits until the size stands still)
		return
	end
	p.Last, p.Drawn = want, want
	p.Model:ScaleTo(p.Scale0 * want)
	for _, j in ipairs(p.Joints) do j.C0, j.C1 = j.M.C0, j.M.C1:Inverse() end
	p.Girth = p.Round * want
	p.Tall, p.Long = p.Extent.Y * want, p.Extent.Z * want
end

-- the angle of one joint (its body, waist and neck: Solve)
local function limb(p, j, t: number): CFrame
	local go, sit, limp = p.Go, p.Sit, p.Limp
	if j.Leg or j.Arm then
		if j.Anim == "Skitter" then
			return ANG(0, math.sin(TAU * 2 * p.Run + j.Ph) * j.Amp * 1.6 * go, 0)
		end
		-- a gallop: both front legs reach out together, then both hind legs, left a little after right
		local left = name(j.M, "Left") and 0.09 or 0
		local swing = math.sin(TAU * (p.Run - left) + (j.Arm and 0 or math.pi)) * Cfg.Stride * go
		local a = swing + p.Lean * go -- (one that bends down: its legs and arms still point at the ground)
		if j.Arm then
			a += p.Paws + (p.Upright and 0.35 or -p.Pitch) * sit + 0.9 * limp
		else
			a += (p.Upright and 1.35 or 1.2 - p.Pitch) * sit + 0.7 * limp
			if p.Upright then a -= p.Lean * go end
		end
		local out = limp * 0.35 * (name(j.M, "Left") and -1 or 1)
		return ANG(a, 0, out)
	elseif j.Anim == "Sway" then
		local v = math.sin(t * (4 + 14 * p.Wag) + j.Ph) * j.Amp * (0.35 + 1.5 * p.Wag)
		return j.Axis == "X" and ANG(v, 0, 0) or j.Axis == "Z" and ANG(0, 0, v * j.Dir) or ANG(0, v, 0)
	elseif j.Anim == "Flap" then
		return ANG(0, 0, math.sin(t * (3 + 12 * math.max(go, p.Wag * 0.6)) + j.Ph) * j.Amp * (0.4 + 0.8 * go) * j.Dir)
	elseif j.Anim == "Wiggle" then
		return ANG(0, math.sin(t * (2 + 9 * go) + j.Ph) * j.Amp * (0.5 + go), 0)
	elseif j.Anim == "Chomp" or j.Anim == "Snap" then
		return ANG((0.5 - 0.5 * math.cos(t * j.Freq + j.Ph)) * j.Amp, 0, 0)
	elseif j == p.Neck then
		return ANG(p.Nod + (p.Lean * 0.8 - 0.1 * math.sin(TAU * p.Run)) * go - p.Pitch * 0.6 * sit, p.Turn, 0)
	end
	return NONE
end

-- Works out the whole pose. Returns its neck (its X to the side, its Y up along the neck) and its head, in the world.
function Pets.Solve(p): (CFrame, CFrame)
	p.Fresh = true
	resize(p)
	local f = p.Drawn
	local t = Kit.Clock() - p.T0
	p.Lean = p.Upright and math.rad(Cfg.AllFours) or 0
	local drop = p.Legs * (p.Upright and Cfg.SitUpright or Cfg.Sit) * p.Sit
	p.Pitch = p.Upright and 0 or math.asin(math.clamp(p.Legs * Cfg.Sit / p.Back, 0, 0.6))
	local bend = ANG(-p.Lean * p.Go, 0, 0)
	for _, j in ipairs(p.Joints) do
		local a
		if j == p.Body then
			a = ANG(p.Pitch * p.Sit, 0, 0)
			if p.Upright and not p.Waist then a *= bend end
		elseif j == p.Waist then
			a = p.Upright and bend or NONE
		else
			a = limb(p, j, t)
		end
		j.T = a
	end
	p.At = p.CF and p.CF * CF(-p.Mid.X * f, -(p.Lo.Y + drop) * f, -p.Mid.Z * f) or FAR
	-- along its joints up to the head
	local n = p.Neck
	if p.Belly or not n then
		local body = p.At * CF(p.Mid.X * f, (p.Lo.Y + p.Extent.Y * 0.13) * f, p.Mid.Z * f)
		return body, body
	end
	local chain = {}
	local j = n.Outer
	while j do table.insert(chain, 1, j) j = j.Outer end
	local at = p.At
	for _, e in ipairs(chain) do at = at * e.C0 * e.T * e.C1 end
	local neck = at * n.C0
	return neck, neck * n.T
end

-- Whoever stands right beside it sees through it (as with a.Clear in TurretFx.Actors): a boss as big as it was runs over the lane, and
-- you may stand there.
local function clearer(p, eye: Vector3)
	local e = p.Extent
	local r = math.max(e.X, e.Y, e.Z) * p.Drawn * 0.5 + Cfg.Clear
	local away = (p.At * (p.Mid * p.Drawn) - eye).Magnitude
	local k = math.floor(math.clamp((r - away) / (r * 0.3), 0, 1) * 8 + 0.5) / 8 * 0.82
	if k == (p.Through or 0) then return end
	p.Through = k
	for _, d in ipairs(p.Seen) do d.LocalTransparencyModifier = k end
end

function Pets.Step(parts, cframes)
	local eye = workspace.CurrentCamera.CFrame.Position
	for p in pairs(live) do
		if p.Duty.Rest then continue end -- (its stage does nothing in this frame either)
		local near = p.CF and Kit.Near(p.CF.Position, Cfg.Far)
		if near then
			if not p.Fresh then p:Solve() end
			clearer(p, eye)
			for _, j in ipairs(p.Joints) do
				if j.Was ~= j.T then
					j.Was = j.T
					j.M.Transform = j.T
				end
			end
		end
		p.Fresh = false
		local at = near and p.At or FAR
		if at ~= p.WasAt then
			p.WasAt = at
			p.Duty.Moved += p.Parts -- (one root, but all of it moves)
			table.insert(parts, p.Root)
			table.insert(cframes, at)
		end
	end
end

-- how many there are, and their parts (they move with their roots)
function Pets.Counts(): (number, number)
	local n, all = 0, 0
	for p in pairs(live) do n += 1 all += p.Parts end
	return n, all
end

return Pets
