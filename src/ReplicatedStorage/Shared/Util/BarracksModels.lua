-- BarracksModels: the Barracks building (Data.Barracks; built through ItemModels.Build, which passes its helpers and
-- look in K). A front-gabled hall on a plinth: a gateway with its portcullis raised (the squad marches out of it), the
-- squad's emblem (crossed swords on a round plaque in the tier colour) in the gable, banners either side of the gate,
-- round shields along the side walls, a weapon rack and a training dummy on the porch, and a roof in the tier colour
-- (the roof is what the camera sees most; Common is thatch). Rarer barracks are bigger (Data.Barracks.Tiers Width) and
-- grander: torches from Rare, pennants on the corners and glowing accents from Epic, gold trim, light and a bell tower
-- from Legendary, sparkles from Mythic, a crystal spire on the tower from Divine, a crown of crystals round it from
-- Cosmic.
--
-- Contract (BarracksService, SoldierController rely on it):
--   * Hitbox (PrimaryPart) = the footprint, centred on the origin like every placed model; front (the door) = -Z.
--   * Attachments on the Hitbox: "Door" (on the threshold, in the doorway, facing out: soldiers appear here),
--     "Train" (above the door: the training ring), "Rally" (on the ground in front: where the squad lines up).
--   * Walls, the plinth and the doorway backdrop collide (players can't walk into the hall); nothing else does.

local Data = script.Parent.Parent:WaitForChild("Data")
local Barracks = require(Data:WaitForChild("Barracks"))

local BarracksModels = {}

local V3, CF, ANG, RAD = Vector3.new, CFrame.new, CFrame.Angles, math.rad
local MAT = Enum.Material
local SP = MAT.SmoothPlastic

local STRAW = Color3.fromRGB(222, 192, 120)
local DARK = Color3.fromRGB(26, 20, 18)
local TARGET = Color3.fromRGB(205, 58, 50)
local FLAME = Color3.fromRGB(255, 170, 60)

local ROOF_MAT = {
	Wood = MAT.WoodPlanks, Stone = MAT.Slate, Marble = MAT.Slate, Ice = MAT.Ice, Magma = MAT.Basalt, Crystal = SP,
	Bone = SP, Coral = SP, Plant = MAT.WoodPlanks, Sky = MAT.Marble, Metal = MAT.Metal,
}

-- the roof carries the tier colour: deep shades of it (Common plain, Divine gold, Infinite pearl under rainbow banners)
local function roofLook(L, K)
	local t = L.Tier
	local mat = ROOF_MAT[L.Style] or MAT.Slate
	if t.Order <= 1 then return Color3.fromRGB(214, 178, 102), MAT.Fabric end -- thatch
	if t.Rainbow then return Color3.fromRGB(232, 232, 244), MAT.Marble end
	if t.Order == 7 then return K.GOLD, MAT.Metal end
	local h, s, v = t.Color:ToHSV()
	-- darker than the tier colour so the walls and the emblem lead; warm hues (orange, yellow) keep more of their
	-- brightness, else a Legendary roof turns brown
	local warm = h > 0.04 and h < 0.18
	return Color3.fromHSV(h, math.min(1, s * (warm and 0.9 or 0.95)), v * (warm and 0.82 or 0.62)), mat
end

local function wedge(model, name, size, cf, color, material, solid)
	local p = Instance.new("WedgePart")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or SP
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = solid == true
	p.CanQuery = false
	p.CanTouch = false
	p.Parent = model
	return p
end

local function attach(hb, name, cf)
	local a = Instance.new("Attachment")
	a.Name = name
	a.CFrame = cf
	a.Parent = hb
	return a
end

function BarracksModels.Build(item, model, K)
	local fp = item.Footprint
	local b = item.Barracks
	local hb = K.hitbox(model, fp)
	local L = K.look(item)
	local t = L.Tier
	local o = t.Order
	local part, SOLID, SMALL = K.part, K.SOLID, K.SMALL
	local W, Y, D = fp.X, fp.Y, fp.Z
	local y0 = -Y / 2
	local base, P = b.Base, b.Porch
	local wallH, roofH = b.WallHeight, b.RoofHeight
	local e, th = 0.3, 0.9
	local floorY = y0 + base
	local wallTop = floorY + wallH
	local zF = -D / 2 + P -- front face of the hall
	local zB = D / 2 - e  -- back face
	local zc = (zF + zB) / 2
	local Dh = zB - zF
	local Wh = W - 2 * e
	local wood = L.Style == "Wood" or L.Style == "Plant"
	local mm = L.MainMat
	local frame, frameMat = L.Frame, L.FrameMat
	local roofCol, roofMat = roofLook(L, K)
	local gold = o >= 5
	local metal = gold and K.GOLD or K.SILVER

	---------------------------------------------------------------- plinth, porch, walls
	local doorW = math.clamp(W * 0.3, 4.2, 8)
	local doorH = math.min(wallH - 1.1, 4.8 + o * 0.25)
	local plinthCol = wood and Color3.fromRGB(128, 124, 118) or K.darker(frame, 0.95)
	part(model, "Plinth", V3(W - 0.2, base, D - 0.2), CF(0, y0 + base / 2, 0), plinthCol, wood and MAT.Cobblestone or L.Base, SOLID)
	part(model, "Step", V3(doorW + 2.4, base * 0.5, 0.9), CF(0, y0 + base * 0.25, -D / 2 + 0.25), K.darker(plinthCol, 0.92), wood and MAT.Cobblestone or L.Base)
	part(model, "PorchFloor", V3(W - 0.7, 0.14, P - 0.3), CF(0, floorY + 0.07, -D / 2 + P / 2 + 0.05),
		wood and K.lighter(L.Main, 0.12) or K.darker(L.Main, 0.92), wood and MAT.WoodPlanks or L.Base)

	local wy = floorY + wallH / 2
	part(model, "WallBack", V3(Wh, wallH, th), CF(0, wy, zB - th / 2), L.Main, mm, SOLID)
	for _, s in ipairs({ -1, 1 }) do
		part(model, s < 0 and "WallL" or "WallR", V3(th, wallH, Dh), CF(s * (Wh / 2 - th / 2), wy, zc), L.Main, mm, SOLID)
	end
	local sideW = (Wh - doorW) / 2
	for _, s in ipairs({ -1, 1 }) do
		part(model, s < 0 and "WallF1" or "WallF2", V3(sideW, wallH, th), CF(s * (doorW / 2 + sideW / 2), wy, zF + th / 2), L.Main, mm, SOLID)
	end
	part(model, "Lintel", V3(doorW, wallH - doorH, th), CF(0, floorY + doorH + (wallH - doorH) / 2, zF + th / 2), L.Main, mm, SOLID)
	-- the dark hall behind the open door (solid: the hall is the squad's, not a hiding place)
	part(model, "DoorDark", V3(doorW, doorH, 0.3), CF(0, floorY + doorH / 2, zF + th + 0.5), DARK, SP, SOLID)
	part(model, "HallShade", V3(doorW, 0.1, th + 0.5), CF(0, floorY + 0.05, zF + th / 2 + 0.25), DARK, SP, SMALL)

	---------------------------------------------------------------- frame: posts, beams, footing
	local pw = math.clamp(W * 0.085, 1.0, 2.2)
	local caps = {}
	for _, cz in ipairs({ zF + pw / 2 - 0.15, zB - pw / 2 + 0.15 }) do
		for _, s in ipairs({ -1, 1 }) do
			local cf = CF(s * (Wh / 2 - pw / 2 + 0.15), floorY + (wallH + 0.3) / 2, cz)
			if wood then
				K.cylY(model, "Post", pw, wallH + 0.3, cf, frame, MAT.Wood, SOLID)
			else
				part(model, "Post", V3(pw, wallH + 0.3, pw), cf, frame, frameMat, SOLID)
			end
			table.insert(caps, cf * CF(0, (wallH + 0.3) / 2, 0))
		end
	end
	local beam = 0.6
	part(model, "BeamF", V3(Wh + 0.3, beam, th + 0.35), CF(0, wallTop - beam / 2 + 0.05, zF + th / 2), frame, frameMat)
	part(model, "BeamB", V3(Wh + 0.3, beam, th + 0.35), CF(0, wallTop - beam / 2 + 0.05, zB - th / 2), frame, frameMat)
	for _, s in ipairs({ -1, 1 }) do
		part(model, "BeamS", V3(th + 0.35, beam, Dh), CF(s * (Wh / 2 - th / 2), wallTop - beam / 2 + 0.05, zc), frame, frameMat)
		part(model, "Footing", V3(th + 0.35, 0.7, Dh), CF(s * (Wh / 2 - th / 2), floorY + 0.35, zc), K.darker(frame, 0.9), wood and MAT.Wood or L.Base)
	end
	part(model, "Footing", V3(Wh + 0.3, 0.7, th + 0.35), CF(0, floorY + 0.35, zB - th / 2), K.darker(frame, 0.9), wood and MAT.Wood or L.Base)
	for _, s in ipairs({ -1, 1 }) do
		part(model, "Footing", V3(sideW - pw + 0.3, 0.7, th + 0.35), CF(s * (doorW / 2 + (sideW - pw) / 2 + 0.1), floorY + 0.35, zF + th / 2),
			K.darker(frame, 0.9), wood and MAT.Wood or L.Base)
	end

	---------------------------------------------------------------- gables and roof
	for _, gz in ipairs({ zF + th / 2, zB - th / 2 }) do
		wedge(model, "Gable", V3(th, roofH, Wh / 2), CF(-Wh / 4, wallTop + roofH / 2, gz) * ANG(0, RAD(90), 0), L.Main, mm)
		wedge(model, "Gable", V3(th, roofH, Wh / 2), CF(Wh / 4, wallTop + roofH / 2, gz) * ANG(0, RAD(-90), 0), L.Main, mm)
	end
	local half = Wh / 2
	local alpha = math.atan2(roofH, half)
	local over, rt = 0.9, 0.6
	local ca, sa = math.cos(alpha), math.sin(alpha)
	local len = half / ca + over + rt * sa
	local ax, ay = -half - over * ca, wallTop - over * sa -- the eave end of the left plane
	local cx = ax + (len / 2) * ca - (rt / 2) * sa
	local cy = ay + (len / 2) * sa + (rt / 2) * ca
	local roofLen = Dh + 2 * over
	local roofParts = {}
	for _, s in ipairs({ -1, 1 }) do
		local r = part(model, "Roof", V3(len, rt, roofLen), CF(-s * cx, cy, zc) * ANG(0, 0, -s * alpha), roofCol, roofMat)
		table.insert(roofParts, r)
		-- tile rows: raised battens down the slope
		local rows = 3 + math.floor(o / 4)
		for i = 1, rows do
			local f = (i - 0.35) / (rows + 0.3)
			local px = ax + f * len * ca - (rt + 0.05) * sa
			local py = ay + f * len * sa + (rt + 0.05) * ca
			part(model, "RoofRow", V3(0.42, 0.22, roofLen + 0.06), CF(-s * px, py, zc) * ANG(0, 0, -s * alpha), K.darker(roofCol, 0.78), roofMat, SMALL)
		end
	end
	local ridgeY = wallTop + roofH + rt / ca * 0.55
	part(model, "Ridge", V3(1.05, 1.05, roofLen + 0.35), CF(0, ridgeY, zc) * ANG(0, 0, RAD(45)), L.Trim, L.TrimMat)
	-- bargeboards along the front gable's edge
	for _, s in ipairs({ -1, 1 }) do
		local bx = s * (half / 2)
		local by = wallTop + roofH / 2 + rt * 0.5
		part(model, "Barge", V3(half / ca + 0.6, 0.5, 0.35), CF(bx, by, zF - over + 0.1) * ANG(0, 0, -s * alpha), L.Trim, L.TrimMat, SMALL)
	end

	---------------------------------------------------------------- door
	for _, s in ipairs({ -1, 1 }) do
		part(model, "DoorFrame", V3(0.6, doorH + 0.2, th + 0.55), CF(s * (doorW / 2 + 0.3), floorY + (doorH + 0.2) / 2, zF + th / 2 - 0.05), L.Trim, L.TrimMat)
	end
	part(model, "DoorTop", V3(doorW + 1.8, 0.7, th + 0.65), CF(0, floorY + doorH + 0.35, zF + th / 2 - 0.05), L.Trim, L.TrimMat)
	local key = K.point(model, "Keystone", 0.95, 0.4, CF(0, floorY + doorH + 0.45, zF - 0.32), o >= 2 and t.Color or L.Accent,
		o >= 3 and MAT.Neon or SP, SMALL)
	-- the portcullis, raised: its bottom edge (spikes) hangs in the top of the gateway, the rest inside the wall
	do
		local pcH = math.min(1.5, doorH * 0.28)
		local gz = zF + th * 0.5
		local gy = floorY + doorH - pcH / 2 + 0.05
		local bars = math.max(3, math.floor(doorW / 1.25))
		for i = 1, bars do
			local x = -doorW / 2 + doorW * (i - 0.5) / bars
			part(model, "PortBar", V3(0.26, pcH, 0.26), CF(x, gy, gz), K.IRON, MAT.Metal, SMALL)
			K.point(model, "PortSpike", 0.34, 0.24, CF(x, gy - pcH / 2 - 0.08, gz), K.IRON, MAT.Metal, SMALL)
		end
		part(model, "PortRail", V3(doorW - 0.1, 0.24, 0.3), CF(0, gy + pcH * 0.1, gz), K.IRON, MAT.Metal, SMALL)
		-- an arch: the top corners of the gateway cut by two wedges in the wall colour
		local cw = math.min(1.1, doorW * 0.2)
		for _, s2 in ipairs({ -1, 1 }) do
			wedge(model, "Arch", V3(th + 0.1, cw, cw), CF(s2 * (doorW / 2 - cw / 2), floorY + doorH - cw / 2, zF + th / 2)
				* ANG(0, RAD(-s2 * 90), 0) * ANG(RAD(180), 0, 0), L.Main, mm)
		end
	end

	---------------------------------------------------------------- emblem: crossed swords on a round plaque
	local pd = math.clamp(Wh * 0.28, 2.6, 6)
	local ey = wallTop + math.min(roofH * 0.42, roofH - pd * 0.55)
	local ez = zF - 0.05
	local plaqueCol = K.bannerColor(t, L)
	-- a dark disc behind the rim, so the plaque stands out from a roof or wall of a close colour
	K.cylZ(model, "PlaqueBack", pd + 1.0, 0.24, CF(0, ey, ez + 0.12), K.darker(L.Frame, 0.4), SP, SMALL)
	K.cylZ(model, "PlaqueRim", pd + 0.5, 0.3, CF(0, ey, ez + 0.02), L.Trim, L.TrimMat)
	K.cylZ(model, "Plaque", pd, 0.36, CF(0, ey, ez - 0.06), t.Rainbow and K.RAINBOW[4] or plaqueCol, SP)
	for _, s in ipairs({ -1, 1 }) do
		local bcf = CF(0, ey, ez - 0.36) * ANG(0, 0, RAD(s * 42))
		part(model, "Blade", V3(0.5, pd * 1.1, 0.2), bcf * CF(0, pd * 0.1, 0), metal, MAT.Metal, SMALL)
		part(model, "Guard", V3(pd * 0.4, 0.3, 0.26), bcf * CF(0, -pd * 0.33, 0), L.Trim, L.TrimMat, SMALL)
		part(model, "Grip", V3(0.32, pd * 0.2, 0.28), bcf * CF(0, -pd * 0.48, 0), K.LEATHER, SP, SMALL)
	end
	local gem = K.point(model, "EmblemGem", pd * 0.22, 0.3, CF(0, ey, ez - 0.5), o >= 4 and K.lighter(L.Accent, 0.1) or L.Trim,
		o >= 4 and MAT.Neon or L.TrimMat, SMALL)

	---------------------------------------------------------------- banners beside the gate
	do
		local bw = math.clamp(sideW * 0.4, 1.3, 3.0)
		local blen = math.min(wallH * 0.5, 7) -- (ends above the rack and the dummy)
		for _, s in ipairs({ -1, 1 }) do
			K.hangBanner(model, L, V3(0, 0, -1), D / 2 - P, s * (doorW / 2 + 0.6 + (sideW - pw) / 2), wallTop - 0.7, blen, bw)
		end
	end

	---------------------------------------------------------------- side walls: a row of round shields, small windows above
	do
		local n = math.max(2, math.floor(Dh / 3.6))
		local sd = math.clamp(W * 0.13, 1.7, 2.8)
		local winCol = t.Glow and K.lighter(L.Accent, 0.2) or Color3.fromRGB(42, 48, 70)
		local shY = floorY + wallH * 0.42
		local winY = floorY + wallH * 0.8
		local ww = math.clamp(W * 0.06, 0.9, 1.6)
		for i = 1, n do
			local wz = zF + Dh * i / (n + 1)
			local col = t.Rainbow and K.RAINBOW[(i - 1) % #K.RAINBOW + 1] or plaqueCol
			for _, s in ipairs({ -1, 1 }) do
				local x = s * (Wh / 2)
				K.cylX(model, "WallShieldRim", sd + 0.3, 0.2, CF(x + s * 0.12, shY, wz), L.Trim, L.TrimMat, SMALL)
				K.cylX(model, "WallShield", sd, 0.22, CF(x + s * 0.2, shY, wz), col, SP, SMALL)
				K.ball(model, "WallShieldBoss", sd * 0.3, CF(x + s * 0.3, shY, wz), metal, MAT.Metal, SMALL)
				if i < n then
					local zz = zF + Dh * (i + 0.5) / (n + 1)
					part(model, "Window", V3(0.22, ww * 1.2, ww), CF(x + s * 0.05, winY, zz), winCol, t.Glow and MAT.Neon or SP, SMALL)
				end
			end
		end
	end

	---------------------------------------------------------------- porch: weapon rack (left) and training dummy (right)
	-- at the front edge of the porch, a small training yard clear of the banners on the wall behind them
	do
		local zr = -D / 2 + 0.8
		local x0 = -(doorW / 2 + 0.7)
		local rw = math.clamp(sideW - pw - 0.6, 1.6, 3.4)
		local rx = x0 - rw / 2
		local woodCol = Color3.fromRGB(116, 80, 48)
		for _, s in ipairs({ -1, 1 }) do
			K.cylY(model, "RackPost", 0.34, 2.5, CF(rx + s * rw / 2, floorY + 1.25, zr), woodCol, MAT.Wood, SMALL)
		end
		part(model, "RackBar", V3(rw + 0.3, 0.3, 0.3), CF(rx, floorY + 2.05, zr), woodCol, MAT.Wood, SMALL)
		part(model, "RackBar", V3(rw + 0.3, 0.3, 0.5), CF(rx, floorY + 0.3, zr + 0.1), woodCol, MAT.Wood, SMALL)
		local nSpear = rw >= 2.4 and 3 or 2
		for i = 1, nSpear do
			local x = rx + (i - (nSpear + 1) / 2) * (rw / (nSpear + 0.4))
			local scf = CF(x, floorY + 1.55, zr + 0.2) * ANG(RAD(-12), 0, 0)
			K.cylY(model, "Spear", 0.22, 3.1, scf, Color3.fromRGB(150, 110, 70), MAT.Wood, SMALL)
			K.point(model, "SpearTip", 0.5, 0.14, scf * CF(0, 1.7, 0) * ANG(0, RAD(90), 0), metal, MAT.Metal, SMALL)
		end

		-- training dummy: post, straw body and head, arm bar, a painted target
		local dx = doorW / 2 + 0.7 + math.clamp(sideW - pw - 0.6, 1.6, 3.4) / 2
		local dz = -D / 2 + 1.0
		local dcf = CF(dx, floorY, dz) * ANG(0, RAD(-14), 0)
		K.cylY(model, "DummyPost", 0.34, 3.3, dcf * CF(0, 1.65, 0), woodCol, MAT.Wood, SMALL)
		part(model, "DummyBody", V3(1.3, 1.5, 0.95), dcf * CF(0, 2.2, 0), STRAW, MAT.Fabric)
		K.ball(model, "DummyHead", 1.15, dcf * CF(0, 3.4, 0), STRAW, MAT.Fabric, SMALL)
		part(model, "DummyArms", V3(2.5, 0.3, 0.3), dcf * CF(0, 2.65, 0), woodCol, MAT.Wood, SMALL)
		K.cylZ(model, "DummyTarget", 0.9, 0.08, dcf * CF(0, 2.15, -0.5), TARGET, SP, SMALL)
		K.cylZ(model, "DummyTarget", 0.42, 0.1, dcf * CF(0, 2.15, -0.52), Color3.fromRGB(245, 240, 230), SP, SMALL)
	end

	---------------------------------------------------------------- torches (Rare and rarer)
	if o >= 3 then
		for _, s in ipairs({ -1, 1 }) do
			local tcf = CF(s * (doorW / 2 + 1.05), floorY + doorH * 0.72, zF - 0.3)
			part(model, "Sconce", V3(0.4, 0.75, 0.5), tcf, K.IRON, MAT.Metal, SMALL)
			local f = K.ball(model, "Flame", 0.55, tcf * CF(0, 0.6, -0.12), FLAME, MAT.Neon, SMALL)
			if o >= 5 and s > 0 then K.glowLight(f, FLAME, 12) end
		end
	end

	---------------------------------------------------------------- pennants on the front corners (Epic and rarer)
	if o >= 4 then
		for i = 1, 2 do
			local pc = caps[i]
			local ph = 3.4 + o * 0.15
			K.cylY(model, "PennantPole", 0.24, ph, pc * CF(0, ph / 2, 0), K.SILVER, MAT.Metal, SMALL)
			local side = i == 1 and -1 or 1
			local col = t.Rainbow and K.RAINBOW[i * 2] or plaqueCol
			-- a right-angled pennant flying outwards from the pole
			-- (the wedge's right angle at the top of the pole, its long edge along the top, its point outwards)
			wedge(model, "Pennant", V3(0.12, 1.1, 2.0), pc * CFrame.fromMatrix(V3(side * 1.12, ph - 0.65, 0), V3(0, 0, -side), V3(0, -1, 0), V3(-side, 0, 0)),
				col, MAT.Fabric)
			if o >= 7 then
				K.crystal(model, "PoleCrystal", 0.5, 1.1, pc * CF(0, ph + 0.5, 0), t.Rainbow and K.RAINBOW[i * 2 - 1] or L.Accent, MAT.Neon, SMALL)
			else
				K.ball(model, "PoleKnob", 0.45, pc * CF(0, ph + 0.1, 0), L.Trim, L.TrimMat, SMALL)
			end
		end
	end

	---------------------------------------------------------------- bell tower (Legendary and rarer)
	local topY = wallTop + roofH + 0.6
	if o >= 5 then
		local cw = math.clamp(W * 0.13, 2.2, 3.8)
		local ch = cw * 1.15
		-- it reaches down into the roof slopes, so no gap shows under its sides
		local drop = (cw / 2) * (roofH / half) + 0.3
		local bottom = wallTop + roofH - drop
		local ccf = CF(0, bottom + (ch + drop) / 2, zc + Dh * 0.12)
		part(model, "Belfry", V3(cw, ch + drop, cw), ccf, L.Main, mm)
		local openY = bottom + drop + ch * 0.55
		for _, s in ipairs({ -1, 1 }) do
			part(model, "BelfryOpen", V3(cw * 0.5, ch * 0.5, 0.12), CF(0, openY, ccf.Z + s * (cw / 2 + 0.02)), DARK, SP, SMALL)
			part(model, "BelfryOpen", V3(0.12, ch * 0.5, cw * 0.5), CF(s * (cw / 2 + 0.02), openY, ccf.Z), DARK, SP, SMALL)
		end
		part(model, "Bell", V3(cw * 0.32, ch * 0.3, cw * 0.32), CF(0, openY - ch * 0.04, ccf.Z), K.GOLD, MAT.Metal, SMALL)
		local capY = bottom + drop + ch
		part(model, "BelfryCap", V3(cw + 0.6, 0.45, cw + 0.6), CF(0, capY + 0.2, ccf.Z), L.Trim, L.TrimMat, SMALL)
		local poleBase
		if o >= 7 then
			-- Divine and rarer: a crystal spire on the tower
			local sh = cw * 1.9
			K.crystal(model, "Spire", cw * 0.62, sh, CF(0, capY + 0.42 + sh / 2, ccf.Z), t.Rainbow and K.RAINBOW[4] or L.Accent, MAT.Neon)
			poleBase = capY + 0.42 + sh
		else
			-- a little gabled roof like the hall's
			local rw2, hr = (cw + 0.8) / 2, cw * 0.55
			wedge(model, "BelfryRoof", V3(cw + 0.8, hr, rw2), CF(-rw2 / 2, capY + 0.42 + hr / 2, ccf.Z) * ANG(0, RAD(90), 0), roofCol, roofMat)
			wedge(model, "BelfryRoof", V3(cw + 0.8, hr, rw2), CF(rw2 / 2, capY + 0.42 + hr / 2, ccf.Z) * ANG(0, RAD(-90), 0), roofCol, roofMat)
			poleBase = capY + 0.42 + hr
		end
		local poleTop = poleBase + 2.4
		K.cylY(model, "FlagPole", 0.22, 2.6, CF(ccf.X, poleTop - 1.3, ccf.Z), K.SILVER, MAT.Metal, SMALL)
		part(model, "Flag", V3(0.1, 1.3, 2.2), CF(ccf.X, poleTop - 0.75, ccf.Z - 1.15), t.Rainbow and K.RAINBOW[1] or plaqueCol, MAT.Fabric, SMALL)
		topY = poleTop
		if t.Halo then
			-- Cosmic and rarer: a crown of four big crystals floating round the spire
			local n, rr = 4, cw * 1.05
			for i = 1, n do
				local a = (i - 0.5) / n * math.pi * 2
				local col = t.Rainbow and K.RAINBOW[(i - 1) % #K.RAINBOW + 1] or L.Accent
				K.crystal(model, "HaloCrystal", 0.8, 1.8, CF(ccf.X + math.cos(a) * rr, capY + 1.6, ccf.Z + math.sin(a) * rr) * ANG(0, a, RAD(12)), col, MAT.Neon, SMALL)
			end
		end
	end

	---------------------------------------------------------------- tier decoration
	if t.Light then K.glowLight(gem, L.Accent, 18) end
	if t.Particles then K.sparkles(roofParts[1], L, 3 + o * 0.5, 0.6) end

	---------------------------------------------------------------- contract attachments
	attach(hb, "Door", CF(0, floorY, zF + th * 0.5))
	attach(hb, "Train", CF(0, floorY + doorH + 1.9, zF - 0.6))
	attach(hb, "Rally", CF(0, y0, -D / 2 - Barracks.Rally.Out))
	model:SetAttribute("TopY", topY)
	return model
end

return BarracksModels
