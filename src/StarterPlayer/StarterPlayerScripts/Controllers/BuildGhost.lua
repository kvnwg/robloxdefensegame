-- BuildGhost: the see-through preview model shown while placing an item (helper for BuildController,
-- no Start). Green highlight = valid spot, red = invalid. A ghost foundation fills the gap down to
-- the lowest ground when the spot is on a slope.

local RS = game:GetService("ReplicatedStorage")

local ItemModels = require(RS.Shared.Util.ItemModels)
local GameConfig = require(RS.Shared.Data.GameConfig)

local VALID = Color3.fromRGB(90, 235, 110)
local INVALID = Color3.fromRGB(240, 70, 70)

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

function BuildGhost.new(item, mutation)
	local model = ItemModels.Build(item, mutation)
	model.Name = "Ghost"
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			quiet(d)
			if d ~= model.PrimaryPart then
				d.Transparency = math.max(d.Transparency, 0.45)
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
	return setmetatable({ Model = model, Foundation = foundation, Highlight = hl }, BuildGhost)
end

-- cf = Hitbox center. result = PlacementRules result (or nil when invalid).
function BuildGhost:Show(cf: CFrame, result, valid: boolean)
	self.Model:PivotTo(cf)
	local f = self.Foundation
	if result and result.MinGround and (result.FoundationHeight or 0) > 0.2 then
		f.Size = Vector3.new(result.Size.X, result.FoundationHeight, result.Size.Z)
		f.CFrame = CFrame.new(cf.X, (result.MinGround + result.Top) / 2, cf.Z) * cf.Rotation
		f.Transparency = 0.45
	else
		f.Transparency = 1
	end
	local color = valid and VALID or INVALID
	self.Highlight.FillColor = color
	self.Highlight.OutlineColor = color
end

function BuildGhost:Destroy()
	self.Model:Destroy()
end

return BuildGhost
