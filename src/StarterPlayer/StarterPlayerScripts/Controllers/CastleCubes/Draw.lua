-- CastleCubes.Draw: puts on screen what stands of a castle part. CastleCubesController decides which cubes stand and moves
-- them; this draws the result, with as few parts as it can:
--   a look (a wall, one side of a room, its floor ..) of which every cube stands = its whole mesh (CastleCubes.Bake)
--   one that lost cubes = by section (about 4 x 4 x 4 studs):
--     "mesh"     every cube of it stands: its own mesh (Bake.Section)
--     "stones"   a box per stone, a few for a broken one: where it is being hit right now
--     "set"      all the others: merged into a few meshes, broken as they are, one lot for the sections that change next (rec.Front)
--                and one for the rest, until one of them changes (Draw.Settle). When there is no room for more stones
--                (Quality.Singles) or the part is far away (rec.Dull), what changes becomes a set as well, and shows once that is
--                merged: the part crumbles in steps then
--     "rough"    boxes, a few per section: when there is no room and nothing can be merged
--   a look whose mesh isn't there (not baked, not merged yet or can't be) = "rough" boxes, whole or by section
-- A stone is one box with one colour, so mesh, set and stones look the same and nothing jumps when one takes the other's place. A
-- look without a mesh is rough all over for the same reason, also where it is broken, until it is there.
-- Cubes that light up, sit loose or have just landed are parts of their own (rec.One) until they settle or go.
-- A change is got ready over as many frames as it takes, out of sight, and shown in one: until then the part stays on the
-- screen as it was. So nobody sees through a wall that is half drawn, or a cube in two places, however slow the machine is.
-- A part that is whole needs only its plan (rec.Plan: Util.CastleParts.Plan); its single cubes (rec.Cubes) come when it is hit.
--   Draw.Start(rec)          rec.Plan is set, and rec.Cubes and rec.Present when some of it is gone: everything is to be drawn.
--                            Then Refresh until it says true
--   Draw.Open(rec)           rec.Cubes has come, of a part that is drawn whole / Draw.Close(rec) it is whole and doesn't need them
--   Draw.Gone(rec, i)        cube i isn't there any more / Draw.Back(rec, i)  it is there again (part of its stone)
--   Draw.Single(rec, i, o?, cf?)  cube i becomes a part of its own (o = one that lies there already, shown from now on) at cf
--                            (else in its place) -> o
--   Draw.Lift(rec, i) -> o   that part is taken away from here (to fall): the cube is gone. o.Shown = it is on the screen
--   Draw.Drop(rec, o)        a part the change does without
--   Draw.Refresh(rec) -> done   gets ready what changed and shows it; false = Draw.Budget ran out: nothing has changed on the
--                            screen yet, call it again next frame, and change nothing else until it says true (but Single with an o).
--                            rec.Waiting = it waits for a set (rec.Steps = it had to), rec.Full = there is no room, and it builds
--                            itself up stone by stone: go on look by look (rec.ByLook)
--   Draw.Raise(rec)          it starts to build itself up (rec.Rising). What stands stays drawn as it is and the new stones come over
--                            it (the same stones in the same colours), so nothing is merged, and only what grows costs parts
--   Draw.Fits(rec) -> bool   is there room for it to do so stone by stone? (Those that do already are counted with all they will need)
--   Draw.Improve(rec)        meshes it was waiting for may be there now / Draw.Look(rec, l)  a section of look l, which is broken
--   Draw.Settle(rec, all?)   merges what is quiet: its broken sections but those that change next, or these too (all). Draw.Ready(rec)
--                            is called when some of it is there: the next Refresh shows it
--   Draw.Front = function(rec) -> { [section] = true }   which ones change next (the controller knows)
--   Draw.Wipe(rec)           nothing of it is there any more, once that is shown (a Refresh after Start, or Draw.Show)
--   Draw.Show(rec)           shows what is ready
--   Draw.Moved(rec, by)      rec.CF is another one: what is drawn goes along (by = the new one * the inverse of the old one)
--   Draw.Pose(rec, lifts?)   rec.Drop (studs the part is above its place while it falls) or rec.Raised (rows its grate is up)
--                            has changed; lifts = only what slides up
--   Draw.Gather(rec)         rec.Holder or rec.Faded has changed (the build screen's outlines and see-through parts)
--   Draw.CubeCF(rec, i), Draw.Where(rec, i)     where cube i belongs, and where it is now (Drop and Raised counted)
-- rec.Held = nothing of it shows for now (it stays ready).
-- Draw.Budget = parts it may still place in this frame, Draw.Till = until when (os.clock()); Draw.Most = parts for broken
-- sections (Data.CastleParts.Quality; Data.Break.Rising times as many for a part that builds itself up, rec.Rising).
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"):WaitForChild("CastleParts"))
local CastleParts = require(Shared:WaitForChild("Util"):WaitForChild("CastleParts"))
local Pool = require(script.Parent:WaitForChild("Pool"))
local Bake = require(script.Parent:WaitForChild("Bake"))

local Draw = { Budget = 0, Till = 0, Most = 0, Singles = 0, Blocks = 0, Split = 0, Sets = 0, Ready = nil :: any, Front = nil :: any }
-- Singles = parts in broken sections, Split = castle parts that have any, Blocks = rough boxes, Sets = parts that are sets

local CUBE = Data.Cube
local TURN = {} -- the sides of a room are one mesh turned round: by quarter turns
for turn = 0, 3 do
	local c, s = ({ 1, 0, -1, 0 })[turn + 1], ({ 0, 1, 0, -1 })[turn + 1]
	TURN[turn] = CFrame.new(0, 0, 0, c, 0, -s, 0, 1, 0, s, 0, c)
end

local places = setmetatable({}, { __mode = "k" }) -- [a look of a plan] = where its meshes go in the part
local function placeOf(rec, l: number): CFrame
	local look = rec.Plan.Looks[l]
	local cf = places[look]
	if not cf then
		local x, y, z, turn = CastleParts.LookAt(rec.Plan, l)
		cf = CFrame.new(x, y, z) * TURN[turn]
		places[look] = cf
	end
	return rec.CF * cf
end

local function turned(cf: CFrame, yaw: number?): CFrame
	return yaw and cf * CFrame.Angles(0, yaw, 0) or cf
end

local function cubeCF(rec, i)
	local x, y, z, _, _, _, yaw = CastleParts.CubeFrame(rec.Cubes, i)
	return turned(rec.CF * CFrame.new(x, y, z), yaw)
end
Draw.CubeCF = cubeCF

function Draw.CubePart(rec, i, shadow: boolean?)
	local cubes = rec.Cubes
	local s = cubes.Of[i]
	local _, _, _, sx, sy, sz = CastleParts.CubeFrame(cubes, i)
	return Pool.Take(sx, sy, sz, CastleParts.StoneColor(cubes, s), cubes.Stones[s].Role == "Window", shadow)
end

---------------------------------------------------------------- what is ready, and showing it
-- rec.Put = { [o] = where it goes, once the change is shown }, rec.On = the same of what is on the screen
local function above(rec, lift: number?): number -- how far over its place it is right now, studs
	return rec.Drop + (lift and math.min(rec.Raised, lift) * CUBE or 0)
end
local function shifted(rec, o, cf: CFrame): CFrame
	if rec.Held then return Pool.Away end
	local up = above(rec, o.Lift)
	return up ~= 0 and cf + Vector3.new(0, up, 0) or cf
end

local function put(rec, o, cf: CFrame, l: number) -- l = its look
	o.Lift = rec.Plan.Looks[l].Lift
	rec.Put[o] = cf
end

function Draw.Drop(rec, o)
	rec.Put[o] = nil
	if o.Shown then
		rec.Off[#rec.Off + 1] = o -- (nobody else may have it before it is off the screen)
	elseif o.From then
		Bake.Give(o)
	else
		Pool.Give(o)
	end
end
local drop = Draw.Drop

function Draw.Show(rec)
	for _, o in ipairs(rec.Off) do
		o.Shown, rec.On[o] = nil, nil
		if o.Dressed then Pool.Dress(o) end
		if o.From then Bake.Give(o) else Pool.Give(o) end
	end
	table.clear(rec.Off)
	local dressed = rec.Holder or rec.Faded
	for o, cf in pairs(rec.Put) do
		o.Shown, rec.On[o] = true, cf
		Pool.Settle(o)
		Pool.Place(o, shifted(rec, o, cf))
		if dressed then Pool.Dress(o, rec.Holder, rec.Faded) end
	end
	table.clear(rec.Put)
end

function Draw.Gather(rec) -- rec.Holder (a Model all of it is in) or rec.Faded (how see-through it is) has changed
	for o in pairs(rec.On) do Pool.Dress(o, rec.Holder, rec.Faded) end
end

function Draw.Pose(rec, lifts: boolean?)
	for o, cf in pairs(rec.On) do
		if o.Lift or not lifts then Pool.Place(o, shifted(rec, o, cf)) end
	end
end

function Draw.Moved(rec, by: CFrame)
	for _, list in ipairs({ rec.On, rec.Put }) do
		for o, cf in pairs(list) do list[o] = by * cf end
	end
	Draw.Pose(rec)
end

---------------------------------------------------------------- lists of boxes
-- the list of parts becomes these boxes: what is there already is used again. -> how many it had to touch
-- (l = the look they belong to; at = what their places count from, else the part's middle)
local function fit(rec, list, boxes, l: number, color, neon, at: CFrame?): number
	local touched = 0
	at = at or rec.CF
	for n, b in ipairs(boxes) do
		local c, glow = color or b[7], neon or b[8] == true
		local x, y, z, yaw = b[1], b[2], b[3], b[9] or 0
		local o = list[n]
		if o and o.Neon ~= glow then
			drop(rec, o)
			o = nil
		end
		local new
		if o then
			new = Pool.Later(o, b[4], b[5], b[6], c)
		else
			o, new = Pool.Take(b[4], b[5], b[6], c, glow), true
			list[n] = o
		end
		if new or o.AX ~= x or o.AY ~= y or o.AZ ~= z or o.AT ~= yaw then
			o.AX, o.AY, o.AZ, o.AT = x, y, z, yaw -- (where it lies in the castle part; only lists look at it)
			put(rec, o, turned(at * CFrame.new(x, y, z), b[9]), l)
			touched += 1
		end
	end
	touched += math.max(0, #list - #boxes)
	for n = #list, #boxes + 1, -1 do
		drop(rec, list[n])
		list[n] = nil
	end
	return touched
end

local function count(rec, n: number) -- n more parts in broken sections
	Draw.Singles += n
	local was = rec.Singles
	rec.Singles = was + n
	if was == 0 and rec.Singles > 0 then Draw.Split += 1 elseif was > 0 and rec.Singles == 0 then Draw.Split -= 1 end
end

local function clearStone(rec, s)
	local list = rec.Stone[s]
	if list then
		for _, o in ipairs(list) do drop(rec, o) end
		count(rec, -#list)
		rec.Stone[s] = nil
	end
end

local function drawStone(rec, s): number
	local cubes = rec.Cubes
	local boxes = CastleParts.StoneBoxes(cubes, s, rec.Solid)
	if #boxes == 0 then
		clearStone(rec, s)
		return 0
	end
	for n, b in ipairs(boxes) do
		local x, y, z, sx, sy, sz, yaw = CastleParts.StoneFrame(cubes, s, b)
		boxes[n] = { x, y, z, sx, sy, sz, [9] = yaw }
	end
	local list = rec.Stone[s] or {}
	rec.Stone[s] = list
	local was = #list
	local touched = fit(rec, list, boxes, cubes.Sections[cubes.SectionOf[s]].Look, CastleParts.StoneColor(cubes, s), cubes.Stones[s].Role == "Window")
	count(rec, #list - was)
	return touched
end

---------------------------------------------------------------- sections
local function clearLaid(rec, sec) -- (see drawLaid)
	if not sec.Laid then return end
	for _, o in ipairs(sec.Laid) do drop(rec, o) end
	Draw.Blocks -= #sec.Laid
	sec.Laid = nil
end

local function clearSection(rec, k, sec) -- all it shows but the hidden stones that a break beside it laid open
	if sec.Copy then
		for _, o in ipairs(sec.Copy) do drop(rec, o) end
		sec.Copy = nil
	end
	if sec.Boxes then
		for _, o in ipairs(sec.Boxes) do drop(rec, o) end
		Draw.Blocks -= #sec.Boxes
		sec.Boxes = nil
	end
	if sec.Core then
		for _, o in ipairs(sec.Core) do drop(rec, o) end
		count(rec, -#sec.Core)
		sec.Core = nil
	end
	if sec.Mode == "stones" or sec.Mode == "rough" then
		for _, s in ipairs(rec.Cubes.Sections[k].Stones) do
			if rec.Shown[s] then rec.DirtyStone[s] = true else clearStone(rec, s) end -- (the mesh of a whole look doesn't have them)
		end
	end
	sec.Mode = nil
end

local function empty(rec, k, sec) -- something else draws everything that is in it from now on
	clearSection(rec, k, sec)
	clearLaid(rec, sec)
	for _, s in ipairs(rec.Cubes.Sections[k].Stones) do
		clearStone(rec, s)
		rec.DirtyStone[s] = nil
	end
end

local function toRough(rec, k, sec)
	empty(rec, k, sec)
	sec.Mode = "rough"
end

local function drawBoxes(rec, k, sec, standing): number
	local list = sec.Boxes or {}
	local was = #list
	local touched = fit(rec, list, CastleParts.Plain(rec.Cubes, k, standing, rec.Shown), rec.Plan.Sections[k].Look)
	sec.Boxes = list
	Draw.Blocks += #list - was
	return touched
end

-- The hidden stones of a whole look that a break beside it laid open, when there is no room for a part for each of them: all of a
-- section's as a few rough boxes
local function drawLaid(rec, k, sec): number
	for _, s in ipairs(rec.Cubes.Sections[k].Stones) do
		if rec.Shown[s] then
			clearStone(rec, s)
			rec.DirtyStone[s] = nil
		end
	end
	local list = sec.Laid or {}
	local was = #list
	local touched = fit(rec, list, CastleParts.Plain(rec.Cubes, k, rec.Solid, rec.Shown, true), rec.Plan.Sections[k].Look)
	sec.Laid = list
	Draw.Blocks += #list - was
	return touched
end

local function most(rec): number
	return Draw.Most * (rec.Rising and Data.Break.Rising or 1)
end

local function drawSection(rec, k): number
	local plan, cubes, sec = rec.Plan, rec.Cubes, rec.Sec[k]
	local section = plan.Sections[k]
	if rec.Left[k] == 0 then
		if cubes then empty(rec, k, sec) end
		return 0
	elseif rec.Copy[section.Look] then -- drawn as a whole
		if sec.Mode ~= "set" then clearSection(rec, k, sec) end
		return 0
	elseif sec.Mode == "set" then
		return 0
	end
	local placed = 0
	if not Bake.Whole(plan, section.Look) then
		if sec.Mode ~= "rough" then toRough(rec, k, sec) end
	elseif rec.Left[k] == section.N and sec.Mode ~= "mesh" and Bake.Section(plan, k) then
		clearSection(rec, k, sec)
		local at = placeOf(rec, section.Look)
		sec.Mode, sec.Copy = "mesh", {}
		for n, t in ipairs(Bake.Section(plan, k)) do
			sec.Copy[n] = Bake.Take(t)
			put(rec, sec.Copy[n], at * t.Off, section.Look)
			placed += 1
		end
	elseif sec.Mode == nil or sec.Mode == "mesh" and rec.Left[k] < section.N then
		clearSection(rec, k, sec)
		if Bake.Sets() or Draw.Singles + section.Visible <= most(rec) * Data.Break.Fill then -- (with sets: room() has said yes)
			sec.Mode = "stones"
			for _, s in ipairs(cubes.Sections[k].Stones) do
				if not cubes.Stones[s].Hidden or rec.Shown[s] then
					rec.DirtyStone[s] = nil
					placed += drawStone(rec, s)
				end
			end
			clearLaid(rec, sec)
		else
			toRough(rec, k, sec)
		end
	elseif sec.Mode == "stones" and Draw.Singles > most(rec) and not Bake.Sets() then
		toRough(rec, k, sec)
	end
	if sec.Mode == "mesh" then return placed end
	if sec.Mode == "rough" then return drawBoxes(rec, k, sec, rec.Solid) end
	local core, was = sec.Core or {}, sec.Core and #sec.Core or 0
	placed += fit(rec, core, CastleParts.Core(cubes, k, rec.Solid), section.Look, CastleParts.Color(cubes.Style, "Core", 1), false)
	sec.Core = core
	count(rec, #core - was)
	return placed
end

---------------------------------------------------------------- sets
-- rec.Sets = { [set] = true }, set = { List = its parts, In = { [section] = rec.Ver of it when it was merged }, Boxes = about how many
-- it was made of }; sec.Set = the one it is in. A set is one merge at most (Bake.SetMost boxes): a change costs only that one again. rec.Jobs = { [job] = true }, those that are being merged: job = { In, Size = Boxes, Look, Result, Failed }. rec.Ver[k] goes up
-- whenever section k changes. In a look that is whole a section only has something to draw where a break beside it laid hidden
-- stones open (rec.Laid[k] = how many)
local function same(rec, own): boolean -- is it still what is there?
	for k, v in pairs(own.In) do
		if rec.Ver[k] ~= v then return false end
	end
	return true
end

local function dropSet(rec, set)
	rec.Sets[set] = nil
	for _, o in ipairs(set.List) do drop(rec, o) end
	Draw.Sets -= #set.List
	for k in pairs(set.In) do
		local sec = rec.Sec[k]
		sec.Mode, sec.Set, rec.DirtySec[k] = nil, nil, true
		for _, s in ipairs(rec.Cubes.Sections[k].Stones) do
			if rec.Shown[s] then rec.DirtyStone[s] = true end
		end
	end
end

local function dropJob(rec, job)
	job.Gone, rec.Jobs[job] = true, nil
	for _, p in ipairs(job.Result or {}) do Bake.Give(p.O) end
end

-- What was merged of a part before it began to build itself up: rec.Old = { { List, In } }. It goes when the part is whole, or when
-- it isn't building any more
local function dropOld(rec)
	for _, set in ipairs(rec.Old) do
		for _, o in ipairs(set.List) do drop(rec, o) end
		Draw.Sets -= #set.List
		for k in pairs(set.In) do
			if rec.Sec[k].Mode == nil then
				rec.DirtySec[k] = true
				for _, s in ipairs(rec.Cubes.Sections[k].Stones) do
					if rec.Shown[s] then rec.DirtyStone[s] = true end
				end
			end
		end
	end
	table.clear(rec.Old)
end

local risers = {} -- [rec] = parts it takes at most while it builds itself up stone by stone
function Draw.Raise(rec)
	risers[rec] = nil
	if not Bake.Sets() then return end
	for job in pairs(rec.Jobs) do dropJob(rec, job) end
	for set in pairs(rec.Sets) do
		for k in pairs(set.In) do rec.Sec[k].Mode, rec.Sec[k].Set = nil, nil end
		table.insert(rec.Old, { List = set.List, In = set.In })
	end
	table.clear(rec.Sets)
end

function Draw.Fits(rec): boolean
	if rec.Dull then return false end
	local need, planned = 0, Draw.Singles
	for k, section in ipairs(rec.Plan.Sections) do
		if rec.Left[k] < section.N then need += section.Visible * Data.Break.Pieces end
	end
	for other, most in pairs(risers) do
		if not other.Rising or other.ByLook or not other.Sec then
			risers[other] = nil
		elseif other ~= rec then
			planned += math.max(0, most - other.Singles)
		end
	end
	if planned + math.max(0, need - rec.Singles) > Draw.Most * Data.Break.Rising * Data.Break.Fill then return false end
	risers[rec] = need
	return true
end

local function install(rec, job) -- what was merged takes the place of what is drawn there
	rec.Jobs[job] = nil
	local set = { List = {}, In = job.In, Boxes = job.Size }
	for k in pairs(job.In) do
		local old = rec.Sec[k].Set
		if old then dropSet(rec, old) end
	end
	for k in pairs(job.In) do
		local sec = rec.Sec[k]
		empty(rec, k, sec)
		sec.Mode, sec.Set, rec.DirtySec[k] = "set", set, nil
	end
	for n, p in ipairs(job.Result) do
		set.List[n] = p.O
		put(rec, p.O, rec.CF * p.Off, job.Look)
	end
	Draw.Sets += #set.List
	Draw.Budget -= #set.List
	rec.Sets[set] = true
end

local function sizeOf(rec, k): number -- about how many boxes it is merged from
	local section = rec.Plan.Sections[k]
	return rec.Copy[section.Look] and rec.Laid[k] or section.Visible * 1.3 + 6
end

local function ask(rec, sections, soon: boolean) -- merge these sections (what slides up by itself)
	local top = soon and Data.Bake.SoonMost or Data.Bake.SetMost
	local groups, open = {}, {}
	for _, k in ipairs(sections) do
		local l = rec.Plan.Sections[k].Look
		local own, size = rec.Plan.Looks[l].Lift and l or 0, sizeOf(rec, k)
		local group = open[own]
		if not group or group.Size + size > top then
			group = { Size = 0 }
			open[own] = group
			groups[#groups + 1] = group
		end
		group.Size += size
		group[#group + 1] = k
	end
	for _, list in ipairs(groups) do
		local job = { In = {}, Soon = soon, Away = rec.Away, Size = list.Size, Look = rec.Plan.Sections[list[1]].Look }
		local looks, laid = {}, {}
		for _, k in ipairs(list) do
			local l = rec.Plan.Sections[k].Look
			job.In[k] = rec.Ver[k]
			looks[l] = looks[l] or {}
			table.insert(looks[l], k)
			laid[l] = rec.Copy[l] ~= nil
		end
		job.Boxes = function(pause)
			local solid, glow = {}, {}
			for l, ks in pairs(looks) do
				if not same(rec, job) then return nil end
				local a, b = CastleParts.Remains(rec.Cubes, ks, rec.Solid, rec.Shown, laid[l], pause)
				table.move(a, 1, #a, #solid + 1, solid)
				table.move(b, 1, #b, #glow + 1, glow)
			end
			if job.Gone or not same(rec, job) then return nil end
			return solid, glow
		end
		job.Done = function(result)
			job.Result, job.Failed = result, result == nil
			rec.Waiting = false
			if Draw.Ready then Draw.Ready(rec) end
		end
		job.Lost = function() -- (it has changed meanwhile)
			rec.Jobs[job] = nil
			rec.Waiting = false
			if Draw.Ready then Draw.Ready(rec) end -- (so that it is asked for again)
		end
		rec.Jobs[job] = true
		Bake.Set(job)
	end
end

local function drawn(rec, k): boolean -- is there anything in it that isn't in the mesh of a whole look, and can it be in a set?
	local l = rec.Plan.Sections[k].Look
	if rec.Copy[l] then return rec.Laid[k] > 0 and not rec.Copy[l].Rough end
	return rec.Left[k] > 0 and Bake.Whole(rec.Plan, l) ~= nil
end

function Draw.Settle(rec, all: boolean?)
	if not rec.Cubes or not rec.Sec or not Bake.Sets() then return end
	for job in pairs(rec.Jobs) do
		if same(rec, job) then return end -- (one thing after the other)
		dropJob(rec, job)
	end
	local front = Draw.Front(rec)
	for part = 1, all and 2 or 1 do -- the rest, and what changes next
		local list, now, size, sets = {}, 0, 0, {} -- now = the parts it is
		for k, sec in ipairs(rec.Sec) do
			if (front[k] == nil) ~= (part == 1) or not drawn(rec, k) then continue end
			local set = sec.Set
			if sec.Mode == "mesh" and not all then continue end
			if set and set.Boxes > Data.Bake.SetMost / 2 then continue end -- (small ones are put together)
			list[#list + 1] = k
			size += sizeOf(rec, k)
			if set then
				if not sets[set] then now += #set.List end
				sets[set] = true
			else
				now += (sec.Copy and #sec.Copy or 0) + (sec.Core and #sec.Core or 0) + (sec.Boxes and #sec.Boxes or 0) + (sec.Laid and #sec.Laid or 0)
				for _, s in ipairs(rec.Cubes.Sections[k].Stones) do
					local stone = rec.Stone[s]
					if stone then now += #stone end
				end
			end
		end
		if #list > 0 and now - math.ceil(size / Data.Bake.SetMost) >= Data.Break.SetFrom then ask(rec, list, false) end
	end
end

-- Is there room to draw what changed stone by stone? Else it has to become a set first. -> true: go on, false: wait for it. A part
-- that builds itself up merges nothing: it goes on look by look instead (rec.Full), and whole looks need no room
local function room(rec): boolean
	rec.Full = false
	if not Bake.Sets() or rec.Rising and rec.ByLook then return true end
	local need, changed, whole = 0, {}, {}
	for k in pairs(rec.DirtySec) do
		local section, sec = rec.Plan.Sections[k], rec.Sec[k]
		if rec.Left[k] > 0 and not rec.Copy[section.Look] and not sec.Set and Bake.Whole(rec.Plan, section.Look) then
			local own = rec.Left[k] == section.N and Bake.Section(rec.Plan, k)
			if not own then
				table.insert(own == nil and whole or changed, k)
				if sec.Mode ~= "stones" then need += section.Visible end
			end
		end
	end
	if #changed + #whole == 0 or rec.NoSets or not rec.Dull and Draw.Singles + need <= (need > 0 and most(rec) * Data.Break.Fill or most(rec)) then return true end
	if rec.Rising then
		rec.Full = true
		return false
	end
	rec.Waiting, rec.Steps = true, true -- (before it asks: where only hidden cubes are left there is nothing to merge, and that is done at once)
	local covered = {}
	for job in pairs(rec.Jobs) do
		for k in pairs(job.In) do covered[k] = job end
	end
	for _, k in ipairs(whole) do Bake.Section(rec.Plan, k, true) end
	local list = {}
	for _, k in ipairs(changed) do
		if covered[k] then Bake.Hurry(covered[k]) else list[#list + 1] = k end
	end
	table.sort(list)
	ask(rec, list, true)
	return false
end

---------------------------------------------------------------- whole looks
local function takeWhole(rec, l)
	local copy = {}
	local from = Bake.Whole(rec.Plan, l)
	if from then
		local at = placeOf(rec, l)
		for n, t in ipairs(from) do
			copy[n] = Bake.Take(t)
			put(rec, copy[n], at * t.Off, l)
		end
	else
		copy.Rough = true
		fit(rec, copy, CastleParts.Rough(rec.Plan, l), l, nil, nil, placeOf(rec, l))
		Draw.Blocks += #copy
	end
	Draw.Budget -= #copy
	return copy
end

local function giveWhole(rec, l)
	local copy = rec.Copy[l]
	if not copy then return end
	for _, o in ipairs(copy) do drop(rec, o) end
	if copy.Rough then Draw.Blocks -= #copy end
	rec.Copy[l] = nil
end

---------------------------------------------------------------- what changed
local function lookOf(rec, i): (number, number, number)
	local s = rec.Cubes.Of[i]
	local k = rec.Cubes.SectionOf[s]
	return s, k, rec.Plan.Sections[k].Look
end

local function lookAt(rec, i): number
	return (select(3, lookOf(rec, i)))
end
function Draw.Where(rec, i): CFrame
	local cf = cubeCF(rec, i)
	local up = above(rec, rec.Plan.Looks[lookAt(rec, i)].Lift)
	return up ~= 0 and cf + Vector3.new(0, up, 0) or cf
end

local function dirty(rec, s, k)
	rec.DirtyStone[s], rec.DirtySec[k] = true, true
	rec.Ver[k] += 1
	rec.Waiting = false
end

local function open(rec, i) -- the hidden stones behind a cube that is gone have to be drawn
	local list = rec.Cubes.Covers[i]
	if list then
		for _, s in ipairs(list) do
			if not rec.Shown[s] then
				local k = rec.Cubes.SectionOf[s]
				rec.Shown[s] = true
				rec.Laid[k] += 1
				dirty(rec, s, k)
			end
		end
	end
end

function Draw.Gone(rec, i)
	if not rec.Solid[i] then return end
	local s, k, l = lookOf(rec, i)
	rec.Solid[i] = nil
	rec.Left[k] -= 1
	rec.LookLeft[l] -= 1
	dirty(rec, s, k)
	open(rec, i)
end

function Draw.Back(rec, i)
	local o = rec.One[i]
	if o then
		drop(rec, o)
		rec.One[i] = nil
		count(rec, -1)
	end
	if rec.Solid[i] then return end
	local s, k, l = lookOf(rec, i)
	rec.Solid[i] = true
	rec.Left[k] += 1
	rec.LookLeft[l] += 1
	dirty(rec, s, k)
end

function Draw.Single(rec, i, o, cf: CFrame?)
	if rec.One[i] then
		if cf then put(rec, rec.One[i], cf, lookAt(rec, i)) end
		return rec.One[i]
	end
	if o then
		o.Shown, o.Lift, rec.On[o] = true, rec.Plan.Looks[lookAt(rec, i)].Lift, cubeCF(rec, i)
	else
		o = Draw.CubePart(rec, i)
		put(rec, o, cf or cubeCF(rec, i), lookAt(rec, i))
		Draw.Budget -= 1
	end
	Draw.Gone(rec, i)
	rec.One[i] = o
	count(rec, 1)
	return o
end

function Draw.Lift(rec, i)
	local o = rec.One[i]
	if o then
		rec.One[i], rec.Put[o], rec.On[o] = nil, nil, nil
		if o.Dressed then Pool.Dress(o) end
		count(rec, -1)
	else
		Draw.Gone(rec, i)
	end
	return o
end

---------------------------------------------------------------- the whole part
function Draw.Start(rec)
	local plan, cubes = rec.Plan, rec.Cubes
	rec.Solid, rec.Left, rec.LookLeft, rec.Sec, rec.Stone, rec.Shown, rec.One = {}, {}, {}, {}, {}, {}, {}
	rec.Copy, rec.DirtyStone, rec.DirtySec, rec.Singles = {}, {}, {}, 0
	rec.Ver, rec.Laid = table.create(#plan.Sections, 0), table.create(#plan.Sections, 0)
	rec.Sets, rec.Jobs, rec.Old, rec.Waiting, rec.Full, rec.NoSets = {}, {}, {}, false, false, nil
	for l in ipairs(plan.Looks) do rec.LookLeft[l] = 0 end
	for k, section in ipairs(plan.Sections) do
		local n = 0
		if cubes then
			for i = section.From, section.To do
				if rec.Present[i] then
					rec.Solid[i] = true
					n += 1
				end
			end
		else
			n = section.N
		end
		rec.Left[k], rec.Sec[k], rec.DirtySec[k] = n, {}, true
		rec.LookLeft[section.Look] += n
	end
	if rec.Count < rec.N then
		for i = 1, rec.N do if not rec.Solid[i] then open(rec, i) end end
	end
end

function Draw.Open(rec)
	for i = 1, rec.N do rec.Solid[i] = true end
end

function Draw.Close(rec)
	rec.Solid, rec.Shown, rec.Stone = {}, {}, {}
end

function Draw.Look(rec, l: number)
	for _, k in ipairs(rec.Plan.Looks[l].Sections) do
		local sec = rec.Sec[k]
		if sec.Mode == "rough" then clearSection(rec, k, sec) end
		if not sec.Set then rec.DirtySec[k] = true end
	end
	rec.Waiting = false
end

function Draw.Improve(rec)
	for l, look in ipairs(rec.Plan.Looks) do
		if Bake.Whole(rec.Plan, l) then
			if rec.Copy[l] and rec.Copy[l].Rough then giveWhole(rec, l) end
			for _, k in ipairs(look.Sections) do
				if rec.Sec[k].Mode == "rough" then clearSection(rec, k, rec.Sec[k]) end
				rec.DirtySec[k] = true
			end
		end
	end
	rec.Waiting = false
end

local function over(): boolean -- no more in this frame
	return Draw.Budget <= 0 or os.clock() > Draw.Till
end

-- What one stone needs. -> how many parts it had to touch
local function refreshStone(rec, s): number
	local cubes = rec.Cubes
	local k = cubes.SectionOf[s]
	local sec = rec.Sec[k]
	local mode = sec.Mode
	if mode == "rough" or mode == "set" or (mode == nil and not rec.Copy[rec.Plan.Sections[k].Look]) then
		clearStone(rec, s)
	elseif mode == "stones" and Draw.Singles > most(rec) and not Bake.Sets() then -- (no room for more pieces: this section gets rough boxes)
		return drawSection(rec, k)
	elseif mode ~= "stones" and rec.Shown[s] and (sec.Laid or rec.Dull or Draw.Singles > most(rec)) then
		return drawLaid(rec, k, sec)
	elseif mode == "stones" and not cubes.Stones[s].Hidden or rec.Shown[s] then
		return drawStone(rec, s)
	end
	return 0
end

function Draw.Refresh(rec): boolean
	if rec.Waiting then return false end
	local whole = true
	for l, look in ipairs(rec.Plan.Looks) do
		local full = rec.LookLeft[l] == look.N
		whole = whole and full
		if full ~= (rec.Copy[l] ~= nil) then
			if full then rec.Copy[l] = takeWhole(rec, l) else giveWhole(rec, l) end
			for _, k in ipairs(look.Sections) do
				rec.DirtySec[k] = true
				rec.Ver[k] += 1
			end
		end
	end
	if whole or not rec.Rising then dropOld(rec) end
	for set in pairs(rec.Sets) do
		if whole or not same(rec, set) then dropSet(rec, set) end
	end
	for job in pairs(rec.Jobs) do
		if job.Failed then rec.NoSets = true end
		if whole or job.Failed or not same(rec, job) then
			dropJob(rec, job)
			rec.SetMark = nil -- (what it was for still has to be merged: the controller asks again once the part is quiet)
		elseif job.Result then
			install(rec, job)
		end
	end
	if whole then rec.Full = false elseif not room(rec) then return false end
	for k in ipairs(rec.Sec) do
		if rec.DirtySec[k] then
			if over() then return false end
			rec.DirtySec[k] = nil
			Draw.Budget -= drawSection(rec, k)
		end
	end
	if whole then -- nothing is laid open any more
		for s in pairs(rec.Shown) do
			clearStone(rec, s)
			clearLaid(rec, rec.Sec[rec.Cubes.SectionOf[s]])
		end
		table.clear(rec.Shown)
		table.clear(rec.DirtyStone)
		for k in ipairs(rec.Laid) do rec.Laid[k] = 0 end
	end
	while true do
		local s = next(rec.DirtyStone)
		if not s then break end
		if over() then return false end
		rec.DirtyStone[s] = nil
		Draw.Budget -= refreshStone(rec, s)
	end
	rec.NoSets = nil
	Draw.Show(rec)
	return true
end

function Draw.Wipe(rec)
	if not rec.Sec then return end
	for l in pairs(rec.Copy) do giveWhole(rec, l) end
	for job in pairs(rec.Jobs) do dropJob(rec, job) end
	for set in pairs(rec.Sets) do dropSet(rec, set) end
	dropOld(rec)
	risers[rec] = nil
	for k, sec in ipairs(rec.Sec) do
		clearSection(rec, k, sec)
		clearLaid(rec, sec)
	end
	for s in pairs(rec.Stone) do clearStone(rec, s) end
	for i, o in pairs(rec.One) do
		drop(rec, o)
		rec.One[i] = nil
		count(rec, -1)
	end
	rec.Sec = nil
end

return Draw
