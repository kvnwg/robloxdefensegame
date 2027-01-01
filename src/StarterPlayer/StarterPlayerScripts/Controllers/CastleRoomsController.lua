-- CastleRoomsController: what is loose on a castle's special rooms and what it does: the cook in his hatch and the snacks he throws, the
-- bellows, the sails, the lions that spit, and a small thing beside every turret a room serves (a bowl, embers, a pinwheel). The rooms
-- themselves are castle parts (CastleCubesController). Which things, where: Util.RoomModels; how they move: CastleRoomFx.Moves; numbers:
-- Data.CastleRooms. Nothing here runs without a room (they need GameConfig.Castle.On and GameConfig.Combos).
--   From the server, attributes on the room's model (Services.CastleService, Services.CastleRooms): Room, RoomSpots, RoomTop, Health,
--   MaxHealth, Serves, Cook, Beat, Blow, Spit, Wets. On a turret: Rooms = "Forge,Kitchen". No room, no attribute.
--   A thing falls off in pieces when the wall behind it goes, and is there again when the room stands again.
--   Controller.Count() -> rooms, parts      for the tests
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Data = require(RS.Shared.Data.CastleRooms)
local Parts = require(RS.Shared.Data.CastleParts)
local Rules = require(RS.Shared.Util.RoomRules)
local RoomModels = require(RS.Shared.Util.RoomModels)
local Folder = script.Parent:WaitForChild("CastleRoomFx")
local Cubes = require(Folder:WaitForChild("Cubes"))
local Moves = require(Folder:WaitForChild("Moves"))
local CastleCubes = require(script.Parent:WaitForChild("CastleCubesController"))
local Kit = require(script.Parent.MonsterFx.Kit)

local Controller = {}

local DRAW, CUBE, ROWS = Data.Draw, Parts.Cube, Parts.Build.Rows
local V3 = Vector3.new

local rooms = {}   -- [model] = rec
local tokens = {}  -- [turret model] = { Text, { { P, Off } }, Wheel }
local connection = nil

-- rec = { Model, Box, Kind, R, Ctx, Serves = { placed id }, G = { [id] = group }, S = {}, At, Sig, Share (of its health), Ground, Wide, Find }
-- group = { Frame, CF, Size, Tall, Food, Down, Grow (0 to 1: it comes back), Wear, Till, Boxes = { { P, Off, Size, Food? } }, Was }

---------------------------------------------------------------- the things
local HIGH = { Sails = true, Axle = true, Fan = true, Niche = true, Lion = true, Jaw = true, Cheeks = true }
local ONTOP = { Chimney = true, Spoon = true, Smoke = true, Sparks = true, Tank = true, Water = true }

local function drop(rec)
	for _, g in pairs(rec.G or {}) do
		for _, b in ipairs(g.Boxes) do Cubes.Give(b.P) end
	end
	rec.G = nil
	Moves.Look(rec)
end

local function find(id: string) -- a placed turret by its id
	local placed = workspace:FindFirstChild("Placed")
	for _, m in ipairs(placed and placed:GetChildren() or {}) do
		if tostring(m:GetAttribute("PlacedId")) == id then return m end
	end
	return nil
end

local function snackFor(id: string): string
	local m = find(id)
	return m and Data.Snacks[m:GetAttribute("Copy") or m:GetAttribute("ItemId")] or "Bun"
end

local function build(rec)
	drop(rec)
	local m = rec.Model
	local item = Rules.Read(m:GetAttribute("Room"))
	local spots = {}
	for side, u in string.gmatch(m:GetAttribute("RoomSpots") or "", "(%d):([-%d.]+)") do table.insert(spots, { Side = tonumber(side), U = tonumber(u) }) end
	rec.Serves = string.split(m:GetAttribute("Serves") or "", ",")
	if rec.Serves[1] == "" then rec.Serves = {} end
	local snacks = {}
	for i, id in ipairs(rec.Serves) do snacks[i] = snackFor(id) end
	rec.Ctx = { Dye = RoomModels.Dye(m:GetAttribute("Look") or m:GetAttribute("Style"), m:GetAttribute("Trim")), Spots = spots, Corner = m:GetAttribute("RoomTop") or 0, Serves = Rules.Serves(item), Snacks = snacks }
	rec.G = {}
	for _, t in ipairs(RoomModels.Things(rec.Kind, rec.Ctx)) do
		local name = string.match(t.Id, "^%a+")
		local plate = name == "Plate"
		local g = { Id = t.Id, Frame = t.Frame, K = t.K, CF = CFrame.identity, Size = 1, Tall = 1, Food = 1, Grow = 1, Wear = 0, Boxes = {}, Live = true,
			Till = DRAW.Stands[ONTOP[name] and (rec.Ctx.Corner > 0 and "Top" or "High") or HIGH[name] and "High" or "Low"] }
		for i, b in ipairs(t.Boxes) do g.Boxes[i] = { P = Cubes.Take(b.Size, b.Color, b.Glow, b.Clear), Off = b.CFrame, Size = b.Size, Food = plate and i > 1 } end
		g.Spin, g.With = t.Spin, t.With
		rec.G[t.Id] = g
	end
end

-- puts a group where it belongs; only what changed
local function draw(rec, g)
	local k, tall, food = g.Size * g.Grow, g.Tall, g.Food
	local at = rec.At * g.Frame * g.CF
	local was = g.Was
	if g.Down then
		if was ~= "Down" then
			g.Was = "Down"
			for _, b in ipairs(g.Boxes) do Cubes.Hide(b.P) end
		end
		return
	end
	if was and was ~= "Down" and was[1] == at and was[2] == k and was[3] == tall and was[4] == food then return end
	local same = was and was ~= "Down" and was[2] == k and was[3] == tall and was[4] == food
	g.Was = { at, k, tall, food }
	for _, b in ipairs(g.Boxes) do
		local f = b.Food and k * food or k
		if f <= 0.02 then
			Cubes.Hide(b.P)
		else
			if not same then b.P.Size = V3(b.Size.X * f, b.Size.Y * f * tall, b.Size.Z * f) end
			local p = b.Off.Position
			Cubes.Move(b.P, at * CFrame.new(p.X * f, p.Y * f * tall, p.Z * f) * b.Off.Rotation)
		end
	end
end

---------------------------------------------------------------- they fall off, and are there again
local function fall(rec, g)
	g.Down = true
	local at = rec.At * g.Frame * g.CF
	local out = at.Position - rec.At.Position
	out = V3(out.X, 0, out.Z)
	out = out.Magnitude > 0.1 and out.Unit or V3(0, 0, -1)
	for i, b in ipairs(g.Boxes) do
		if i > 14 then break end
		Cubes.Loose(at * b.Off, b.Size, b.P.Color, 1 + math.random() * 0.5, { V = out * (2 + math.random() * 7) + V3(math.random() * 4 - 2, 3 + math.random() * 6, math.random() * 4 - 2), G = 42, Spin = 0.3 + math.random() * 0.5,
			Glow = b.P.Material == Enum.Material.Neon })
	end
	if #g.Boxes > 3 and Kit.Visible(at.Position, 10) and Kit.Burst() then Kit.Emit("Dust", at.Position, 5, g.Boxes[1].P.Color, 1.2) end
end

local function wear(rec)
	local m = rec.Model
	local health, most = m:GetAttribute("Health"), m:GetAttribute("MaxHealth")
	local share = type(health) == "number" and type(most) == "number" and most > 0 and math.clamp(health / most, 0, 1) or 1
	local lost = (rec.Share or 1) - share
	rec.Share = share
	local hit = m:GetAttribute("LastHit")
	for _, g in pairs(rec.G or {}) do
		if lost > 0 and typeof(hit) == "Vector3" and (g.Frame.Position - hit).Magnitude < DRAW.Near then g.Wear += lost end
		if g.Down then
			if lost < 0 and share > g.Till + 0.05 then
				g.Down, g.Wear, g.Grow = nil, 0, 0.05
			end
		elseif share <= g.Till or g.Wear >= DRAW.Hit then
			if rec.Seen then fall(rec, g) else g.Down = true end
		elseif share >= 1 then
			g.Wear = 0
		end
	end
end

---------------------------------------------------------------- beside the turrets
local function untoken(m)
	local t = tokens[m]
	tokens[m] = nil
	for _, b in ipairs(t and t.List or {}) do Cubes.Give(b.P) end
end

local PLACE = { Kitchen = { -1, 0 }, Forge = { 1, 0 }, Windmill = { 1, 1 } } -- (beside it, x half its width and depth)
local function token(m, text: string)
	untoken(m)
	local box = m.PrimaryPart
	if not box then return end
	local t = { Text = text, List = {}, At = box.CFrame }
	tokens[m] = t
	local half = box.Size / 2
	for kind in string.gmatch(text, "%a+") do
		local at = PLACE[kind]
		if at then
			local foot = CFrame.new(at[1] * math.max(half.X - 0.3, 0.5), -half.Y, at[2] * math.max(half.Z - 0.3, 0.5))
			for _, b in ipairs(RoomModels.Token(kind)) do table.insert(t.List, { P = Cubes.Take(b.Size, b.Color, b.Glow), Off = foot * b.CFrame }) end
			if kind == "Windmill" then
				local w = RoomModels.Pinwheel()
				t.Wheel = foot * w.Frame
				for _, b in ipairs(w.Boxes) do table.insert(t.List, { P = Cubes.Take(b.Size, b.Color), Off = b.CFrame, Turns = true }) end
			end
		end
	end
	for _, b in ipairs(t.List) do if not b.Turns then Cubes.Move(b.P, box.CFrame * b.Off) end end
end

local function lookAround() -- twice a second: whoever is served, and has moved
	local seen = {}
	if next(rooms) then
		local placed = workspace:FindFirstChild("Placed")
		for _, m in ipairs(placed and placed:GetChildren() or {}) do
			local text = m:GetAttribute("Rooms")
			if text and m.PrimaryPart and Kit.Near(m.PrimaryPart.Position, DRAW.See) then
				seen[m] = true
				local t = tokens[m]
				if not t or t.Text ~= text or t.At ~= m.PrimaryPart.CFrame then token(m, text) end
			end
		end
	end
	for m in pairs(tokens) do if not seen[m] then untoken(m) end end
end

---------------------------------------------------------------- every frame
local lookAt = 0
local function step(dt: number)
	local now, clock = workspace:GetServerTimeNow(), os.clock()
	local built = false
	for m, rec in pairs(rooms) do
		local box = rec.Box
		local hidden = m:GetAttribute("Held") == true or (m:GetAttribute("Fade") or 0) > 0.3
		if hidden or not box.Parent or not Kit.Near(box.Position, DRAW.See) then
			if rec.G then drop(rec) end
			rec.Seen = false
			continue
		end
		rec.At = box.CFrame + V3(0, CastleCubes.DropOf(m), 0)
		local sig = ("%s/%s/%s/%s/%s/%s"):format(m:GetAttribute("Room") or "", m:GetAttribute("RoomSpots") or "", tostring(m:GetAttribute("RoomTop")), m:GetAttribute("Serves") or "",
			m:GetAttribute("Look") or m:GetAttribute("Style") or "", m:GetAttribute("Trim") or "")
		if sig ~= rec.Sig or not rec.G then
			if built then continue end -- (one a frame)
			built = true
			rec.Sig = sig
			rec.Ground = Kit.GroundY(box.Position.X, box.Position.Z, box.Position.Y) or box.Position.Y - box.Size.Y / 2
			build(rec)
			rec.Share = nil
			wear(rec)
		end
		rec.Seen = Kit.Seen(box.Position, 16)
		local moving = rec.Seen and Kit.Near(box.Position, DRAW.Move) and (rec.Share or 1) > 0
		if moving then Moves[rec.Kind](rec, now, dt) elseif rec.S.Throw then Moves.Look(rec) end
		for _, g in pairs(rec.G) do
			local other = g.With and rec.G[g.With]
			if other then g.CF, g.Size, g.Tall = other.CF, other.Size, other.Tall end
			if g.Spin and moving then g.CF = CFrame.Angles(0, now * g.Spin % 6.2832, 0) end
			if g.Grow < 1 then g.Grow = math.min(g.Grow + dt / 0.35, 1) end
			draw(rec, g)
		end
	end
	if clock >= lookAt then
		lookAt = clock + 0.5
		lookAround()
	end
	for m, t in pairs(tokens) do
		if t.Wheel and m.PrimaryPart and Kit.Seen(m.PrimaryPart.Position, 6) then
			local turn = m.PrimaryPart.CFrame * t.Wheel * CFrame.Angles(0, 0, clock * 2.4 % 6.2832)
			for _, b in ipairs(t.List) do if b.Turns then Cubes.Move(b.P, turn * b.Off) end end
		end
	end
	Cubes.Step(dt)
	if not next(rooms) and not next(tokens) and Cubes.Flying() == 0 and connection then
		connection:Disconnect()
		connection = nil
	end
end

local function wake()
	if not connection then connection = RunService.RenderStepped:Connect(step) end
end

---------------------------------------------------------------- which rooms there are
local function forget(m)
	local rec = rooms[m]
	if not rec then return end
	if rec.G and rec.Seen and rec.At then for _, g in pairs(rec.G) do if not g.Down then fall(rec, g) end end end
	drop(rec)
	rooms[m] = nil
end

local function read(m)
	local text = m:GetAttribute("Room")
	local kind = text and Rules.KindOf({ Room = text })
	local R = kind and Data.Rooms[kind]
	local rec = rooms[m]
	if not (R and R.Built and Moves[kind]) then
		if rec then
			drop(rec)
			rooms[m] = nil
		end
		return
	end
	if rec and rec.Kind == kind then return end
	if rec then drop(rec) end
	local box = m:FindFirstChild("Frame") or m.PrimaryPart
	if not box then return end
	rooms[m] = { Model = m, Box = box, Kind = kind, R = R, S = {}, Find = find, Wide = box.Size.X }
	wake()
end

local watched = {}
local function add(m)
	if watched[m] then return end
	watched[m] = {
		m:GetAttributeChangedSignal("Room"):Connect(function() read(m) end),
		m:GetAttributeChangedSignal("Health"):Connect(function()
			local rec = rooms[m]
			if rec and rec.G then wear(rec) end
		end),
	}
	read(m)
end
local function remove(m)
	for _, c in ipairs(watched[m] or {}) do c:Disconnect() end
	watched[m] = nil
	forget(m)
end

function Controller.Count(): (number, number)
	local n, k = 0, 0
	for _, rec in pairs(rooms) do
		n += 1
		for _, g in pairs(rec.G or {}) do k += #g.Boxes end
	end
	return n, k
end

function Controller:Start()
	if not Rules.On() then return end
	CollectionService:GetInstanceAddedSignal(Parts.Tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(Parts.Tag):Connect(remove)
	for _, m in ipairs(CollectionService:GetTagged(Parts.Tag)) do add(m) end
end

return Controller
