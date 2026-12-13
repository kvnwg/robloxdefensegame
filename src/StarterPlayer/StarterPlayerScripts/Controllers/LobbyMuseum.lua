-- LobbyMuseum: the Item Index museum, built per player on the client from the profile (Index.Items).
-- Every item (ItemCatalog) gets a stand on its tier's row (Common at the entrance, Infinite at the back,
-- each row one step higher). Performance: ItemModels.Build is 20-60 parts per item (155 items = ~6K parts),
-- so each stand shows a 2-5 part mini stand-in shaped by category/kind/projectile instead (~700 local parts
-- in total, anchored, no collision/queries/shadows). Missing items are dark silhouettes named "???".
-- Walking up to a stand shows a card; the back wall shows the collection count.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Lobby = require(Data.Lobby)
local Rarities = require(Data.Rarities)
local ItemCatalog = require(ReplicatedStorage.Shared.Util.ItemCatalog)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local UIKit = require(script.Parent.UIKit)
local ProfileController = require(script.Parent.ProfileController)

local LobbyMuseum = {}
local M = Lobby.Museum
local MAT = Enum.Material
local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))   -- cylinder axis X -> Y
local FORWARD = CFrame.Angles(0, math.rad(90), 0)   -- cylinder axis X -> -Z

local function newPart(folder, size, cf, color, mat, shape)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then p.Shape = shape end
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or MAT.SmoothPlastic
	p.Parent = folder
	return p
end

-- Mini stand-in for an item, standing on `cf` (its front faces the entrance). Returns { {Part, Color, Material} }.
local function buildMini(folder, item, cf)
	local col = item.Color or Color3.fromRGB(200, 200, 200)
	local dark = col:Lerp(Color3.new(0, 0, 0), 0.5)
	local tier = Rarities.ById[item.Rarity]
	local glow = tier and tier.Color or Color3.new(1, 1, 1)
	local out = {}
	local function add(size, rel, color, mat, shape)
		local p = newPart(folder, size, cf * rel, color, mat, shape)
		table.insert(out, { Part = p, Color = color, Material = mat or MAT.SmoothPlastic })
		return p
	end
	local cylY = function(d, h, rel, color, mat) return add(Vector3.new(h, d, d), rel * UPRIGHT, color, mat, Enum.PartType.Cylinder) end
	local cylZ = function(d, len, rel, color, mat) return add(Vector3.new(len, d, d), rel * FORWARD, color, mat, Enum.PartType.Cylinder) end
	local cat, kind = item.Category, item.Kind
	if cat == "Turret" then
		cylY(1.8, 0.5, CFrame.new(0, 0.25, 0), dark, MAT.Metal)
		add(Vector3.new(1.2, 0.9, 1.3), CFrame.new(0, 0.95, 0), col)
		local proj = item.Projectile
		if proj == "Lightning" then
			cylY(0.25, 0.8, CFrame.new(0, 1.7, 0), dark, MAT.Metal)
			add(Vector3.new(0.9, 0.9, 0.9), CFrame.new(0, 2.25, 0), glow, MAT.Neon, Enum.PartType.Ball)
		elseif proj == "Frost" then
			add(Vector3.new(0.75, 0.75, 0.75), CFrame.new(0, 2, 0) * CFrame.Angles(math.rad(45), math.rad(45), 0), Color3.fromRGB(180, 232, 255), MAT.Glass)
		elseif proj == "Rocket" then
			cylZ(0.42, 1.2, CFrame.new(0.3, 1.05, -0.9), dark, MAT.Metal)
			cylZ(0.42, 1.2, CFrame.new(-0.3, 1.05, -0.9), dark, MAT.Metal)
		elseif proj == "Cannonball" then
			cylZ(0.68, 1.2, CFrame.new(0, 1.0, -0.9), dark, MAT.Metal)
		elseif proj == "Arrow" then
			add(Vector3.new(1.9, 0.15, 0.2), CFrame.new(0, 1.05, -0.75), dark, MAT.Wood)
			add(Vector3.new(0.2, 0.2, 1.3), CFrame.new(0, 1.05, -0.6), dark, MAT.Wood)
		else
			cylZ(0.3, 1.4, CFrame.new(0, 1.0, -1.0), dark, MAT.Metal)
			if proj == "Laser" or proj == "Beam" then
				add(Vector3.new(0.36, 0.36, 0.36), CFrame.new(0, 1.0, -1.75), glow, MAT.Neon, Enum.PartType.Ball)
			end
		end
	elseif cat == "Structure" then
		if kind == "Room" then
			add(Vector3.new(1.6, 1.1, 1.6), CFrame.new(0, 0.55, 0), col)
			add(Vector3.new(1.95, 0.3, 1.95), CFrame.new(0, 1.25, 0), dark)
			add(Vector3.new(0.5, 0.4, 0.06), CFrame.new(0, 0.3, -0.81), dark)
		elseif kind == "Platform" then
			add(Vector3.new(0.4, 1, 0.4), CFrame.new(0, 0.5, 0), dark, MAT.Wood)
			add(Vector3.new(2, 0.25, 2), CFrame.new(0, 1.1, 0), col, MAT.WoodPlanks)
		elseif kind == "Lantern" then
			add(Vector3.new(0.25, 1.6, 0.25), CFrame.new(0, 0.8, 0), dark, MAT.Metal)
			add(Vector3.new(0.6, 0.6, 0.6), CFrame.new(0, 1.85, 0), col, MAT.Neon)
			add(Vector3.new(0.8, 0.15, 0.8), CFrame.new(0, 2.22, 0), dark, MAT.Metal)
		elseif kind == "Mine" then
			cylY(1.4, 0.3, CFrame.new(0, 0.15, 0), dark, MAT.Metal)
			add(Vector3.new(0.4, 0.4, 0.4), CFrame.new(0, 0.38, 0), glow, MAT.Neon, Enum.PartType.Ball)
		elseif kind == "Barricade" then
			add(Vector3.new(2.2, 0.35, 0.3), CFrame.new(0, 0.7, 0) * CFrame.Angles(0, 0, math.rad(28)), col, MAT.Wood)
			add(Vector3.new(2.2, 0.35, 0.3), CFrame.new(0, 0.7, 0.05) * CFrame.Angles(0, 0, math.rad(-28)), dark, MAT.Wood)
		else -- Wall
			add(Vector3.new(2.2, 1.3, 0.5), CFrame.new(0, 0.65, 0), col)
			add(Vector3.new(2.3, 0.2, 0.6), CFrame.new(0, 1.4, 0), dark)
		end
	else -- Weapon
		if kind == "Ranged" then
			add(Vector3.new(0.15, 0.4, 0.15), CFrame.new(0, 0.2, 0), dark, MAT.Metal)
			add(Vector3.new(0.35, 0.5, 1.4), CFrame.new(0, 0.85, 0), col)
			cylZ(0.2, 0.8, CFrame.new(0, 0.95, -1.05), dark, MAT.Metal)
			add(Vector3.new(0.25, 0.55, 0.3), CFrame.new(0, 0.45, 0.4) * CFrame.Angles(math.rad(-15), 0, 0), dark)
		else
			add(Vector3.new(0.2, 0.6, 0.2), CFrame.new(0, 0.3, 0), dark, MAT.Wood)
			add(Vector3.new(0.9, 0.15, 0.25), CFrame.new(0, 0.65, 0), dark, MAT.Metal)
			add(Vector3.new(0.15, 1.7, 0.45), CFrame.new(0, 1.55, 0), col, MAT.Metal)
		end
	end
	return out
end

local function rowsByTier()
	local rows = {}
	for _, t in ipairs(Rarities.List) do rows[t.Order] = {} end
	for _, item in ipairs(ItemCatalog.All) do
		local t = Rarities.ById[item.Rarity]
		if t then table.insert(rows[t.Order], item) end
	end
	local catOrder = { Turret = 1, Structure = 2, Weapon = 3 }
	for _, r in pairs(rows) do
		table.sort(r, function(a, b)
			local ca, cb = catOrder[a.Category] or 9, catOrder[b.Category] or 9
			if ca ~= cb then return ca < cb end
			return a.Chance < b.Chance
		end)
	end
	return rows
end

function LobbyMuseum.Setup(ctx)
	local museum = ctx.Lobby:WaitForChild("Museum", 30)
	if not museum then return end
	local origin = museum:GetAttribute("Origin")
	if typeof(origin) ~= "CFrame" then return end
	local folder = Instance.new("Folder")
	folder.Name = "MuseumStands"
	folder.Parent = museum

	local stands = {} -- [itemId] = { Item, Minis, Trim, Label, Sparkle, Collected }
	local total = 0
	for order, list in pairs(rowsByTier()) do
		local tier = Rarities.List[order]
		local n = #list
		if n > 0 then
			local spacing = math.min(M.MaxSpacing, M.Width / n)
			local z = M.FirstRowZ + (order - 1) * M.RowSpacing
			local top = (order - 1) * M.StepHeight
			local s = order >= M.BigFromOrder and M.BigStandSize or M.StandSize
			for i, item in ipairs(list) do
				local x = (i - (n + 1) / 2) * spacing
				local standCf = origin * CFrame.new(x, top + M.StandHeight / 2, z)
				local stand = newPart(folder, Vector3.new(s, M.StandHeight, s), standCf, Color3.fromRGB(52, 46, 72), MAT.Marble)
				stand.Name = "Stand_" .. item.Id
				local trim = newPart(folder, Vector3.new(s + 0.2, 0.16, s + 0.2), standCf * CFrame.new(0, M.StandHeight / 2 - 0.05, 0), tier.Color, MAT.Neon)
				local g = Instance.new("SurfaceGui")
				g.Face = Enum.NormalId.Front
				g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
				g.PixelsPerStud = 60
				g.LightInfluence = 0
				g.MaxDistance = 40
				local label = UIKit.label(g, {
					Size = UDim2.fromScale(0.94, 0.6), Position = UDim2.fromScale(0.03, 0.08), Max = 40, RichText = true, Text = "???",
				})
				g.Parent = stand
				local miniCf = origin * CFrame.new(x, top + M.StandHeight, z) * CFrame.Angles(0, math.rad(20 - x * 0.6), 0)
				local minis = buildMini(folder, item, miniCf * CFrame.new(0, 0, 0) )
				local sparkle
				if order >= M.SparkleFromOrder then
					sparkle = Instance.new("ParticleEmitter")
					sparkle.Color = ColorSequence.new(tier.Color)
					sparkle.LightEmission = 1
					sparkle.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 0) })
					sparkle.Lifetime = NumberRange.new(1, 1.6)
					sparkle.Rate = 6
					sparkle.Speed = NumberRange.new(0.6, 1.4)
					sparkle.SpreadAngle = Vector2.new(40, 40)
					sparkle.EmissionDirection = Enum.NormalId.Top
					sparkle.Enabled = false
					sparkle.Parent = trim
				end
				total += 1
				local entry = { Item = item, Tier = tier, Minis = minis, Trim = trim, Label = label, Sparkle = sparkle, Collected = nil }
				stands[item.Id] = entry
				ctx.Register({
					Key = "Item_" .. item.Id, Position = standCf.Position + Vector3.new(0, 1.5, 0), Range = Lobby.Interact.StandRange,
					Card = function()
						local items = (ProfileController.Get().Index or {}).Items or {}
						local c = tonumber(items[item.Id]) or 0
						local tierLine = ('<font color="#%s">%s</font> %s  ·  %s'):format(tier.Color:ToHex(), tier.Name or tier.Id, string.lower(item.Category or ""), NumberFormat.Odds(item.Chance))
						if c > 0 then
							return {
								Title = item.Name, TitleColor = tier.Color, Rarity = item.Rarity,
								Body = ('%s\nRolled <font color="#%s">%s</font> time%s\n%s'):format(tierLine, UIKit.Yellow:ToHex(), NumberFormat.Short(c), c == 1 and "" or "s", item.Description or ""),
							}
						end
						return {
							Title = "???", TitleColor = UIKit.Muted,
							Body = tierLine .. "\nNot in your Index yet.\nRoll it in a run to put it on display!",
						}
					end,
				})
			end
		end
	end

	local board = museum:FindFirstChild("CollectionBoard")
	local boardText = board and board:FindFirstChild("BoardGui") and board.BoardGui:FindFirstChild("Text")
	local silhouette = M.SilhouetteColor

	local function apply()
		local items = (ProfileController.Get().Index or {}).Items or {}
		local have = 0
		for id, e in pairs(stands) do
			local c = tonumber(items[id]) or 0
			local collected = c > 0
			if collected then have += 1 end
			if e.Collected ~= collected then
				e.Collected = collected
				for _, m in ipairs(e.Minis) do
					m.Part.Color = collected and m.Color or silhouette
					m.Part.Material = collected and m.Material or MAT.SmoothPlastic
					m.Part.Transparency = 0
				end
				e.Trim.Color = collected and e.Tier.Color or Color3.fromRGB(60, 56, 76)
				e.Trim.Material = collected and MAT.Neon or MAT.SmoothPlastic
				if e.Sparkle then e.Sparkle.Enabled = collected end
			end
			e.Label.Text = collected and ('%s\n<font color="#%s">x%s</font>'):format(e.Item.Name, UIKit.Yellow:ToHex(), NumberFormat.Short(c)) or "???"
			e.Label.TextColor3 = collected and e.Tier.Color or UIKit.Muted
		end
		if boardText then
			boardText.Text = ('ITEM INDEX\n<font color="#FFFFFF">%d / %d collected (%d%%)</font>'):format(have, total, total > 0 and math.floor(have / total * 100) or 0)
		end
	end
	apply()
	ProfileController.Changed:Connect(function()
		if ctx.Alive() then apply() end
	end)
end

return LobbyMuseum
