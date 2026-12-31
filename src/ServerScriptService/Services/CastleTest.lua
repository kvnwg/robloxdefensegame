-- CastleTest: the cube test of the castle rework (docs/design-review/castle/BUILD.md parts B to D). ADMIN > TOOLS
-- "Cube test" only (RunManager DEBUG CubeTest); the running game never calls it. It puts up castle parts made of cubes
-- and lets some of them lose their health, hold at 1%, go, and come back, so the look and the frame time can be judged.
-- The server only sets attributes; Controllers.CastleCubesController draws. Numbers: Data.CastleParts.Test.
--   CastleTest.Ring(player)   60 parts: a square of walls and towers round the plaza, 5 of them breaking
--   CastleTest.One(player)    a wall and a room with a room on top, in front of the player, both breaking (to film)
--   CastleTest.Rooms(player)  rooms that stay whole, to walk through: four in a row, one per style, joined by doorways, and
--                             behind the third one a room with a ladder up to a room on top of it
--   CastleTest.Merged()       how whole parts are drawn, for comparing: baked meshes, merged on this machine, plain boxes
--                             (workspace attribute CubeBake, see Controllers.CastleCubes.Bake)
--   CastleTest.Clear()        everything away; also when a run starts or ends
-- While it runs, workspace attribute CubeTest = the phase; clients print their numbers once a second meanwhile.
-- A room is hollow: its floor, ceiling and walls are solid boxes of their own, its doorways and hatches are open. The ladder
-- is an invisible TrussPart behind the one that is drawn.
-- Monsters ignore the parts in this step (they don't block, and paths go through them).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"):WaitForChild("CastleParts"))
local T, CUBE = Data.Test, Data.Cube

local CastleTest = {}

local MAX_HEALTH = 1000
local folder = nil :: Folder?
local run = 0 -- goes up with every start and clear: an older test's loop stops
local watching = false

local function phase(text: string?)
	workspace:SetAttribute("CubeTest", text)
	if text then print("[CubeTest] " .. text) end
end

local function sizeOf(shape: string): Vector3
	local c = Data.Shapes[shape].Cells
	return Vector3.new(c[1], c[2], c[3]) * CUBE
end

-- The solid boxes of a part: { middle, size } in studs in its space. ways = { Open, Hatch, HatchBelow }: as its attributes
local function solids(shape: string, ways)
	local S = Data.Shapes[shape]
	local size = sizeOf(shape)
	if not S.Hollow then return { { Vector3.zero, size } } end
	local h, wall, door = size / 2, S.Thick * CUBE, S.Door
	local low, high = -h.Y + CUBE, h.Y - CUBE
	local list = {}
	local function add(x0, y0, z0, x1, y1, z1, turn: number?)
		for _ = 1, turn or 0 do x0, z0, x1, z1 = -z1, x0, -z0, x1 end -- (a quarter turn: the front becomes the right side)
		if x1 - x0 < 0.01 or z1 - z0 < 0.01 then return end
		local a, b = Vector3.new(x0, y0, z0), Vector3.new(x1, y1, z1)
		table.insert(list, { (a + b) / 2, b - a })
	end
	-- the floor and the ceiling, round the hole for a ladder
	local H = S.Hatch
	local hx0, hx1 = H.X[1] * CUBE - h.X, (H.X[2] + 1) * CUBE - h.X
	local hz0, hz1 = H.Z[1] * CUBE - h.Z, (H.Z[2] + 1) * CUBE - h.Z
	for _, slab in ipairs({ { -h.Y, low, ways.HatchBelow }, { high, h.Y, ways.Hatch } }) do
		local y0, y1 = slab[1], slab[2]
		if slab[3] then
			add(-h.X, y0, -h.Z, hx0, y1, h.Z)
			add(hx1, y0, -h.Z, h.X, y1, h.Z)
			add(hx0, y0, -h.Z, hx1, y1, hz0)
			add(hx0, y0, hz1, hx1, y1, h.Z)
		else
			add(-h.X, y0, -h.Z, h.X, y1, h.Z)
		end
	end
	-- the four sides, each from its left corner to where the next one begins
	local w, top = door.Width * CUBE / 2, -h.Y + (door.To + 1) * CUBE
	for side = 1, 4 do
		if (ways.Open or "1"):find(tostring(side)) then
			add(-h.X, low, -h.Z, -w, high, -h.Z + wall, side - 1)
			add(w, low, -h.Z, h.X - wall, high, -h.Z + wall, side - 1)
			add(-w, top, -h.Z, w, high, -h.Z + wall, side - 1)
		else
			add(-h.X, low, -h.Z, h.X - wall, high, -h.Z + wall, side - 1)
		end
	end
	return list
end

-- what a room is furnished as: not the same as the one under it (nil while there is no furniture: Util.CastleFurniture)
local lastTheme = nil
local function themeOf(seed: number): string?
	local module = Shared:WaitForChild("Util"):FindFirstChild("CastleFurniture")
	local ok, theme = pcall(function() return module and (require(module) :: any).Theme(seed, { lastTheme }) end)
	lastTheme = ok and theme or nil
	return lastTheme
end

-- One part: `foot` = the middle of its underside, front = -Z. ways = { Open = "1,3", Hatch, HatchBelow }: how you get into a room
-- and up (Controllers.CastleCubesController), nil = the front door; carries = a room of the same size stands on it
local function part(shape: string, style: string, seed: number, roof: string, foot: CFrame, ways: any, carries: boolean?)
	ways = ways or {}
	local size = sizeOf(shape)
	local model = Instance.new("Model")
	model.Name = "Castle" .. shape
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local box = Instance.new("Part")
	box.Name = "Box"
	box.Size = size
	box.CFrame = foot * CFrame.new(0, size.Y / 2, 0)
	box.Transparency = 1
	box.Anchored, box.CanCollide, box.CanTouch, box.CanQuery, box.CastShadow = true, false, false, false, false
	box.Parent = model
	model.PrimaryPart = box
	for _, b in ipairs(solids(shape, ways)) do
		local p = Instance.new("Part")
		p.Name = "Solid"
		p.Size, p.CFrame, p.Transparency = b[2], box.CFrame * CFrame.new(b[1]), 1
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, true, false, false, false
		local through = Instance.new("PathfindingModifier")
		through.PassThrough = true
		through.Parent = p
		p.Parent = model
	end
	model:SetAttribute("Shape", shape)
	model:SetAttribute("Style", style)
	model:SetAttribute("Seed", seed)
	model:SetAttribute("Roof", roof)
	model:SetAttribute("Open", ways.Open)
	model:SetAttribute("Hatch", ways.Hatch)
	model:SetAttribute("HatchBelow", ways.HatchBelow)
	if ways.Hatch then -- up to the top of the floor above
		local H = Data.Shapes[shape].Hatch
		local truss = Instance.new("TrussPart")
		truss.Name = "Ladder"
		truss.Size = Vector3.new(2, size.Y, 2)
		truss.CFrame = box.CFrame * CFrame.new((H.X[1] + H.X[2] + 1) / 2 * CUBE - size.X / 2, CUBE, (H.Z[2] + 1) * CUBE - size.Z / 2)
		truss.Transparency = 1
		truss.Anchored, truss.CanTouch, truss.CanQuery, truss.CastShadow = true, false, false, false
		truss.Parent = model
	end
	if Data.Shapes[shape].Hollow then
		model:SetAttribute("Theme", themeOf(seed))
		model:SetAttribute("Tier", T.Tiers[(seed - 1) % #T.Tiers + 1])
	end
	model:SetAttribute("MaxHealth", MAX_HEALTH)
	model:SetAttribute("Health", MAX_HEALTH)
	if carries then
		local h = size / 2
		model:SetAttribute("Carry", ("%g,%g,%g,%g,%g,%g"):format(-h.X, h.Y, -h.Z, h.X, h.Y + size.Y, h.Z))
	end
	CollectionService:AddTag(model, Data.Tag)
	model.Parent = folder
	return model
end

---------------------------------------------------------------- hits and phases
local function someoneInside(box: BasePart): boolean
	local half = box.Size / 2 + Vector3.new(1, 2.4, 1) -- (a character standing on it isn't inside)
	for _, p in ipairs(Players:GetPlayers()) do
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if root then
			local at = box.CFrame:PointToObjectSpace(root.Position)
			if math.abs(at.X) < half.X and math.abs(at.Y) < half.Y and math.abs(at.Z) < half.Z then return true end
		end
	end
	return false
end

local function setHealth(model, share: number)
	model:SetAttribute("Health", MAX_HEALTH * share)
	for _, p in ipairs(model:GetChildren()) do
		if p.Name == "Solid" then
			if share <= 0 then
				p.CanCollide = false
			elseif not p.CanCollide and not p:GetAttribute("Waits") then
				p:SetAttribute("Waits", true)
				task.spawn(function() -- solid again once nobody stands in it
					while p.Parent and (model:GetAttribute("Health") or 0) > 0 do
						if not someoneInside(p) then
							p.CanCollide = true
							break
						end
						task.wait(0.25)
					end
					p:SetAttribute("Waits", nil)
				end)
			end
		end
	end
end

-- a hit on the front, at a monster's height; k walks along the face
local function hit(model, k: number)
	local size = model.PrimaryPart.Size
	local x = ({ -0.18, 0.12, -0.05, 0.22 })[k % 4 + 1] * size.X
	model:SetAttribute("LastHit", Vector3.new(x, T.HitHeight - size.Y / 2, -size.Z / 2))
end

-- breaking = the parts that take hits; onTop[model] = what stands on it: goes down with it, comes back after it
local function rounds(mine: number, breaking, onTop)
	local function wait(seconds: number): boolean
		task.wait(seconds)
		return run == mine
	end
	phase("whole")
	if not wait(T.Settle) then return end
	for round = 1, T.Rounds do
		local tag = (" (round %d of %d)"):format(round, T.Rounds)
		phase("crumbling" .. tag)
		local steps = math.floor(T.Crumble / T.Step + 0.5)
		for s = 1, steps do
			for i, model in ipairs(breaking) do
				hit(model, s // 3 + i)
				setHealth(model, 1 - (1 - T.HoldAt) * s / steps)
			end
			if not wait(T.Step) then return end
		end
		phase(("hold at %d%%"):format(T.HoldAt * 100) .. tag)
		if not wait(T.Hold) then return end
		phase("gone" .. tag)
		for _, model in ipairs(breaking) do
			setHealth(model, 0)
			if onTop[model] then setHealth(onTop[model], 0) end
		end
		if not wait(T.Gone) then return end
		phase("building up" .. tag)
		for _, model in ipairs(breaking) do setHealth(model, 1) end
		if not wait(T.Rebuild) then return end
		if next(onTop) then
			for _, model in pairs(onTop) do setHealth(model, 1) end
			if not wait(T.Rebuild) then return end
		end
		phase("whole again" .. tag)
		if not wait(T.Rest) then return end
	end
	phase("done, whole and at rest")
	if not wait(T.Settle / 2) then return end
	phase(nil)
	print("[CubeTest] over; the parts stay until \"Cube test: clear\"")
end

local function inRun(): boolean
	local state = ReplicatedStorage:FindFirstChild("RunState")
	local s = state and state:GetAttribute("State")
	return s == "Wave" or s == "Intermission"
end

local function start(): number
	CastleTest.Clear()
	if not watching then
		local state = ReplicatedStorage:FindFirstChild("RunState")
		if state then
			watching = true
			local was = inRun()
			state:GetAttributeChangedSignal("State"):Connect(function()
				local now = inRun()
				if now ~= was then
					was = now
					CastleTest.Clear()
				end
			end)
		end
	end
	folder = Instance.new("Folder")
	folder.Name = T.Folder
	folder.Parent = workspace
	return run
end

---------------------------------------------------------------- the tests
function CastleTest.Ring(player: Player?): (any, string?)
	if not inRun() then return false, "Start a run first: the ring stands round the plaza" end
	local mine = start()
	local w = sizeOf("Room").X
	local half = (T.Side + 1) / 2 * w -- from the middle to the line of the walls
	local root = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local at = root and root.Position or Vector3.new(0, 0, 1)
	-- the side nearest the player breaks: 0 = +X, 1 = +Z, 2 = -X, 3 = -Z
	local near = math.abs(at.X) > math.abs(at.Z) and (at.X > 0 and 0 or 2) or (at.Z > 0 and 1 or 3)
	local breaking = {}

	local function build()
		local seed = 0
		local function tower(foot, style, storeys, roof)
			local top
			for k = 1, storeys do
				seed += 1
				top = part("Room", style, seed, k == storeys and roof or "Flat", foot * CFrame.new(0, (k - 1) * sizeOf("Room").Y, 0), { Open = k == 1 and "1,3" or "" }, k < storeys)
			end
			return top
		end
		local middle = (T.Side + 1) / 2
		for side = 0, 3 do
			local style = T.Styles[side % #T.Styles + 1]
			local out = CFrame.Angles(0, -side * math.pi / 2, 0) -- its X axis = outwards
			local face = CFrame.Angles(0, -math.pi / 2, 0) -- a part's front (-Z) turned to look outwards
			tower(out * CFrame.new(half, 0, -half) * face, style, T.Towers, "Pointed")
			for k = 1, T.Side do
				local foot = out * CFrame.new(half, 0, -half + k * w) * face
				if k == middle then
					local top = tower(foot, style, T.MiddleTowers, "Battlements")
					if side == near then table.insert(breaking, 1, top) end
				else
					seed += 1
					local wall = part("Wall", style, seed, "Battlements", foot)
					if side == near and math.abs(k - middle) <= 2 and #breaking < T.Breaking then table.insert(breaking, wall) end
				end
			end
		end
		return seed
	end
	task.spawn(function()
		phase("nothing there yet") -- the frame time without the parts, to compare with
		task.wait(T.Empty)
		if run ~= mine then return end
		local n = build()
		print(("[CubeTest] %d parts, %d of them break, on the side at %s"):format(n, #breaking, ({ "+X", "+Z", "-X", "-Z" })[near + 1]))
		rounds(mine, breaking, {})
	end)
	return "Cube test: the ring stands in " .. T.Empty .. " s; numbers in the Output"
end

-- a place on the ground in front of the player, its front looking at them
local function before(player: Player?, away: number): CFrame?
	local character = player and player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then return nil end
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	look = look.Magnitude > 0.01 and look.Unit or Vector3.zAxis
	local at = root.Position + look * away
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character :: any }
	local ground = workspace:Raycast(at + Vector3.new(0, 30, 0), Vector3.new(0, -200, 0), params)
	at = Vector3.new(at.X, ground and ground.Position.Y or root.Position.Y - 3, at.Z)
	return CFrame.lookAt(at, at - look)
end

function CastleTest.One(player: Player?): (any, string?)
	local foot = before(player, T.OneAway)
	if not foot then return false, "Your character isn't there" end
	local mine = start()
	local w = sizeOf("Room").X
	local wall = part("Wall", "Stone", 1, "Battlements", foot * CFrame.new(w / 2, 0, 0))
	local room = part("Room", "Stone", 2, "Flat", foot * CFrame.new(-w / 2, 0, 0), { Open = "1,3", Hatch = true }, true)
	local top = part("Room", "Timber", 1, "Pointed", foot * CFrame.new(-w / 2, sizeOf("Room").Y, 0), { Open = "", HatchBelow = true })
	task.spawn(rounds, mine, { wall, room }, { [room] = top })
	return "Cube test: a wall and two rooms in front of you"
end

function CastleTest.Rooms(player: Player?): (any, string?)
	local foot = before(player, T.OneAway)
	if not foot then return false, "Your character isn't there" end
	start()
	local size = sizeOf("Room")
	local function at(x: number, up: number, back: number) return foot * CFrame.new((x - (#T.Styles + 1) / 2) * size.X, up * size.Y, back * size.Z) end
	for k, style in ipairs(T.Styles) do -- (the first and the last have a door to the outside too)
		part("Room", style, k, "Battlements", at(k, 0, 0), { Open = ({ "1,2", "2,4", "2,3,4", "1,4" })[k] or "1" })
	end
	part("Room", T.Styles[3], 5, "Flat", at(3, 0, 1), { Open = "1", Hatch = true }, true)
	part("Room", T.Styles[3], 6, "Pointed", at(3, 1, 1), { Open = "", HatchBelow = true })
	phase("rooms to walk in")
	return "Cube test: rooms to walk through in front of you, a ladder in the one behind; they stay until \"Cube test: clear\""
end

function CastleTest.Merged(): string
	local now = workspace:GetAttribute("CubeBake")
	local after = now == nil and "Merge" or now == "Merge" and "Boxes" or nil
	workspace:SetAttribute("CubeBake", after)
	return "Whole parts are now " .. (after == "Merge" and "merged on this machine" or after == "Boxes" and "plain boxes"
		or "the baked meshes (merged on this machine where there are none)")
end

function CastleTest.Clear(): string
	run += 1
	if folder then
		folder:Destroy()
		folder = nil
	end
	if workspace:GetAttribute("CubeTest") ~= nil then phase(nil) end
	return "Cube test cleared"
end

return CastleTest
