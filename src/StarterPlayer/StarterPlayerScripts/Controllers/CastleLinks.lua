-- CastleLinks: what works with what, seen before it is placed (helper, no Start; docs/design-review/castle/COMBOS.md part 11): from the ghost of
-- a turret or a special room a line of small cubes runs to each thing it would work with, in the colour of the room or the coat, always
-- from the one that gives to the one that takes, and both glow. Out of touch: no line, only an edge round what would take it in (Wants). No words. Which ones: Util.RoomRules Links;
-- numbers: Data.CastleRooms Links. Only on this player's screen.
--   Turrets(moved?) -> { { Id, Item, On, At, Range, Model } }     the turrets that stand, as RoomRules wants them. moved = { [part id] = CFrame }: how
--       far the part they hang on is being carried
--   Show(who, { Links, Parts, Wants?, Wets? })     who = whose hand it is ("Castle", "Turret"); Links = RoomRules.Links; Parts = the castle they are in
--       (Util.CastleGraph); Wants = RoomRules.Wants; Wets = RoomRules.Wets of what is in your hand: that ground shimmers
--   Hide(who)      Count() -> lines, cubes (for the tests)
--   Parts(who, ix, parts, moved?)     what is in your hand is these parts ({ [id] = true }) of the castle ix: the lines of its special rooms
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")

local Shared = RS:WaitForChild("Shared")
local DATA = require(Shared:WaitForChild("Data"):WaitForChild("CastleRooms"))
local L = DATA.Links
local ROWS = require(Shared.Data:WaitForChild("CastleParts")).Build.Rows
local CUBE = require(Shared.Data:WaitForChild("CastleParts")).Cube
local Util = Shared:WaitForChild("Util")
local Grid = require(Util:WaitForChild("CastleGrid"))
local ItemCatalog = require(Util:WaitForChild("ItemCatalog"))
local ItemStats = require(Util:WaitForChild("ItemStats"))
local Rooms = require(Util:WaitForChild("RoomRules"))
local Mirror = require(script.Parent.CastleMirror)
local Ghost = require(script.Parent.CastleGhost)

local CastleLinks = {}
local V3, SMOOTH = Vector3.new, Enum.Material.SmoothPlastic

local hands = {} -- [who] = { Lines = { [key] = line }, Wets = { part } }       line = { From, To, Color, Age, Models, Order, Cubes = { part } }
local connection, folder
local clock = 0

function CastleLinks.Turrets(moved)
	local list = {}
	local placed = workspace:FindFirstChild("Placed")
	for _, m in ipairs(placed and placed:GetChildren() or {}) do
		local item = ItemCatalog.Get(m:GetAttribute("ItemId") or "")
		if item and item.Category == "Turret" and m.PrimaryPart then
			local on = tonumber(string.match(m:GetAttribute("ManHost") or "", "^Castle(%d+)$"))
			local at = m.PrimaryPart.Position
			if on and moved and moved[on] then at = moved[on] * at end
			table.insert(list, {
				Id = tostring(m:GetAttribute("PlacedId")), Item = m:GetAttribute("Copy") or item.Id, On = on, At = at, Model = m,
				Half = m:GetAttribute("ManHost") == nil and math.max(m.PrimaryPart.Size.X, m.PrimaryPart.Size.Z) / 2 or nil,
				High = m.PrimaryPart.Size.Y / 2, Range = ItemStats.Compute(item, m:GetAttribute("Mutation"), m:GetAttribute("Trait")).Range,
			})
		end
	end
	return list
end

---------------------------------------------------------------- the cubes

local free = {}
local function take(size, color, clear, material)
	local p = table.remove(free)
	if not p then
		p = Instance.new("Part")
		p.Name = "Link"
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	end
	if not folder or not folder.Parent then
		folder = Instance.new("Folder")
		folder.Name = "CastleLinks"
		folder.Parent = workspace
	end
	p.Size, p.Color, p.Transparency, p.Material = size, color, clear or 0, material or Enum.Material.Neon
	p.Parent = folder
	return p
end
local function give(p)
	p.Parent = nil
	table.insert(free, p)
end

-- over the middle of a part's roof; over a turret's head
local function place(e, parts)
	if e.Turret then return e.Turret.At + V3(0, (e.Turret.High or 2) + L.Up, 0) end
	local x, y, z = Grid.Centre(parts[e.Part])
	return V3(x, y + ROWS / 2 * CUBE + L.Up, z)
end
local function modelOf(e)
	if e.Part then return Mirror.Model(e.Part) end
	return e.Turret.Model
end
local function keyOf(e) return e.Part and "p" .. e.Part or "t" .. tostring(e.Turret.Id) end

local function glow()
	local list, seen = {}, {}
	for _, h in pairs(hands) do
		for _, line in pairs(h.Lines) do
			for _, m in ipairs(line.Models) do
				if m.Parent and not seen[m] and #list < L.Most + 1 then
					seen[m] = true
					table.insert(list, { Model = m, Color = line.Color })
				end
			end
		end
	end
	for _, h in pairs(hands) do
		for _, w in ipairs(h.Wants or {}) do
			if w.Model.Parent and not seen[w.Model] and #list < L.Most + 1 then
				seen[w.Model] = true
				table.insert(list, w)
			end
		end
	end
	Ghost.Glow(list)
end

local function step(dt)
	clock += dt
	local lines = {}
	for _, h in pairs(hands) do for _, line in pairs(h.Lines) do table.insert(lines, line) end end
	table.sort(lines, function(a, b) return a.Order < b.Order end)
	local phone = UIS.TouchEnabled and not UIS.MouseEnabled or Players.LocalPlayer:GetAttribute("LowFx") == true
	local most = math.floor((phone and L.MostCubesTouch or L.MostCubes) / math.max(#lines, 1))
	local parts, to = {}, {}
	for _, line in ipairs(lines) do
		line.Age += dt
		local a, b = line.From, line.To
		local far = (b - a).Magnitude
		local up = L.Rise + far * L.Bow
		local n = math.clamp(math.floor(far / L.Gap + 0.5), 2, math.max(most, 2))
		for i = #line.Cubes + 1, n do line.Cubes[i] = take(Vector3.one * L.Cube, line.Color) end
		for i = #line.Cubes, n + 1, -1 do
			give(line.Cubes[i])
			line.Cubes[i] = nil
		end
		local run = clock * L.Speed / math.max(far, 1)
		local out = math.min(line.Age / L.Seconds, 1) -- (a new line comes out of its giver)
		for i, p in ipairs(line.Cubes) do
			local t = (i / n + run) % 1
			local s = math.min(t / L.Near, (1 - t) / L.Near, 1)
			if t > out then s = 0 end
			local at = a:Lerp(b, t) + V3(0, up * 4 * t * (1 - t), 0)
			local size = math.max(L.Cube * (0.35 + 0.65 * s), 0.05)
			if math.abs(p.Size.X - size) > 0.02 then p.Size = Vector3.one * size end
			table.insert(parts, p)
			table.insert(to, s > 0.01 and CFrame.new(at) * CFrame.Angles(0, t * 3, 0) or CFrame.new(0, 12000, 0))
		end
	end
	if #parts > 0 then workspace:BulkMoveTo(parts, to, Enum.BulkMoveMode.FireCFrameChanged) end
	if next(hands) == nil and connection then
		connection:Disconnect()
		connection = nil
	end
end

function CastleLinks.Hide(who)
	local h = hands[who]
	if not h then return end
	hands[who] = nil
	for _, line in pairs(h.Lines) do for _, p in ipairs(line.Cubes) do give(p) end end
	for _, p in ipairs(h.Wets) do give(p) end
	glow()
end

function CastleLinks.Show(who, info)
	local n = math.min(#info.Links, L.Most)
	if n == 0 and #(info.Wets or {}) == 0 and #(info.Wants or {}) == 0 then return CastleLinks.Hide(who) end
	local h = hands[who] or { Lines = {}, Wets = {} }
	hands[who] = h
	local was = h.Lines
	h.Lines = {}
	for i = 1, n do
		local e = info.Links[i]
		local key = keyOf(e.From) .. ">" .. keyOf(e.To) .. e.Color:ToHex()
		local line = was[key] or { Age = 0, Cubes = {}, Color = e.Color }
		was[key] = nil
		line.From, line.To, line.Order, line.Models = place(e.From, info.Parts and info.Parts.Parts), place(e.To, info.Parts and info.Parts.Parts), i, {}
		for _, one in ipairs({ e.From, e.To }) do
			local m = modelOf(one)
			if m then table.insert(line.Models, m) end
		end
		h.Lines[key] = line
	end
	for _, line in pairs(was) do for _, p in ipairs(line.Cubes) do give(p) end end
	h.Wants = {}
	for i = 1, math.min(#(info.Wants or {}), L.Wants) do
		local m = modelOf(info.Wants[i])
		if m then table.insert(h.Wants, { Model = m, Color = info.Wants[i].Color, Faint = true }) end
	end
	-- the ground a Water Spout would wet
	for i, w in ipairs(info.Wets or {}) do
		local p = h.Wets[i] or take(Vector3.one, w.Color, L.Ground, SMOOTH)
		h.Wets[i] = p
		p.Size, p.Color = V3(w.Size.X, L.Thick, w.Size.Z), w.Color
		p.CFrame = CFrame.new(0, L.Thick / 2 + 0.05 - w.CFrame.Position.Y, 0) * w.CFrame
	end
	for i = #h.Wets, #(info.Wets or {}) + 1, -1 do
		give(h.Wets[i])
		h.Wets[i] = nil
	end
	glow()
	if not connection then connection = RunService.RenderStepped:Connect(step) end
end

function CastleLinks.Count(): (number, number, number)
	local n, k, w = 0, 0, 0
	for _, h in pairs(hands) do
		w += #h.Wets
		for _, line in pairs(h.Lines) do
			n += 1
			k += #line.Cubes
		end
	end
	return n, k, w
end

-- what is in your hand is these parts of the castle ix (with it): its lines
function CastleLinks.Parts(who, ix, parts, moved)
	if not Rooms.On() or next(parts) == nil then return CastleLinks.Hide(who) end
	local wets = {}
	for id in pairs(parts) do
		local p = ix.Parts[id]
		local R = p and DATA.Rooms[Rooms.KindOf(p) or ""]
		if R and R.Coat then
			for _, w in ipairs(Rooms.Wets(ix, p)) do table.insert(wets, { CFrame = w.CFrame, Size = w.Size, Color = R.Pool or R.Color }) end
		end
	end
	local turrets = CastleLinks.Turrets(moved)
	local links = Rooms.Links(ix, turrets, parts, {})
	CastleLinks.Show(who, { Links = links, Parts = ix, Wants = Rooms.Wants(ix, turrets, parts, {}, links), Wets = wets })
end

return CastleLinks
