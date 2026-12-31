-- CastleCubes.Bake: whole castle parts as one mesh. Every cube of a look (Util.CastleParts.Cubes) and the dark filling
-- behind the joints are merged into one part, its windows into a second, with GeometryService:UnionAsync on this
-- player's machine; colours stay per cube. One look at a time, the cubes made over several frames. A look that can't be
-- merged stays "failed" and its parts are drawn in blocks.
--   Bake.Want(cubes) -> look or nil   the merged look when it is ready, else nil (and it gets in the queue)
--   Bake.Take(look) -> list of o      one copy (Pool.Wrap objects); place each at the part's CFrame * look.Off[k]
--   Bake.Give(look, list)             back; Bake.Cool() once a frame after the flush
--   Bake.Ready = function(cubes)      called when a look has become ready
--   Bake.Stats() -> ready, waiting, failed, copies in use
local GeometryService = game:GetService("GeometryService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"):WaitForChild("CastleParts"))
local CastleParts = require(Shared:WaitForChild("Util"):WaitForChild("CastleParts"))
local Pool = require(script.Parent:WaitForChild("Pool"))

local Bake = { Ready = nil :: any }

local looks = {} -- [cubes] = { State = "wait" | "ready" | "failed", Parts = { template }, Off = { CFrame }, Free = { list } }
local queue, running = {}, false
local ready, failed, used = 0, 0, 0
local cooling = {}

local function newPart(x, y, z, sx, sy, sz, color, neon)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide = true, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Material = neon and Enum.Material.Neon or Enum.Material.SmoothPlastic
	p.Color, p.Size, p.CFrame = color, Vector3.new(sx, sy, sz), CFrame.new(x, y, z)
	return p
end

local function merge(list)
	local first = table.remove(list, 1)
	local made
	if #list == 0 then
		made = first
	else
		local ok, res = pcall(function()
			return GeometryService:UnionAsync(first, list, {
				CollisionFidelity = Enum.CollisionFidelity.Box,
				RenderFidelity = Enum.RenderFidelity.Precise,
				SplitApart = false,
			})
		end)
		first:Destroy()
		for _, p in ipairs(list) do p:Destroy() end
		made = ok and type(res) == "table" and res[1] or nil
		if not made then return nil, tostring(res) end
		made.UsePartColor = false
	end
	made.Name = "Whole"
	made.Anchored, made.CanCollide, made.CanTouch, made.CanQuery, made.CastShadow = true, false, false, false, true
	return made
end

local function bake(cubes, look)
	local solid, glow = {}, {}
	for i, c in ipairs(cubes) do
		local x, y, z, sx, sy, sz = CastleParts.CubeFrame(cubes, i)
		local neon = c.Role == "Window"
		table.insert(neon and glow or solid, newPart(x, y, z, sx, sy, sz, CastleParts.Color(cubes.Style, c.Role, c.Shade, c.Tint), neon))
		if i % Data.Bake.Chunk == 0 then task.wait() end
	end
	local dark = CastleParts.Color(cubes.Style, "Core", 1)
	for _, b in ipairs(CastleParts.Core(cubes)) do
		table.insert(solid, newPart(b[1], b[2], b[3], b[4], b[5], b[6], dark, false))
	end
	for _, list in ipairs({ solid, glow }) do
		if #list > 0 then
			local part, why = merge(list)
			if not part then
				for _, p in ipairs(look.Parts) do p:Destroy() end
				if list == solid then for _, p in ipairs(glow) do p:Destroy() end end
				table.clear(look.Parts)
				return why
			end
			table.insert(look.Parts, part)
			table.insert(look.Off, part.CFrame)
		end
	end
	return nil
end

local function work()
	while #queue > 0 do
		local cubes = table.remove(queue, 1)
		local look = looks[cubes]
		local ok, why = pcall(bake, cubes, look)
		if ok and why == nil then
			look.State = "ready"
			ready += 1
			if Bake.Ready then Bake.Ready(cubes) end
		else
			look.State = "failed"
			failed += 1
			if failed <= 3 then
				warn(("[CastleCubes] couldn't merge %s %s: %s (drawn in blocks)"):format(cubes.Style, cubes.Shape, tostring(why)))
			end
		end
		task.wait(Data.Bake.Gap)
	end
	running = false
end

function Bake.On(): boolean
	local set = workspace:GetAttribute("CubeBake") -- the test's switch
	if set ~= nil then return set == true end
	return Data.Bake.Enabled
end

function Bake.Want(cubes)
	if not Bake.On() then return nil end
	local look = looks[cubes]
	if not look then
		look = { State = "wait", Parts = {}, Off = {}, Free = {} }
		looks[cubes] = look
		table.insert(queue, cubes)
		if not running then
			running = true
			task.spawn(work)
		end
	end
	return look.State == "ready" and look or nil
end

function Bake.Take(look)
	used += 1
	local list = table.remove(look.Free)
	if not list then
		list = {}
		for k, part in ipairs(look.Parts) do
			local copy = part:Clone()
			copy.Parent = Pool.Folder()
			list[k] = Pool.Wrap(copy)
		end
	end
	return list
end

function Bake.Give(look, list)
	used -= 1
	for _, o in ipairs(list) do Pool.Park(o) end
	cooling[#cooling + 1] = { look, list }
end

function Bake.Cool()
	for i = #cooling, 1, -1 do
		table.insert(cooling[i][1].Free, cooling[i][2])
		cooling[i] = nil
	end
end

function Bake.Trim() -- copies nobody uses (the looks themselves are kept)
	for _, look in pairs(looks) do
		for _, list in ipairs(look.Free) do
			for _, o in ipairs(list) do o.P:Destroy() end
		end
		table.clear(look.Free)
	end
end

function Bake.Stats()
	return ready, #queue + (running and 1 or 0), failed, used
end

return Bake
