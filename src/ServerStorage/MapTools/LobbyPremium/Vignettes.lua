-- LobbyPremium.Vignettes: hand-placed scenes along each portal walk (docs/lobby-layout.md, zone 3).
-- Every prop is placed by hand in walk coordinates: r = distance from the plaza centre along the walk,
-- side = studs to the right (+) / left (-) of the path centre line (looking towards the portal).
local Kit = require(script.Parent.Kit)
local rgb, part, SM = Kit.rgb, Kit.part, Kit.SM
local TOP = Kit.TOP
local C = Vector3.new(Kit.CENTER.X, TOP, Kit.CENTER.Z)

local function frame(deg)
	local a = math.rad(deg)
	local dir = Vector3.new(math.cos(a), 0, math.sin(a))
	local right = Vector3.new(-math.sin(a), 0, math.cos(a))
	local W = {}
	-- CFrame at (r, side, y) facing the path centre line, extra yaw in degrees
	function W.at(r, side, y, yaw)
		local p = C + dir * r + right * side + Vector3.new(0, y or 0, 0)
		local toward = C + dir * r + Vector3.new(0, y or 0, 0)
		local cf = (side == 0) and CFrame.lookAt(p, p + dir) or CFrame.lookAt(p, Vector3.new(toward.X, p.Y, toward.Z))
		return cf * CFrame.Angles(0, math.rad(yaw or 0), 0)
	end
	function W.pos(r, side, y) return C + dir * r + right * side + Vector3.new(0, y or 0, 0) end
	W.dir, W.right = dir, right
	return W
end

-- clear the random dressing out of a walk so the scene is composed, not scattered
local function clearWalk(deg, r0, r1, halfWidth)
	local W = frame(deg)
	local n = 0
	for _, m in ipairs(workspace.Lobby.Nature:GetDescendants()) do
		if m:IsA("Model") and m.Parent and m.Parent:IsA("Model") and m.Parent.Parent == workspace.Lobby.Nature or (m:IsA("Model") and m.Parent and m.Parent.Parent == workspace.Lobby) then
			local p = m:GetPivot().Position - C
			local along = p:Dot(W.dir)
			local across = math.abs(p:Dot(W.right))
			if along > r0 and along < r1 and across < halfWidth then m:Destroy() n += 1 end
		end
	end
	for _, b in ipairs(workspace.Lobby.Nature:GetDescendants()) do
		if b:IsA("BasePart") and b.Parent and b.Parent.Parent == workspace.Lobby and b.Parent.Name ~= "Fireflies" then
			local p = b.Position - C
			local along = p:Dot(W.dir)
			if along > r0 and along < r1 and math.abs(p:Dot(W.right)) < halfWidth then b:Destroy() n += 1 end
		end
	end
	return n
end

-- bevelled block: body + lighter inset cap
local function block(parent, name, cf, size, col, mat)
	part(parent, name, cf, size, col, mat)
	part(parent, name .. "Cap", cf * CFrame.new(0, size.Y / 2 + 0.08, 0), Vector3.new(size.X - 0.35, 0.16, size.Z - 0.35), col:Lerp(rgb(255, 245, 225), 0.18), mat)
end

---------------------------------------------------------------- props
local P = {}

function P.pot(parent, cf, h, col)
	local m = Kit.model(parent, "ClayPot")
	local d = h * 0.8
	local body = Kit.blob(m, "Belly", cf * CFrame.new(0, h * 0.42, 0), Vector3.new(d, h * 0.8, d), col, SM)
	part(m, "Neck", cf * CFrame.new(0, h * 0.82, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(h * 0.22, d * 0.5, d * 0.5), col:Lerp(rgb(60, 30, 20), 0.12), SM, Enum.PartType.Cylinder)
	part(m, "Lip", cf * CFrame.new(0, h * 0.95, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(h * 0.08, d * 0.62, d * 0.62), col:Lerp(rgb(255, 220, 180), 0.15), SM, Enum.PartType.Cylinder)
	part(m, "Band", cf * CFrame.new(0, h * 0.5, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(h * 0.08, d * 1.01, d * 1.01), rgb(46, 139, 139), SM, Enum.PartType.Cylinder)
	return m
end

function P.cactus(parent, cf, h)
	-- rounded saguaro: vertical cylinders with dome caps, elbow arms, darker stripes, a pink bloom
	local m = Kit.model(parent, "Cactus")
	local green, dark = rgb(98, 150, 82), rgb(74, 118, 64)
	local D = h * 0.24
	local base = cf.Position
	local up = Vector3.new(0, 1, 0)
	local rx = cf.RightVector
	local function vcyl(name, pos, len, d, col)
		return part(m, name, CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(len, d, d), col, SM, Enum.PartType.Cylinder)
	end
	vcyl("Trunk", base + up * (h / 2), h, D, green)
	Kit.ball(m, "Dome", base + up * h, D, green, SM)
	for i = 0, 2 do
		local rot = (cf - cf.Position) * CFrame.Angles(0, math.rad(60 * i), 0)
		part(m, "Stripe", CFrame.new(base + up * (h * 0.48)) * rot, Vector3.new(D * 1.02, h * 0.9, 0.1), dark, SM).CastShadow = false
	end
	for _, arm in ipairs({ { -1, 0.42, 0.42 }, { 1, 0.58, 0.32 } }) do
		local side, at, len = arm[1], arm[2], arm[3]
		local aD = D * 0.7
		local root = base + up * (h * at)
		local elbow = root + rx * side * D * 1.05
		part(m, "ArmOut", CFrame.lookAt((root + elbow) / 2, elbow) * CFrame.Angles(0, math.rad(90), 0), Vector3.new(D * 1.05, aD, aD), dark, SM, Enum.PartType.Cylinder)
		Kit.ball(m, "Elbow", elbow, aD, green, SM)
		vcyl("ArmUp", elbow + up * (h * len / 2), h * len, aD, green)
		Kit.ball(m, "ArmDome", elbow + up * (h * len), aD, green, SM)
	end
	Kit.ball(m, "Bloom", base + up * (h + D * 0.42) + rx * 0.15, D * 0.45, rgb(255, 120, 170), SM)
	return m
end

function P.sandMound(parent, cf, w, d)
	return Kit.blob(parent, "Sand", cf * CFrame.new(0, 0.05, 0), Vector3.new(w, 0.9, d), rgb(226, 196, 140), Enum.Material.Sand)
end

function P.awningPost(parent, cf, cloth)
	local m = Kit.model(parent, "BannerPost")
	local wood = rgb(122, 82, 54)
	part(m, "Post", cf * CFrame.new(0, 4.5, 0), Vector3.new(0.6, 9, 0.6), wood, Enum.Material.Wood)
	part(m, "Arm", cf * CFrame.new(1.6, 8.6, 0), Vector3.new(3.4, 0.4, 0.4), wood, Enum.Material.Wood)
	local flag = part(m, "Cloth", cf * CFrame.new(1.9, 6.6, 0), Vector3.new(2.6, 3.6, 0.12), cloth, Enum.Material.Fabric)
	part(m, "ClothTrim", cf * CFrame.new(1.9, 4.75, 0), Vector3.new(2.6, 0.3, 0.14), rgb(255, 204, 80), Enum.Material.Fabric)
	part(m, "Finial", cf * CFrame.new(0, 9.2, 0), Vector3.new(0.9, 0.5, 0.9), rgb(255, 204, 80), Enum.Material.Metal)
	return m
end

function P.agave(parent, cf, size)
	local m = Kit.model(parent, "Agave")
	local cols = { rgb(104, 150, 120), rgb(88, 134, 110), rgb(122, 166, 132) }
	for i = 0, 7 do
		local yaw = 45 * i + (i % 2) * 20
		local tilt = (i % 2 == 0) and 38 or 55
		local len = size * ((i % 2 == 0) and 1 or 0.8)
		local leaf = part(m, "Leaf", cf * CFrame.Angles(0, math.rad(yaw), 0) * CFrame.Angles(math.rad(-tilt), 0, 0) * CFrame.new(0, len / 2, 0),
			Vector3.new(size * 0.28, len, size * 0.12), cols[i % 3 + 1], SM)
		leaf.CastShadow = false
	end
	for i = 0, 2 do
		part(m, "Heart", cf * CFrame.Angles(0, math.rad(120 * i), 0) * CFrame.new(0, size * 0.35, 0), Vector3.new(size * 0.18, size * 0.7, size * 0.1), cols[3], SM)
	end
	return m
end

---------------------------------------------------------------- scenes
local S = {}

S.Desert = function(root)
	local W = frame(30)
	local m = Kit.model(root, "Walk_Desert")
	local sand, sandstone = rgb(231, 197, 138), rgb(210, 154, 92)
	local darkStone = sandstone:Lerp(rgb(120, 80, 50), 0.18)
	-- apron: the path widens into sandstone flanks in front of the dais
	for _, side in ipairs({ -1, 1 }) do
		for i = 0, 2 do
			block(m, "ApronTile", W.at(131 + i * 3.4, side * (7.4 + (i % 2) * 0.3), -0.2, 0), Vector3.new(3.4, 0.5, 3.1), sandstone:Lerp(sand, (i % 2) * 0.35), Enum.Material.Sandstone)
			if i > 0 then
				block(m, "ApronTile", W.at(131 + i * 3.4, side * 10.9, -0.2, 0), Vector3.new(3.2, 0.5, 3.1), sandstone:Lerp(sand, ((i + 1) % 2) * 0.35), Enum.Material.Sandstone)
			end
		end
	end
	-- left edge (against the museum): a long sandstone planter with agaves and a small cactus
	block(m, "Planter", W.at(126, -9.4, 0.6, 0), Vector3.new(10, 1.6, 3.2), darkStone, Enum.Material.Sandstone)
	part(m, "PlanterSand", W.at(126, -9.4, 1.45, 0), Vector3.new(9.2, 0.3, 2.6), sand, Enum.Material.Sand)
	P.agave(m, W.at(129.8, -9.4, 1.5, 10), 2.2)
	P.agave(m, W.at(122.6, -9.4, 1.5, 70), 1.8)
	P.cactus(m, W.at(126.2, -9.4, 1.5, 0), 4.2)
	
	-- right: bench facing the path, cactus mound behind it
	P.sandMound(m, W.at(113, 14, 0, 0), 11, 9)
	block(m, "BenchSeat", W.at(112, 9.2, 1, 0), Vector3.new(6, 1.1, 2.3), sandstone, Enum.Material.Sandstone)
	block(m, "BenchLeg", W.at(110.2, 9.2, 0.25, 0), Vector3.new(1.3, 1.4, 1.9), darkStone, Enum.Material.Sandstone)
	block(m, "BenchLeg", W.at(113.8, 9.2, 0.25, 0), Vector3.new(1.3, 1.4, 1.9), darkStone, Enum.Material.Sandstone)
	P.cactus(m, W.at(114.5, 15, 0.3, 25), 8.5)
	P.cactus(m, W.at(110.5, 15.5, 0.2, -50), 4)
	P.agave(m, W.at(116.5, 12, 0.3, 0), 2)
	-- right, further on: three big clay pots on sand and a banner post
	P.sandMound(m, W.at(124.5, 11.5, 0, 0), 11, 9)
	P.pot(m, W.at(123, 10, 0.2, 0), 4.4, rgb(181, 102, 59))
	P.pot(m, W.at(125.6, 12.6, 0.2, 30), 3.2, rgb(196, 120, 72))
	P.pot(m, W.at(122.4, 13.2, 1.2, 0) * CFrame.Angles(0, 0, math.rad(80)), 2.6, rgb(170, 92, 52))
	P.awningPost(m, W.at(128.5, 10.5, 0, 180), rgb(46, 139, 139))
	-- broken sandstone blocks beside the dais
	block(m, "Ruin", W.at(139, 13.5, 0.7, 15), Vector3.new(3, 1.8, 3), sandstone, Enum.Material.Sandstone)
	block(m, "Ruin", W.at(141, 16, 0.4, -10), Vector3.new(2, 1.1, 2), sandstone:Lerp(sand, 0.3), Enum.Material.Sandstone)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then d.CanCollide = d.Size.Magnitude > 4 and d.Name ~= "Sand" ; d.CanQuery = d.CanCollide end
	end
	return m
end

return function(which)
	local lobby = workspace.Lobby
	local root = lobby:FindFirstChild("Vignettes") or Kit.model(lobby, "Vignettes")
	local done = {}
	for name, build in pairs(S) do
		if not which or which == name then
			local old = root:FindFirstChild("Walk_" .. name)
			if old then old:Destroy() end
			local walkDeg = ({ Desert = 30 })[name]
			local cleared = walkDeg and clearWalk(walkDeg, 100, 146, 18) or 0
			local m = build(root)
			table.insert(done, name .. " (" .. #m:GetDescendants() .. " parts, cleared " .. cleared .. ")")
		end
	end
	return table.concat(done, ", ")
end
