-- CastleCubesController: draws castle parts made of cubes (docs/design-review/castle/BUILD.md parts B to F and H). User requests
-- 2026-12-31: "made of voxels and actualyl crumble as they are being destroyed", "and then rebuild when they regen", "even if they
-- are just a tiny bit left, they still need to be fully destroyed before the enemy can move on".
--
-- A part is a Model tagged Data.CastleParts.Tag (Services.CastleService; for the cube test Services.CastleTest). Its box is the
-- child "Frame", or else its PrimaryPart (invisible, front = -Z). The server only sets attributes on it; everything you see is
-- drawn here, on this player's machine:
--   Shape (Data.CastleParts.Build.Shapes), Style, Seed (number)
--   Seams (string)          what lies round it: doorways, hatches, battlements, neighbours (Util.CastleSeams). A model with a
--                           CastleId waits for it. Without one (the cube test): Roof "Battlements" | "Pointed" | "Flat", Open "1,3" =
--                           the sides with a doorway in the middle, Hatch, HatchBelow (Util.CastleParts.Ways)
--   Health, MaxHealth       what stands always matches Health / MaxHealth (Util.CastleParts.Count)
--   LastHit (Vector3)       where it was last hit, in the box's space: the cubes there go first (set it before Health)
--   Bars, Lids              what shuts a doorway or a hatch whose other side is down (CastleCubes.Bars)
--   Theme (string), Tier    what a room is furnished as ("" = nothing) and how rich (CastleCubes.Decor)
--   Carry (string)          boxes of what stands on it, in the box's space: "x0,y0,z0,x1,y1,z1;..." (goes late)
--   FallDrop, FallAt        it has just been put this many studs lower (server time): it falls there and lands with dust; less
--                           than 0 = it goes back up
--   Builder, BuiltAt        who built it (UserId), and when: a new part of somebody else, or of a design, comes down from above
--                           (your own one has been dropped in by the build screen)
--   Held                    (set on this machine by the build screen) nothing of it shows
--   Fade (0..1)             (the same) how see-through it is; what stands in it doesn't show meanwhile
--
-- How it is drawn (CastleCubes.Draw): what is whole is a few meshes, baked in Studio or merged here (CastleCubes.Bake); where
-- cubes go right now, that piece of the part is drawn stone by stone, in the same places and colours; what has been quiet for a
-- moment (Break.Quiet) is merged again, broken as it is. So a castle full of holes costs hardly more than a whole one. A part
-- follows its health: cubes light up, fall and bounce away (CastleCubes.Movers), the last rows stand until 0. When the health
-- comes back, cubes fly in from the ground up. What stands in a room (CastleCubes.Decor) goes and comes with it. A part that is
-- already damaged when this client first sees it is drawn as it stands, with no animation. A part that is whole has no single
-- cubes in memory: they are worked out when it is hit, and forgotten a while after it is whole again. Caps per quality:
-- Data.CastleParts.Quality. Nothing runs while nothing changes.
--
-- For the build screen (BUILD.md part H):
--   Controller.Hold(model, who) -> Model or nil    a Model that holds all that is drawn of a part, for a Highlight's Adornee, until
--                           Controller.Release(model, who)
--   Controller.Fade(model, amount)    how see-through it is drawn (0 = as always, 1 = not at all)
-- For the special rooms' loose things (CastleRoomsController):
--   Controller.DropOf(model) -> studs    how far over its place it is still drawn while it falls
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"):WaitForChild("CastleParts"))
local CastleParts = require(Shared:WaitForChild("Util"):WaitForChild("CastleParts"))
local Seams = require(Shared:WaitForChild("Util"):WaitForChild("CastleSeams"))
local Trim = require(Shared.Util:WaitForChild("CastleTrim"))
local RoomModels = require(Shared.Util:WaitForChild("RoomModels"))
local Folder = script.Parent:WaitForChild("CastleCubes")
local Pool = require(Folder:WaitForChild("Pool"))
local Bake = require(Folder:WaitForChild("Bake"))
local Draw = require(Folder:WaitForChild("Draw"))
local Bars = require(Folder:WaitForChild("Bars"))
local Decor = require(Folder:WaitForChild("Decor"))
local Movers = require(Folder:WaitForChild("Movers"))
local Fx = require(Folder:WaitForChild("Fx"))

local Controller = {}

local BR, FA, RB, FL, DR = Data.Break, Data.Fall, Data.Rebuild, Data.Flash, Data.Drop
local CUBE = Data.Cube
local floor, ceil, min, max = math.floor, math.ceil, math.min, math.max
local rand = Random.new()

local parts = {} -- [Model] = rec
local busy = {} -- [rec] = true: something about it is changing
local waiting = {} -- recs whose looks have to be worked out, first come first served
local hungry = {} -- recs that have been hit and need their cubes, or a new order for them to go in: before those
local changing = {} -- [rec] = true: its new looks (rec.New) are worked out; it changes to them once their meshes are there
local falling = {} -- [rec] = true
local moved = {} -- [rec] = true: its box may be somewhere else, or it has just fallen
local connection, wake = nil, nil
local clock = 0 -- seconds this has run
local quality = Data.Quality.Normal
local builders, under = 0, 0 -- parts that build themselves up or wait for their turn; those that have begun
local turns = 0 -- (see turn)
local behind = 0 -- seconds the part that has waited longest for its tick is late

---------------------------------------------------------------- quality
local qualityName, qualityAt = "Normal", -math.huge
-- Up to where parts are drawn stone by stone: Quality.Close, less while there is no room for all of them, so the nearest have it
local close, closeAt = 0, 0
local function readClose()
	if clock < closeAt then return end
	closeAt = clock + BR.CloseEvery
	if close == 0 or close > quality.Close then close = quality.Close end
	local full = Draw.Singles / Draw.Most
	if full > BR.Fill then close = max(close * 0.85, BR.CloseLeast) elseif full < BR.Fill * 0.7 then close = min(close * 1.15, quality.Close) end
end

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

-- rec = { Model, Box, CF, Floor = the ground's height, Plan, Cubes = its single cubes (nil while it is whole and quiet), N = how
--   many, Present = { [cube] = true } (only with Cubes) and Count = what stands (a cube about to go counts as gone, one that
--   flies in doesn't stand yet), Up = { [cube] = true } and Flying = those that fly in, Leaving = { cubes that go at the next
--   tick }, Dull = too far away for single stones, Steps = no room for them the last time it changed (it crumbles
--   in steps: Draw), Rising = it builds itself up, SetAt, SetMark = when what is quiet was merged, Lit = { { cube, until } } (just landed), Crooked, Order, Head = the next one to go, Rise = those to come, More = Draw
--   is still getting its change ready (the screen shows it as it was before, and nothing else about it changes until then),
--   Falls = cubes that fall once that is shown, Want = the looks it should have (arguments for CastleParts.Plan), New = { Plan,
--   Cubes?, Order?, Since }, Thinking = the job that works out its Order: it stays as it is meanwhile, Drop = studs it is over its place, Fall = { From, T }, Come = it is to come down from above, Held,
--   Raised = rows its grate is up; the rest is Draw's }
--   while it builds itself up (turn, build): Asked = since when it wants to, Turn = its place in the line, Begun, ByLook = look by
--   look (Looks = those to come, Lacks = { [look] = true }), InSteps = like one that is hit, Late = its ticks come late, Rise,
--   RiseHead, RiseTime, Owed = cubes (by look: the share of the time) it is due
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

local function hunger(rec) -- it needs its cubes, or their order
	if not rec.Hungry then
		rec.Hungry = true
		table.insert(hungry, rec)
	end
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

-- The order the cubes go in from here on. It takes some ms, so it is worked out a little a frame (hunger, takeUp)
local function orderOf(rec, cubes, there, pause)
	if #rec.Hits == 0 then addHit(rec) end -- (hit in the same spot as before it was rebuilt: no change to hear of)
	rec.Stale = false
	return CastleParts.Order(cubes, table.clone(rec.Hits), rec.Carry, there, pause)
end
local function setOrder(rec, order)
	rec.Order, rec.Head, rec.OrderAt = order, 1, clock
end

local function wanted(rec, frac): number -- how many cubes stand at this health
	if frac >= 1 then return rec.N end
	if frac <= 0 then return 0 end
	-- the last rows counted on the whole part, not on what stands: else it would change while cubes go and come
	if not rec.Last then
		rec.Last = CastleParts.Stay(rec.Cubes, rec.Carry)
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
	if rec.Come then -- it is there now, high up, and comes down
		rec.Come = nil
		rec.Fall = { From = DR.From, T = 0 }
		falling[rec] = true
	end
end

-- as it stands right now, with no animation (first seen, or another look; what was there before stays until this is ready)
local function drawNow(rec)
	wipe(rec)
	local new = rec.New
	rec.Plan, rec.Cubes, rec.New = new.Plan, new.Cubes, nil
	changing[rec] = nil
	local n = rec.Plan.N
	rec.N, rec.Count = n, n
	rec.Order, rec.Last, rec.Thinking, rec.Changed = nil, nil, nil, false
	table.clear(rec.Present)
	if rec.Cubes then
		for i = 1, n do rec.Present[i] = true end
		local want = wanted(rec, health(rec))
		if want < n then
			setOrder(rec, not rec.Stale and new.Order or orderOf(rec, rec.Cubes))
			if want == 0 then table.clear(rec.Present) end
			for k = 1, n - want do rec.Present[rec.Order[k]] = nil end
			rec.Head, rec.Count = n - want + 1, want
		end
	end
	rec.TickAt = clock
	Draw.Start(rec)
	Bars.Set(rec)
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
	rec.Away, rec.Dull = away, away > close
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
	local cf = Draw.Where(rec, i)
	local o = Draw.Lift(rec, i) or Draw.CubePart(rec, i, false)
	-- away from the part's middle, most of all where it was hit
	local cubes = rec.Cubes
	local n = cubes.Cells
	local lx, lz = (cubes.PX[i] + 0.5) / n[1] - 0.5, (cubes.PZ[i] + 0.5) / n[3] - 0.5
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

-- A hit that no cube of its own can answer yet (they are being worked out, or merged): a few chips fly off where it landed
local function chip(rec)
	local frac = health(rec)
	local less = frac < (rec.Health or 1)
	rec.Health = frac
	if not less or rec.Held or rec.Cubes and rec.Sec and not rec.More or clock - (rec.ChipAt or -1) < BR.ChipEvery or not onScreen(rec) then return end
	rec.ChipAt = clock
	local at = rec.Model:GetAttribute("LastHit")
	local size = rec.Box.Size
	at = typeof(at) == "Vector3" and at or Vector3.new(0, 0, -size.Z / 2)
	local x, z = at.X / size.X, at.Z / size.Z
	local out = if math.abs(x) > math.abs(z) then Vector3.new(math.sign(x), 0, 0) else Vector3.new(0, 0, math.sign(z))
	local style = rec.Want and rec.Want[2] or "Stone"
	for n = 1, min(BR.Chips, quality.Moving - Movers.Count() - falls) do
		local s = CUBE * rand:NextNumber(0.6, 1)
		local cf = rec.CF * CFrame.new(at + out * CUBE + Vector3.new(rand:NextNumber(-1, 1), rand:NextNumber(-0.6, 1), rand:NextNumber(-1, 1)))
		local dir = rec.CF:VectorToWorldSpace(out * rand:NextNumber(FA.Out[1], FA.Out[2]) + Vector3.new(rand:NextNumber(-2, 2), 0, rand:NextNumber(-2, 2)))
		local o = Pool.Take(s, s, s, CastleParts.Color(style, "Wall", n), false, false)
		o.Shown = true
		Movers.Fall(o, cf.X, cf.Y, cf.Z, cf.Rotation, rec.Floor, dir.X, rand:NextNumber(FA.Up[1], FA.Up[2]), dir.Z, 0)
	end
	Fx.Broke(rec.CF * at, 1, false, quality.Dust)
end

-- picks the next `extra` cubes to go; those that will fly light up for a tick. dt = seconds since its last turn
local function crumble(rec, extra, seen, dt)
	rec.Rising, rec.Asked = false, nil
	if not rec.Order or rec.Changed then
		if extra < rec.Count then return hunger(rec) end
		local all = { Last = 0 } -- all of it goes: in any order
		for i in pairs(rec.Present) do table.insert(all, i) end
		rec.Changed = false
		setOrder(rec, all)
	elseif rec.Stale and clock - rec.OrderAt >= BR.HitsEvery then
		hunger(rec) -- (it goes on in the old order until then)
	end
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
	for q, i in ipairs(rec.Steps and {} or list) do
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
		sx, sy, sz = sx + cubes.PX[i], sy + cubes.Y[i], sz + cubes.PZ[i]
	end
	if seen and n > 0 then
		local cells = cubes.Cells
		local at = rec.CF * Vector3.new((sx / n + 0.5 - cells[1] / 2) * CUBE, (sy / n + 0.5 - cells[2] / 2) * CUBE, (sz / n + 0.5 - cells[3] / 2) * CUBE)
		Fx.Broke(at, n, rec.Lump, quality.Dust)
	end
end

local function crooked(rec) -- the next ones to go sit loose
	for k = rec.Head, min(rec.Head + quality.Loose - 1, #rec.Order - rec.Order.Last) do
		local i = rec.Order[k]
		if not rec.Crooked[i] and rec.Solid[i] and Draw.Singles < Draw.Most then
			rec.Crooked[i] = true
			local t, s = math.rad(BR.LooseTilt), BR.LooseShift
			Draw.Single(rec, i, nil, Draw.CubeCF(rec, i) * CFrame.new(rand:NextNumber(-s, s), 0, rand:NextNumber(-s, s))
				* CFrame.Angles(rand:NextNumber(-t, t), rand:NextNumber(-t, t), rand:NextNumber(-t, t)))
		end
	end
end

-- How a broken part builds itself up: stone by stone where there is room for that, the nearest first; where there is none (a whole
-- castle comes back after the wave, a phone) look by look, each at once and with a few of its cubes flying in. Those start one
-- after the other. -> true: it is its turn
local function turn(rec, missing, seen): boolean
	if not rec.Asked then
		rec.Asked = clock
		rec.Turn, rec.Late, rec.Begun = turns, false, false
		turns = (turns + 0.618) % 1
	end
	local waited = clock - rec.Asked
	rec.ByLook, rec.InSteps = false, false
	if behind > RB.Late and under >= RB.AtOnce and not rec.Begun then return false end
	if rec.Full or rec.Late or not seen then rec.ByLook = true return true end
	if waited < rec.Away / RB.Spread then return false end
	if Draw.Fits(rec) then return true end
	rec.ByLook = waited >= RB.Wait * rec.Turn
	return rec.ByLook
end

local function lookOf(rec, i): number
	return rec.Plan.Sections[rec.Cubes.SectionOf[rec.Cubes.Of[i]]].Look
end

local function looksOf(rec) -- those it lacks something of, in the order their last cube would come: { { cubes, Look, End = share of the time } }
	local at, list, all = {}, {}, 0
	for n, i in ipairs(rec.Rise) do
		local l = lookOf(rec, i)
		local own = at[l]
		if not own then
			own = { Look = l }
			at[l] = own
			list[#list + 1] = own
		end
		own[#own + 1], own.Last = i, n
	end
	table.sort(list, function(a, b) return a.Last < b.Last end)
	for _, own in ipairs(list) do -- (a big one takes longer than a small one, but not as much as it is bigger)
		all += math.sqrt(#own)
		own.End = all
	end
	for _, own in ipairs(list) do own.End /= all end
	return list
end

-- What sat loose sits right again. In a look that is to come (rec.Lacks) it does so with that look: until then it would only be
-- more stones of its own to draw
local function straight(rec)
	for i in pairs(rec.Crooked) do
		if not rec.Lacks or not rec.Lacks[lookOf(rec, i)] then
			Draw.Back(rec, i)
			rec.Crooked[i] = nil
		end
	end
end

local function flyIn(rec, i, delay, owner) -- a cube comes out of the ground outside the nearest side
	local cubes = rec.Cubes
	local cells = cubes.Cells
	local o = Draw.CubePart(rec, i, false)
	local lx, lz = (cubes.PX[i] + 0.5 - cells[1] / 2) * CUBE, (cubes.PZ[i] + 0.5 - cells[3] / 2) * CUBE
	local hx, hz = cells[1] * CUBE / 2, cells[3] * CUBE / 2
	local far = rand:NextNumber(RB.From[1], RB.From[2])
	if hx - math.abs(lx) < hz - math.abs(lz) then
		lx = (lx < 0 and -1 or 1) * (hx + far)
	else
		lz = (lz < 0 and -1 or 1) * (hz + far)
	end
	local from = rec.CF * Vector3.new(lx + rand:NextNumber(-1, 1), 0, lz + rand:NextNumber(-1, 1))
	Movers.Fly(o, from.X, rec.Floor - CUBE / 2, from.Z, Draw.CubeCF(rec, i), delay, owner, i)
end

local function comes(rec, i)
	rec.Present[i] = true
	rec.Count += 1
	rec.Changed = true
	Draw.Back(rec, i)
end

local function build(rec, missing, seen, dt)
	rec.Rising = true
	if not rec.Asked then Draw.Raise(rec) end
	local cubes = rec.Cubes
	if dt >= RB.Late then rec.Late = true end -- (a slow machine doesn't get round to all of them: stone by stone is too much)
	if (rec.Full or rec.Late) and not rec.ByLook and not rec.InSteps and rec.Flying == 0 then rec.Rise = nil end
	if not rec.Rise then
		if not turn(rec, missing, seen) then return end
		local there = table.clone(rec.Present)
		for i in pairs(rec.Up) do there[i] = true end
		rec.Rise, rec.RiseHead, rec.Owed, rec.Looks, rec.Lacks = CastleParts.Rise(cubes, there), 1, 0, nil, nil
		if rec.ByLook then
			rec.Looks = looksOf(rec)
			-- (its health isn't all back, and what is doesn't make one look: in steps, like one that is hit)
			if #rec.Looks == 0 or #rec.Looks[1] > missing then rec.ByLook, rec.Looks, rec.InSteps = false, nil, true end
		end
		if rec.Looks then
			rec.Lacks = {}
			for _, own in ipairs(rec.Looks) do rec.Lacks[own.Look] = true end
		end
		under += 1
		rec.Begun = true
		rec.RiseTime = max((builders > RB.Few and RB.Quick or RB.Seconds) - RB.Fly, 0.1)
		local widest, from = 0, 0
		for _, own in ipairs(rec.Looks or {}) do widest, from = max(widest, own.End - from), own.End end
		if widest > 0 then rec.RiseTime = min(rec.RiseTime, RB.Gap / widest) end
	end
	if rec.InSteps then rec.Rising = false end
	local time, k = rec.RiseTime, 0
	if rec.Looks then
		rec.Owed += dt / time -- (the share of the time that is over)
		local own = rec.Looks[rec.RiseHead]
		while own and rec.Owed >= own.End and #own <= missing - k do
			for _, i in ipairs(own) do comes(rec, i) end
			rec.Lacks[own.Look] = nil
			k += #own
			rec.RiseHead += 1
			own = rec.Looks[rec.RiseHead]
		end
		if own and #own > missing - k then rec.Rise = nil end
		for n = rec.RiseHead, #rec.Looks do -- those that come next: a few cubes get there with them
			own = rec.Looks[n]
			local left = (own.End - rec.Owed) * time
			if left > RB.Fly + BR.Tick then break end
			if not own.Out then
				own.Out = true
				local fly = flyers(#own, seen)
				for q, i in ipairs(own) do
					if flies(q, #own, fly) then flyIn(rec, i, max(0, left - RB.Fly) + rand:NextNumber() * BR.Tick, nil) end
				end
			end
		end
	else
		rec.Owed += #rec.Rise / time * dt
		k = min(missing, floor(rec.Owed), #rec.Rise - rec.RiseHead + 1)
		rec.Owed -= k
		-- (a cube that has landed is a part of its own for a while, longer on a slow machine: no more fly than there is room for then)
		local fly = (rec.Full or rec.Late or rec.InSteps) and 0 or min(flyers(k, seen), max(0, Draw.Most * BR.Rising - Draw.Singles - Movers.Count()))
		for q = 1, k do
			local i = rec.Rise[rec.RiseHead]
			rec.RiseHead += 1
			if flies(q, k, fly) then
				rec.Up[i] = true
				rec.Flying += 1
				flyIn(rec, i, rand:NextNumber() * BR.Tick, rec)
			else
				comes(rec, i)
			end
		end
	end
	straight(rec)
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
	Pool.Place(o, Draw.Where(rec, i))
	Pool.Shade(o, true)
	Movers.Flash(o, CastleParts.StoneColor(rec.Cubes, rec.Cubes.Of[i]))
	table.insert(rec.Lit, { i, clock + FL.Step * #FL.Land })
end
Movers.Lost = function(rec, i)
	rec.Up[i] = nil
	rec.Flying -= 1
	rec.Rise = nil
end

-- Which sections the next cubes go from (or come to): Ahead of its cubes. The rest of a broken part is merged meanwhile
Draw.Front = function(rec)
	local cubes, front = rec.Cubes, {}
	local list, head = rec.Order, rec.Head
	if rec.Rising and rec.Rise then list, head = rec.Rise, rec.RiseHead end
	for k = head or 1, list and min(head + floor(BR.Ahead * rec.N), #list) or 0 do
		local i = list[k]
		front[cubes.SectionOf[cubes.Of[i]]] = true
		for _, s in ipairs(cubes.Covers[i] or {}) do front[cubes.SectionOf[s]] = true end
	end
	return front
end

Draw.Ready = function(rec) -- what it waited for has been merged
	if parts[rec.Model] == rec then
		busy[rec], rec.SetMark = true, nil
		if not connection then rec.Next = clock end
		wake()
	end
end

-- one tick; returns true when the part is at rest
local function tick(rec): boolean
	if rec.Thinking then
		if health(rec) > 0 then return false end
		rec.Thinking = nil
	end
	local seen = onScreen(rec)
	local dt = math.clamp(clock - rec.TickAt, BR.Tick, BR.Longest) -- (its turn comes later when there is a lot to do)
	rec.TickAt = clock
	local frac = health(rec)
	if not rec.Cubes then -- whole, and drawn without its cubes
		if frac < 1 then hunger(rec) end
		if rec.Improve then
			rec.Improve = nil
			Draw.Improve(rec)
			refresh(rec)
		end
		return frac >= 1
	end
	local want = wanted(rec, frac)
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
		if rec.Leaving and (rec.Steps or #rec.Leaving > rec.N * BR.AtOnce) then leave(rec, seen) end -- (not worth drawing what is left for one more tick)
	elseif over < 0 then
		build(rec, -over, seen, dt)
	elseif rec.Count < rec.N and rec.Count > 0 and rec.Flying == 0 and #lit == 0 then
		if not rec.Order or rec.Changed then hunger(rec) elseif not rec.Steps then crooked(rec) end
	end
	if rec.Improve then
		rec.Improve = nil
		Draw.Improve(rec)
	end
	rec.Steps = false
	refresh(rec)
	local rest = not rec.Leaving and rec.Flying == 0 and #lit == 0 and rec.Count == want
	Decor.Update(rec, rest)
	if not rest then
		if clock >= rec.SetAt and not rec.More and not rec.Rising then
			rec.SetAt = clock + BR.SetEvery
			Draw.Settle(rec)
		end
		return false
	end
	rec.Rising, rec.Asked = false, nil
	if #rec.Old > 0 then return false end -- (drawn anew where it isn't whole)
	if rec.Count < rec.N and rec.Count > 0 and rec.SetMark ~= rec.Mark then
		local mark = rec.Mark
		rec.SetMark = mark
		task.delay(BR.Quiet, function()
			if parts[rec.Model] ~= rec or rec.Mark ~= mark or not rec.Cubes or rec.Count >= rec.N then return end
			if rec.More then rec.SetMark = nil else Draw.Settle(rec, true) end -- (still being drawn: once more when it has been)
		end)
	end
	if rec.Count == rec.N then
		if rec.Built and seen then Fx.Done(rec.CF.Position) end
		rec.Built = false
		rec.Order, rec.Rise = nil, nil
		table.clear(rec.Hits)
		local mark = rec.Mark
		task.delay(BR.Forget, function() -- (whole and quiet since then: its cubes go)
			if parts[rec.Model] == rec and rec.Mark == mark and not busy[rec] and rec.Count == rec.N then
				Draw.Close(rec)
				rec.Cubes = nil
				table.clear(rec.Present)
			end
		end)
	end
	return true
end

---------------------------------------------------------------- as a whole: it falls, comes from above, is moved
local place

local function fallen(rec) -- one frame of it. rec.Drop = how far over its place it is
	local f = rec.Fall
	local drop = 0
	if f.Dip then
		local u = f.T / DR.DipSeconds
		if u >= 1 then rec.Fall = nil else drop = -DR.Dip * math.sin(u * math.pi) * (1 - u) end
	elseif f.From > 0 then
		drop = f.From - 0.5 * DR.Gravity * f.T * f.T
		if drop <= 0 or f.T >= DR.Longest then
			drop = 0
			local down = rec.CF * CFrame.new(0, -rec.Box.Size.Y / 2, 0)
			if onScreen(rec) then Fx.Landed(down, rec.Box.Size, quality.Dust) end
			-- (it sinks in a little, but not into another part: two colours in one plane would flicker)
			if down.Y - rec.Floor < 1 then rec.Fall = { Dip = true, T = 0 } else rec.Fall = nil end
		end
	else
		local u = min(f.T / DR.UpSeconds, 1)
		drop = f.From * (1 - u * u * (3 - 2 * u))
		if u >= 1 then rec.Fall = nil end
	end
	rec.Drop = drop
	Draw.Pose(rec)
	Decor.Pose(rec)
	Bars.Pose(rec)
	if not rec.Fall then falling[rec] = nil end
end

local function shifted(rec) -- its box is somewhere else, or it has fallen
	moved[rec] = nil
	local cf = rec.Box.CFrame
	if cf ~= rec.CF then
		local by = cf * rec.CF:Inverse()
		Movers.Drop(rec) -- (what was flying in is on its way to the old place)
		table.clear(rec.Up)
		rec.Flying, rec.Rise = 0, nil
		local was = rec.CF.Position
		place(rec)
		for _, f in ipairs(rec.Falls) do
			f[2], f[3], f[4], f[6] = f[2] + rec.CF.X - was.X, f[3] + rec.CF.Y - was.Y, f[4] + rec.CF.Z - was.Z, rec.Floor
		end
		if rec.Sec then Draw.Moved(rec, by) end
		Decor.Moved(rec, by)
	end
	local at, drop = rec.Model:GetAttribute("FallAt"), rec.Model:GetAttribute("FallDrop")
	if at ~= rec.FallAt then
		rec.FallAt = at
		if type(at) == "number" and type(drop) == "number" and math.abs(drop) > 0.01 and workspace:GetServerTimeNow() - at < 2 then
			rec.Fall = { From = drop, T = 0 }
			rec.Drop = drop
			falling[rec] = true
		end
	end
	Draw.Pose(rec)
	Bars.Pose(rec)
	if rec.Sec then busy[rec] = true end
end

---------------------------------------------------------------- the frame
local meter = nil :: any
local quietSince = 0

-- looks and cubes: worked out a little a frame, one part after the other
local maker = nil :: any
local sliceEnd = 0
local function pause()
	if os.clock() >= sliceEnd then coroutine.yield() end
end
local function fill(plan)
	local cubes = CastleParts.Fill(plan, pause)
	if not cubes.Stay then CastleParts.Rise(cubes, nil, pause) end
	return cubes
end

local function takeUp() -- the next job
	local rec = table.remove(hungry, 1)
	if rec then
		rec.Hungry = nil
		if parts[rec.Model] ~= rec then return end
		local cubes, new = rec.Cubes, rec.New
		if cubes and (not new or new.Cubes or health(rec) >= 1) then
			local there = rec.Count < rec.N and table.clone(rec.Present) or nil
			rec.Changed = false
			maker = { Rec = rec, Cubes = cubes, Thread = coroutine.create(function() return orderOf(rec, cubes, there, pause) end) }
			rec.Thinking = maker
			return
		end
		local plan = new and new.Plan or rec.Plan
		maker = { Rec = rec, Plan = plan, Thread = coroutine.create(function()
			local all = fill(plan)
			return plan, all, orderOf(rec, all, nil, pause)
		end) }
		return
	end
	rec = table.remove(waiting, 1)
	rec.Queued = false
	if parts[rec.Model] ~= rec then return end
	local w = rec.Want
	maker = { Rec = rec, Want = w, Thread = coroutine.create(function()
		local plan = CastleParts.Plan(w[1], w[2], w[3], w[4], pause, w[5])
		pause()
		Bake.Load(plan)
		if health(rec) >= 1 then return plan end
		local all = fill(plan)
		return plan, all, orderOf(rec, all, nil, pause)
	end) }
end

local function work()
	while #hungry + #waiting > 0 or maker do
		if not maker then takeUp() end
		if maker then
			local ok, plan, cubes, order = coroutine.resume(maker.Thread)
			if coroutine.status(maker.Thread) ~= "dead" then return end
			local m = maker
			local rec = m.Rec
			maker = nil
			if not ok then error(plan) end
			if parts[rec.Model] ~= rec then
				-- it has gone meanwhile
			elseif m.Cubes then
				if rec.Thinking == m then
					rec.Thinking = nil
					if rec.Cubes == m.Cubes then setOrder(rec, plan) end -- (`plan` is the order here)
					busy[rec] = true
				end
			elseif m.Want then
				if m.Want ~= rec.Want then
					-- it should look different by now: that is waiting its turn
				elseif plan == rec.Plan and rec.Sec and not rec.Force then
					rec.New, changing[rec] = nil, nil -- (nothing one sees has changed)
				else
					rec.New = { Plan = plan, Cubes = cubes, Order = order, Since = clock }
					rec.Force, changing[rec] = nil, true
				end
			elseif rec.New and rec.New.Plan == plan then
				rec.New.Cubes, rec.New.Order = cubes, order
			elseif rec.Plan == plan and not rec.Cubes then
				rec.Cubes = cubes
				for i = 1, rec.N do rec.Present[i] = true end
				Draw.Open(rec)
				setOrder(rec, order)
				rec.Rise, rec.Changed = nil, false
			end
		end
		if os.clock() >= sliceEnd then return end
	end
end

local function change() -- parts take on their new looks
	for rec in pairs(changing) do
		if Draw.Budget <= 0 or os.clock() > Draw.Till then break end
		local new = rec.New
		if rec.Sec and clock - new.Since < Data.Bake.Wait and not Bake.All(new.Plan) then
			-- it stays as it is until the meshes are there
		elseif not new.Cubes and health(rec) < 1 then
			hunger(rec)
		else
			drawNow(rec)
		end
	end
end

local due = {} -- the parts that change in this frame, the longest waiting first
local function late(a, b): boolean
	return a.Next < b.Next
end

local function step(dt: number)
	local began = os.clock()
	clock += dt
	readQuality()
	readClose()
	Draw.Budget, Draw.Till = quality.Setup, began + BR.Slice
	for rec in pairs(busy) do -- what is half ready first
		if rec.More and not rec.Full then due[#due + 1] = rec end
	end
	if #due > 1 then table.sort(due, late) end
	for _, rec in ipairs(due) do
		if os.clock() > Draw.Till then break end
		refresh(rec)
	end
	table.clear(due)
	if maker or #hungry + #waiting > 0 then
		sliceEnd = os.clock() + (#hungry + #waiting >= Data.Bake.Many and Data.Bake.ManySlice or Data.Bake.Slice)
		work()
		Draw.Till = max(Draw.Till, os.clock() + BR.Slice / 2)
	end
	for rec in pairs(moved) do shifted(rec) end
	for rec in pairs(falling) do
		rec.Fall.T += dt
		fallen(rec)
	end
	change()
	for rec in pairs(busy) do
		-- (what waits for a mesh of what is left of it doesn't wait any longer when nothing is left)
		if rec.Sec and (not rec.More or rec.Full or rec.Waiting and rec.Count > 0 and health(rec) <= 0) and not rec.Fall and clock >= rec.Next then due[#due + 1] = rec end
	end
	builders, under = 0, 0
	for rec in pairs(busy) do
		if rec.Asked then builders += 1 end
		if rec.Asked and rec.Rise then under += 1 end
	end
	if builders == 0 then turns = 0 end
	if #due > 1 then table.sort(due, late) end
	behind = due[1] and clock - due[1].Next or 0
	for _, rec in ipairs(due) do
		if os.clock() > Draw.Till then break end
		rec.Next = clock + (rec.Steps and (rec.Dull and BR.FarStep or BR.Step) or BR.Tick)
		if tick(rec) and not rec.More then busy[rec] = nil end
	end
	table.clear(due)
	Decor.Step(dt)
	Bars.Step(dt)
	Movers.Step(dt)
	local writes = Pool.Flush()
	Pool.Trim(max(Data.Pool.Keep, quality.Singles), Data.Pool.TrimAFrame)
	Bake.Step(dt, next(busy) == nil)
	if meter then meter(dt, os.clock() - began, writes) end
	if next(busy) == nil and next(changing) == nil and next(falling) == nil and #waiting + #hungry == 0 and not maker
		and not Movers.Busy() and not Decor.Busy() and not Bars.Busy() and writes == 0 and not meter then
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

function wake()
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
	rec.Mark += 1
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
local comingAt = -math.huge -- when a design of this player last put up a part (os.clock())
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Include

local function look(rec): boolean -- false: what lies round it isn't known yet
	local m = rec.Model
	local shape = m:GetAttribute("Shape") or "Wall"
	local ways, roof = Seams.Read(m:GetAttribute("Seams")), nil
	if not ways then
		if m:GetAttribute("CastleId") then return false end
		roof = m:GetAttribute("Roof")
		local S = Data.Build.Shapes[shape]
		if S and S.Doors then ways = CastleParts.Ways(m:GetAttribute("Open"), m:GetAttribute("Hatch"), m:GetAttribute("HatchBelow"), shape) end
	end
	rec.Ways = ways or {}
	rec.Ways.Trim = Trim.Of(m:GetAttribute("Look") or m:GetAttribute("Style"), m:GetAttribute("Trim"))
	rec.Ways.Room = RoomModels.Over(m:GetAttribute("Room"), m:GetAttribute("RoomSpots")) -- (no banner behind a special room's things)
	rec.Want = { shape, m:GetAttribute("Style"), m:GetAttribute("Seed"), roof, rec.Ways }
	return true
end

function place(rec)
	rec.CF = rec.Box.CFrame
	ray.FilterDescendantsInstances = { workspace.Terrain }
	local hit = workspace:Raycast(rec.CF.Position, Vector3.new(0, -200, 0), ray)
	rec.Floor = hit and hit.Position.Y or rec.CF.Y - rec.Box.Size.Y / 2
end

local LOOK = { Shape = true, Style = true, Look = true, Trim = true, Room = true, RoomSpots = true, Seed = true, Seams = true }
local ALONE = { Roof = true, Open = true, Hatch = true, HatchBelow = true } -- (what a part without Seams goes by)
local DECOR = { Theme = true, Tier = true }

local function remove(model)
	local rec = parts[model]
	if not rec then return end
	parts[model] = nil
	busy[rec], changing[rec], falling[rec], moved[rec] = nil, nil, nil, nil
	for _, c in ipairs(rec.Conns) do c:Disconnect() end
	Decor.Drop(rec)
	Bars.Drop(rec)
	wipe(rec)
	Draw.Show(rec)
	if rec.Holder then
		rec.Holder:Destroy()
		rec.Holder = nil
	end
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
		Model = model, Box = model:FindFirstChild("Frame") or box, Present = {}, Count = 0, N = 0, Flying = 0, Up = {}, Lit = {}, Crooked = {},
		Put = {}, Off = {}, On = {}, Falls = {}, Hits = {}, Next = 0, TickAt = 0, Beat = rand:NextNumber(), OrderAt = 0, Conns = {}, Mark = 0,
		Drop = 0, Raised = 0, SetAt = 0,  Held = model:GetAttribute("Held") == true, FallAt = model:GetAttribute("FallAt"), Faded = model:GetAttribute("Fade"),
	}
	parts[model] = rec
	rec.Health = health(rec)
	place(rec)
	readCarry(rec)
	addHit(rec)
	-- somebody else's new part, or one of a design, comes down from above
	local built = model:GetAttribute("BuiltAt")
	if type(built) == "number" and workspace:GetServerTimeNow() - built < DR.Fresh then
		local me = Players.LocalPlayer
		if model:GetAttribute("Builder") ~= me.UserId or os.clock() - comingAt < 1 or me:GetAttribute("CastleComing") ~= nil then
			rec.Come, rec.Drop = true, DR.From
		end
	end
	table.insert(rec.Conns, model.AttributeChanged:Connect(function(name)
		if name == "Health" or name == "MaxHealth" then
			chip(rec)
			touch(rec)
		elseif name == "LastHit" then
			addHit(rec)
		elseif name == "Carry" then
			readCarry(rec)
		elseif name == "Bars" or name == "Lids" then
			if rec.Sec then
				Bars.Set(rec)
				wake()
			end
		elseif name == "Held" then
			rec.Held = model:GetAttribute("Held") == true
			if rec.Held then rec.Come, rec.Drop = nil, rec.Fall and rec.Drop or 0 end
			Draw.Pose(rec)
			Decor.Pose(rec)
			Bars.Pose(rec)
			wake()
		elseif name == "Fade" then
			Controller.Fade(model, model:GetAttribute("Fade") or 0)
		elseif name == "FallAt" then
			moved[rec] = true
			wake()
		elseif DECOR[name] then
			if rec.Sec then Decor.Set(rec) end
		elseif LOOK[name] or ALONE[name] and not model:GetAttribute("Seams") then
			if look(rec) then redo(rec) end
		end
	end))
	table.insert(rec.Conns, rec.Box:GetPropertyChangedSignal("CFrame"):Connect(function()
		moved[rec] = true
		wake()
	end))
	if look(rec) then redo(rec) end
end

Decor.Wake, Bars.Wake = wake, wake

Bake.Ready = function(name) -- the parts that waited for this mesh
	for _, rec in pairs(parts) do
		if rec.Sec then
			for l, own in ipairs(rec.Plan.Looks) do
				local copy = rec.Copy[l]
				if own.Name == name and copy == nil and Bake.Whole(rec.Plan, l) then -- broken: one of its sections, maybe
					Draw.Look(rec, l)
					if not busy[rec] then
						busy[rec], rec.Next = true, clock
						wake()
					end
				elseif own.Name == name and (not copy or copy.Rough) then
					rec.Improve = true
					touch(rec)
				end
			end
		end
	end
end

---------------------------------------------------------------- for the build screen
function Controller.Hold(model, who: string): Model?
	local rec = parts[model]
	if not rec then return nil end
	if not rec.Holder then
		rec.Holder, rec.Holds = Instance.new("Model"), {}
		rec.Holder.Name = "CastleBody"
		rec.Holder.Parent = Pool.Folder()
		Draw.Gather(rec)
	end
	rec.Holds[who] = true
	return rec.Holder
end

function Controller.Release(model, who: string)
	local rec = parts[model]
	if not rec or not rec.Holder then return end
	rec.Holds[who] = nil
	if next(rec.Holds) then return end
	local holder = rec.Holder
	rec.Holder = nil
	Draw.Gather(rec)
	holder:Destroy()
end

function Controller.Fade(model, amount: number)
	local rec = parts[model]
	if not rec or (rec.Faded or 0) == amount then return end
	rec.Faded = amount > 0 and amount or nil
	Draw.Gather(rec)
	Decor.Pose(rec)
	Bars.Pose(rec)
	wake()
end

-- how far over its place it is drawn while it falls (for what hangs on it: CastleRoomsController)
function Controller.DropOf(model): number
	local rec = parts[model]
	return rec and rec.Drop or 0
end

---------------------------------------------------------------- numbers
function Controller.Stats()
	local n, some, filled = 0, #waiting, 0
	for _, rec in pairs(parts) do
		n += 1
		if rec.Cubes then filled += 1 end
	end
	for _ in pairs(busy) do some += 1 end
	for rec in pairs(changing) do if not busy[rec] then some += 1 end end
	local ready, wait, failed, copies, later, merges, merge = Bake.Stats()
	return {
		Parts = n, Singles = Draw.Singles, Split = Draw.Split, Blocks = Draw.Blocks, Moving = Movers.Count(), Merged = copies,
		Sets = Draw.Sets, LooksReady = ready, LooksWaiting = wait, LooksFailed = failed, SetsWaiting = later, Merges = merges, MergeMs = merge, Made = Pool.Made, Used = Pool.Used, Free = Pool.Free(),
		Quality = qualityName, Running = connection ~= nil, Busy = some, Filled = filled, Decor = Decor.Count(),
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
			rec.Force = true
			if look(rec) then redo(rec) end
		end
	end)
	Players.LocalPlayer:GetAttributeChangedSignal("CastleComing"):Connect(function() comingAt = os.clock() end)
	CollectionService:GetInstanceAddedSignal(Data.Tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(Data.Tag):Connect(remove)
	for _, model in ipairs(CollectionService:GetTagged(Data.Tag)) do add(model) end
	local ghost = script.Parent:FindFirstChild("CastleGhost") -- the build screen's outlines go round the cubes
	if ghost then
		require(ghost).Body = function(model, name, on)
			if on then return Controller.Hold(model, name) end
			Controller.Release(model, name)
			return nil
		end
	end
end

return Controller
