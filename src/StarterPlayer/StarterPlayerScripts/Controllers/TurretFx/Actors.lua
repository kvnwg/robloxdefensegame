-- TurretFx Actors: the things of a turret show that somebody poses every frame (Stage s:Actor, s:Rope): helpers that walk or
-- fly (chickens, gnomes, hornets), each made of several parts in groups that move (legs, wings), and ropes, tongues and trunks
-- through points of the world. Made once and used again, moved with the one BulkMoveTo a frame of TurretShowController.
local RS = game:GetService("ReplicatedStorage")
local Cfg = require(RS.Shared.Data.TurretShow)
local TurretKit = require(RS.Shared.Util.TurretKit)
local ItemModels = require(RS.Shared.Util.ItemModels)
local Kit = require(script.Parent.Parent.MonsterFx.Kit)

local Actors = {}
local FAR = Kit.FAR

local function cap(n: number): number
	return Kit.Low() and math.floor(n * Cfg.LowShare) or n
end

---------------------------------------------------------------- actors
local spare = {} -- [build function][mutation] = list of free ones
local live, count = {}, 0

-- build = a function of show.Props; size = how big it is drawn (1 = as it is built).
function Actors.New(build, item, mutation: string, size: number)
	if count >= cap(Cfg.MaxActors) then return nil end
	local kinds = spare[build] or {}
	spare[build] = kinds
	local pool = kinds[mutation] or {}
	kinds[mutation] = pool
	local a = table.remove(pool)
	if not a then
		a = { Pool = pool, Parts = TurretKit.Prop(build, item), Groups = {}, List = {}, Drawn = 1 }
		for _, g in ipairs(a.Parts.Groups) do
			local e = { CF = CFrame.identity, Outer = a.Groups[g.Outer], World = CFrame.identity }
			e.Rel = e.Outer and e.Outer.At:ToObjectSpace(g.At) or g.At
			e.At = g.At
			a.Groups[g.Name] = e
			table.insert(a.List, e)
		end
		for _, e in ipairs(a.Parts) do
			ItemModels.TintPart(e.Part, mutation)
			e.G = a.Groups[e.Group]
			if e.G then e.Off = e.G.At:ToObjectSpace(e.Off) end
			e.Part.CFrame = FAR
			e.Part.Parent = Kit.Folder()
		end
	end
	a.CF, a.Size, a.Seen, a.Was, a.Stretch = nil, size, false, nil, nil
	for _, g in ipairs(a.List) do g.CF, g.Was = CFrame.identity, nil end
	live[a] = true
	count += 1
	return a
end

-- a.Clear = { At = its middle (in the prop), R = studs }: whoever stands closer to that than R sees through it, so a bear that walks over
-- you in the lane doesn't black out your screen. Nobody else sees a difference.
local SEE = 0.82 -- how much, right beside it
local function clearer(a, k)
	k = math.floor(k * 8 + 0.5) / 8 * SEE -- (in steps: written only when it changes)
	if k == (a.Through or 0) then return end
	a.Through = k
	for _, e in ipairs(a.Parts) do e.Part.LocalTransparencyModifier = k end
end

function Actors.Free(a)
	if not live[a] then return end
	clearer(a, 0)
	a.Clear = nil
	live[a] = nil
	count -= 1
	local keep = #a.Pool < Cfg.SpareActors
	for _, e in ipairs(a.Parts) do
		if keep then e.Part.CFrame = FAR else e.Part:Destroy() end
	end
	if keep then table.insert(a.Pool, a) end
end

-- a.Stretch = Vector3: that much wider, higher, deeper as well (a sheet that is pulled open). Only for things without groups whose
-- parts aren't turned.
local ONE = Vector3.one
local function sizes(a, f)
	local was, want = a.DrawnStretch or ONE, a.Stretch or ONE
	local d = want - was
	if math.abs(f - a.Drawn) <= 0.04 * a.Drawn and math.max(math.abs(d.X) / was.X, math.abs(d.Y) / was.Y, math.abs(d.Z) / was.Z) <= 0.04 then return end
	a.Drawn, a.DrawnStretch = f, want -- (written only when they changed enough to see)
	for _, e in ipairs(a.Parts) do e.Part.Size = e.Size * f * want end
end

-- (what stands still isn't moved again)
local function pose(a, parts, cframes)
	local cf, f = a.CF, a.Size
	if not cf or f <= 0.02 or not Kit.Near(cf.Position, Cfg.ThrowFar) then
		if a.Seen then
			a.Seen, a.Was = false, nil
			for _, e in ipairs(a.Parts) do
				table.insert(parts, e.Part)
				table.insert(cframes, FAR)
			end
		end
		return
	end
	a.Seen = true
	local wide = a.Stretch or ONE
	local still = a.Was == cf and a.WasSize == f and a.WasStretch == wide
	a.Was, a.WasSize, a.WasStretch = cf, f, wide
	sizes(a, f)
	for _, g in ipairs(a.List) do
		local rel = g.Rel
		g.Still = still and g.Was == g.CF and (not g.Outer or g.Outer.Still)
		g.Was = g.CF
		if not g.Still then g.World = (g.Outer and g.Outer.World or cf) * CFrame.new(rel.Position * f) * rel.Rotation * g.CF end
	end
	for _, e in ipairs(a.Parts) do
		if e.G then
			if e.G.Still then continue end
		elseif still then
			continue
		end
		local off = e.Off
		table.insert(parts, e.Part)
		table.insert(cframes, (e.G and e.G.World or cf) * CFrame.new(off.Position * f * wide) * off.Rotation)
	end
end

---------------------------------------------------------------- ropes
-- r.P = points of the world, r.W0 to r.W1 thick, r.C its colour, r.Glow: a line of light, r.Links: a chain. One block a piece, a little over its ends so no gap shows.
local ropes, spareRopes, ropeCount = {}, {}, 0

function Actors.Rope()
	local r = table.remove(spareRopes)
	if not r then
		if ropeCount >= cap(Cfg.MaxRopes) then return nil end
		ropeCount += 1
		r = { Parts = {}, Used = 0 }
	end
	ropes[r] = true
	return r
end

function Actors.FreeRope(r)
	if not ropes[r] then return end
	ropes[r] = nil
	for _, p in ipairs(r.Parts) do p.CFrame = FAR end
	r.Used, r.P = 0, nil
	table.insert(spareRopes, r)
end

-- a chain (r.Links): a link from each point to the next, W0 studs wide: two bars seen from above, the next one on edge, in turns
local SIDES = { -1, 1 }
local function poseChain(r, parts, cframes)
	local P, n, w = r.P, 0, r.W0
	local mat = r.Glow and Enum.Material.Neon or Enum.Material.SmoothPlastic
	local function bar(size, cf)
		n += 1
		local p = r.Parts[n]
		if not p then
			p = Kit.Part(size)
			p.Name = "ShowRope"
			r.Parts[n] = p
		end
		if r.C and p.Color ~= r.C then p.Color = r.C end
		if p.Material ~= mat then p.Material = mat end
		local d = p.Size - size
		if math.abs(d.X) + math.abs(d.Y) + math.abs(d.Z) > 0.08 * w then p.Size = size end
		table.insert(parts, p)
		table.insert(cframes, cf)
	end
	for i = 1, #P - 1 do
		local a, b = P[i], P[i + 1]
		local long = (b - a).Magnitude
		if long > 1e-3 then
			local cf = CFrame.lookAt((a + b) / 2, b, math.abs((b - a).Unit.Y) > 0.99 and Vector3.xAxis or Vector3.yAxis)
			if i % 2 == 1 then
				for _, s in ipairs(SIDES) do bar(Vector3.new(w * 0.32, w * 0.34, long + w * 0.45), cf * CFrame.new(s * w * 0.34, 0, 0)) end
			else
				bar(Vector3.new(w * 0.3, w * 0.95, long + w * 0.1), cf)
			end
		end
	end
	for i = n + 1, r.Used do
		table.insert(parts, r.Parts[i])
		table.insert(cframes, FAR)
	end
	r.Used = n
end

local function poseRope(r, parts, cframes)
	if r.Links and r.P then return poseChain(r, parts, cframes) end
	local P = r.P
	local n = P and #P - 1 or 0
	for i = 1, n do
		local a, b = P[i], P[i + 1]
		local long = (b - a).Magnitude
		local w = r.W0 + (r.W1 - r.W0) * (n > 1 and (i - 1) / (n - 1) or 0)
		local p = r.Parts[i]
		if not p then
			p = Kit.Part(Vector3.new(w, w, long))
			p.Name = "ShowRope"
			r.Parts[i] = p
		end
		if r.C and p.Color ~= r.C then p.Color = r.C end
		local mat = r.Glow and Enum.Material.Neon or Enum.Material.SmoothPlastic
		if p.Material ~= mat then p.Material = mat end
		local was, want = p.Size, long + w * 0.6
		if math.abs(was.Z - want) > math.max(0.05 * want, 0.04) or math.abs(was.X - w) > 0.05 * w then p.Size = Vector3.new(w, w, want) end
		table.insert(parts, p)
		table.insert(cframes, long > 1e-3 and CFrame.lookAt((a + b) / 2, b, math.abs((b - a).Unit.Y) > 0.99 and Vector3.xAxis or Vector3.yAxis) or FAR)
	end
	for i = n + 1, r.Used do
		table.insert(parts, r.Parts[i])
		table.insert(cframes, FAR)
	end
	r.Used = n
end

---------------------------------------------------------------- every frame
function Actors.Step(parts, cframes)
	local eye = workspace.CurrentCamera.CFrame.Position
	for a in pairs(live) do
		pose(a, parts, cframes)
		local c = a.Clear
		if c and a.CF then clearer(a, math.clamp((c.R - (a.CF * c.At - eye).Magnitude) / (c.R * 0.3), 0, 1)) end
	end
	for r in pairs(ropes) do poseRope(r, parts, cframes) end
end

function Actors.Counts(): (number, number)
	local n = 0
	for _ in pairs(ropes) do n += 1 end
	return count, n
end

return Actors
