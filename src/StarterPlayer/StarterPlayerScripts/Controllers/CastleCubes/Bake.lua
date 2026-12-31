-- CastleCubes.Bake: the meshes castle parts are drawn with. A part is put together from looks (a wall; a stretch of a room's side, its
-- corners, floor and ceiling; what is on top: Util.CastleShapes, plan.Looks), and a look is there as a whole and section by section.
-- Where the meshes come from, best first:
--   1. baked in Studio: ReplicatedStorage.CastleLooks.<look> with the parts Whole, WholeGlow, S<n>, G<n> (n = the section's
--      number in its look; Glow and G = its windows), made by tools/castle/bake_looks.luau. The folder's attribute Version says
--      which version of the maths they were made from: if that isn't Data's, they are left alone and the Output says so,
--   2. merged on this player's machine, one after the other (GeometryService:UnionAsync): whole looks first, their sections when
--      nothing else waits (until then a broken look is drawn stone by stone),
--   3. none: the look is drawn in rough boxes (CastleCubes.Draw), as it is until it is merged.
--   Bake.Load(plan, pause?)           finds the looks' meshes, or puts them in the queue to be merged
--   Bake.Whole(plan, look) -> list of templates or nil
--   Bake.Section(plan, k) -> the same for one section ({} = nothing in it shows)
--   Bake.Detail(plan, look) -> true when the look is there: as a whole, or all of its sections
--   Bake.All(plan) -> true when all of its looks are, or it is no use to wait for them
--   Bake.Hurry(plan)                  a part that is hit: its sections are merged before anything else
--   Bake.Piece(piece) -> the same for a piece of furniture (baked in ReplicatedStorage.CastleFurniture.<Look>)
--   Bake.Take(template) -> o          a copy (Pool.Wrap): place it at the part's CFrame * the look's place * template.Off
--   Bake.Give(o)                      back (o.From = its template)
--   Bake.Ready = function(name)       called when a look has become ready, and again when the last of its sections has
--   Bake.PieceReady = function(look), Bake.BarsReady   the same for a piece of furniture, and of what shuts a doorway
--   Bake.Forget()                     look again for all of them (the test's switch)
--   Bake.Stats() -> looks ready, looks and pieces waiting, merges failed, copies in use, sections waiting
-- workspace attribute CubeBake (the test's switch): nil = as above, "Merge" = as if nothing was baked, "Boxes" = no meshes.
local GeometryService = game:GetService("GeometryService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"):WaitForChild("CastleParts"))
local CastleParts = require(Shared:WaitForChild("Util"):WaitForChild("CastleParts"))
local Pool = require(script.Parent:WaitForChild("Pool"))

local Bake = { Ready = nil :: any, PieceReady = nil :: any }
local B = Data.Bake

local looks = {} -- [look name] = { Whole = { template }?, Sections = { [local number] = { template } } }
local pieces = {} -- furniture: [Look] = { List = { template }? }
local queue, later, running, round = {}, {}, false, 0 -- (later = the sections)
local ready, failed, used = 0, 0, 0

local function template(part: BasePart, off: CFrame)
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, true
	return { Part = part, Off = off, Free = {} }
end

---------------------------------------------------------------- merging here
local function newPart(b, neon: boolean)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide = true, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Material = neon and Pool.Glow or Pool.Plain
	p.Color, p.Size = b[7], Vector3.new(b[4], b[5], b[6])
	p.CFrame = b[9] and CFrame.new(b[1], b[2], b[3]) * CFrame.Angles(0, b[9], 0) or CFrame.new(b[1], b[2], b[3])
	return p
end

-- boxes -> one part, or nil and why not
local function merge(boxes, neon: boolean)
	local first = newPart(boxes[1], neon)
	if #boxes == 1 then return first end
	local rest = {}
	for i = 2, #boxes do rest[i - 1] = newPart(boxes[i], neon) end
	local ok, res = pcall(function()
		return GeometryService:UnionAsync(first, rest, {
			CollisionFidelity = Enum.CollisionFidelity.Box,
			RenderFidelity = (Enum.RenderFidelity :: any)[B.SectionFidelity],
			SplitApart = false,
		})
	end)
	first:Destroy()
	for _, p in ipairs(rest) do p:Destroy() end
	local made = ok and type(res) == "table" and res[1] or nil
	if not made then return nil, tostring(res) end
	made.UsePartColor = false
	return made
end

-- solid and glowing boxes -> templates, or nil and why not
local function mergeAll(solid, glow)
	local list = {}
	for n, boxes in ipairs({ solid, glow }) do
		for first = 1, #boxes, B.Most do
			local part, why = merge(table.move(boxes, first, math.min(first + B.Most - 1, #boxes), 1, {}), n == 2)
			if not part then
				for _, t in ipairs(list) do t.Part:Destroy() end
				return nil, why
			end
			table.insert(list, template(part, part.CFrame))
		end
	end
	return list
end

-- jobs: { Name, Boxes = function() -> solid, glow, Done = function(templates or nil) }
local function work(mine: number)
	while (#queue > 0 or #later > 0) and round == mine do
		local job = table.remove(#queue > 0 and queue or later, 1)
		local ok, list, why = pcall(function() return mergeAll(job.Boxes()) end)
		if round ~= mine then return end
		if ok and list then
			job.Done(list)
		else
			failed += 1
			job.Done(nil)
			if failed <= 3 then
				warn(("[CastleCubes] couldn't merge a piece of %s: %s (drawn in boxes)"):format(job.Name, tostring(ok and why or list)))
			end
		end
		task.wait(B.Gap)
	end
	running = false
end

local function line(job, last: boolean?)
	table.insert(last and later or queue, job)
	if not running then
		running = true
		task.spawn(work, round)
	end
end

---------------------------------------------------------------- what was baked in Studio
local complained = false
local function fromStudio(plan, l: number, name: string)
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
	local look = { Sections = {}, Left = 0 }
	local whole = get("Whole")
	if whole then look.Whole = { whole, get("WholeGlow") } end
	for n = 1, #plan.Looks[l].Sections do
		local solid, glow = get("S" .. n), get("G" .. n)
		if solid or glow then look.Sections[n] = solid and { solid, glow } or { glow } end
	end
	return look
end

function Bake.Load(plan, pause: (() -> ())?)
	for l, own in ipairs(plan.Looks) do
		local name = own.Name
		if not looks[name] then
			local mode = workspace:GetAttribute("CubeBake")
			local look = mode == nil and fromStudio(plan, l, name) or nil
			look = look or { Sections = {}, Left = 0 }
			looks[name] = looks[name] or look
			look = looks[name]
			if mode == "Boxes" or not B.Merge then
				look.Left, look.Rough = 1, true -- (it will never be there)
			else
				if look.Whole then
					ready += 1
				else
					line({
						Name = name,
						Boxes = function() return CastleParts.Mesh(plan, l) end,
						Done = function(list)
							look.Whole = list
							look.Rough = not list -- (nobody waits for its sections)
							if not list then return end
							ready += 1
							if Bake.Ready then Bake.Ready(name) end
						end,
					})
				end
				for n in ipairs(own.Sections) do
					if not look.Sections[n] then -- (also what is missing of a baked look)
						look.Left += 1
						line({
							Name = name,
							Boxes = function() return CastleParts.Mesh(plan, l, n) end,
							Done = function(list)
								look.Sections[n] = list
								if not list then return end
								look.Left -= 1
								if look.Left == 0 then
									if not look.Whole then ready += 1 end
									if Bake.Ready then Bake.Ready(name) end
								end
							end,
						}, true)
					end
				end
			end
		end
	end
end

function Bake.Hurry(plan) -- this part breaks: its sections come first
	if #later == 0 then return end
	local names, mine, rest = {}, {}, {}
	for _, look in ipairs(plan.Looks) do names[look.Name] = true end
	for _, job in ipairs(later) do table.insert(names[job.Name] and mine or rest, job) end
	if #mine == 0 then return end
	table.move(mine, 1, #mine, #queue + 1, queue)
	later = rest
end

function Bake.All(plan): boolean
	for l in ipairs(plan.Looks) do
		local look = looks[plan.Looks[l].Name]
		if not Bake.Detail(plan, l) and not (look and look.Rough) then return false end
	end
	return true
end

function Bake.Whole(plan, l: number)
	local look = looks[plan.Looks[l].Name]
	return look and look.Whole
end

function Bake.Section(plan, k: number)
	local section = plan.Sections[k]
	local look = looks[plan.Looks[section.Look].Name]
	return look and look.Sections[section.Local]
end

function Bake.Detail(plan, l: number): boolean
	local look = looks[plan.Looks[l].Name]
	return look ~= nil and (look.Whole ~= nil or look.Left == 0)
end

local function each(fn) -- every template there is
	for _, look in pairs(looks) do
		for _, t in ipairs(look.Whole or {}) do fn(t) end
		for _, list in pairs(look.Sections) do
			for _, t in ipairs(list) do fn(t) end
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
	running = false
	Bake.Trim()
	each(function(t) t.Over = true end)
	table.clear(looks)
	table.clear(pieces)
	table.clear(queue)
	table.clear(later)
	ready, failed = 0, 0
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
	if t.Over then
		o.P:Destroy()
		return
	end
	Pool.Park(o)
	table.insert(t.Free, o)
end

function Bake.Stats()
	return ready, #queue, failed, used, #later + (running and 1 or 0)
end

return Bake
