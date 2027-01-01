-- TurretFx Actors: the things of a turret show that somebody poses every frame (Stage s:Actor, s:Rope): helpers that walk or
-- fly (chickens, gnomes, hornets), each made of several parts in groups that move (legs, wings), and ropes, tongues and trunks
-- through points of the world. Made once and used again, moved with the one BulkMoveTo a frame of TurretShowController.
local RS = game:GetService("ReplicatedStorage")
local Cfg = require(RS.Shared.Data.TurretShow)
local TurretKit = require(RS.Shared.Util.TurretKit)
local ItemModels = require(RS.Shared.Util.ItemModels)
local Eye = require(script.Parent.Eye)
local Kit = require(script.Parent.Parent.MonsterFx.Kit)

local Actors = {}
local FAR = Kit.FAR

---------------------------------------------------------------- actors
local spare = {} -- [build function][mutation] = list of free ones
local live, count = {}, 0

-- build = a function of show.Props; size = how big it is drawn (1 = as it is built); duty = its stage's (TurretFx.Director).
-- (Settings > Performance takes none away: a show without its train is no show. The director makes them cheaper instead.)
function Actors.New(build, item, mutation: string, size: number, duty)
	if count >= (duty.Own and Cfg.MaxActors or Cfg.MaxActors - Cfg.OwnActors) then return nil end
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
			e.At, e.Reach = g.At, 0
			a.Groups[g.Name] = e
			table.insert(a.List, e)
		end
		a.Reach, a.Rim = 0, 0 -- (from its middle to its farthest corner: all of it, and what is in no group)
		for _, e in ipairs(a.Parts) do
			ItemModels.TintPart(e.Part, mutation)
			e.G = a.Groups[e.Group]
			local half = e.Size.Magnitude / 2
			e.Half = half
			e.Shades = e.Part.CastShadow
			a.Shades = a.Shades or e.Shades
			a.Reach = math.max(a.Reach, e.Off.Position.Magnitude + half)
			if e.G then e.Off = e.G.At:ToObjectSpace(e.Off) end
			local rim = e.G or a
			local key = e.G and "Reach" or "Rim"
			rim[key] = math.max(rim[key], e.Off.Position.Magnitude + half)
			e.Part.CFrame = FAR
			e.Part.Parent = Kit.Folder()
		end
	end
	a.CF, a.Size, a.Seen, a.Was, a.Duty, a.Stretch, a.Big = nil, size, false, nil, duty, nil, nil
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
		e.Out = nil
		if keep then e.Part.CFrame = FAR else e.Part:Destroy() end
	end
	if keep then table.insert(a.Pool, a) end
end

-- Is any of it in the picture? (A group may have wandered off from the rest: a fist that flies.)
local function seen(a, cf, f)
	local w = a.Stretch
	local far = a.Reach * f * (a.Seen and 1.35 or 1.2) * (w and math.max(w.X, w.Y, w.Z, 1) or 1)
	if Eye.Sees(cf.Position, far) or a.Shades and Eye.Shades(cf.Position, far) then return true end
	local off = 0
	for _, g in ipairs(a.List) do off += g.CF.Position.Magnitude end
	return off > 1 and Eye.Sees(cf.Position, far + off)
end

local HALF = 8 -- studs from its middle to its farthest corner: bigger ones are looked at part by part

-- a.Stretch = Vector3: that much wider, higher, deeper as well (a sheet that is pulled open). Only for things without groups whose
-- parts aren't turned.
local ONE = Vector3.one
local function sizes(a, f)
	local was, want = a.DrawnStretch or ONE, a.Stretch or ONE
	local d = want - was
	if math.abs(f - a.Drawn) <= 0.06 * a.Drawn and math.max(math.abs(d.X) / was.X, math.abs(d.Y) / was.Y, math.abs(d.Z) / was.Z) <= 0.06 then return end
	a.Drawn, a.DrawnStretch = f, want -- (written only when they changed enough to see)
	for _, e in ipairs(a.Parts) do e.Part.Size = e.Size * f * want end
end

-- (what stands still isn't moved again, nor what nobody could see move)
local function pose(a, parts, cframes)
	local cf, f = a.CF, a.Size * (a.Big or 1) -- (Big: Stage.Widen)
	if not cf or f <= 0.02 or not Kit.Near(cf.Position, Cfg.ThrowFar) or not seen(a, cf, f) then
		if a.Seen then
			a.Seen, a.Was = false, nil
			for _, e in ipairs(a.Parts) do
				if not e.Out then
					table.insert(parts, e.Part)
					table.insert(cframes, FAR)
				end
				e.Out = nil
			end
		end
		return
	end
	local wide = a.Stretch or ONE
	local still = a.Was == cf and a.WasSize == f and a.WasStretch == wide
	local small = Eye.Small(cf.Position) * a.Duty.Coarse
	local fresh = not a.Seen or a.PutStretch ~= wide or math.abs(f - a.PutSize) * a.Reach > small -- (all of it, whatever the groups say)
	if fresh then a.PutSize, a.PutStretch = f, wide end
	a.Seen = true
	if Kit.Near(cf.Position, Cfg.Near) then a.Duty.Live = true end
	a.Was, a.WasSize, a.WasStretch = cf, f, wide
	sizes(a, f)
	if a.CutF ~= f or a.CutWide ~= wide then -- (where everything is on it at this size; reckoned again only while it grows)
		a.CutF, a.CutWide = f, wide
		for _, g in ipairs(a.List) do g.Cut = CFrame.new(g.Rel.Position * f) * g.Rel.Rotation end
		for _, e in ipairs(a.Parts) do e.Cut = CFrame.new(e.Off.Position * f * wide) * e.Off.Rotation end
	end
	for _, g in ipairs(a.List) do
		g.Still = still and g.Was == g.CF and (not g.Outer or g.Outer.Still)
		g.Was = g.CF
		if not g.Still then g.World = (g.Outer and g.Outer.World or cf) * g.Cut * g.CF end
		if fresh then Eye.Forget(g) end
		g.Go = Eye.Moved(g, g.World, g.Reach * f, small)
	end
	if fresh then Eye.Forget(a) end
	local go = (fresh or not still) and Eye.Moved(a, cf, a.Rim * f, small)
	local big = a.Reach * f > HALF and wide == ONE and not Eye.Holds(cf.Position, a.Reach * f * 1.2)
	for _, e in ipairs(a.Parts) do
		local moved = go
		if e.G then moved = e.G.Go end
		if not moved and not e.Out then continue end
		local at = (e.G and e.G.World or cf) * e.Cut
		-- (a big one is often half out of the picture, a bear as high as a tower: only what is in it is moved)
		if big and not Eye.Sees(at.Position, e.Half * f) and not (e.Shades and Eye.Shades(at.Position, e.Half * f)) then
			if e.Out then continue end
			e.Out, at = true, FAR
		else
			e.Out = nil
		end
		table.insert(parts, e.Part)
		table.insert(cframes, at)
	end
end

---------------------------------------------------------------- ropes
-- r.P = points of the world, r.W0 to r.W1 thick, r.C its colour, r.Glow: a line of light, r.Links: a chain. One block a piece, a little over its ends so no gap shows.
local ropes, spareRopes, ropeCount = {}, {}, 0

function Actors.Rope(duty)
	local r = table.remove(spareRopes)
	if not r then
		if ropeCount >= Cfg.MaxRopes then return nil end
		ropeCount += 1
		r = { Parts = {}, At = {}, Used = 0 }
	end
	ropes[r], r.Duty = true, duty
	return r
end

function Actors.FreeRope(r)
	if not ropes[r] then return end
	ropes[r] = nil
	for i in pairs(r.At) do r.Parts[i].CFrame = FAR end
	table.clear(r.At)
	r.Used, r.P = 0, nil
	table.insert(spareRopes, r)
end

-- a chain (r.Links): a link from each point to the next, W0 studs wide: two bars seen from above, the next one on edge, in turns
local SIDES = { -1, 1 }
local function poseChain(r, parts, cframes)
	local P, n, w = r.P, 0, r.W0
	local mat = r.Glow and Enum.Material.Neon or Enum.Material.SmoothPlastic
	local function bar(size, cf, see)
		n += 1
		local p = r.Parts[n]
		if not see then
			if r.At[n] then
				r.At[n] = nil
				table.insert(parts, p)
				table.insert(cframes, FAR)
			end
			return
		end
		r.At[n] = true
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
			local see = Eye.Sees((a + b) / 2, long / 2 + w)
			local cf = CFrame.lookAt((a + b) / 2, b, math.abs((b - a).Unit.Y) > 0.99 and Vector3.xAxis or Vector3.yAxis)
			if i % 2 == 1 then
				for _, s in ipairs(SIDES) do bar(Vector3.new(w * 0.32, w * 0.34, long + w * 0.45), cf * CFrame.new(s * w * 0.34, 0, 0), see) end
			else
				bar(Vector3.new(w * 0.3, w * 0.95, long + w * 0.1), cf, see)
			end
		end
	end
	for i = n + 1, r.Used do
		if r.At[i] then
			r.At[i] = nil
			table.insert(parts, r.Parts[i])
			table.insert(cframes, FAR)
		end
	end
	r.Used = n
end

local function poseRope(r, parts, cframes)
	if r.Links and r.P then return poseChain(r, parts, cframes) end
	local P = r.P
	local n = P and #P - 1 or 0
	local small = n > 0 and Eye.Small(P[1]) * r.Duty.Coarse
	for i = 1, n do
		local a, b = P[i], P[i + 1]
		local long = (b - a).Magnitude
		local w = r.W0 + (r.W1 - r.W0) * (n > 1 and (i - 1) / (n - 1) or 0)
		local p = r.Parts[i]
		local put = r.At[i] -- (its two ends where it lies now; nil: put away)
		if not Eye.Sees((a + b) / 2, long / 2 + w) then
			if put then
				r.At[i] = nil
				table.insert(parts, p)
				table.insert(cframes, FAR)
			end
			continue
		end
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
		if put and (a - put[1]).Magnitude + (b - put[2]).Magnitude < small then continue end
		if put then put[1], put[2] = a, b else r.At[i] = { a, b } end
		table.insert(parts, p)
		table.insert(cframes, long > 1e-3 and CFrame.lookAt((a + b) / 2, b, math.abs((b - a).Unit.Y) > 0.99 and Vector3.xAxis or Vector3.yAxis) or FAR)
	end
	for i = n + 1, r.Used do
		if r.At[i] then
			r.At[i] = nil
			table.insert(parts, r.Parts[i])
			table.insert(cframes, FAR)
		end
	end
	r.Used = n
end

---------------------------------------------------------------- every frame
function Actors.Step(parts, cframes)
	local eye = workspace.CurrentCamera.CFrame.Position
	for a in pairs(live) do
		if a.Duty.Rest then continue end -- (its stage does nothing in this frame either)
		local n = #parts
		pose(a, parts, cframes)
		a.Duty.Moved += #parts - n
		local c = a.Clear
		if c and a.CF then clearer(a, math.clamp((c.R - (a.CF * c.At - eye).Magnitude) / (c.R * 0.3), 0, 1)) end
	end
	for r in pairs(ropes) do
		if r.Duty.Rest then continue end
		local n = #parts
		poseRope(r, parts, cframes)
		r.Duty.Moved += #parts - n
	end
end

function Actors.Counts(): (number, number)
	local n = 0
	for _ in pairs(ropes) do n += 1 end
	return count, n
end

return Actors
