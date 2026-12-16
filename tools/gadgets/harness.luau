--!nocheck
-- harness.luau: builds every structure with the real ItemModels outside Studio (Lune's Roblox types) and checks the war
-- bells and launch pads in detail: hitbox = footprint, nothing sticks out sideways or below, visual parts anchored and
-- not CanQuery, the bell hangs clear of the floor and the pillars, the pad has its plate, arrows and coil. Prints one
-- line per bell and pad; exits non-zero on a failure. Run from the repo root:
--   lune run tools/gadgets/harness.luau [parts.json]      (parts.json: the bells' and pads' parts, for render.py)
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local serde = require("@lune/serde")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local L = require("./loader")
local requireInst, shared = L.requireInst, L.shared

local ItemCatalog = requireInst(shared.Util.ItemCatalog)
local ItemModels = requireInst(shared.Util.ItemModels)

local V = roblox.Vector3.new
local function corners(p)
	local s = p.Size
	local out = {}
	local function add(x, y, z) table.insert(out, p.CFrame * V(x, y, z)) end
	if p.ClassName == "CornerWedgePart" then
		for _, x in ipairs({ -1, 1 }) do for _, z in ipairs({ -1, 1 }) do add(x * s.X / 2, -s.Y / 2, z * s.Z / 2) end end
		add(s.X / 2, s.Y / 2, -s.Z / 2)
	elseif p.ClassName == "Part" and p.Shape == roblox.Enum.PartType.Cylinder then
		local r = math.min(s.Y, s.Z) / 2
		for i = 0, 11 do
			local a = i / 12 * math.pi * 2
			add(-s.X / 2, math.cos(a) * r, math.sin(a) * r)
			add(s.X / 2, math.cos(a) * r, math.sin(a) * r)
		end
	elseif p.ClassName == "Part" and p.Shape == roblox.Enum.PartType.Ball then
		local r = math.min(s.X, s.Y, s.Z) / 2
		for _, d in ipairs({ V(1,0,0), V(-1,0,0), V(0,1,0), V(0,-1,0), V(0,0,1), V(0,0,-1) }) do add(d.X * r, d.Y * r, d.Z * r) end
	else
		for _, x in ipairs({ -1, 1 }) do for _, y in ipairs({ -1, 1 }) do for _, z in ipairs({ -1, 1 }) do
			add(x * s.X / 2, y * s.Y / 2, z * s.Z / 2)
		end end end
	end
	return out
end


local dump = {}
local fails, problems, built = 0, 0, 0
local function problem(id, msg)
	problems += 1
	print("PROBLEM", id, msg)
end
for _, item in ipairs(ItemCatalog.All) do
	if item.Category == "Structure" then
		local ok, model = pcall(ItemModels.Build, item, nil)
		if not ok then
			fails += 1
			print("FAIL", item.Id, model)
		else
			built += 1
			if item.Kind == "Bell" or item.Kind == "LaunchPad" then
				local fp = item.Footprint
				local hb = model.PrimaryPart
				if not hb or hb.Name ~= "Hitbox" then problem(item.Id, "no Hitbox PrimaryPart") end
				if hb and (hb.Size - fp).Magnitude > 1e-3 then problem(item.Id, "hitbox size " .. tostring(hb.Size) .. " vs footprint " .. tostring(fp)) end
				if hb and not hb.CanQuery then problem(item.Id, "hitbox not CanQuery") end
				local parts, solid, query, maxOut, minY, maxY = 0, 0, 0, 0, math.huge, -math.huge
				local list = {}
				for _, d in ipairs(model:GetDescendants()) do
					if d:IsA("BasePart") and d.Name ~= "Hitbox" then
						parts += 1
						if d.CanCollide then solid += 1 end
						if d.CanQuery then query += 1 end
						if not d.Anchored then problem(item.Id, d.Name .. " not anchored") end
						for _, c in ipairs(corners(d)) do
							maxOut = math.max(maxOut, math.abs(c.X), math.abs(c.Z))
							if d.Name ~= "TierCrystal" then minY, maxY = math.min(minY, c.Y), math.max(maxY, c.Y) end
						end
						local comps = { d.CFrame:GetComponents() }
						table.insert(list, {
							Class = d.ClassName, Name = d.Name, Shape = d.ClassName == "Part" and d.Shape.Name or nil,
							Size = { d.Size.X, d.Size.Y, d.Size.Z }, CF = comps,
							Color = { d.Color.R, d.Color.G, d.Color.B }, Material = d.Material.Name, Solid = d.CanCollide,
							Parent = d.Parent and d.Parent.Name or "",
						})
					end
				end
				if query > 0 then problem(item.Id, query .. " visual parts CanQuery") end
				if maxOut > fp.X / 2 + 1e-3 then problem(item.Id, string.format("sticks out sideways: %.2f > %.2f", maxOut, fp.X / 2)) end
				if minY < -fp.Y / 2 - 1e-3 then problem(item.Id, string.format("below the footprint: %.2f", minY)) end
				local extra = ""
				if item.Kind == "Bell" then
					local bell = model:FindFirstChild("Bell")
					local pivot = hb and hb:FindFirstChild("BellPivot")
					if not bell then problem(item.Id, "no Bell model") end
					if not pivot then problem(item.Id, "no BellPivot") end
					local bparts, bsolid, lowest = 0, 0, math.huge
					for _, d in ipairs(bell and bell:GetDescendants() or {}) do
						if d:IsA("BasePart") then
							bparts += 1
							if d.CanCollide then bsolid += 1 end
							for _, c in ipairs(corners(d)) do lowest = math.min(lowest, c.Y) end
						end
					end
					if bsolid > 0 then problem(item.Id, "bell parts collide") end
					-- the bell must swing clear of the floor: its lowest point above the plinth top
					local floor = -math.huge
					for _, d in ipairs(model:GetChildren()) do
						if d:IsA("BasePart") and (d.Name == "PlinthTop" or d.Name == "Deck") then floor = math.max(floor, d.CFrame.Position.Y + d.Size.Y / 2) end
					end
					-- how far apart the pillars' inner faces are, against the bell's width (it swings about X: front/back)
					local gapL, gapR = -math.huge, math.huge
					for _, d in ipairs(model:GetChildren()) do
						if d:IsA("BasePart") and (d.Name == "Pillar" or d.Name == "Post") then
							local w = d.Name == "Post" and d.Size.Y or d.Size.X
							if d.CFrame.Position.X < 0 then gapL = math.max(gapL, d.CFrame.Position.X + w / 2) else gapR = math.min(gapR, d.CFrame.Position.X - w / 2) end
						end
					end
					local bellW = 0
					for _, d in ipairs(bell and bell:GetDescendants() or {}) do
						if d:IsA("BasePart") then for _, c in ipairs(corners(d)) do bellW = math.max(bellW, math.abs(c.X)) end end
					end
					if bellW >= gapR - 0.05 then problem(item.Id, string.format("bell %.2f wide touches the pillars at %.2f", bellW, gapR)) end
					extra = string.format("bell parts=%d lowest=%.2f floor=%.2f clearance=%.2f  bell half-width=%.2f pillar gap half=%.2f  lure=%s every=%s lure s=%s stop=%s",
						bparts, lowest, floor, lowest - floor, bellW, gapR, tostring(item.Stats.LureRadius), tostring(item.Bell.Every), tostring(item.Bell.Lure), tostring(item.Bell.Stop))
					if lowest - floor < 1 then problem(item.Id, "bell hangs too low") end
				else
					local plate = model:FindFirstChild("Plate")
					if not plate then problem(item.Id, "no Plate model") end
					local arrows, top = 0, -math.huge
					for _, d in ipairs(plate and plate:GetDescendants() or {}) do
						if d:IsA("BasePart") then
							if d.Name == "Arrow" then arrows += 1 end
							top = math.max(top, d.CFrame.Position.Y + d.Size.Y / 2)
						end
					end
					if not model:FindFirstChild("Coil") then problem(item.Id, "no Coil") end
					extra = string.format("arrows=%d plate top=%.2f (box top %.2f)  range=%s rise=%s g=%s fling=%s batch=%s recharge=%s hit=%s walkover=%s",
						arrows, top, fp.Y / 2, tostring(item.Pad.Range), tostring(item.Pad.MaxRise), tostring(item.Pad.Gravity),
						tostring(item.Pad.Fling), tostring(item.Pad.Batch), tostring(item.Pad.Recharge), tostring(item.Stats.Damage), tostring(item.WalkOver))
				end
				print(string.format("%-16s %-9s W=%-4g H=%-5g parts=%-3d solid=%-2d maxOut=%.2f/%.2f y=[%.2f, %.2f]/[%.2f, %.2f] hp=%s regen=%s label=%s  %s",
					item.Id, item.Rarity, fp.X, fp.Y, parts, solid, maxOut, fp.X / 2, minY, maxY, -fp.Y / 2, fp.Y / 2,
					tostring(item.Stats.Health), tostring(item.Stats.Regen), tostring(item.RoleLabel), extra))
				table.insert(dump, { Id = item.Id, Rarity = item.Rarity, Kind = item.Kind, W = fp.X, H = fp.Y, Parts = list })
			end
		end
	end
end
print("structures built:", built, "fails:", fails, "problems:", problems)
if process.args[1] then fs.writeFile(process.args[1], serde.encode("json", dump)) end
process.exit(fails + problems)
