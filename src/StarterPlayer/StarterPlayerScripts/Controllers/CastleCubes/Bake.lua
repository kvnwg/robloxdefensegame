-- CastleCubes.Bake: the meshes castle parts are drawn with. A part is put together from looks (a wall; a stretch of a room's side, its
-- corners, floor and ceiling; what is on top: Util.CastleShapes, plan.Looks), and a whole look is one mesh.
-- Where the meshes come from, best first:
--   1. baked in Studio: ReplicatedStorage.CastleLooks.<look> with the parts Whole and WholeGlow (its windows), if the script was
--      told to also S<n> and G<n>, one section each; made by tools/castle/bake_looks.luau. The folder's attribute Version says which version of the maths they were made from: if that
--      isn't Data's, they are left alone and the Output says so,
--   2. merged on this player's machine, one after the other (GeometryService:UnionAsync),
--   3. none: the look is drawn in rough boxes (CastleCubes.Draw), as it is until it is merged.
-- What is left of a broken look is merged here too, once it is quiet: a set (Bake.Set). So only what is being hit is drawn stone
-- by stone.
--   Bake.Load(plan)                   finds the looks' meshes, or puts them in the queue to be merged
--   Bake.Whole(plan, look) -> list of templates or nil
--   Bake.Section(plan, k, soon?) -> the same of one whole section of a look that is broken; it is merged the first time it is asked for
--   Bake.All(plan) -> true when all of its looks are there, or it is no use to wait for them
--   Bake.Piece(piece) -> the same as Whole for a piece of furniture (baked in ReplicatedStorage.CastleFurniture.<Look>)
--   Bake.Take(template) -> o          a copy (Pool.Wrap): place it at the part's CFrame * the look's place * template.Off
--   Bake.Give(o)                      back (o.From = its template)
--   Bake.Sets() -> true when sets can be made
--   Bake.Set(job) -> job              job = { Boxes = function(pause) -> solid, glow or nil when nobody wants it any more, Done =
--                                     function(list) with { { O = o, Off } } (each the only one of its kind: Take isn't needed) or nil
--                                     when it failed, Soon = something waits for it: before everything else, Gone = set it to call
--                                     it off (then Done never comes), Away = studs from the camera }
--   Bake.Step(dt, calm)               every frame: calm = nothing waits for a merge
--   Bake.Hurry(job)                   it is Soon from now on
--   Bake.Ready = function(name)       called when a look has become ready
--   Bake.PieceReady = function(look), Bake.BarsReady   the same for a piece of furniture, and of what shuts a doorway
--   Bake.Forget()                     look again for all of them (the test's switch)
--   Bake.Stats() -> looks ready, looks and pieces waiting, merges failed, copies in use, sets waiting, merges done, ms of one
-- workspace attribute CubeBake (the test's switch): nil = as above, "Merge" = as if nothing was baked, "Boxes" = no meshes.
local GeometryService = game:GetService("GeometryService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"):WaitForChild("CastleParts"))
local CastleParts = require(Shared:WaitForChild("Util"):WaitForChild("CastleParts"))
local Pool = require(script.Parent:WaitForChild("Pool"))

local Bake = { Ready = nil :: any, PieceReady = nil :: any }
local B = Data.Bake

local looks = {} -- [look name] = { Whole = { template }?, Rough = there will be none, Sections = { [local number] = { template },
-- false = it can't be merged }, Jobs = { [local number] = its job } }
local pieces = {} -- furniture: [Look] = { List = { template }? }
local first, queue, later, running, round = {}, {}, {}, 0, 0 -- (running = merges at once; first = what a part waits for, later = what is quiet)
local ready, failed, used = 0, 0, 0
local molds = {} -- lists of parts a merge is made from, used again and again
local merges, spent, bad = 0, 0, 0 -- bad = sets that failed one after the other
local frame, last = 1 / 60, 0 -- seconds a frame takes lately, and the last merge took

local function template(part: BasePart, off: CFrame)
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, true
	return { Part = part, Off = off, Free = {} }
end

---------------------------------------------------------------- merging here
local function shape(p: Part, b, neon: boolean)
	p.Material = neon and Pool.Glow or Pool.Plain
	p.Color, p.Size = b[7], Vector3.new(b[4], b[5], b[6])
	p.CFrame = b[9] and CFrame.new(b[1], b[2], b[3]) * CFrame.Angles(0, b[9], 0) or CFrame.new(b[1], b[2], b[3])
	return p
end
local function newPart(): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide = true, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	return p
end

-- boxes -> one part, or nil and why not
local function merge(boxes, neon: boolean)
	if #boxes == 1 then return shape(newPart(), boxes[1], neon) end
	local own, rest = table.remove(molds) or {}, {}
	for i, b in ipairs(boxes) do
		own[i] = own[i] or newPart()
		shape(own[i], b, neon)
		if i > 1 then rest[i - 1] = own[i] end
	end
	local began = os.clock()
	local ok, res = pcall(function()
		return GeometryService:UnionAsync(own[1], rest, {
			CollisionFidelity = Enum.CollisionFidelity.Box,
			RenderFidelity = (Enum.RenderFidelity :: any)[B.Fidelity],
			SplitApart = false,
		})
	end)
	merges += 1
	last = os.clock() - began
	spent += last
	table.insert(molds, own)
	local made = ok and type(res) == "table" and res[1] or nil
	if not made then return nil, tostring(res) end
	made.UsePartColor = false
	return made
end

local function rest(gap: number)
	if frame > B.SlowFrame then gap = math.max(gap, last * B.Rest) end
	if gap > 0 then task.wait(gap) end
end

-- solid and glowing boxes -> templates, or nil and why not
local function mergeAll(solid, glow, most: number, gap: number)
	local list = {}
	for n, boxes in ipairs({ solid, glow }) do
		for from = 1, #boxes, most do
			if #list > 0 then rest(gap) end
			local part, why = merge(table.move(boxes, from, math.min(from + most - 1, #boxes), 1, {}), n == 2)
			if not part then
				for _, t in ipairs(list) do t.Part:Destroy() end
				return nil, why
			end
			table.insert(list, template(part, part.CFrame))
		end
	end
	return list
end

local function foremost(): number -- of those a part waits for: the nearest to the camera, but a second of waiting counts for Patience studs
	local now, best, least = os.clock(), 1, math.huge
	for n, job in ipairs(first) do
		local v = (job.Away or 0) + (job.Since - now) * B.Patience
		if v < least then best, least = n, v end
	end
	return best
end

-- jobs: { Name, Boxes = function(pause) -> solid, glow, Done = function(templates or nil), Gone, Set }
local function work(mine: number)
	local till = 0
	local function pause() -- (working out the boxes is spread over frames)
		if os.clock() >= till then
			task.wait()
			till = os.clock() + B.Slice
		end
	end
	while round == mine and #first + #queue + #later > 0 do
		local list = #first > 0 and first or #queue > 0 and queue or later
		local job = table.remove(list, list == first and foremost() or 1)
		if job.Gone then continue end
		local gap = job.Soon and B.SoonGap or B.Gap
		till = os.clock() + B.Slice
		local ok, made, why = pcall(function()
			local solid, glow = job.Boxes(pause)
			if not solid or job.Gone then return nil, "gone" end
			return mergeAll(solid, glow, job.Set and B.SetMost or B.Most, gap)
		end)
		if job.Gone or why == "gone" or round ~= mine then
			for _, t in ipairs(ok and made or {}) do t.Part:Destroy() end
			if round ~= mine then break end
			if not job.Gone and job.Lost then job.Lost() end
			continue
		end
		if ok and made then
			if job.Set then bad = 0 end
			job.Done(made)
		else
			failed += 1
			if job.Set then bad += 1 end
			job.Done(nil)
			if failed <= 3 then
				warn(("[CastleCubes] couldn't merge a piece of %s: %s (drawn in boxes)"):format(job.Name, tostring(ok and why or made)))
			end
		end
		rest(gap)
	end
	if round == mine then running -= 1 end
end

local function line(job, list)
	table.insert(list or queue, job)
	job.Since = os.clock()
	if running < (job.Soon and B.Together or 1) then
		running += 1
		task.spawn(work, round)
	end
end

function Bake.Sets(): boolean
	return B.Merge and bad < 3 and workspace:GetAttribute("CubeBake") ~= "Boxes"
end

function Bake.Set(job)
	local done = job.Done
	job.Set, job.Name = true, "a broken part"
	job.Done = function(list)
		if not list then return done(nil) end
		local own = {}
		for n, t in ipairs(list) do
			local o = Pool.Wrap(t.Part)
			t.Over, o.From = true, t -- (nobody else has it: it goes when it is given back)
			t.Part.Name, t.Part.CFrame = "Set", Pool.Away
			t.Part.Parent = Pool.Folder()
			used += 1
			own[n] = { O = o, Off = t.Off }
		end
		done(own)
	end
	line(job, job.Soon and first or later)
	return job
end

function Bake.Step(dt: number, calm: boolean) -- every frame; calm = nothing waits for a merge any more
	frame += (math.min(dt, 0.2) - frame) * 0.1
	if calm and #first > 0 then
		for _, job in ipairs(first) do
			job.Soon = false
			table.insert(later, job)
		end
		table.clear(first)
	end
end

function Bake.Hurry(job) -- something waits for it now
	if job.Soon then return end
	job.Soon = true
	local at = table.find(later, job)
	if at then
		table.remove(later, at)
		job.Since = os.clock()
		table.insert(first, job)
	end
end

---------------------------------------------------------------- what was baked in Studio
local complained = false
local function fromStudio(own, name: string)
	local folder = ReplicatedStorage:FindFirstChild(B.Folder)
	if folder and folder:GetAttribute("Version") ~= B.Version then
		if not complained then warn("[CastleCubes] the baked looks are out of date: run tools/castle/bake_looks.luau in Studio again") end
		complained = true
		return nil
	end
	local baked = folder and folder:FindFirstChild(name)
	if not baked then return nil end
	local function get(child: string)
		local part = baked:FindFirstChild(child)
		local off = part and part:GetAttribute("Off")
		return part and typeof(off) == "CFrame" and template(part :: BasePart, off) or nil
	end
	local whole = get("Whole")
	if not whole then return nil end
	local look = { Whole = { whole, get("WholeGlow") }, Sections = {}, Jobs = {} }
	for n = 1, #own.Sections do
		local solid, glow = get("S" .. n), get("G" .. n)
		if solid or glow then look.Sections[n] = solid and { solid, glow } or { glow } end
	end
	return look
end

function Bake.Load(plan)
	for l, own in ipairs(plan.Looks) do
		local name = own.Name
		if not looks[name] then
			local mode = workspace:GetAttribute("CubeBake")
			local look = mode == nil and fromStudio(own, name) or { Sections = {}, Jobs = {} }
			looks[name] = look
			if look.Whole then
				ready += 1
			elseif mode == "Boxes" or not B.Merge then
				look.Rough = true
			else
				line({
					Name = name,
					Boxes = function(pause) return CastleParts.Mesh(plan, l, nil, pause) end,
					Done = function(list)
						look.Whole = list
						look.Rough = not list
						if not list then return end
						ready += 1
						if Bake.Ready then Bake.Ready(name) end
					end,
				})
			end
		end
	end
end

function Bake.Whole(plan, l: number)
	local look = looks[plan.Looks[l].Name]
	return look and look.Whole
end

-- One section by itself, every cube of it standing, while its look is broken: a list of templates; nil = it is being merged from now
-- on (Bake.Ready says when it is there; soon = something waits for it); false = there won't be one
function Bake.Section(plan, k: number, soon: boolean?)
	local n, l = plan.Sections[k].Local, plan.Sections[k].Look
	local look = looks[plan.Looks[l].Name]
	if not look then return false end
	local list = look.Sections[n]
	if list ~= nil then return list end
	if not Bake.Sets() then return false end
	local job = look.Jobs[n]
	if job then
		if soon then Bake.Hurry(job) end
		return nil
	end
	local name = plan.Looks[l].Name
	job = { Name = name, Soon = soon, Set = true, Boxes = function(pause) return CastleParts.Mesh(plan, l, n, pause) end }
	job.Done = function(made)
		look.Jobs[n], look.Sections[n] = nil, made or false
		if looks[name] == look and Bake.Ready then Bake.Ready(name) end
	end
	look.Jobs[n] = job
	line(job, soon and first or later)
	return nil
end

function Bake.All(plan): boolean
	for l in ipairs(plan.Looks) do
		local look = looks[plan.Looks[l].Name]
		if not (look and (look.Whole or look.Rough)) then return false end
	end
	return true
end

local function each(fn) -- every template there is
	for _, look in pairs(looks) do
		for _, t in ipairs(look.Whole or {}) do fn(t) end
		for _, list in pairs(look.Sections) do
			for _, t in ipairs(list or {}) do fn(t) end
		end
	end
	for _, own in pairs(pieces) do
		for _, t in ipairs(own.List or {}) do fn(t) end
	end
end

function Bake.Trim() -- copies nobody uses (the meshes themselves are kept)
	each(function(t)
		for _, o in ipairs(t.Free) do o.P:Destroy() end
		table.clear(t.Free)
	end)
	if running > 0 then return end
	for _, own in ipairs(molds) do
		for _, p in ipairs(own) do p:Destroy() end
	end
	table.clear(molds)
end

-- a piece of furniture (Util.CastleFurniture.Piece): its templates, or nil while there are none
function Bake.Piece(piece)
	local name = piece.Look
	local own = pieces[name or piece]
	if not own then
		own = {}
		pieces[name or piece] = own
		local mode = workspace:GetAttribute("CubeBake")
		local folder = mode == nil and name and ReplicatedStorage:FindFirstChild(Data.Decor.Folder)
		local baked = folder and folder:FindFirstChild(name)
		if baked then
			local list = {}
			for _, p in ipairs(baked:IsA("BasePart") and { baked } or baked:GetChildren()) do
				local off = p:GetAttribute("Off")
				if p:IsA("BasePart") and typeof(off) == "CFrame" then table.insert(list, template(p, off)) end
			end
			if #list > 0 then own.List = list end
		end
		if not own.List and mode ~= "Boxes" and B.Merge then
			line({
				Name = tostring(name),
				Boxes = function()
					local solid, glow = {}, {}
					for _, b in ipairs(piece.Boxes) do table.insert(b[8] and glow or solid, b) end
					return solid, glow
				end,
				Done = function(list)
					own.List = list
					if Bake.PieceReady then Bake.PieceReady(name or piece) end
					if Bake.BarsReady then Bake.BarsReady(name) end
				end,
			})
		end
	end
	return own.List
end

function Bake.Forget()
	round += 1
	running = 0
	Bake.Trim()
	each(function(t) t.Over = true end)
	table.clear(looks)
	table.clear(pieces)
	first, queue, later = {}, {}, {}
	ready, failed, bad = 0, 0, 0
end

---------------------------------------------------------------- copies
function Bake.Take(t)
	used += 1
	local o = table.remove(t.Free)
	if not o then
		local copy = t.Part:Clone()
		copy.CFrame = Pool.Away -- (out of sight until it is placed, not where it was baked)
		copy.Parent = Pool.Folder()
		o = Pool.Wrap(copy)
		o.From = t
	end
	return o
end

function Bake.Give(o)
	local t = o.From
	used -= 1
	if t.Over then return Pool.Scrap(o) end
	Pool.Park(o)
	table.insert(t.Free, o)
end

function Bake.Stats()
	return ready, #queue, failed, used, #first + #later + running, merges, merges > 0 and spent / merges * 1000 or 0
end

return Bake
