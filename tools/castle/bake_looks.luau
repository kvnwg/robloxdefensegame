-- bake_looks.luau: a Studio tool (Edit mode, not a playtest). Merges the cubes of every castle look into meshes and keeps them
-- in ReplicatedStorage.CastleLooks, so the game only has to copy them (docs/design-review/castle/BUILD.md part C). Paste the
-- whole file into the command bar, or run it through the MCP; it returns the report it prints.
--
-- First the scripts it reads must be in Studio: Shared.Data.CastleParts, Shared.Util.CastleMasonry, Shared.Util.CastleParts.
-- It works for SECONDS, then stops: run it again until the report says "all baked". Looks that are up to date are skipped (the
-- attribute Print says which maths a look was made from), so after a change of the looks just run it again.
-- Then save the place: the meshes live there, not in src/.
--
-- What it makes, per look (CastleParts.Looks: a wall such as Wall_Stone_1; one side of a room with a doorway or a window,
-- Side_Stone_Door_1; its floor and its ceiling, with a hatch or without; what is on top, Room_Stone_Pointed. A room is put
-- together from them, so every set of open sides is there without baking whole rooms):
--   Folder <look>, attributes Print, Triangles, Boxes
--     Whole, WholeGlow      all of it in one mesh, and its lit windows
--     S<n>, G<n>            the same for section n of the look
--   each with the attribute Off (CFrame): where it belongs, from the middle of the part's box (a room's side: as if it were
--   the front one).
-- Nothing else is changed or left behind; a look that fails keeps its old version (Controllers.CastleCubes.Bake uses it only if
-- its Print fits, and merges on the player's machine what is missing).
local SECONDS = 40 -- stop after this long (0 = go on to the end)
local FRESH = false -- true: also bake again what is up to date
local CHUNK = 60 -- boxes in one merge; the merged pieces are merged again until one is left
local PAUSE = 0.02 -- seconds between two merges, so Studio stays awake

local GeometryService = game:GetService("GeometryService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- fresh copies of the scripts: `require` remembers the first version it saw
local copy = Instance.new("Folder")
local shared = ReplicatedStorage:WaitForChild("Shared")
for folder, names in pairs({ Data = { "CastleParts" }, Util = { "CastleMasonry", "CastleParts" } }) do
	local f = Instance.new("Folder")
	f.Name = folder
	for _, name in ipairs(names) do shared:WaitForChild(folder):WaitForChild(name):Clone().Parent = f end
	f.Parent = copy
end
local Data = require(copy:WaitForChild("Data"):WaitForChild("CastleParts")) :: any
local CastleParts = require(copy:WaitForChild("Util"):WaitForChild("CastleParts")) :: any
local B = Data.Bake

local began = os.clock()
local lines = {}
local function say(text: string)
	table.insert(lines, text)
	print("[bake] " .. text)
end

local function clean(list)
	for _, p in ipairs(list) do p:Destroy() end
end

local function block(b, neon: boolean): BasePart
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Material = (Enum.Material :: any)[neon and Data.Material.Window or Data.Material.Default]
	p.Color, p.Size, p.CFrame = b[7], Vector3.new(b[4], b[5], b[6]), CFrame.new(b[1], b[2], b[3])
	return p
end

-- parts -> one part; the parts are used up. Throws when it can't be done
local function union(parts, fidelity: string): BasePart
	if #parts == 1 then return parts[1] end
	local ok, res = pcall(function()
		return GeometryService:UnionAsync(parts[1], table.move(parts, 2, #parts, 1, {}), {
			CollisionFidelity = Enum.CollisionFidelity.Box,
			RenderFidelity = (Enum.RenderFidelity :: any)[fidelity],
			SplitApart = false,
		})
	end)
	clean(parts)
	task.wait(PAUSE)
	local made = ok and type(res) == "table" and res[1]
	if not made then error(tostring(res), 0) end
	if #res > 1 then
		clean(res)
		error("it came back in " .. #res .. " pieces", 0)
	end
	made.UsePartColor = false -- (each cube keeps its own colour)
	return made
end

-- boxes -> one part, in several steps when there are many
local function merge(boxes, neon: boolean, fidelity: string): BasePart
	local parts = {}
	for n, b in ipairs(boxes) do parts[n] = block(b, neon) end
	while #parts > 1 do
		local next = {}
		for first = 1, #parts, CHUNK do
			local some = table.move(parts, first, math.min(first + CHUNK - 1, #parts), 1, {})
			local ok, made = pcall(union, some, fidelity)
			if not ok then
				for n = first + CHUNK, #parts do parts[n]:Destroy() end
				clean(next)
				error(made, 0)
			end
			table.insert(next, made)
		end
		parts = next
	end
	return parts[1]
end

local function triangles(part): number
	local ok, n = pcall(function() return (part :: any).TriangleCount end)
	return ok and type(n) == "number" and n or 12
end

-- every look once: { Name, Cubes, Look = number }
local jobs, seen = CastleParts.Looks(), {}
for _, job in ipairs(jobs) do seen[job.Name] = true end
table.sort(jobs, function(a, b) return a.Name < b.Name end)

local folder = ReplicatedStorage:FindFirstChild(B.Folder)
if not folder then
	folder = Instance.new("Folder")
	folder.Name = B.Folder
	folder.Parent = ReplicatedStorage
end

local done, kept, left, failures = 0, 0, 0, 0
local all, most = 0, { 0, "" }
for _, job in ipairs(jobs) do
	local cubes, l = job.Cubes, job.Look
	local mark = CastleParts.Print(cubes, l)
	local old = folder:FindFirstChild(job.Name)
	if old and not FRESH and old:GetAttribute("Print") == mark then
		kept += 1
		all += old:GetAttribute("Triangles") or 0
	elseif SECONDS > 0 and os.clock() - began > SECONDS then
		left += 1
	else
		local made = Instance.new("Folder")
		made.Name = job.Name
		local count, boxes, missing = 0, 0, {}
		local function add(name: string, list, neon: boolean, fidelity: string): number
			if #list == 0 then return 0 end
			local ok, part = pcall(merge, list, neon, fidelity)
			if not ok then
				table.insert(missing, name .. " (" .. tostring(part) .. ")")
				return 0
			end
			part.Name = name
			part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, true
			part.Material = (Enum.Material :: any)[neon and Data.Material.Window or Data.Material.Default]
			part:SetAttribute("Off", part.CFrame)
			part.Parent = made
			return triangles(part)
		end
		local solid, glow = CastleParts.Mesh(cubes, l)
		boxes = #solid + #glow
		count = add("Whole", solid, false, B.WholeFidelity) + add("WholeGlow", glow, true, B.WholeFidelity)
		local parts = 0
		for n, k in ipairs(cubes.Looks[l].Sections) do
			local s, g = CastleParts.Mesh(cubes, l, k)
			add("S" .. n, s, false, B.SectionFidelity)
			add("G" .. n, g, true, B.SectionFidelity)
			parts += (#s > 0 and 1 or 0) + (#g > 0 and 1 or 0)
		end
		if #missing > 0 then
			failures += #missing
			say(("%s: couldn't merge %s"):format(job.Name, table.concat(missing, ", ")))
		end
		if made:FindFirstChild("Whole") then
			made:SetAttribute("Print", mark)
			made:SetAttribute("Triangles", count)
			made:SetAttribute("Boxes", boxes)
			if old then old:Destroy() end
			made.Parent = folder
			done += 1
			all += count
			if count > most[1] then most = { count, job.Name } end
			say(("%-22s %4d cubes, %3d boxes -> %5d triangles whole, %2d sections in %2d parts"):format(job.Name, cubes.Looks[l].N, boxes, count, #cubes.Looks[l].Sections, parts))
		else
			made:Destroy()
		end
	end
end
for _, old in ipairs(folder:GetChildren()) do -- looks that no longer exist
	if not seen[old.Name] then old:Destroy() end
end
copy:Destroy()

-- what a part of the game is drawn with: all its looks together. { shape, roof, open sides, hatch up, hole from below }
for _, st in ipairs({ "Timber", "Stone", "Sandstone", "Marble" }) do
	local text = {}
	for _, p in ipairs({ { "Wall", "Battlements" }, { "Room", "Flat", "1,2,3,4", true, true }, { "Room", "Battlements", "1" }, { "Room", "Pointed", "" } }) do
		local sum, whole = 0, true
		for _, look in ipairs(CastleParts.Cubes(p[1], st, 1, p[2], nil, p[3] and CastleParts.Ways(p[3], p[4], p[5])).Looks) do
			local f = folder:FindFirstChild(look.Name)
			if f then sum += f:GetAttribute("Triangles") or 0 else whole = false end
		end
		table.insert(text, ("%s %s%s %s"):format(p[1], p[2], p[3] and " open " .. (p[3] == "" and "nowhere" or p[3]) or "", whole and tostring(sum) or "?"))
	end
	say(("triangles of a whole part, %s: %s"):format(st, table.concat(text, "; ")))
end
say(("%d looks: %d baked now, %d were up to date, %d pieces failed, %d still to do, %d triangles in all whole looks, %.0f s"):format(
	#jobs, done, kept, failures, left, all, os.clock() - began))
say(left > 0 and "RUN IT AGAIN: not finished" or failures > 0 and "all looks tried, but something failed (see above)" or "all baked. Save the place.")
return table.concat(lines, "\n")
