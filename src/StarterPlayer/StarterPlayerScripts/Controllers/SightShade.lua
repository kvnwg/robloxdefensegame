-- SightShade: shades the blind spots of a turret's range ring (D38, user request 2026-12-19: "make sure their range
-- indicator shows their blind spots"). Helper for BuildGhost (placing a turret, dragging one from the hotbar) and
-- SelectController (a clicked turret's ring); no Start.
-- It draws the parts of the range the turret can't hit as flat dark triangles just over the ring: Util.TurretSight.Shade,
-- the rule the server applies, for a monster GameConfig.Placement.Sight.Ring.CentreY / HeadY tall standing on the
-- ground at the turret. Each triangle is two WedgeParts from a pool (client-only, no collisions, no queries).
-- Work: the placed structures are read at most every Ring.PieceCache s; the shading is worked out again at most every
-- Ring.Refresh s while the ring moves and every Ring.Idle s while it stands (a room falls, a wall goes up). Between
-- those it only moves along with the ring (Place). Lobbing turrets (item.Lob, the Mortar) get none (ForItem).
--
--   SightShade.ForItem(item) -> does this turret's ring get a shade?
--   SightShade.HostOf(model) -> the structure a turret there stands on: model itself if it is a structure, the host of
--       a placed turret (its ManHost attribute), else nil
--   shade = SightShade.new(parent)
--   shade:Set(spec?)  spec = { Eye = Vector3 (the turret's eye: hitbox centre + Sight.EyeUp), Range, Host = Model?,
--       At = Vector3? (Place) }; nil hides it
--   shade:Place(at)   at = the ring's centre on its plane (the shade lies Ring.Lift above it, its middle under the eye)
--   shade:Destroy()

local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameConfig = require(RS.Shared.Data.GameConfig)
local ItemCatalog = require(RS.Shared.Util.ItemCatalog)
local PlacementRules = require(RS.Shared.Util.PlacementRules)
local TurretSight = require(RS.Shared.Util.TurretSight)
local CastleBody = require(RS.Shared.Util.CastleBody)

local SIGHT = GameConfig.Placement.Sight or {}
local RING = SIGHT.Ring or {}
local REFRESH, IDLE = RING.Refresh or 0.12, RING.Idle or 1
local LIFT, THICK = RING.Lift or 0.12, RING.Thickness or 0.04
local COLOR = RING.Color or Color3.fromRGB(12, 12, 14)
local ALPHA = RING.Transparency or 0.5
local MATERIAL = RING.Material or Enum.Material.SmoothPlastic

local SightShade = {}
SightShade.__index = SightShade

function SightShade.ForItem(item)
	return SIGHT.Kinds ~= nil and SIGHT.Enabled ~= false and type(item) == "table" and item.Category == "Turret"
		and not item.Lob
end

local function placedFolder() return workspace:FindFirstChild("Placed") end

function SightShade.HostOf(model)
	if typeof(model) ~= "Instance" then return nil end
	if model:GetAttribute("Category") == "Structure" then return model end
	local id = model:GetAttribute("ManHost")
	local folder = id and placedFolder()
	if not folder then return nil end
	for _, m in ipairs(folder:GetChildren()) do
		if m:GetAttribute("PlacedId") == id then return m end
	end
	return nil
end

---------------------------------------------------------------- the placed structures as sight pieces
local function idSet(text)
	local t = {}
	if type(text) == "string" then
		for n in string.gmatch(text, "%d+") do t[tonumber(n)] = true end
	end
	return t
end

local cache = { At = -math.huge, List = {}, ByModel = {} }
local function pieces()
	local now = os.clock()
	if now - cache.At < (RING.PieceCache or 0.3) then return cache.List, cache.ByModel end
	local list, byModel = {}, {}
	local folder = placedFolder()
	if folder then
		for _, m in ipairs(folder:GetChildren()) do
			if m:IsA("Model") and m:GetAttribute("Category") == "Structure" then
				local hb = m.PrimaryPart
				local item = ItemCatalog.ById[m:GetAttribute("ItemId") or ""]
				local standing
				if hb and not item and CastleBody.Of(m) then -- a castle part (GameConfig.Castle.On), as high as it still stands
					item = CastleBody.Item(m:GetAttribute("Shape"), m:GetAttribute("Style"))
					standing = CastleBody.Standing((m:GetAttribute("Health") or 0) / math.max(m:GetAttribute("MaxHealth") or 1, 1e-9))
				end
				if hb and item then -- (every structure, as on the server: the ones that never block can still hold one up)
					-- a fortress's rooms as the server keeps them (CellsDown: fallen, Decked: cut down to the deck)
					local cells
					local F = item.Fortress
					if F then
						local down, decked = idSet(m:GetAttribute("CellsDown")), idSet(m:GetAttribute("Decked"))
						cells = {}
						for i, c in ipairs(F.Cells) do
							cells[i] = { Index = i, X = c.X, Z = c.Z, Half = F.Cell / 2, H = c.H, Dead = down[i] == true,
								Deck = decked[i] }
						end
					end
					local p = TurretSight.Piece(m, hb.CFrame, hb.Size, item, m:GetAttribute("Kind") or item.Kind, cells, standing)
					table.insert(list, p)
					byModel[m] = p
				end
			end
		end
	end
	cache = { At = now, List = list, ByModel = byModel }
	return list, byModel
end
SightShade.Pieces = pieces -- (PilotKit: the walls a steered snowball slides along)

---------------------------------------------------------------- drawing
local function quiet(p)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Locked = true
end

-- one flat triangle a, b, c as two right-angled wedges (the triangle split at the foot of its height on its longest
-- side). Returns the two wedges' sizes and CFrames, or nil for a sliver.
local function wedgesFor(a: Vector3, b: Vector3, c: Vector3)
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then
		c, a = a, c
	elseif acd > bcd and acd > abd then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local n = ac:Cross(ab)
	if n.Magnitude < 1e-4 or bc.Magnitude < 1e-3 then return nil end
	local right = n.Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = math.abs(ab:Dot(up))
	local d1, d2 = math.abs(ab:Dot(back)), math.abs(ac:Dot(back))
	if height < 0.002 then return nil end
	return Vector3.new(THICK, height, math.max(d1, 0.002)), CFrame.fromMatrix((a + b) / 2, right, up, back),
		Vector3.new(THICK, height, math.max(d2, 0.002)), CFrame.fromMatrix((a + c) / 2, -right, up, -back)
end

function SightShade.new(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "SightShade"
	folder.Parent = parent
	local self = setmetatable({
		Folder = folder, Pool = {}, Used = 0, Local = {}, -- Local[i] = the wedge's CFrame relative to the shading's middle
		Spec = nil, Done = nil, At = -math.huge, Origin = nil, Conn = nil,
	}, SightShade)
	return self
end

local function wedge(self, i)
	local p = self.Pool[i]
	if not p then
		p = Instance.new("WedgePart")
		p.Name = "Shade"
		quiet(p)
		p.Material = MATERIAL
		p.Color = COLOR
		p.Transparency = 1
		p.Parent = self.Folder
		self.Pool[i] = p
	end
	return p
end

local bulkParts, bulkCFs = {}, {}
local function moveAll(self)
	local o = self.Origin
	if not o or self.Used == 0 then return end
	table.clear(bulkParts)
	table.clear(bulkCFs)
	for i = 1, self.Used do
		bulkParts[i] = self.Pool[i]
		bulkCFs[i] = self.Local[i] + o
	end
	workspace:BulkMoveTo(bulkParts, bulkCFs, Enum.BulkMoveMode.FireCFrameChanged)
end

-- works the shading out for self.Spec and builds its wedges (positioned by moveAll)
local function compute(self)
	local spec = self.Spec
	self.At = os.clock()
	self.Done = { Eye = spec.Eye, Range = spec.Range, Host = spec.Host }
	local list, byModel = pieces()
	local tris = {}
	if #list > 0 and (spec.Range or 0) > 0 then
		local eye = spec.Eye
		local host = spec.Host and byModel[spec.Host] or nil
		local skip = host and TurretSight.Chain(list, host, eye.Y) or nil
		local view = TurretSight.View(eye.X, eye.Y, eye.Z, list, skip, spec.Range + 1)
		local ground = PlacementRules.GroundHeight(eye.X, eye.Z) or spec.Ground or (eye.Y - 3.5)
		tris = TurretSight.Shade(view, spec.Range, ground)
	end
	local used = 0
	local ex, ez = spec.Eye.X, spec.Eye.Z
	for _, t in ipairs(tris) do
		local s1, c1, s2, c2 = wedgesFor(Vector3.new(t[1] - ex, 0, t[2] - ez), Vector3.new(t[3] - ex, 0, t[4] - ez),
			Vector3.new(t[5] - ex, 0, t[6] - ez))
		if s1 then
			used += 1
			local w = wedge(self, used)
			w.Size = s1
			self.Local[used] = c1
			used += 1
			w = wedge(self, used)
			w.Size = s2
			self.Local[used] = c2
		end
	end
	for i = used + 1, self.Used do self.Pool[i].Transparency = 1 end
	self.Used = used
	moveAll(self)
	if self.Origin then -- (shown once it has a place: never a flash at the world's middle)
		for i = 1, used do
			local p = self.Pool[i]
			if p.Transparency ~= ALPHA then p.Transparency = ALPHA end
		end
	end
end

local function changed(self)
	local a, b = self.Spec, self.Done
	if not b then return true end
	return a.Host ~= b.Host or math.abs((a.Range or 0) - (b.Range or 0)) > 0.01 or (a.Eye - b.Eye).Magnitude > 0.05
end

local function step(self)
	if not self.Spec then return end
	local since = os.clock() - self.At
	if (since >= REFRESH and changed(self)) or since >= IDLE then compute(self) end
end

function SightShade:Set(spec)
	if not spec or typeof(spec.Eye) ~= "Vector3" then
		self.Spec, self.Done, self.Origin = nil, nil, nil
		for i = 1, self.Used do self.Pool[i].Transparency = 1 end
		self.Used = 0
		if self.Conn then
			self.Conn:Disconnect()
			self.Conn = nil
		end
		return
	end
	self.Spec = spec
	if not self.Done or ((spec.Eye - self.Done.Eye).Magnitude > 12 and os.clock() - self.At > 0.05) then
		compute(self) -- (a fresh ring, or a jump to a slot far away: shaded at once)
	end
	if typeof(spec.At) == "Vector3" then self:Place(spec.At) end
	if not self.Conn then
		self.Conn = RunService.Heartbeat:Connect(function() step(self) end)
	end
end

function SightShade:Place(at: Vector3)
	local o = at + Vector3.new(0, LIFT, 0)
	local first = self.Origin == nil
	if not first and (self.Origin - o).Magnitude < 1e-3 then return end
	self.Origin = o
	moveAll(self)
	if first then
		for i = 1, self.Used do self.Pool[i].Transparency = ALPHA end
	end
end

function SightShade:Destroy()
	self:Set(nil)
	self.Folder:Destroy()
	self.Pool = {}
end

return SightShade
