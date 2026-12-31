-- CastleCubesController: draws castle parts made of cubes (the castle rework, step 0: only ADMIN > TOOLS "Cube test"
-- makes any, Services.CastleTest). User requests 2026-12-31: "made of voxels and actualyl crumble as they are being
-- destroyed", "and then rebuild when they regen", "even if they are just a tiny bit left, they still need to be fully
-- destroyed before the enemy can move on".
--
-- A part is a Model tagged Data.CastleParts.Tag whose PrimaryPart is its solid box (invisible, front = -Z). The server
-- only sets attributes on it; everything you see is drawn here, on this player's machine:
--   Shape "Wall" | "Room", Style, Seed (number), Roof "Battlements" | "Pointed" | "Flat"
--   Open (string)           a room's sides with a doorway, "1,3" (1 = front, 2 = right, 3 = back, 4 = left; "" = none; missing =
--                           the front); the others have a window
--   Hatch, HatchBelow       true = a hole in its ceiling and a ladder up; a hole in its floor, over the ladder of the room below
--   Health, MaxHealth       what stands always matches Health / MaxHealth (Util.CastleParts.Count)
--   LastHit (Vector3)       where it was last hit, in the box's space: the cubes there go first (set it before Health)
--   Theme (string), Tier    what a room is furnished as ("" = nothing) and how rich (CastleCubes.Decor)
--   Carry (string)          boxes of what stands on it, in the box's space: "x0,y0,z0,x1,y1,z1;..." (goes late)
--
-- How it is drawn (CastleCubes.Draw): what is whole is a mesh, baked in Studio (CastleCubes.Bake); where cubes go, that
-- section of the part (about 4 x 4 x 4 studs) is drawn stone by stone, in the same places and colours. A part follows its
-- health: cubes light up, fall and bounce away (CastleCubes.Movers), the last rows stand until 0. When the health comes
-- back, cubes fly in from the ground up. What stands in a room (CastleCubes.Decor) goes and comes with it. A part that is
-- already damaged when this client first sees it is drawn as it stands, with no animation. Caps per quality:
-- Data.CastleParts.Quality. Nothing runs while nothing changes.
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
local Draw = require(Folder:WaitForChild("Draw"))
local Decor = require(Folder:WaitForChild("Decor"))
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
	Draw.Most, Decor.Rooms, Decor.Moving = quality.Singles - BR.Spare, quality.Rooms, quality.Moving
end

-- rec = { Model, Box, CF, Floor = the ground's height, Cubes, N = how many, Present = { [cube] = true } and Count = what
--   stands (a cube about to go counts as gone, one that flies in doesn't stand yet), Up = { [cube] = true } and Flying =
--   those that fly in, Leaving = { cubes that go at the next tick }, Lit = { { cube, until } } (just landed), Crooked,
--   Order, Head = the next one to go, Rise = those to come, More = Draw is still getting its change ready (the screen shows it
--   as it was before, and nothing else about it changes until then), Falls = cubes that fall once that is shown; the rest is Draw's }
local falls = 0 -- cubes in all the Falls
local function wipe(rec)
	Movers.Drop(rec)
	for _, f in ipairs(rec.Falls) do Pool.Give(f[1]) end
	falls -= #rec.Falls
	table.clear(rec.Falls)
	Draw.Wipe(rec)
	table.clear(rec.Up)
	table.clear(rec.Lit)
	table.clear(rec.Crooked)
	rec.Leaving, rec.Rise, rec.More = nil, nil, nil
	rec.Flying, rec.Built = 0, false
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
	-- the last rows counted on the whole part, not on what stands: else it would change while cubes go and come
	if not rec.Last then
		rec.Last = #rec.Carry == 0 and rec.Cubes.Stay or CastleParts.Order(rec.Cubes, nil, rec.Carry).Last
	end
	return CastleParts.Count(rec.N, rec.Last, frac)
end

local function refresh(rec)
	rec.More = not Draw.Refresh(rec)
	if rec.More then return end
	for _, f in ipairs(rec.Falls) do
		f[1].Shown = true
		Movers.Fall(table.unpack(f))
	end
	falls -= #rec.Falls
	table.clear(rec.Falls)
end

-- as it stands right now, with no animation (first seen, moved, another look; what was there before stays until this is ready)
local function drawNow(rec)
	wipe(rec)
	rec.Cubes, rec.NewCubes = rec.NewCubes or rec.Cubes, nil
	local n = rec.Cubes.N
	rec.N, rec.Count = n, n
	rec.Order, rec.Last = nil, nil
	table.clear(rec.Present)
	for i = 1, n do rec.Present[i] = true end
	local want = wanted(rec, health(rec))
	if want < n then
		makeOrder(rec)
		if want == 0 then table.clear(rec.Present) end
		for k = 1, n - want do rec.Present[rec.Order[k]] = nil end
		rec.Head, rec.Count = n - want + 1, want
	end
	rec.TickAt = clock
	Draw.Start(rec)
	refresh(rec)
	Decor.Set(rec)
	busy[rec] = true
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

-- which of n cubes fly while the others just go or come: as many as there is room for in the air, spread evenly
local function flyers(n: number, seen: boolean): number
	if not seen then return 0 end
	return min(n, max(0, ceil((quality.Moving - Movers.Count() - falls) * BR.Share)))
end
local function flies(k: number, n: number, most: number): boolean -- is the k-th of n one of those?
	return floor(k * most / n) > floor((k - 1) * most / n)
end

-- one cube goes into the air
local function throw(rec, i, lump, delay)
	local cf = Draw.CubeCF(rec, i)
	local o = Draw.Lift(rec, i) or Draw.CubePart(rec, i, false)
	-- away from the part's middle, most of all where it was hit
	local cubes = rec.Cubes
	local n = cubes.Cells
	local lx, lz = (cubes.X[i] + 0.5) / n[1] - 0.5, (cubes.Z[i] + 0.5) / n[3] - 0.5
	local hit = rec.Hits[#rec.Hits]
	if hit then
		lx += hit.X / (n[1] * CUBE)
		lz += hit.Z / (n[3] * CUBE)
	end
	local len = math.sqrt(lx * lx + lz * lz)
	if len < 0.05 then lx, lz, len = rand:NextNumber() - 0.5, rand:NextNumber() - 0.5, 0.5 end
	local out = rand:NextNumber(FA.Out[1], FA.Out[2]) * (lump and FA.Lump or 1) / len
	local dir = rec.CF:VectorToWorldSpace(Vector3.new(lx * out + rand:NextNumber(-1, 1), 0, lz * out + rand:NextNumber(-1, 1)))
	Pool.Paint(o, CastleParts.StoneColor(cubes, cubes.Of[i]))
	Pool.Shade(o, false)
	local up = rand:NextNumber(FA.Up[1], FA.Up[2])
	if o.Shown then
		Movers.Fall(o, cf.X, cf.Y, cf.Z, cf.Rotation, rec.Floor, dir.X, up, dir.Z, delay)
	else -- (the stone it was in is still there as it was)
		falls += 1
		table.insert(rec.Falls, { o, cf.X, cf.Y, cf.Z, cf.Rotation, rec.Floor, dir.X, up, dir.Z, delay })
	end
end

-- picks the next `extra` cubes to go; those that will fly light up for a tick. dt = seconds since its last turn
local function crumble(rec, extra, seen, dt)
	if not rec.Order or rec.Changed or (rec.Stale and clock - rec.OrderAt >= BR.HitsEvery) then makeOrder(rec) end
	local lump = extra >= BR.Chunk * rec.N
	local k = lump and extra or min(extra, max(1, ceil(extra * dt / BR.CatchUp)))
	local list, order = {}, rec.Order
	for _ = 1, k do
		local i = order[rec.Head]
		if not i then break end
		rec.Head += 1
		rec.Present[i] = nil
		rec.Count -= 1
		rec.Crooked[i] = nil
		list[#list + 1] = i
	end
	local n = #list
	local fly = flyers(n, seen)
	for q, i in ipairs(list) do
		if flies(q, n, fly) and (rec.One[i] or Draw.Singles < Draw.Most) then
			local o = Draw.Single(rec, i)
			if quality.Hot then Pool.Paint(o, o.C:Lerp(FL.Color, FL.Hot)) end
			o.Flash = nil
		end
	end
	list.N = n
	rec.Leaving, rec.Lump, rec.Fly = list, lump, fly
	rec.Rise = nil
end

-- health came back before the cubes that were picked had gone: the last n of them stay (or one would fall out of a whole wall)
local function stay(rec, n)
	for _ = 1, min(n, #rec.Leaving) do
		local i = table.remove(rec.Leaving)
		rec.Present[i] = true
		rec.Count += 1
		rec.Changed = true
		Draw.Back(rec, i)
	end
end

-- the cubes that were picked a tick ago go now
local function leave(rec, seen)
	local list = rec.Leaving
	rec.Leaving = nil
	local n, cubes = #list, rec.Cubes
	local fly = seen and rec.Fly or 0
	local sx, sy, sz = 0, 0, 0
	for q, i in ipairs(list) do
		if flies(q, list.N, fly) and Movers.Count() + falls < quality.Moving then
			throw(rec, i, rec.Lump, rand:NextNumber() * BR.Tick * 0.6)
		else
			local o = Draw.Lift(rec, i)
			if o then Draw.Drop(rec, o) end
		end
		sx, sy, sz = sx + cubes.X[i], sy + cubes.Y[i], sz + cubes.Z[i]
	end
	if seen and n > 0 then
		local cells = cubes.Cells
		local at = rec.CF * Vector3.new((sx / n + 0.5 - cells[1] / 2) * CUBE, (sy / n + 0.5 - cells[2] / 2) * CUBE, (sz / n + 0.5 - cells[3] / 2) * CUBE)
		Fx.Broke(at, n, rec.Lump, quality.Dust)
	end
end

local function crooked(rec) -- the next ones to go sit loose
	for k = rec.Head, min(rec.Head + BR.Loose - 1, #rec.Order - rec.Order.Last) do
		local i = rec.Order[k]
		if not rec.Crooked[i] and rec.Solid[i] and Draw.Singles < Draw.Most then
			rec.Crooked[i] = true
			local t, s = math.rad(BR.LooseTilt), BR.LooseShift
			Draw.Single(rec, i, nil, Draw.CubeCF(rec, i) * CFrame.new(rand:NextNumber(-s, s), 0, rand:NextNumber(-s, s))
				* CFrame.Angles(rand:NextNumber(-t, t), rand:NextNumber(-t, t), rand:NextNumber(-t, t)))
		end
	end
end

local function build(rec, missing, seen, dt)
	for i in pairs(rec.Crooked) do -- what sat loose sits right again
		Draw.Back(rec, i)
		rec.Crooked[i] = nil
	end
	local cubes = rec.Cubes
	if not rec.Rise then
		local there = table.clone(rec.Present)
		for i in pairs(rec.Up) do there[i] = true end
		rec.Rise, rec.RiseHead, rec.Owed = CastleParts.Rise(cubes, there), 1, 0
		rec.Rate = #rec.Rise / max(RB.Seconds - RB.Fly, 0.1)
	end
	rec.Owed += rec.Rate * dt
	local k = min(missing, floor(rec.Owed), #rec.Rise - rec.RiseHead + 1)
	rec.Owed -= k
	-- (a cube that has landed is a part of its own for a while, longer on a slow machine: no more fly than there is room for then)
	local fly = min(flyers(k, seen), max(0, Draw.Most - Draw.Singles - Movers.Count()))
	local cells = cubes.Cells
	for q = 1, k do
		local i = rec.Rise[rec.RiseHead]
		rec.RiseHead += 1
		if flies(q, k, fly) then
			local o = Draw.CubePart(rec, i, false)
			-- out of the ground outside the nearest side
			local lx, lz = (cubes.X[i] + 0.5 - cells[1] / 2) * CUBE, (cubes.Z[i] + 0.5 - cells[3] / 2) * CUBE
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
			Movers.Fly(o, from.X, rec.Floor - CUBE / 2, from.Z, Draw.CubeCF(rec, i), rand:NextNumber() * BR.Tick, rec, i)
		else
			rec.Present[i] = true
			rec.Count += 1
			rec.Changed = true
			Draw.Back(rec, i)
		end
	end
	rec.Built = true
	if seen and k > 0 then Fx.Built(rec.CF.Position) end
end

Movers.Landed = function(rec, i, o, to)
	if not rec or not parts[rec.Model] or not rec.Sec then Pool.Give(o) return end
	rec.Up[i] = nil
	rec.Flying -= 1
	rec.Present[i] = true
	rec.Count += 1
	rec.Changed = true
	Draw.Single(rec, i, o)
	Pool.Place(o, to)
	Pool.Shade(o, true)
	Movers.Flash(o, CastleParts.StoneColor(rec.Cubes, rec.Cubes.Of[i]))
	table.insert(rec.Lit, { i, clock + FL.Step * #FL.Land })
end
Movers.Lost = function(rec, i)
	rec.Up[i] = nil
	rec.Flying -= 1
	rec.Rise = nil
end

-- one tick; returns true when the part is at rest
local function tick(rec): boolean
	local seen = onScreen(rec)
	local dt = math.clamp(clock - rec.TickAt, BR.Tick, BR.Longest) -- (its turn comes later when there is a lot to do)
	rec.TickAt = clock
	local want = wanted(rec, health(rec))
	if rec.Leaving then
		stay(rec, max(0, want - rec.Count - rec.Flying))
		leave(rec, seen)
	end
	local lit = rec.Lit
	while lit[1] and lit[1][2] <= clock do -- what landed has stopped glowing: part of its stone from now on
		local i = table.remove(lit, 1)[1]
		if rec.Present[i] and not rec.Crooked[i] then Draw.Back(rec, i) end
	end
	local over = rec.Count + rec.Flying - want
	if over > 0 and rec.Flying > 0 then over -= Movers.Recall(rec, over) end
	if over > 0 then
		crumble(rec, over, seen, dt)
		if #rec.Leaving > rec.N * BR.AtOnce then leave(rec, seen) end -- (not worth drawing what is left for one more tick)
	elseif over < 0 then
		build(rec, -over, seen, dt)
	elseif rec.Count < rec.N and rec.Count > 0 and rec.Flying == 0 and #lit == 0 then
		if not rec.Order or rec.Changed then makeOrder(rec) end
		crooked(rec)
	end
	if rec.Improve then
		rec.Improve = nil
		Draw.Improve(rec)
	end
	refresh(rec)
	local rest = not rec.Leaving and rec.Flying == 0 and #lit == 0 and rec.Count == want
	Decor.Update(rec, rest)
	if not rest then return false end
	if rec.Count == rec.N then
		if rec.Built and seen then Fx.Done(rec.CF.Position) end
		rec.Built = false
		rec.Order, rec.Rise = nil, nil
		table.clear(rec.Hits)
	end
	return true
end

---------------------------------------------------------------- the frame
local meter = nil :: any
local quietSince = 0

-- a part's cubes: worked out a little a frame when nobody needed this look before
local maker = nil :: any
local sliceEnd = 0
local function pause()
	if os.clock() >= sliceEnd then coroutine.yield() end
end
local function findCubes(rec): boolean -- true when they are there
	local w = rec.Want
	if not w then return true end
	if not maker or maker.For ~= w then
		maker = { For = w, Thread = coroutine.create(function()
			local cubes = CastleParts.Cubes(w[1], w[2], w[3], w[4], pause, w[5])
			Bake.Load(cubes, pause)
			pause()
			CastleParts.Rise(cubes, nil, pause)
			return cubes
		end) }
	end
	sliceEnd = os.clock() + Data.Bake.Slice
	local ok, cubes = coroutine.resume(maker.Thread)
	if coroutine.status(maker.Thread) ~= "dead" then return false end
	maker = nil
	if not ok then error(cubes) end
	rec.NewCubes, rec.Want = cubes, nil
	return true
end

local due = {} -- the parts that change in this frame, the longest waiting first
local function late(a, b): boolean
	return a.Next < b.Next
end

local function step(dt: number)
	local began = os.clock()
	clock += dt
	readQuality()
	Draw.Budget, Draw.Till = quality.Setup, began + BR.Slice
	for rec in pairs(busy) do -- what is half ready first
		if rec.More and not rec.Queued then due[#due + 1] = rec end
	end
	if #due > 1 then table.sort(due, late) end
	for _, rec in ipairs(due) do
		if os.clock() > Draw.Till then break end
		refresh(rec)
	end
	table.clear(due)
	while Draw.Budget > 0 and os.clock() < Draw.Till and #waiting > 0 do
		local rec = waiting[1]
		if parts[rec.Model] == rec and not findCubes(rec) then break end -- (it takes a few frames)
		table.remove(waiting, 1)
		rec.Queued = false
		if parts[rec.Model] == rec then drawNow(rec) end
	end
	for rec in pairs(busy) do
		if not rec.Queued and not rec.More and clock >= rec.Next then due[#due + 1] = rec end -- (Queued: drawn anew in a moment)
	end
	if #due > 1 then table.sort(due, late) end
	for _, rec in ipairs(due) do
		if os.clock() > Draw.Till then break end
		rec.Next = clock + BR.Tick
		if tick(rec) and not rec.More then busy[rec] = nil end
	end
	table.clear(due)
	Decor.Step(dt)
	Movers.Step(dt)
	local moved = Pool.Flush()
	Pool.Trim(max(Data.Pool.Keep, quality.Singles), Data.Pool.TrimAFrame)
	if meter then meter(dt, os.clock() - began, moved) end
	if next(busy) == nil and #waiting == 0 and not Movers.Busy() and not Decor.Busy() and moved == 0 and not meter then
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
		rec.TickAt = clock
		busy[rec] = true
	end
	wake()
end

---------------------------------------------------------------- parts come and go
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Include

local function look(rec)
	local m = rec.Model
	rec.Want = {
		m:GetAttribute("Shape") or "Wall", m:GetAttribute("Style"), m:GetAttribute("Seed"), m:GetAttribute("Roof"),
		CastleParts.Ways(m:GetAttribute("Open"), m:GetAttribute("Hatch"), m:GetAttribute("HatchBelow")),
	}
end

local function place(rec)
	rec.CF = rec.Box.CFrame
	ray.FilterDescendantsInstances = { workspace.Terrain }
	local hit = workspace:Raycast(rec.CF.Position, Vector3.new(0, -200, 0), ray)
	rec.Floor = hit and hit.Position.Y or rec.CF.Y - rec.Box.Size.Y / 2
end

local LOOK = { Shape = true, Style = true, Seed = true, Roof = true, Open = true, Hatch = true, HatchBelow = true }
local DECOR = { Theme = true, Tier = true }

local function remove(model)
	local rec = parts[model]
	if not rec then return end
	parts[model] = nil
	busy[rec] = nil
	for _, c in ipairs(rec.Conns) do c:Disconnect() end
	Decor.Drop(rec)
	wipe(rec)
	Draw.Show(rec)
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
		Model = model, Box = box, Present = {}, Count = 0, N = 0, Flying = 0, Up = {}, Lit = {}, Crooked = {},
		Put = {}, Off = {}, Falls = {}, Hits = {}, Next = 0, TickAt = 0, Beat = rand:NextNumber(), OrderAt = 0, Conns = {},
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
		elseif DECOR[name] then
			if rec.Sec then Decor.Set(rec) end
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

Decor.Wake = wake

Bake.Ready = function(name) -- the parts that waited for this mesh
	for _, rec in pairs(parts) do
		if rec.Sec then
			for _, look in ipairs(rec.Cubes.Looks) do
				if look.Name == name then
					rec.Improve = true
					touch(rec)
				end
			end
		end
	end
end

---------------------------------------------------------------- numbers
function Controller.Stats()
	local n, changing = 0, #waiting
	for _ in pairs(parts) do n += 1 end
	for rec in pairs(busy) do if not rec.Queued then changing += 1 end end
	local ready, wait, failed, copies = Bake.Stats()
	return {
		Parts = n, Singles = Draw.Singles, Split = Draw.Split, Blocks = Draw.Blocks, Moving = Movers.Count(), Merged = copies,
		LooksReady = ready, LooksWaiting = wait, LooksFailed = failed, Made = Pool.Made, Used = Pool.Used, Free = Pool.Free(),
		Quality = qualityName, Running = connection ~= nil, Busy = changing, Decor = Decor.Count(),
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
	workspace:GetAttributeChangedSignal("CubeBake"):Connect(function() -- the test's switch: which meshes to use
		Bake.Forget()
		for _, rec in pairs(parts) do
			look(rec)
			redo(rec)
		end
	end)
	CollectionService:GetInstanceAddedSignal(Data.Tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(Data.Tag):Connect(remove)
	for _, model in ipairs(CollectionService:GetTagged(Data.Tag)) do add(model) end
end

return Controller
