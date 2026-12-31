-- ItemPicture: the picture of an item on its cards: its 3D model on a stage in its tier's colour (helper, no Start; moved out of
-- InventoryController 2026-12-31, the castle's build screen shows the same pictures). Numbers: Data.UI.Bag.
--   Stage(parent, item, mutation, props) -> Frame        props of the Frame; Aspect = its width / height (to frame the model)
--       (Name "Stage"; in it "Picture", a ViewportFrame that never moves: hide it, or what holds it, while it isn't seen)
--   Name(item, mutation) -> "GOLDEN THORN RING"
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIData = require(ReplicatedStorage.Shared.Data.UI)
local ItemModels = require(ReplicatedStorage.Shared.Util.ItemModels)
local UIKit = require(script.Parent.UIKit)

local BAG = UIData.Bag or {}
local STRIP = { "BaseScript", "ParticleEmitter", "Light", "Beam", "Trail", "BillboardGui", "SurfaceGui", "Sound", "Fire", "Smoke", "Sparkles" }

local ItemPicture = {}

-- Bounds of the parts you can see (the hitbox is invisible and smaller than the art)
local function visualBounds(model)
	local minV, maxV
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and p.Transparency < 0.95 then
			local cf, h = p.CFrame, p.Size * 0.5
			local rx, ry, rz = cf.RightVector, cf.UpVector, cf.LookVector
			local ext = Vector3.new(
				math.abs(rx.X) * h.X + math.abs(ry.X) * h.Y + math.abs(rz.X) * h.Z,
				math.abs(rx.Y) * h.X + math.abs(ry.Y) * h.Y + math.abs(rz.Y) * h.Z,
				math.abs(rx.Z) * h.X + math.abs(ry.Z) * h.Y + math.abs(rz.Z) * h.Z
			)
			minV = minV and minV:Min(cf.Position - ext) or (cf.Position - ext)
			maxV = maxV and maxV:Max(cf.Position + ext) or (cf.Position + ext)
		end
	end
	if not minV then
		local cf, size = model:GetBoundingBox()
		return cf.Position, size
	end
	return (minV + maxV) * 0.5, maxV - minV
end

-- One stripped model per item and mutation, cloned into each card's picture (building one is the slow part)
local templates, templateCount = {}, 0
local function template(item, mutation)
	local key = item.Id .. "|" .. tostring(mutation or "")
	local t = templates[key]
	if t ~= nil then
		return t or nil
	end
	local ok, model = pcall(ItemModels.Build, item, mutation)
	if not ok or typeof(model) ~= "Instance" then
		templates[key] = false
		return nil
	end
	for _, d in ipairs(model:GetDescendants()) do
		for _, cls in ipairs(STRIP) do
			if d:IsA(cls) then
				d:Destroy()
				break
			end
		end
	end
	model:PivotTo(CFrame.new())
	-- frame it by its outline as the camera sees it (a bounding sphere leaves long or winged turrets tiny)
	local center, size = visualBounds(model)
	local yaw, pitch = math.rad(BAG.Yaw or 215), math.rad(BAG.Pitch or 20)
	local dir = Vector3.new(math.sin(yaw) * math.cos(pitch), math.sin(pitch), math.cos(yaw) * math.cos(pitch))
	local view = CFrame.lookAt(dir, Vector3.zero)
	local half, maxR, maxU, maxF = size * 0.5, 0.25, 0.25, 0
	for sx = -1, 1, 2 do
		for sy = -1, 1, 2 do
			for sz = -1, 1, 2 do
				local c = Vector3.new(sx * half.X, sy * half.Y, sz * half.Z)
				maxR = math.max(maxR, math.abs(c:Dot(view.RightVector)))
				maxU = math.max(maxU, math.abs(c:Dot(view.UpVector)))
				maxF = math.max(maxF, math.abs(c:Dot(view.LookVector)))
			end
		end
	end
	t = { Model = model, Center = center, Dir = dir, Wide = maxR, High = maxU, Deep = maxF }
	if templateCount >= (BAG.KeepModels or 160) then
		for k, v in pairs(templates) do
			if v then v.Model:Destroy() end
			templates[k] = nil
		end
		templateCount = 0
	end
	templates[key] = t
	templateCount += 1
	return t
end

-- a stage in the tier colour (darker towards the bottom), a soft light behind the model, and the model in a ViewportFrame
-- at a 3/4 angle
function ItemPicture.Stage(parent, it, mutation, props)
	local p = { Name = "Stage", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 2 }
	for k, v in pairs(props or {}) do
		if k ~= "Aspect" then p[k] = v end
	end
	local stage = UIKit.new("Frame", p, parent)
	local z = stage.ZIndex
	UIKit.corner(stage, math.max((UIKit.T.Radius.M or 10) - 3, 4))
	local black = Color3.new(0, 0, 0)
	local tierColor = UIKit.tierColor(it.Rarity)
	local tint = (BAG.StageTint or {})[it.Rarity] or tierColor
	if tint == "Rainbow" then
		-- Infinite: a dark rainbow, shaded towards the bottom
		UIKit.new("UIGradient", { Rotation = 20, Color = UIKit.rainbowSequence(0.02, 0.85, 0.75, 0.62) }, stage)
		local shade = UIKit.new("Frame", {
			Name = "Shade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = black, BorderSizePixel = 0, ZIndex = z,
		}, stage)
		UIKit.new("UIGradient", {
			Rotation = 90, Transparency = NumberSequence.new(0.85, BAG.RainbowShade or 0.3),
		}, shade)
	else
		UIKit.new("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(tint:Lerp(black, BAG.StageTop or 0.38), tint:Lerp(black, BAG.StageBottom or 0.8)),
		}, stage)
	end
	local glowA = BAG.StageGlow or 0.55
	if glowA > 0 then
		for i, k in ipairs({ 1, 0.7, 0.42 }) do
			local g = UIKit.new("Frame", {
				Name = "Glow" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(0.95 * k, 1.05 * k), BackgroundColor3 = tierColor:Lerp(Color3.new(1, 1, 1), 0.45),
				BackgroundTransparency = 1 - glowA * (i == 1 and 0.22 or i == 2 and 0.28 or 0.36), BorderSizePixel = 0, ZIndex = z,
			}, stage)
			UIKit.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, g)
			UIKit.new("UIGradient", {
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.35, 0.4), NumberSequenceKeypoint.new(0.5, 0),
					NumberSequenceKeypoint.new(0.65, 0.4), NumberSequenceKeypoint.new(1, 1),
				}),
			}, g)
		end
	end
	local t = template(it, mutation)
	if t then
		local vf = UIKit.new("ViewportFrame", {
			Name = "Picture", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = z + 1,
			Ambient = BAG.Ambient or Color3.fromRGB(165, 165, 180), LightColor = BAG.LightColor or Color3.new(1, 1, 1),
			LightDirection = BAG.LightDirection or Vector3.new(-1, -2, -0.6),
		}, stage)
		t.Model:Clone().Parent = vf
		local tanV = math.tan(math.rad((BAG.Fov or 34) * 0.5))
		local tanH = tanV * (props and props.Aspect or 1)
		local dist = math.max(t.Wide / tanH, t.High / tanV) * (BAG.Fit or 1.12) + t.Deep * (BAG.DepthMargin or 0.3)
		local cam = Instance.new("Camera")
		cam.FieldOfView = BAG.Fov or 34
		cam.CFrame = CFrame.lookAt(t.Center + t.Dir * dist, t.Center)
		cam.Parent = vf
		vf.CurrentCamera = cam
	else
		UIKit.glossIcon(stage, it.Category == "Structure" and "Structure" or "Turret", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.6, 0.6), ZIndex = z + 1,
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
		})
	end
	return stage
end

function ItemPicture.Name(item, mutation: string?): string
	local _, _, m = UIKit.mutationInfo(mutation)
	return string.upper((m and m.Name .. " " or "") .. item.Name)
end

return ItemPicture
