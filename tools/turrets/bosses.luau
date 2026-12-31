--!nocheck
-- bosses.luau: the game's real bosses for the pretend client (world.luau): from the voxel data of ServerStorage.MapTools.VoxelMonsters,
-- built and rigged as VoxelMonsterBuilder and MonsterKitPrep do it, and put where Services.BossPets puts them
-- (ReplicatedStorage.BossPets.<EnemyId>). In the game a baked kit is about 10 unions; here every box is a part of its own.
--   Bosses.Add(W, "TuskMatriarch") -> the template model
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local V, CF, Color3, Enum = roblox.Vector3.new, roblox.CFrame.new, roblox.Color3, roblox.Enum
local ROOT = "src/ServerStorage/MapTools/VoxelMonsters/"
local PARENT = { UpperTorso = "LowerTorso", Head = "UpperTorso", LeftUpperArm = "UpperTorso", RightUpperArm = "UpperTorso", LeftWing = "UpperTorso", RightWing = "UpperTorso",
	LeftUpperLeg = "LowerTorso", RightUpperLeg = "LowerTorso", Tail = "LowerTorso", LeftEar = "Head", RightEar = "Head", Antenna = "Head" }
local JOINT = { UpperTorso = "Waist", Head = "Neck", LeftUpperArm = "LeftShoulder", RightUpperArm = "RightShoulder", LeftUpperLeg = "LeftHip", RightUpperLeg = "RightHip" }
local EXTRA = { { "Wing", "Flap", 0.55 }, { "Tail", "Sway", 0.35 }, { "Ear", "Sway", 0.12 }, { "Antenna", "Sway", 0.2 } }

local function load(name)
	return luau.load(fs.readFile(ROOT .. name .. ".lua"), { debugName = name, environment = setmetatable({ Color3 = Color3 }, { __index = _G }) })()
end
local function data(name)
	if fs.isFile(ROOT .. name .. ".lua") then return load(name) end
	local v = assert(load("_Variants")[name], "no voxel monster " .. name)
	local d = data(v.Base)
	local colours, neon = {}, {}
	for old, new in pairs(v.Colors or {}) do colours[old:lower()] = new end
	for _, h in ipairs(v.Neon or {}) do neon[h:lower()] = true end
	d.Neon = {}
	for i, h in ipairs(d.Palette) do
		local new = colours[h:lower()] or h
		d.Palette[i] = new
		if neon[new:lower()] then table.insert(d.Neon, i) end
	end
	d.Kit = v.Kit or d.Kit
	return d
end

local Bosses = {}
function Bosses.Add(W, id: string)
	local folder = W.RS:FindFirstChild("BossPets")
	if not folder then
		folder = W.New("Folder")
		folder.Name, folder.Parent = "BossPets", W.RS
	end
	local had = folder:FindFirstChild(id)
	if had then return had end
	local e = assert(W.Shared("Data", "Enemies").ById[id], "no enemy " .. id)
	local d = data(e.Kit:gsub("^Vox", ""))
	local kit = d.Kit or {}
	-- the voxels' own bounds (MonsterKitPrep stands the model on y = 0, centred)
	local lo, hi = { math.huge, math.huge, math.huge }, { -math.huge, -math.huge, -math.huge }
	for _, b in ipairs(d.Boxes) do
		for i = 1, 3 do lo[i], hi[i] = math.min(lo[i], b[2 + i]), math.max(hi[i], b[2 + i] + b[5 + i]) end
	end
	local f = (kit.Height or d.Height) * (e.Size or 1) / (hi[2] - lo[2])
	local high = (hi[2] - lo[2]) * f / 2
	local function at(x, y, z) return V((x - (lo[1] + hi[1]) / 2) * f, (y - lo[2]) * f, (z - (lo[3] + hi[3]) / 2) * f) end

	local m = W.New("Model")
	m.Name = id
	local function part(name, pos, size, colour, transp, mat)
		local p = W.New("Part")
		p.Name, p.Size, p.CFrame, p.Transparency = name, size, CF(pos), transp or 0
		p.Color, p.Material, p.Parent = colour or Color3.new(1, 1, 1), mat or Enum.Material.SmoothPlastic, m
		return p
	end
	local root = part("Root", V(0, high, 0), V(1, 1, 1), nil, 1)
	m.PrimaryPart = root
	local need = {}
	for _, b in ipairs(d.Boxes) do local p = b[1] while p do need[p] = true p = PARENT[p] end end
	for p in pairs(d.Pivots) do need[p] = true end
	local rootGroup = need.LowerTorso and "LowerTorso" or "UpperTorso"
	local bones, joints, welds = {}, {}, {}
	for g in pairs(need) do
		local pv = d.Pivots[g]
		bones[g] = part(g, pv and at(pv[1], pv[2], pv[3]) or V(0, 0, 0), V(0.2, 0.2, 0.2), nil, 1)
	end
	local PROC = { Head = { Anim = "Nod", Amp = 0.08 }, LeftUpperArm = { Anim = "Swing", Amp = kit.ArmSwing or 0.4, Ph = 0 }, RightUpperArm = { Anim = "Swing", Amp = kit.ArmSwing or 0.4, Ph = math.pi },
		LeftUpperLeg = { Anim = "Swing", Amp = kit.Swing or 0.5, Ph = math.pi }, RightUpperLeg = { Anim = "Swing", Amp = kit.Swing or 0.5, Ph = 0 } }
	local function joint(name, p0, p1, attrs)
		local j = W.New("Motor6D")
		j.Name, j.Part0, j.Part1, j.C0, j.C1 = name, p0, p1, p0.CFrame:ToObjectSpace(p1.CFrame), CF()
		for k, v in pairs(attrs or {}) do j:SetAttribute(k, v) end
		j.Parent = p1
		table.insert(joints, { J = j, P0 = p0, P1 = p1 })
	end
	local function with(a, name)
		local over = kit.Joints and kit.Joints[name]
		a = table.clone(a or {})
		for k, v in pairs(over or {}) do a[k] = v end
		return a
	end
	local done = {}
	local function rig(g)
		if done[g] then return end
		done[g] = true
		if g == rootGroup then return joint("Root", root, bones[g], with({ Anim = "Body", Amp = kit.Bob or 0.12 }, "Root")) end
		local p = PARENT[g] or rootGroup
		while not need[p] do p = PARENT[p] or rootGroup end
		rig(p)
		local a = PROC[g]
		if not a then
			for _, x in ipairs(EXTRA) do
				if g:find(x[1]) then a = { Anim = x[2], Amp = x[3], Ph = 0.3, Freq = x[2] == "Flap" and 9 or nil, Dir = x[2] == "Flap" and (bones[g].CFrame.Position.X < 0 and -1 or 1) or nil } end
			end
		end
		joint(JOINT[g] or (g .. "Joint"), bones[p], bones[g], with(a, g))
	end
	for g in pairs(need) do rig(g) end
	local neon = {}
	for _, i in ipairs(d.Neon or {}) do neon[i] = true end
	for _, b in ipairs(d.Boxes) do
		local a, z = at(b[3], b[4], b[5]), at(b[3] + b[6], b[4] + b[7], b[5] + b[8])
		local p = part("Voxel", (a + z) / 2, z - a, Color3.fromHex(d.Palette[b[2]]), 0, neon[b[2]] and Enum.Material.Neon or nil)
		local w = W.New("WeldConstraint")
		w.Part0, w.Part1, w.Parent = bones[b[1]], p, p
		table.insert(welds, { P = p, To = bones[b[1]], Off = bones[b[1]].CFrame:Inverse() * p.CFrame })
	end
	m:SetAttribute("Rig", d.Rig or "Walk")
	m:SetAttribute("Scale", e.Size or 1)
	m:SetAttribute("BossName", e.Name)
	W.Rig(m, joints, welds)
	m.Parent = folder
	return m
end
return Bosses
