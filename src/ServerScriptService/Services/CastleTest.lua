-- CastleTest: the cube test of the castle rework (docs/design-review/castle/BUILD.md parts B to F and H). ADMIN > TOOLS
-- "Cube test" only (RunManager DEBUG CubeTest); the running game never calls it, and it works while GameConfig.Castle.On is
-- false. It puts up castle parts by the castle's own rules (Util.CastleState, CastleWays, CastleBody) and lets some of them lose
-- their health, hold at 1%, go, and come back, so the look and the frame time can be judged. The server only sets attributes;
-- Controllers.CastleCubesController draws. Numbers and castles: Data.CastleParts.Test and Samples.
--   CastleTest.Ring(player)   a whole castle of 60 parts round the plaza: 5 on the ground nearest to the player break, three times
--                             (what stood only on them falls), then every third part is half broken for a while
--   CastleTest.One(player)    a gate, a piece of wall and a tower of three storeys in front of the player, the ground floor breaking
--                             (to film)
--   CastleTest.Rooms(player)  rooms that stay whole, to walk through: four in a row, one per style, joined by doorways, towers with
--                             ladders behind them, stairs up onto the roofs
--   CastleTest.Merged()       how whole parts are drawn, for comparing: baked meshes, merged on this machine, plain boxes
--                             (workspace attribute CubeBake, see Controllers.CastleCubes.Bake)
--   CastleTest.Clear()        everything away; also when a run starts or ends
-- While it runs, workspace attribute CubeTest = the phase; clients print their numbers once a second meanwhile.
-- What one bumps into is as in the game (CastleBody.Things: hollow rooms, ladders, stairs), but monsters ignore these parts: they
-- don't block, and paths go through them. (The real thing: ADMIN > TOOLS "Castle", with GameConfig.Castle.On.)
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Util = Shared:WaitForChild("Util")
local Data = require(Shared:WaitForChild("Data"):WaitForChild("CastleParts"))
local Body = require(Util:WaitForChild("CastleBody"))
local Seams = require(Util:WaitForChild("CastleSeams"))
local State = require(Util:WaitForChild("CastleState"))
local Ways = require(Util:WaitForChild("CastleWays"))
local T, B = Data.Test, Data.Build

local CastleTest = {}

local MAX_HEALTH = 1000
local CLASS = { Wedge = "WedgePart", Ladder = "TrussPart" }
local folder = nil :: Folder?
local run = 0 -- goes up with every start and clear: an older test's loop stops
local watching = false

local function phase(text: string?)
	workspace:SetAttribute("CubeTest", text)
	if text then print("[CubeTest] " .. text) end
end

---------------------------------------------------------------- the parts
-- what a room is furnished as: not the same as the one before it (nil while there is no furniture: Util.CastleFurniture)
local lastTheme = nil
local function themeOf(seed: number): string?
	local module = Util:FindFirstChild("CastleFurniture")
	local ok, theme = pcall(function() return module and (require(module) :: any).Theme(seed, { lastTheme }) end)
	lastTheme = ok and theme or nil
	return lastTheme
end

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

-- solid as long as it stands; coming back, once nobody stands in it
local function solid(model, on: boolean)
	for _, p in ipairs(model:GetChildren()) do
		if p.Name ~= "Box" then
			if not on then
				p.CanCollide = false
			elseif not p.CanCollide and not p:GetAttribute("Waits") then
				p:SetAttribute("Waits", true)
				task.spawn(function()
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

local function part(class: string, name: string, size: Vector3, cf: CFrame, parent)
	local p = Instance.new(class)
	p.Name = name
	p.Size, p.CFrame, p.Transparency = size, cf, 1
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Parent = parent
	return p
end

-- What lies round a part right now, as Services.CastleService tells the clients
local function tell(c)
	local bars = Ways.Bars(c.Ways, function(id)
		local now = c.State.Now.Parts[id]
		return now and c.State.Plan.Parts[id].Level - now.Level or nil
	end, c.State.Now)
	for id, model in ipairs(c.Models) do
		for name, value in pairs(Seams.Drawn(c.State.Plan, c.Ways, id, bars[id], c.State.Now)) do model:SetAttribute(name, value) end
	end
end

-- A castle: rows as in Data.CastleParts.Samples, on a lattice of its own whose middle is `origin`
local function castle(rows, origin: CFrame)
	local st = State.New(0)
	st.Size, st.Tough, st.Best = #rows * 2, MAX_HEALTH, MAX_HEALTH
	local c = { State = st, Models = {}, Origin = origin }
	for i, r in ipairs(rows) do
		local style = r[6] or B.Styles[(i - 1) % #B.Styles + 1]
		local id, why = State.Add(st, { Shape = r[1], X = r[2], Z = r[3], Level = r[4] or 0, Turn = r[5] or 0, Style = style, Roof = r[7] or B.Roofs[1] }, {})
		if id ~= i then error(("part %d, %s: %s"):format(i, r[1], tostring(why))) end
	end
	local open = {}
	for _, way in ipairs(rows.Open or {}) do open[way] = true end
	c.Ways = Ways.Of(st.Plan, { Open = open })
	for i, p in ipairs(st.Plan.Parts) do
		local model = Instance.new("Model")
		model.Name = "Castle" .. p.Shape
		model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		local at, size = Body.Cells(p)
		local box = part("Part", "Box", size, origin * at, model)
		model.PrimaryPart = box
		for _, t in ipairs(Body.Things(p.Shape, c.Ways.Cuts[i])) do
			local s = part(CLASS[t.Kind] or "Part", t.Kind, t.Size, box.CFrame * t.CFrame, model)
			local through = Instance.new("PathfindingModifier")
			through.PassThrough = true
			through.Parent = s
		end
		model:SetAttribute("Shape", p.Shape)
		model:SetAttribute("Style", p.Style)
		model:SetAttribute("Seed", i)
		model:SetAttribute("Roof", p.Roof)
		model:SetAttribute("Trim", p.Trim)
		if B.Shapes[p.Shape].Floor then
			model:SetAttribute("Theme", themeOf(i))
			model:SetAttribute("Tier", T.Tiers[(i - 1) % #T.Tiers + 1])
		end
		model:SetAttribute("MaxHealth", State.Max(st, i))
		model:SetAttribute("Health", State.Max(st, i))
		c.Models[i] = model
	end
	tell(c)
	for _, model in ipairs(c.Models) do
		CollectionService:AddTag(model, Data.Tag)
		model.Parent = folder
		solid(model, true)
	end
	return c
end

local function pose(c, id: number, seen: boolean) -- where it lies now; seen: it falls there, or goes back up
	local model = c.Models[id]
	local old = model.PrimaryPart.CFrame
	local new = c.Origin * (Body.Cells(c.State.Now.Parts[id]))
	for _, p in ipairs(model:GetChildren()) do p.CFrame = new * old:ToObjectSpace(p.CFrame) end
	model:SetAttribute("FallDrop", seen and old.Y - new.Y or nil)
	model:SetAttribute("FallAt", seen and workspace:GetServerTimeNow() or nil)
end

---------------------------------------------------------------- hits and phases
-- a hit from outside, at a monster's height, until the part has this share of its health left; k walks along the wall
local function hit(c, id: number, k: number, share: number)
	local st, model = c.State, c.Models[id]
	local health = st.Health[id]
	if not health or health <= 0 then return end
	local box = model.PrimaryPart
	local size, away = box.Size, box.CFrame.Position - c.Middle
	local out = box.CFrame:VectorToObjectSpace(Vector3.new(away.X, 0, away.Z))
	local along = ({ -0.18, 0.12, -0.05, 0.22 })[k % 4 + 1]
	local y = T.HitHeight - size.Y / 2
	model:SetAttribute("LastHit", math.abs(out.X) > math.abs(out.Z) and Vector3.new(math.sign(out.X) * size.X / 2, y, along * size.Z)
		or Vector3.new(along * size.X, y, (out.Z > 0 and 1 or -1) * size.Z / 2))
	local ev = State.Hit(st, id, math.max(health - State.Max(st, id) * share, 0))
	if not ev then return end
	for _, broke in ipairs(ev.Broke) do
		c.Models[broke]:SetAttribute("Health", 0)
		solid(c.Models[broke], false)
	end
	for _, f in ipairs(ev.Fell) do pose(c, f.Id, true) end
	for i, m in ipairs(c.Models) do
		if st.Health[i] > 0 then m:SetAttribute("Health", st.Health[i]) end
	end
	if #ev.Broke > 0 then tell(c) end
end

local function raise(c)
	local ev = State.Raise(c.State)
	for _, id in ipairs(ev.Home) do pose(c, id, true) end
	for _, id in ipairs(ev.Back) do pose(c, id, false) end
	for id, model in ipairs(c.Models) do
		model:SetAttribute("Health", c.State.Health[id])
		solid(model, true)
	end
	tell(c)
end

-- breaking = the places of the parts that take hits; half = every how manieth part is half broken at the end (nil = none)
local function rounds(mine: number, c, breaking, half: number?)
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
			for i, id in ipairs(breaking) do hit(c, id, s // 3 + i, 1 - (1 - T.HoldAt) * s / steps) end
			if not wait(T.Step) then return end
		end
		phase(("hold at %d%%"):format(T.HoldAt * 100) .. tag)
		if not wait(T.Hold) then return end
		phase("gone" .. tag)
		for i, id in ipairs(breaking) do hit(c, id, i, 0) end
		if not wait(T.Gone) then return end
		phase("building up" .. tag)
		raise(c)
		if not wait(T.Rebuild) then return end
		phase("whole again" .. tag)
		if not wait(T.Rest) then return end
	end
	if half then
		phase(("every %d. part half broken"):format(half))
		local steps = math.floor(T.Crumble / T.Step / 2 + 0.5)
		for s = 1, steps do
			for id = half, #c.Models, half do hit(c, id, s // 3 + id, 1 - (1 - T.HalfAt) * s / steps) end
			if not wait(T.Step) then return end
		end
		phase(("every %d. part half broken, at rest"):format(half))
		if not wait(T.HalfHold) then return end
		phase("all of it building up")
		raise(c)
		if not wait(T.Rebuild) then return end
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
	if not inRun() then return false, "Start a run first: the castle stands round the plaza" end
	local mine = start()
	local root = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local at = root and root.Position or Vector3.new(0, 0, -80)
	task.spawn(function()
		phase("nothing there yet") -- the frame time without the parts, to compare with
		task.wait(T.Empty)
		if run ~= mine then return end
		local c = castle(Data.Samples[T.Castle], CFrame.new())
		c.Middle = Vector3.zero
		local near = {}
		for id, p in ipairs(c.State.Plan.Parts) do
			if p.Level == 0 then table.insert(near, { id, ((c.Models[id].PrimaryPart.CFrame.Position - at) * Vector3.new(1, 0, 1)).Magnitude }) end
		end
		table.sort(near, function(a, b) return a[2] < b[2] end)
		local breaking = {}
		for i = 1, T.Breaking do breaking[i] = near[i][1] end
		print(("[CubeTest] %d parts, %d of them break: those on the ground nearest to you"):format(#c.Models, #breaking))
		rounds(mine, c, breaking, T.Half)
	end)
	return "Cube test: the castle stands in " .. T.Empty .. " s; numbers in the Output"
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
	local c = castle(T.One, foot)
	c.Middle = (foot * CFrame.new(0, 0, 60)).Position -- (so that all hits come from the front)
	task.spawn(rounds, mine, c, T.One.Break)
	return "Cube test: a gate, a wall and a tower in front of you"
end

function CastleTest.Rooms(player: Player?): (any, string?)
	local foot = before(player, T.OneAway)
	if not foot then return false, "Your character isn't there" end
	start()
	castle(T.Rooms, foot)
	phase("rooms to walk in")
	return "Cube test: rooms to walk through in front of you, ladders in the towers behind, stairs on the left; they stay until \"Cube test: clear\""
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
