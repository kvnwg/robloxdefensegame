-- MonsterKitBake (Edit-time tool, 2026-12-15): merges each monster kit's visual parts into one union per bone, so a
-- horde moves, animates and draws far fewer parts. A kit's bones (the parts its Motor6Ds join, Body,
-- HumanoidRootPart) stay exactly as they are, so rigs, clips, procedural animation and ragdolls work unchanged.
-- Every other part rides on the bone it is welded to (directly or through other welded parts); the parts on one bone
-- that look alike to a union (same transparency, reflectance; Neon / Glass / ForceField apart) are merged with GeometryService:UnionAsync (colours and
-- materials are kept per face), welded back to the bone, and the originals are removed.
-- Parts that carry something a union would lose stay separate: children other than welds (attachments, emitters,
-- lights, decals, meshes), and anything with attributes (except the cube3D generator's leftovers, IGNORED_ATTRS).
--
-- Use (Edit, command bar or MCP): local B = require(game.ServerStorage.MapTools.MonsterKitBake:Clone())
--   B.Backup()               copies ServerStorage.MonsterKit to ServerStorage.MonsterKitBackup (once; keeps the first)
--   B.Bake(kit)              bakes one kit in place; returns parts before, parts after
--   B.BakeAll(fromIndex, n)  bakes kits fromIndex .. fromIndex + n - 1 (sorted by name); returns a report
--   B.Restore()              puts the backup back
-- After merging, each invisible bone is folded into its biggest piece (see fold); kits carry Folded = true.
-- Run it again after VoxelMonsterBuilder.KitAll() or MonsterKitPrep rebuilds kits (they come out unbaked); baked
-- kits carry the attribute Baked = true and are skipped.
local GeometryService = game:GetService("GeometryService")
local ServerStorage = game:GetService("ServerStorage")

local B = {}

local function kits()
	return ServerStorage:FindFirstChild("MonsterKit")
end

-- attributes the cube3D generator left on its parts; nothing in the game reads them
local IGNORED_ATTRS = { UnitSize = true, UnitOffset = true, MirrorAxis = true, BoundsSize = true, BoundsOffset = true }

local function isWeld(i)
	return i:IsA("WeldConstraint") or i:IsA("Weld") or i:IsA("ManualWeld")
end

-- a part a union can absorb without losing anything
local function mergeable(p)
	if not (p:IsA("Part") or p:IsA("WedgePart") or p:IsA("CornerWedgePart") or p:IsA("UnionOperation")) then
		return false
	end
	if p:IsA("Part") and p.Shape ~= Enum.PartType.Block and p.Shape ~= Enum.PartType.Ball
		and p.Shape ~= Enum.PartType.Cylinder and p.Shape ~= Enum.PartType.Wedge then
		return false
	end
	for k in pairs(p:GetAttributes()) do
		if not IGNORED_ATTRS[k] then return false end
	end
	if p.Transparency >= 1 then return false end
	for _, c in ipairs(p:GetChildren()) do
		if not isWeld(c) then return false end
	end
	return true
end

function B.Backup()
	local src = kits()
	if not src then return "no MonsterKit" end
	if ServerStorage:FindFirstChild("MonsterKitBackup") then return "backup already there" end
	local copy = src:Clone()
	copy.Name = "MonsterKitBackup"
	copy.Parent = ServerStorage
	return "backed up " .. #copy:GetChildren() .. " kits"
end

function B.Restore()
	local bak = ServerStorage:FindFirstChild("MonsterKitBackup")
	if not bak then return "no backup" end
	local cur = kits()
	if cur then cur:Destroy() end
	local copy = bak:Clone()
	copy.Name = "MonsterKit"
	copy.Parent = ServerStorage
	return "restored " .. #copy:GetChildren() .. " kits"
end

local function countParts(m)
	local n = 0
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then n += 1 end
	end
	return n
end

-- Fold: an invisible bone and the biggest merged piece welded to it become one part. The piece takes the bone's
-- name and its joints (C0 / C1 rewritten so every joint stays exactly where it was), the other pieces on the bone are
-- welded to it, and the bone goes: one part fewer per bone. Animations find their joints by the bone's name, so the
-- piece keeps it. Bones with anything but joints in them (attachments, effects) and the rig's root parts are left.
local KEEP_BONES = { HumanoidRootPart = true, Body = true, Root = true }

local function fold(kit)
	local motorsOf = {}
	local function add(part, m)
		motorsOf[part] = motorsOf[part] or {}
		table.insert(motorsOf[part], m)
	end
	for _, d in ipairs(kit:GetDescendants()) do
		if d:IsA("Motor6D") then
			if d.Part0 then add(d.Part0, d) end
			if d.Part1 then add(d.Part1, d) end
		end
	end
	local folded = 0
	for bone, motors in pairs(motorsOf) do
		local ok = bone:IsA("BasePart") and bone.Transparency >= 1 and not KEEP_BONES[bone.Name]
		if ok then
			for _, c in ipairs(bone:GetChildren()) do
				if not (c:IsA("Motor6D") or isWeld(c)) then ok = false end
			end
		end
		-- the biggest part welded straight to the bone that is nothing but a shape (a merged piece or a lone part)
		local best, bestW, bestV
		if ok then
			for _, d in ipairs(kit:GetDescendants()) do
				if d:IsA("WeldConstraint") and (d.Part0 == bone or d.Part1 == bone) then
					local o = d.Part0 == bone and d.Part1 or d.Part0
					if o and o:IsA("BasePart") and not motorsOf[o] and o.Transparency < 1 then
						local plain = true
						for _, c in ipairs(o:GetChildren()) do
							if not isWeld(c) then plain = false end
						end
						local v = o.Size.X * o.Size.Y * o.Size.Z
						if plain and (not bestV or v > bestV) then
							best, bestW, bestV = o, d, v
						end
					end
				end
			end
		end
		if ok and best then
			local off = best.CFrame:Inverse() * bone.CFrame -- bone space -> piece space
			for _, m in ipairs(motors) do
				if m.Part1 == bone then
					m.C1 = off * m.C1
					m.Part1 = best
				end
				if m.Part0 == bone then
					m.C0 = off * m.C0
					m.Part0 = best
				end
				if m.Parent == bone then m.Parent = best end
			end
			bestW:Destroy()
			for _, d in ipairs(kit:GetDescendants()) do
				if d:IsA("WeldConstraint") then
					if d.Part0 == bone then d.Part0 = best end
					if d.Part1 == bone then d.Part1 = best end
				end
			end
			best.Name = bone.Name
			for _, c in ipairs(bone:GetChildren()) do
				if isWeld(c) then c.Parent = best end
			end
			bone:Destroy()
			folded += 1
		end
	end
	kit:SetAttribute("Folded", true)
	return folded
end

function B.Bake(kit)
	if kit:GetAttribute("Baked") then
		local n = countParts(kit)
		if not kit:GetAttribute("Folded") then fold(kit) end
		return n, countParts(kit)
	end
	local before = countParts(kit)
	-- bones: every part a Motor6D joins, plus the named rig parts
	local bone = {}
	for _, d in ipairs(kit:GetDescendants()) do
		if d:IsA("Motor6D") then
			if d.Part0 then bone[d.Part0] = true end
			if d.Part1 then bone[d.Part1] = true end
		elseif d:IsA("BasePart") and (d.Name == "Body" or d.Name == "HumanoidRootPart" or d.Name == "Root") then
			bone[d] = true
		end
	end
	-- weld graph
	local adj = {}
	local function link(a, b)
		if not (a and b) then return end
		adj[a] = adj[a] or {}
		adj[b] = adj[b] or {}
		table.insert(adj[a], b)
		table.insert(adj[b], a)
	end
	for _, d in ipairs(kit:GetDescendants()) do
		if d:IsA("WeldConstraint") then
			link(d.Part0, d.Part1)
		elseif d:IsA("Weld") or d:IsA("ManualWeld") then
			link(d.Part0, d.Part1)
		end
	end
	-- each non-bone part belongs to the bone it reaches first through welds (breadth first from every bone at once)
	local owner = {}
	local queue = {}
	for b in pairs(bone) do
		owner[b] = b
		table.insert(queue, b)
	end
	local qi = 1
	while qi <= #queue do
		local p = queue[qi]
		qi += 1
		for _, n in ipairs(adj[p] or {}) do
			if owner[n] == nil and not bone[n] then
				owner[n] = owner[p]
				table.insert(queue, n)
			end
		end
	end
	-- groups: bone + look
	local groups, order = {}, {}
	for _, d in ipairs(kit:GetDescendants()) do
		if d:IsA("BasePart") and not bone[d] and owner[d] and mergeable(d) then
			-- a union keeps each face's colour but not the glow of Neon (nor Glass / ForceField looks): those parts get a
			-- union of their own with the material set on it
			local special = (d.Material == Enum.Material.Neon or d.Material == Enum.Material.Glass
				or d.Material == Enum.Material.ForceField) and d.Material.Name or "-"
			local key = tostring(owner[d]:GetDebugId()) .. "|" .. special .. "|"
				.. string.format("%.2f|%.2f", d.Transparency, d.Reflectance)
			local g = groups[key]
			if not g then
				g = { Bone = owner[d], Parts = {}, Material = special ~= "-" and d.Material or nil }
				groups[key] = g
				table.insert(order, key)
			end
			table.insert(g.Parts, d)
		end
	end
	local merged, failed = 0, 0
	local gone = {}
	for _, key in ipairs(order) do
		local g = groups[key]
		if #g.Parts >= 2 then
			local first = g.Parts[1]
			local rest = table.move(g.Parts, 2, #g.Parts, 1, {})
			local shadow = false
			for _, p in ipairs(g.Parts) do
				if p.CastShadow then shadow = true end
			end
			local ok, res = pcall(function()
				return GeometryService:UnionAsync(first, rest, {
					CollisionFidelity = Enum.CollisionFidelity.Box,
					RenderFidelity = Enum.RenderFidelity.Automatic,
					SplitApart = false,
				})
			end)
			local u = ok and type(res) == "table" and res[1]
			if u then
				u.Name = first.Name
				u.UsePartColor = false
				u.Anchored = false
				u.Massless = true
				u.CanCollide, u.CanTouch, u.CanQuery = false, false, false
				u.CastShadow = shadow
				u.Transparency = first.Transparency
				u.Reflectance = first.Reflectance
				if g.Material then u.Material = g.Material end
				u.Parent = first.Parent
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1 = g.Bone, u
				w.Parent = u
				for _, p in ipairs(g.Parts) do
					gone[p] = true
					p:Destroy()
				end
				merged += #g.Parts
			else
				failed += 1
				warn("[MonsterKitBake] " .. kit.Name .. ": union of " .. #g.Parts .. " parts failed: " .. tostring(res))
			end
			task.wait()
		end
	end
	-- parts kept separate that hung on a merged part: weld them straight to their bone
	for p, b in pairs(owner) do
		if not bone[p] and not gone[p] and p.Parent then
			for _, n in ipairs(adj[p] or {}) do
				if gone[n] then
					local w = Instance.new("WeldConstraint")
					w.Part0, w.Part1 = b, p
					w.Parent = p
					break
				end
			end
		end
	end
	-- welds left pointing at removed parts
	for _, d in ipairs(kit:GetDescendants()) do
		if d:IsA("WeldConstraint") and (not d.Part0 or not d.Part1 or not d.Part0.Parent or not d.Part1.Parent) then
			d:Destroy()
		end
	end
	if failed == 0 then
		kit:SetAttribute("Baked", true)
		fold(kit)
	end
	return before, countParts(kit), failed
end

function B.BakeAll(fromIndex, n)
	local list = kits():GetChildren()
	table.sort(list, function(a, b) return a.Name < b.Name end)
	local out = {}
	local last = math.min(#list, (fromIndex or 1) + (n or #list) - 1)
	for i = fromIndex or 1, last do
		local before, after, failed = B.Bake(list[i])
		table.insert(out, ("%s %d -> %d%s"):format(list[i].Name, before, after, (failed or 0) > 0 and (" (" .. failed .. " failed)") or ""))
	end
	return table.concat(out, "\n"), last, #list
end

return B
