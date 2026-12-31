-- BuildGhost: the see-through preview model shown while placing an item (helper for BuildController,
-- no Start). Green highlight = valid spot, red = invalid (pulsing). A ghost foundation fills the gap
-- down to the lowest ground when the spot is on a slope. The ghost glides to its target spot
-- (Update(dt) every frame). Optional ring = { Radius, Color }: a flat disc + glowing edge under the
-- ghost (turret range, wall / spiked ring attract radius). A turret's ring also shades its blind spots, the parts of
-- its range behind walls it can't shoot through (Controllers.SightShade, D38). A turret on the side or the top of a wall
-- shows the bracket it will hang on (PlacementRules.BracketFor).

local RS = game:GetService("ReplicatedStorage")

local ItemModels = require(RS.Shared.Util.ItemModels)
local TurretKit = require(RS.Shared.Util.TurretKit)
local GameConfig = require(RS.Shared.Data.GameConfig)
local PlacementRules = require(RS.Shared.Util.PlacementRules)
local SightShade = require(script.Parent.SightShade)

local EYE_UP = (GameConfig.Placement.Sight or {}).EyeUp or 1

local VALID = Color3.fromRGB(90, 235, 110)
local INVALID = Color3.fromRGB(240, 70, 70)

local SEE_THROUGH = 0.45 -- the ghost's parts are at least this transparent

local BuildGhost = {}
BuildGhost.__index = BuildGhost

-- Client-only folder for build previews and slot markers.
function BuildGhost.Folder()
	local f = workspace:FindFirstChild("ClientBuild")
	if not f then
		f = Instance.new("Folder")
		f.Name = "ClientBuild"
		f.Parent = workspace
	end
	return f
end

local function quiet(p)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
end

local function makeRing(radius: number, color: Color3)
	local anchor = Instance.new("Part")
	anchor.Name = "RangeRing"
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Transparency = 1
	quiet(anchor)
	local flat = CFrame.Angles(math.rad(90), 0, 0) -- cylinder adornments point along Z; lay them flat
	local disc = Instance.new("CylinderHandleAdornment")
	disc.Name = "Disc"
	disc.Radius = radius
	disc.InnerRadius = 0
	disc.Height = 0.12
	disc.CFrame = flat
	disc.Color3 = color
	disc.Transparency = 0.84
	disc.AlwaysOnTop = false
	disc.Adornee = anchor
	disc.Parent = anchor
	local edge = Instance.new("CylinderHandleAdornment")
	edge.Name = "Edge"
	edge.Radius = radius
	edge.InnerRadius = math.max(radius - math.clamp(radius * 0.025, 0.35, 1.2), 0)
	edge.Height = 0.25
	edge.CFrame = flat
	edge.Color3 = color
	edge.Transparency = 0.3
	edge.AlwaysOnTop = true -- stays readable where hills cover the ring
	edge.ZIndex = 1
	edge.Adornee = anchor
	edge.Parent = anchor
	anchor.Parent = BuildGhost.Folder()
	return anchor, edge
end

-- The second piece of a turret (item.Act.Ask Kind "Spot": the other of the Two Doors): the prop its show stands there, as a model
-- with a hitbox round it.
function BuildGhost.Piece(item, mutation)
	local ask = item.Act.Ask
	local model = Instance.new("Model")
	local box = Instance.new("Part")
	box.Name, box.Size, box.Transparency = "Hitbox", ask.Size, 1
	box.Parent = model
	model.PrimaryPart = box
	local props = require(script.Parent.TurretShows:FindFirstChild(item.Id)).Props
	local f = item.ModelScale or 1
	for _, e in ipairs(TurretKit.Prop(props[ask.Piece], item)) do
		ItemModels.TintPart(e.Part, mutation or "")
		e.Part.Size = e.Size * f
		e.Part.CFrame = CFrame.new(e.Off.Position * f - Vector3.new(0, ask.Size.Y / 2, 0)) * e.Off.Rotation
		e.Part.Parent = model
	end
	return model
end

-- piece: a model of its own to show instead of the item's (BuildGhost.Piece)
function BuildGhost.new(item, mutation, ring, piece: Model?)
	local model = piece or ItemModels.Build(item, mutation)
	model.Name = "Ghost"
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			quiet(d)
			if d ~= model.PrimaryPart then
				d.Transparency = math.max(d.Transparency, SEE_THROUGH)
			end
		elseif d:IsA("BaseScript") then
			d:Destroy()
		end
	end

	local foundation = Instance.new("Part")
	foundation.Name = "GhostFoundation"
	foundation.Material = GameConfig.Placement.FoundationMaterial
	foundation.Color = GameConfig.Placement.FoundationColor
	foundation.Transparency = 1
	foundation.Size = Vector3.new(1, 1, 1)
	quiet(foundation)
	foundation.Parent = model

	local hl = Instance.new("Highlight")
	hl.FillTransparency = 0.55
	hl.OutlineTransparency = 0.1
	hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	hl.Adornee = model
	hl.Parent = model

	model.Parent = BuildGhost.Folder()
	local self = setmetatable({
		Model = model, Foundation = foundation, Highlight = hl, Target = nil, Valid = false,
		HalfY = piece and piece.PrimaryPart.Size.Y / 2 or ItemModels.Size(item).Y / 2,
	}, BuildGhost)
	if ring and (ring.Radius or 0) > 0 then
		self.Ring, self.RingEdge = makeRing(ring.Radius, ring.Color or VALID)
		self.RingColor = ring.Color or VALID
		self.RingRadius = ring.Radius
		if not piece and SightShade.ForItem(item) then self.Shade = SightShade.new(BuildGhost.Folder()) end
	end
	return self
end

-- cf = Hitbox center. result = PlacementRules result (or nil when invalid). on (turrets): the structure whose slot it
-- goes in, or the placed turret it would swap with (it stands where that one stands), for its ring's blind spots.
-- hold (turrets on a structure): { Item, Host (its model), Result, Slot } -> shows the bracket it needs there, if any.
-- Big jumps (first show, slot snaps far away) are instant; small moves glide in Update.
function BuildGhost:Show(cf: CFrame, result, valid: boolean, on: Instance?, hold)
	local model = self.Model
	if not self.Target or (cf.Position - self.Target.Position).Magnitude > 40 then
		model:PivotTo(cf)
	end
	self.Target = cf
	self:Hold(cf, hold)
	local f = self.Foundation
	if result and result.MinGround and (result.FoundationHeight or 0) > 0.2 then
		f.Size = Vector3.new(result.Size.X, result.FoundationHeight, result.Size.Z)
		local fcf = CFrame.new(cf.X, (result.MinGround + result.Top) / 2, cf.Z) * cf.Rotation
		-- keep the foundation's offset relative to the (gliding) model
		f.CFrame = model:GetPivot() * cf:ToObjectSpace(fcf)
		f.Transparency = 0.45
	else
		f.Transparency = 1
	end
	self.Valid = valid
	local color = valid and VALID or INVALID
	self.Highlight.FillColor = color
	self.Highlight.OutlineColor = color
	if self.RingEdge then
		self.RingEdge.Color3 = valid and self.RingColor or INVALID
	end
	if self.Shade then
		self.Shade:Set({ Eye = cf.Position + Vector3.new(0, EYE_UP, 0), Range = self.RingRadius, Host = SightShade.HostOf(on) })
	end
end

-- The bracket under a turret that hangs on a wall. It is part of the ghost (it glides along and shares its colour) and
-- is built again only when the ghost comes to another structure or side.
function BuildGhost:Hold(cf: CFrame, hold)
	local key
	if hold then
		local m = hold.Result.Mount
		key = table.concat({ tostring(hold.Host:GetAttribute("PlacedId")), m and m.Face or tostring(hold.Slot), tostring(hold.Result.Out or 0) }, "|")
	end
	if key == self.HoldKey then return end
	self.HoldKey = key
	if self.Bracket then
		self.Bracket:Destroy()
		self.Bracket = nil
	end
	local bracket = hold and PlacementRules.BracketFor(hold.Item, hold.Host, hold.Result, hold.Slot)
	if not bracket then return end
	for _, d in ipairs(bracket:GetDescendants()) do
		if d:IsA("BasePart") then
			quiet(d)
			d.Transparency = SEE_THROUGH
		end
	end
	-- (the ghost may still be gliding to cf)
	bracket:PivotTo(self.Model:GetPivot() * cf:ToObjectSpace(bracket:GetPivot()))
	bracket.Parent = self.Model
	self.Bracket = bracket
end

function BuildGhost:Update(dt: number)
	local target = self.Target
	if not target then
		return
	end
	local model = self.Model
	local cur = model:GetPivot()
	if cur ~= target then
		local nxt = cur:Lerp(target, 1 - math.exp(-dt * 22))
		if (nxt.Position - target.Position).Magnitude < 0.03 then
			nxt = target
		end
		model:PivotTo(nxt)
		cur = nxt
	end
	local t = os.clock()
	self.Highlight.FillTransparency = 0.6 + 0.12 * math.sin(t * 5)
	if self.Ring then
		self.Ring.CFrame = CFrame.new(cur.Position - Vector3.new(0, self.HalfY - 0.1, 0))
		self.RingEdge.Transparency = 0.25 + 0.15 * math.sin(t * 4)
		if self.Shade then self.Shade:Place(self.Ring.Position) end
	end
end

function BuildGhost:Destroy()
	self.Model:Destroy()
	if self.Ring then
		self.Ring:Destroy()
	end
	if self.Shade then
		self.Shade:Destroy()
		self.Shade = nil
	end
end

return BuildGhost
