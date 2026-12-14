-- LobbyPremium.Smooth: finishing pass for the lobby-luxury look. Turns every textured material in workspace.Lobby
-- (Slate, Marble, Basalt, Sandstone, Wood, Metal, part Grass, ...) into SmoothPlastic, so the whole hub reads as one
-- stylized, smooth-shaded world (realistic textures looked dated next to the stylized props). Neon, Glass, Foil
-- (gold trim sheen) and ForceField stay. Each changed part remembers its old material in the attribute OrigMaterial;
-- Smooth.Restore() puts them back. Run it again after rebuilding any lobby area with an older builder.
-- Edit-time: require(clone).Apply() / .Calm(model, amount, names) / .Restore().
local Smooth = {}

local KEEP = {
	[Enum.Material.Neon] = true, [Enum.Material.Glass] = true, [Enum.Material.Foil] = true,
	[Enum.Material.ForceField] = true, [Enum.Material.SmoothPlastic] = true,
}

function Smooth.Apply()
	local n = 0
	for i, d in ipairs(workspace.Lobby:GetDescendants()) do
		if d:IsA("BasePart") and not KEEP[d.Material] then
			if d:GetAttribute("OrigMaterial") == nil then d:SetAttribute("OrigMaterial", d.Material.Name) end
			d.Material = Enum.Material.SmoothPlastic
			n += 1
		end
		if i % 2000 == 0 then task.wait() end
	end
	return n
end

-- Calm(model, amount, names): pulls the colour of every part whose Name is in `names` toward the average colour of
-- its group (same Name, light or dark half), so a pile of randomly tinted blocks reads as one sculpted mass with a lit
-- and a shadow tone instead of voxel noise. Other parts (stripes, sun, lava) keep their colour. amount 0..1. Old
-- colour kept in OrigColor; Restore() puts it back. Used on the Desert mesa and the Volcano mouth (Mass, Rock, ...).
function Smooth.Calm(model, amount, names)
	local want = {}
	for _, n in ipairs(names) do want[n] = true end
	local byName = {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and want[d.Name] and d.Material ~= Enum.Material.Neon then
			local c = d:GetAttribute("OrigColor") or d.Color
			byName[d.Name] = byName[d.Name] or {}
			table.insert(byName[d.Name], { Part = d, Color = c, L = c.R * 0.3 + c.G * 0.59 + c.B * 0.11 })
		end
	end
	local n = 0
	for _, parts in pairs(byName) do
		table.sort(parts, function(a, b) return a.L < b.L end)
		local split = parts[math.floor(#parts / 2) + 1].L
		local groups = { { r = 0, g = 0, b = 0, n = 0 }, { r = 0, g = 0, b = 0, n = 0 } }
		for _, p in ipairs(parts) do
			local g = groups[p.L < split and 1 or 2]
			g.r += p.Color.R; g.g += p.Color.G; g.b += p.Color.B; g.n += 1
		end
		for _, p in ipairs(parts) do
			local g = groups[p.L < split and 1 or 2]
			local mean = Color3.new(g.r / g.n, g.g / g.n, g.b / g.n)
			if p.Part:GetAttribute("OrigColor") == nil then p.Part:SetAttribute("OrigColor", p.Color) end
			p.Part.Color = p.Color:Lerp(mean, amount)
			n += 1
		end
	end
	return n
end

function Smooth.Restore()
	local n = 0
	for _, d in ipairs(workspace.Lobby:GetDescendants()) do
		local m = d:IsA("BasePart") and d:GetAttribute("OrigMaterial")
		if m then
			d.Material = Enum.Material[m]
			d:SetAttribute("OrigMaterial", nil)
			n += 1
		end
		local c = d:IsA("BasePart") and d:GetAttribute("OrigColor")
		if c then
			d.Color = c
			d:SetAttribute("OrigColor", nil)
		end
	end
	return n
end

return Smooth
