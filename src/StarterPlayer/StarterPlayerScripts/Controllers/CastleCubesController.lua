-- CastleCubesController: draws castle parts made of cubes (the castle rework, step 0: only ADMIN > TOOLS "Cube test"
-- makes any, Services.CastleTest). User requests 2026-12-31: "made of voxels and actualyl crumble as they are being
-- destroyed", "and then rebuild when they regen", "even if they are just a tiny bit left, they still need to be fully
-- destroyed before the enemy can move on".
--
-- A part is a Model tagged Data.CastleParts.Tag whose PrimaryPart is its solid box (invisible, front = -Z). The server
-- only sets attributes on it; everything you see is drawn here, on this player's machine:
--   Shape "Wall" | "Room", Style, Seed (number), Roof "Battlements" | "Pointed" | "Flat"
--   Health, MaxHealth       what stands always matches Health / MaxHealth (Util.CastleParts.Count)
--   LastHit (Vector3)       where it was last hit, in the box's space: the cubes there go first (set it before Health)
--   Carry (string)          boxes of what stands on it, in the box's space: "x0,y0,z0,x1,y1,z1;..." (goes late)
--
-- How it is drawn: a whole part is one merged mesh (CastleCubes.Bake), or a few dozen blocks while that isn't ready.
-- The first hit swaps it for single cubes that lie exactly where the mesh's cubes are. From then on it follows its
-- health: cubes light up, fall and bounce away (CastleCubes.Movers), the last row stands until 0. When the health comes
-- back, cubes fly in from the ground up; whole again, the mesh is back. A part that is already damaged when this client
-- first sees it is drawn as it stands, with no animation. Caps per quality: Data.CastleParts.Quality.
-- Nothing runs while nothing changes.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"):WaitForChild("CastleParts"))
local CastleParts = require(Shared:WaitForChild("Util"):WaitForChild("CastleParts"))
local Folder = script.Parent:WaitForChild("CastleCubes")
local Pool = require(Folder:WaitForChild("Pool"))
local Bake = require(Folder:WaitForChild("Bake"))
local Movers = require(Folder:WaitForChild("Movers"))
local Fx = require(Folder:WaitForChild("Fx"))

local Controller = {}

local BR, FA, RB, FL = Data.Break, Data.Fall, Data.Rebuild, Data.Flash
local CUBE = Data.Cube
local floor, ceil, min, max = math.floor, math.ceil, math.min, math.max
local rand = Random.new()

local parts = {} -- [Model] = rec
local busy = {} -- [rec] = true: something about it is changing
local waiting = {} -- recs to draw, first come first drawn
local singles, split, blocks = 0, 0, 0 -- cubes standing singly, parts drawn that way, blocks drawn
local booked = 0 -- cubes of the parts drawn singly, all of them: a part keeps its room for when it builds back up
local connection = nil
local clock = 0 -- seconds this has run
local quality = Data.Quality.Normal

---------------------------------------------------------------- quality
local qualityName, qualityAt = "Normal", -math.huge
local function readQuality()
	if clock - qualityAt < 2 then return end
	qualityAt = clock
	local name = "Normal"
	if Players.LocalPlayer:GetAttribute("LowFx") == true then
		name = "Low"
	elseif UserInputService.TouchEnabled and not UserInputService.MouseEnabled then
		name = "Phone"
	else
		local ok, level = pcall(function()
			return UserSettings():GetService("UserGameSettings").SavedQualityLevel.Value
		end)
		if ok and level >= Data.HighFrom then name = "High" end -- (0 = automatic)
	end
	qualityName, quality = name, Data.Quality[name]
end

---------------------------------------------------------------- drawing one part
-- rec = { Model, Box, CF, Cubes, N, Present = { [cube] = true }, Count, Draw = nil | "baked" | "blocks" | "cubes",
--   One = { [cube] = o }, Merged = { [key] = o }, Core = { o }, Copy (a merged look's parts), Look, Conns }
local function colorOf(rec, i)
	local c = rec.Cubes[i]
	return CastleParts.Color(rec.Cubes.Style, c.Role, c.Shade, c.Tint)
end

local function cubeCF(rec, i)
	local x, y, z = CastleParts.CubeFrame(rec.Cubes, i)
	return rec.CF * CFrame.new(x, y, z)
end

local function clearOne(rec)
	for i, o in pairs(rec.One) do
		Pool.Give(o)
		rec.One[i] = nil
		singles -= 1
	end
	table.clear(rec.Crooked)
end
local function clearMerged(rec)
	for key, o in pairs(rec.Merged) do
		Pool.Give(o)
		rec.Merged[key] = nil
		blocks -= 1
	end
end
local function clearCore(rec)
	for k = #rec.Core, 1, -1 do
		Pool.Give(rec.Core[k])
		rec.Core[k] = nil
	end
end
local function clearCopy(rec)
	if rec.Copy then
		Bake.Give(rec.Look, rec.Copy)
		rec.Copy, rec.Look = nil, nil
	end
end

-- the dark filling behind the joints of what stands
local function drawCore(rec)
	local dark = CastleParts.Color(rec.Cubes.Style, "Core", 1)
	local list = rec.Count > 0 and CastleParts.Core(rec.Cubes, rec.Count < rec.N and rec.Present or nil) or {}
	for k, b in ipairs(list) do
		local o = rec.Core[k]
		if o then
			Pool.Resize(o, b[4], b[5], b[6])
		else
			o = Pool.Take(b[4], b[5], b[6], dark, false, false)
			rec.Core[k] = o
		end
		Pool.Place(o, rec.CF * CFrame.new(b[1], b[2], b[3]))
	end
	for k = #rec.Core, #list + 1, -1 do
		Pool.Give(rec.Core[k])
		rec.Core[k] = nil
	end
	return #list
end

-- what stands as blocks; only blocks that changed are touched
local function drawBlocks(rec)
	local cubes = rec.Cubes
	local old, new, placed = rec.Merged, {}, 0
	if rec.Count > 0 then
		for _, b in ipairs(CastleParts.Boxes(cubes, rec.Count < rec.N and rec.Present or nil)) do
			local key = (b.X + 2) + 32 * ((b.Y + 1) + 32 * ((b.Z + 2) + 32 * (b.W + 32 * (b.H + 32 * b.D))))
			local o = old[key]
			if o then
				old[key] = nil
			else
				local x, y, z, sx, sy, sz = CastleParts.BoxFrame(cubes, b)
				local s = cubes.Stones[b.Stone]
				o = Pool.Take(sx, sy, sz, CastleParts.Color(cubes.Style, s.Role, s.Shade), s.Role == "Window")
				Pool.Place(o, rec.CF * CFrame.new(x, y, z))
				blocks += 1
				placed += 1
			end
			new[key] = o
		end
	end
	clearMerged(rec)
	rec.Merged = new
	return placed + drawCore(rec)
end

local function drawCube(rec, i)
	local _, _, _, sx, sy, sz = CastleParts.CubeFrame(rec.Cubes, i)
	local o = Pool.Take(sx, sy, sz, colorOf(rec, i), rec.Cubes[i].Role == "Window")
	Pool.Place(o, cubeCF(rec, i))
	rec.One[i] = o
	singles += 1
	return o
end

-- the whole part: its merged look, or its blocks. Returns how many parts that placed
local function drawWhole(rec)
	local look = Bake.Want(rec.Cubes)
	if rec.Draw == "cubes" then
		clearOne(rec)
		clearCore(rec)
		split -= 1
		booked -= rec.N
	end
	if look then
		if rec.Draw == "baked" then return 0 end
		clearMerged(rec)
		clearCore(rec)
		rec.Look, rec.Copy = look, Bake.Take(look)
		for k, o in ipairs(rec.Copy) do Pool.Place(o, rec.CF * look.Off[k]) end
		rec.Draw = "baked"
		return #rec.Copy
	end
	clearCopy(rec)
	rec.Draw = "blocks"
	return drawBlocks(rec)
end

-- A part that isn't whole: single cubes when its whole look is the merged one and there is room for them, else blocks.
-- The cubes are laid over a few frames (Open: those still to lay); the mesh goes once they all lie there.
local function openUp(rec)
	if rec.Draw == "cubes" or (rec.Draw == "blocks" and not rec.New) then return 0 end
	local fits = Bake.Want(rec.Cubes) ~= nil and booked + rec.N <= quality.Singles and split < quality.Split
	if not fits then
		clearCopy(rec)
		rec.Draw = "blocks"
		return drawBlocks(rec)
	end
	split += 1
	booked += rec.N
	rec.Draw = "cubes"
	rec.Open = {}
	for i in pairs(rec.Present) do table.insert(rec.Open, i) end
	return 0
end
local function openStep(rec, budget)
	local n = 0
	while n < budget and #rec.Open > 0 do
		local i = table.remove(rec.Open)
		if rec.Present[i] then
			drawCube(rec, i)
			n += 1
		end
	end
	if #rec.Open == 0 then
		rec.Open = nil
		n += drawCore(rec)
		clearCopy(rec)
	end
	return n
end

local function wipe(rec)
	Movers.Drop(rec)
	if rec.Draw == "cubes" then
		split -= 1
		booked -= rec.N
	end
	clearOne(rec)
	clearMerged(rec)
	clearCore(rec)
	clearCopy(rec)
	table.clear(rec.Up)
	rec.Draw, rec.Open, rec.Leaving, rec.Rise, rec.CloseAt = nil, nil, nil, nil, nil
	rec.Flying, rec.Redraw, rec.Built = 0, false, false
end

---------------------------------------------------------------- reading the model
local function health(rec): number
	local most = rec.Model:GetAttribute("MaxHealth")
	local now = rec.Model:GetAttribute("Health")
	if type(now) ~= "number" or type(most) ~= "number" or most <= 0 then return 1 end
	return math.clamp(now / most, 0, 1)
end

local function readCarry(rec)
	local text = rec.Model:GetAttribute("Carry")
	local list = {}
	if type(text) == "string" then
		for box in text:gmatch("[^;]+") do
			local n = {}
			for v in box:gmatch("[^,]+") do table.insert(n, tonumber(v)) end
			if #n == 6 then
				table.insert(list, { Min = Vector3.new(n[1], n[2], n[3]), Max = Vector3.new(n[4], n[5], n[6]) })
			end
		end
	end
	rec.Carry = list
	rec.Stale, rec.Last = true, nil
end

local function addHit(rec)
	local at = rec.Model:GetAttribute("LastHit")
	if typeof(at) ~= "Vector3" then return end
	for k, h in ipairs(rec.Hits) do
		if (h - at).Magnitude < BR.HitApart then
			table.remove(rec.Hits, k) -- the same spot again: it stays the newest
			table.insert(rec.Hits, h)
			return
		end
	end
	table.insert(rec.Hits, at)
	if #rec.Hits > BR.HitsKept then table.remove(rec.Hits, 1) end
	rec.Stale = true
end

-- the order the cubes go in from here on
local function makeOrder(rec)
	if #rec.Hits == 0 then addHit(rec) end -- (hit in the same spot as before it was rebuilt: no change to hear of)
	rec.Order = CastleParts.Order(rec.Cubes, rec.Hits, rec.Carry, rec.Count < rec.N and rec.Present or nil)
	rec.Head, rec.OrderAt, rec.Stale, rec.Changed = 1, clock, false, false
end

local function wanted(rec, frac): number -- how many cubes stand at this health
	if frac >= 1 then return rec.N end
	if frac <= 0 then return 0 end
	-- the last row counted on the whole part, not on what stands: else it would change while cubes go and come
	if not rec.Last then rec.Last = CastleParts.Order(rec.Cubes, nil, rec.Carry).Last end
	return CastleParts.Count(rec.N, rec.Last, frac)
end

-- as it stands right now, with no animation (first seen, moved, another look)
local function drawNow(rec)
	wipe(rec)
	rec.New = true
	local n = #rec.Cubes
	rec.N, rec.Count = n, n
	rec.Order = nil
	table.clear(rec.Present)
	for i = 1, n do rec.Present[i] = true end
	local want = wanted(rec, health(rec))
	if want < n then makeOrder(rec) end
	if want == 0 then
		table.clear(rec.Present)
		rec.Count = 0
	elseif want < n then
		for k = 1, n - want do rec.Present[rec.Order[k]] = nil end
		rec.Head, rec.Count = n - want + 1, want
	end
	local placed
	if want == n then
		placed = drawWhole(rec)
	elseif want == 0 then
		placed = 0
		rec.Draw = "blocks"
	else
		placed = openUp(rec)
	end
	rec.New = false
	busy[rec] = true
	return placed
end

---------------------------------------------------------------- crumbling and building up, one tick of one part
local function onScreen(rec): boolean
	local cam = workspace.CurrentCamera
	if not cam then return false end
	local at = rec.CF.Position
	local away = (cam.CFrame.Position - at).Magnitude
	if away > Data.Fx.Far then return false end
	if away < Data.Fx.Near then return true end
	local _, seen = cam:WorldToViewportPoint(at)
	return seen
end

-- one cube of the part goes: into the air when there is room and someone sees it, else it just goes
local function letGo(rec, i, seen, lump, delay)
	local o = rec.One[i]
	rec.One[i], rec.Crooked[i] = nil, nil
	if o then singles -= 1 end
	if not seen or Movers.Count() >= quality.Moving then
		if o then Pool.Give(o) end
		return false
	end
	local cf = cubeCF(rec, i)
	if not o then
		local _, _, _, sx, sy, sz = CastleParts.CubeFrame(rec.Cubes, i)
		o = Pool.Take(sx, sy, sz, colorOf(rec, i), rec.Cubes[i].Role == "Window", false)
	end
	-- away from the part's middle, most of all where it was hit
	local c, n = rec.Cubes[i], rec.Cubes.Cells
	local lx, lz = (c.X + 0.5) / n[1] - 0.5, (c.Z + 0.5) / n[3] - 0.5
	local hit = rec.Hits[#rec.Hits]
	if hit then
		lx += hit.X / (n[1] * CUBE)
		lz += hit.Z / (n[3] * CUBE)
	end
	local len = math.sqrt(lx * lx + lz * lz)
	if len < 0.05 then lx, lz, len = rand:NextNumber() - 0.5, rand:NextNumber() - 0.5, 0.5 end
	local out = rand:NextNumber(FA.Out[1], FA.Out[2]) * (lump and FA.Lump or 1) / len
	local dir = rec.CF:VectorToWorldSpace(Vector3.new(lx * out + rand:NextNumber(-1, 1), 0, lz * out + rand:NextNumber(-1, 1)))
	Pool.Paint(o, colorOf(rec, i))
	Pool.Shade(o, false)
	Movers.Fall(o, cf.X, cf.Y, cf.Z, cf.Rotation, rec.Floor, dir.X, rand:NextNumber(FA.Up[1], FA.Up[2]), dir.Z, delay)
	return true
end

local function crumble(rec, extra, seen)
	if not rec.Order or rec.Changed or (rec.Stale and clock - rec.OrderAt >= BR.HitsEvery) then makeOrder(rec) end
	local lump = extra >= BR.Chunk * rec.N
	local k = lump and extra or min(extra, max(1, ceil(extra * BR.Tick / BR.CatchUp)))
	local list, order = {}, rec.Order
	for _ = 1, k do
		local i = order[rec.Head]
		if not i then break end
		rec.Head += 1
		rec.Present[i] = nil
		rec.Count -= 1
		list[#list + 1] = i
		local o = rec.One[i]
		if o and quality.Hot and seen then
			Pool.Paint(o, o.C:Lerp(FL.Color, FL.Hot))
			o.Flash = nil
		end
	end
	rec.Leaving, rec.Lump = list, lump
	rec.Rise = nil
end

-- the cubes that lit up a tick ago go now, and what stands is drawn again without them
local function leave(rec, seen)
	local list = rec.Leaving
	rec.Leaving = nil
	local flew, sx, sy, sz = 0, 0, 0, 0
	for _, i in ipairs(list) do
		if letGo(rec, i, seen, rec.Lump, rand:NextNumber() * BR.Tick * 0.6) then flew += 1 end
		local c = rec.Cubes[i]
		sx, sy, sz = sx + c.X, sy + c.Y, sz + c.Z
	end
	if seen and #list > 0 then
		local n, cells = #list, rec.Cubes.Cells
		local at = rec.CF * Vector3.new((sx / n + 0.5 - cells[1] / 2) * CUBE, (sy / n + 0.5 - cells[2] / 2) * CUBE, (sz / n + 0.5 - cells[3] / 2) * CUBE)
		Fx.Broke(at, n, rec.Lump, quality.Dust)
	end
end

local function crooked(rec) -- the next ones to go sit loose
	for k = rec.Head, min(rec.Head + BR.Loose - 1, #rec.Order - rec.Order.Last) do
		local i = rec.Order[k]
		local o = rec.One[i]
		if o and not rec.Crooked[i] then
			rec.Crooked[i] = true
			local t, s = math.rad(BR.LooseTilt), BR.LooseShift
			Pool.Place(o, cubeCF(rec, i) * CFrame.new(rand:NextNumber(-s, s), 0, rand:NextNumber(-s, s))
				* CFrame.Angles(rand:NextNumber(-t, t), rand:NextNumber(-t, t), rand:NextNumber(-t, t)))
		end
	end
end

local function build(rec, missing, seen)
	if not rec.Rise then
		local there = table.clone(rec.Present)
		for i in pairs(rec.Up) do there[i] = true end
		rec.Rise, rec.RiseHead, rec.Owed = CastleParts.Rise(rec.Cubes, there), 1, 0
		rec.Rate = #rec.Rise / max(RB.Seconds - RB.Fly, 0.1)
	end
	rec.Owed += rec.Rate * BR.Tick
	local k = min(missing, floor(rec.Owed))
	rec.Owed -= k
	local cells = rec.Cubes.Cells
	for _ = 1, k do
		local i = rec.Rise[rec.RiseHead]
		if not i then break end
		rec.RiseHead += 1
		if seen and Movers.Count() < quality.Moving then
			local _, _, _, sx, sy, sz = CastleParts.CubeFrame(rec.Cubes, i)
			local o = Pool.Take(sx, sy, sz, colorOf(rec, i), rec.Cubes[i].Role == "Window", false)
			-- out of the ground outside the nearest side
			local c = rec.Cubes[i]
			local lx, lz = (c.X + 0.5 - cells[1] / 2) * CUBE, (c.Z + 0.5 - cells[3] / 2) * CUBE
			local hx, hz = cells[1] * CUBE / 2, cells[3] * CUBE / 2
			local far = rand:NextNumber(RB.From[1], RB.From[2])
			if hx - math.abs(lx) < hz - math.abs(lz) then
				lx = (lx < 0 and -1 or 1) * (hx + far)
			else
				lz = (lz < 0 and -1 or 1) * (hz + far)
			end
			local from = rec.CF * Vector3.new(lx + rand:NextNumber(-1, 1), 0, lz + rand:NextNumber(-1, 1))
			rec.Up[i] = true
			rec.Flying += 1
			Movers.Fly(o, from.X, rec.Floor - CUBE / 2, from.Z, cubeCF(rec, i), rand:NextNumber() * BR.Tick, rec, i)
		else
			rec.Present[i] = true
			rec.Count += 1
			rec.Changed, rec.Redraw = true, true
			if rec.Draw == "cubes" and not rec.One[i] then drawCube(rec, i) end
		end
	end
	rec.Built = true
	if seen and k > 0 then Fx.Built(rec.CF.Position) end
end

Movers.Landed = function(rec, i, o, to)
	if not rec or not parts[rec.Model] then Pool.Give(o) return end
	rec.Up[i] = nil
	rec.Flying -= 1
	rec.Present[i] = true
	rec.Count += 1
	rec.Changed, rec.Redraw = true, true
	if rec.Draw == "cubes" and not rec.One[i] then
		rec.One[i] = o
		singles += 1
		Pool.Place(o, to)
		Pool.Shade(o, true)
		Movers.Flash(o, colorOf(rec, i))
	else
		Pool.Give(o)
	end
end
Movers.Lost = function(rec, i)
	rec.Up[i] = nil
	rec.Flying -= 1
	rec.Rise = nil
end

-- one tick; returns true when the part is at rest
local function tick(rec): boolean
	local seen = onScreen(rec)
	if rec.Leaving then
		leave(rec, seen)
		rec.Redraw = true
	end
	if rec.Redraw then -- before the next ones are picked: those stay on screen, lit up, for one tick more
		rec.Redraw = false
		if rec.Draw == "cubes" then drawCore(rec) elseif rec.Draw == "blocks" then drawBlocks(rec) end
	end
	local frac = health(rec)
	local want = wanted(rec, frac)
	local over = rec.Count + rec.Flying - want
	if over > 0 and rec.Flying > 0 then
		over -= Movers.Recall(rec, over)
	end
	if over > 0 then
		openUp(rec)
		if rec.Open then return false end -- its cubes are still being laid
		crumble(rec, over, seen)
	elseif over < 0 then
		openUp(rec)
		if rec.Open then return false end
		build(rec, -over, seen)
	end
	if rec.Count == rec.N and rec.Flying == 0 and not rec.Leaving then
		rec.CloseAt = rec.CloseAt or clock + FL.Step * (#FL.Land + 1) -- the last flash plays out first
		if clock < rec.CloseAt then return false end
		rec.CloseAt = nil
		if rec.Built and seen then Fx.Done(rec.CF.Position) end
		rec.Built = false
		drawWhole(rec)
		rec.Order, rec.Rise = nil, nil
		table.clear(rec.Hits)
		return true
	end
	rec.CloseAt = nil
	if rec.Draw == "cubes" and rec.Order and not rec.Changed and over >= 0 and rec.Flying == 0 then crooked(rec) end
	return not rec.Leaving and not rec.Redraw and rec.Flying == 0 and rec.Count == want
end

---------------------------------------------------------------- the frame
local meter = nil :: any
local quietSince = 0

local function step(dt: number)
	local began = os.clock()
	clock += dt
	readQuality()
	local budget = quality.Setup
	while budget > 0 and #waiting > 0 do
		local rec = table.remove(waiting, 1)
		rec.Queued = false
		if parts[rec.Model] == rec then budget -= drawNow(rec) end
	end
	for rec in pairs(busy) do
		if rec.Queued then
			-- drawn anew in a moment
		elseif rec.Open then
			if budget > 0 then
				budget -= openStep(rec, budget)
				rec.Next = clock + BR.Tick * (0.3 + 0.7 * rec.Beat)
			end
		elseif clock >= rec.Next then
			rec.Next = clock + BR.Tick
			if tick(rec) then busy[rec] = nil end
		end
	end
	Movers.Step(dt)
	local moved = Pool.Flush()
	Pool.Trim(max(Data.Pool.Keep, quality.Singles), Data.Pool.TrimAFrame)
	Bake.Cool()
	if meter then meter(dt, os.clock() - began, moved) end
	if next(busy) == nil and #waiting == 0 and not Movers.Busy() and moved == 0 and not meter then
		connection:Disconnect()
		connection = nil
		quietSince += 1
		local mark = quietSince
		task.delay(Data.Pool.TrimAfter, function()
			if mark == quietSince and not connection then
				Pool.Trim(next(parts) and Data.Pool.Keep or 0)
				Bake.Trim()
			end
		end)
	end
end

local function wake()
	if not connection then
		quietSince += 1
		connection = RunService.Heartbeat:Connect(step)
	end
end

local function redo(rec) -- draw it from scratch, soon
	if not rec.Queued then
		rec.Queued = true
		waiting[#waiting + 1] = rec
	end
	wake()
end

-- Parts that take hits together tick in different frames: each has its own beat, a share of a tick
local beat = 0
local function touch(rec)
	if not busy[rec] then
		beat = (beat + 1) % BR.Beats
		rec.Beat = beat / BR.Beats
		rec.Next = max(rec.Next, clock + BR.Tick * rec.Beat)
		busy[rec] = true
	end
	wake()
end

---------------------------------------------------------------- parts come and go
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Include

local function look(rec)
	local m = rec.Model
	rec.Last = nil
	rec.Cubes = CastleParts.Cubes(m:GetAttribute("Shape") or "Wall", m:GetAttribute("Style"), m:GetAttribute("Seed"), m:GetAttribute("Roof"))
end

local function place(rec)
	rec.CF = rec.Box.CFrame
	ray.FilterDescendantsInstances = { workspace.Terrain }
	local hit = workspace:Raycast(rec.CF.Position, Vector3.new(0, -200, 0), ray)
	rec.Floor = hit and hit.Position.Y or rec.CF.Y - rec.Box.Size.Y / 2
end

local LOOK = { Shape = true, Style = true, Seed = true, Roof = true }

local function remove(model)
	local rec = parts[model]
	if not rec then return end
	parts[model] = nil
	busy[rec] = nil
	for _, c in ipairs(rec.Conns) do c:Disconnect() end
	wipe(rec)
	wake() -- (the parts it gave back are parked by the next frame's flush)
end

local function add(model)
	if parts[model] or not model:IsA("Model") or not model:IsDescendantOf(workspace) then return end
	local box = model.PrimaryPart
	if not box then -- its box hasn't come yet
		local c
		c = model:GetPropertyChangedSignal("PrimaryPart"):Connect(function()
			c:Disconnect()
			if CollectionService:HasTag(model, Data.Tag) then add(model) end
		end)
		return
	end
	local rec = {
		Model = model, Box = box, Present = {}, Count = 0, N = 0, Flying = 0, Up = {}, One = {}, Merged = {}, Core = {},
		Crooked = {}, Hits = {}, Next = 0, Beat = rand:NextNumber(), OrderAt = 0, Conns = {},
	}
	parts[model] = rec
	look(rec)
	place(rec)
	readCarry(rec)
	addHit(rec)
	table.insert(rec.Conns, model.AttributeChanged:Connect(function(name)
		if name == "Health" or name == "MaxHealth" then
			touch(rec)
		elseif name == "LastHit" then
			addHit(rec)
		elseif name == "Carry" then
			readCarry(rec)
		elseif LOOK[name] then
			look(rec)
			redo(rec)
		end
	end))
	table.insert(rec.Conns, box:GetPropertyChangedSignal("CFrame"):Connect(function()
		place(rec)
		redo(rec)
	end))
	redo(rec)
end

Bake.Ready = function(cubes) -- the parts that waited for this look, if they are whole and at rest
	for _, rec in pairs(parts) do
		if rec.Cubes == cubes and rec.Draw == "blocks" and rec.Count == rec.N then touch(rec) end
	end
end

---------------------------------------------------------------- numbers
function Controller.Stats()
	local n = 0
	for _ in pairs(parts) do n += 1 end
	local ready, wait, failed, copies = Bake.Stats()
	return {
		Parts = n, Singles = singles, Split = split, Blocks = blocks, Moving = Movers.Count(), Merged = copies,
		LooksReady = ready, LooksWaiting = wait, LooksFailed = failed, Made = Pool.Made, Used = Pool.Used, Free = Pool.Free(),
		Quality = qualityName, Running = connection ~= nil,
	}
end

function Controller:Start()
	local Meter = require(Folder:WaitForChild("Meter"))
	local function metering() -- while the test runs (workspace attribute CubeTest = its phase), numbers once a second
		local on = workspace:GetAttribute("CubeTest") ~= nil
		if on and not meter then
			meter = Meter.Start(Controller.Stats)
			wake()
		elseif not on then
			meter = nil
		end
	end
	workspace:GetAttributeChangedSignal("CubeTest"):Connect(metering)
	metering()
	workspace:GetAttributeChangedSignal("CubeBake"):Connect(function() -- merged looks on or off
		for _, rec in pairs(parts) do redo(rec) end
	end)
	CollectionService:GetInstanceAddedSignal(Data.Tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(Data.Tag):Connect(remove)
	for _, model in ipairs(CollectionService:GetTagged(Data.Tag)) do add(model) end
end

return Controller
