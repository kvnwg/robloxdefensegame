-- GadgetModels: the models of war bells and launch pads (Data.Gadgets), built for ItemModels.Build with its helpers
-- (K = ItemModels' GADGET_KIT: part, cylX/Y/Z, ball, crystal, pyramid, cornerWedge, hitbox, look, sparkles, glowLight,
-- crystalRing, darker, lighter, lum, colours). Same contract as every structure: an invisible Hitbox the size of the
-- footprint at the origin, visual parts CanQuery false, only structural parts collide, nothing outside the footprint
-- sideways (floating crystals may sit above it).
--
-- War bell: a plinth, two pillars (posts for wood) and a lintel under a roof, the bell hanging from a yoke under the
-- lintel. The bell's parts are in the Model "Bell" (CanCollide off); the Attachment "BellPivot" on the Hitbox is the
-- axle it swings on (about X; StructureFxController swings it on a ring). Styles: Wood (timber posts, plank gable roof),
-- Stone (stone arch, slate cap), Sand (sandstone, terracotta cap), Storm (dark iron, glowing blue), Crystal (dark base,
-- crystal pillars, glowing bell).
-- Launch pad: a low base, a coil block (the spring, with bright stripes) under a plate with arrows pointing the way it
-- throws (-Z, the model's front) and a rim. The plate, rim and arrows are in the Model "Plate" (StructureFxController
-- pops it up on a launch). Styles: Wood, Metal, Sky, Magma (lava cracks), Crystal (indigo night plate).
-- Rarity, as the spiked rings: Epic+ metal bands in the tier colour (gold where that would vanish), Legendary+ glowing
-- parts and a light, Mythic+ shards and sparkles, Divine+ a crown of floating crystals, Infinite rainbow.

local GadgetModels = {}

local MAT = Enum.Material
local V3, CF, ANG, RAD = Vector3.new, CFrame.new, CFrame.Angles, math.rad

-- frame colours and materials by style: Base (plinth / pad base), Post (pillars), Beam (lintel), Roof, Bell / Plate
local BELL_STYLE = {
	Wood = {
		Base = Color3.fromRGB(112, 78, 50), BaseMat = MAT.WoodPlanks, Post = Color3.fromRGB(128, 88, 54), PostMat = MAT.Wood,
		Beam = Color3.fromRGB(104, 70, 44), BeamMat = MAT.Wood, Roof = Color3.fromRGB(150, 74, 50), RoofMat = MAT.WoodPlanks,
		BellMat = MAT.Metal, Gable = true,
	},
	Stone = {
		Base = Color3.fromRGB(128, 124, 118), BaseMat = MAT.Cobblestone, Post = Color3.fromRGB(176, 170, 160), PostMat = MAT.SmoothPlastic,
		Beam = Color3.fromRGB(150, 144, 136), BeamMat = MAT.SmoothPlastic, Roof = Color3.fromRGB(84, 92, 110), RoofMat = MAT.Slate,
		BellMat = MAT.Metal,
	},
	Sand = {
		Base = Color3.fromRGB(196, 158, 104), BaseMat = MAT.Sandstone, Post = Color3.fromRGB(232, 200, 146), PostMat = MAT.Sandstone,
		Beam = Color3.fromRGB(214, 178, 122), BeamMat = MAT.Sandstone, Roof = Color3.fromRGB(196, 104, 66), RoofMat = MAT.SmoothPlastic,
		BellMat = MAT.Metal,
	},
	-- (Glow: the colour of the glowing lip, clapper, finial and light from Legendary up, in place of the tier accent.
	-- The frame and bell were slate blue-grey on Basalt (bell 70, 82, 110) with the Mythic pink glow, and under the
	-- worlds' warm grading read purple, plum and pink, not "storm iron and blue fire". Navy iron with a little green in
	-- it, a storm-blue bell and a Slate plinth read blue in daylight: Studio check 2026-12-17, three tries)
	Storm = {
		Base = Color3.fromRGB(34, 44, 58), BaseMat = MAT.Slate, Post = Color3.fromRGB(36, 58, 82), PostMat = MAT.Metal,
		Beam = Color3.fromRGB(32, 50, 72), BeamMat = MAT.Metal, Roof = Color3.fromRGB(30, 44, 62), RoofMat = MAT.Slate,
		BellMat = MAT.Metal, Bell = Color3.fromRGB(52, 112, 168), Glow = Color3.fromRGB(110, 196, 255),
	},
	Crystal = {
		Base = Color3.fromRGB(34, 40, 70), BaseMat = MAT.SmoothPlastic, Post = Color3.fromRGB(196, 232, 255), PostMat = MAT.SmoothPlastic,
		Beam = Color3.fromRGB(60, 72, 120), BeamMat = MAT.SmoothPlastic, Roof = Color3.fromRGB(70, 92, 168), RoofMat = MAT.SmoothPlastic,
		BellMat = MAT.SmoothPlastic,
	},
}

local PAD_STYLE = {
	Wood = {
		Base = Color3.fromRGB(96, 66, 42), BaseMat = MAT.Wood, Coil = Color3.fromRGB(62, 64, 74), Stripe = Color3.fromRGB(196, 200, 210),
		PlateMat = MAT.WoodPlanks, Plate = Color3.fromRGB(160, 104, 60), Rim = Color3.fromRGB(255, 208, 74), Arrow = Color3.fromRGB(255, 244, 214), Corner = Color3.fromRGB(70, 74, 86), CornerMat = MAT.Metal,
	},
	Metal = {
		Base = Color3.fromRGB(58, 62, 74), BaseMat = MAT.DiamondPlate, Coil = Color3.fromRGB(40, 42, 50), Stripe = Color3.fromRGB(210, 216, 228),
		PlateMat = MAT.Metal, Rim = Color3.fromRGB(255, 214, 64), Arrow = Color3.fromRGB(255, 220, 60), Corner = Color3.fromRGB(150, 156, 170), CornerMat = MAT.Metal,
	},
	Sky = {
		Base = Color3.fromRGB(236, 240, 248), BaseMat = MAT.Marble, Coil = Color3.fromRGB(150, 180, 214), Stripe = Color3.fromRGB(255, 255, 255),
		PlateMat = MAT.SmoothPlastic, Rim = Color3.fromRGB(255, 255, 255), Arrow = Color3.fromRGB(70, 150, 235), Corner = Color3.fromRGB(214, 222, 236), CornerMat = MAT.Marble,
	},
	Magma = {
		Base = Color3.fromRGB(46, 36, 38), BaseMat = MAT.Basalt, Coil = Color3.fromRGB(30, 24, 26), Stripe = Color3.fromRGB(255, 140, 50),
		PlateMat = MAT.Basalt, Plate = Color3.fromRGB(74, 56, 58), Rim = Color3.fromRGB(255, 120, 40), Arrow = Color3.fromRGB(255, 200, 90), Corner = Color3.fromRGB(56, 44, 46), CornerMat = MAT.Slate,
		Cracks = true,
	},
	Crystal = {
		Base = Color3.fromRGB(34, 38, 66), BaseMat = MAT.SmoothPlastic, Coil = Color3.fromRGB(24, 26, 46), Stripe = Color3.fromRGB(160, 220, 255),
		PlateMat = MAT.SmoothPlastic, Plate = Color3.fromRGB(44, 56, 120), Rim = Color3.fromRGB(255, 226, 120), Arrow = Color3.fromRGB(255, 255, 255), Corner = Color3.fromRGB(60, 70, 120), CornerMat = MAT.SmoothPlastic,
	},
}

-- the band colour: the tier colour, or gold where it would vanish against what it sits on
local function bandColor(K, L, on)
	local c = L.Tier.Color
	if math.abs(K.lum(c) - K.lum(on)) < 0.12 then c = K.GOLD end
	return c
end

---------------------------------------------------------------- war bell

-- The bell itself, hanging from the pivot at (0, yp, 0): a dome crown, a stepped body flaring out to the lip, a dark
-- mouth and a clapper. bd = the lip's diameter. Returns the Model "Bell".
local function buildBell(K, model, L, S, yp, bd, color, o)
	local bell = Instance.new("Model")
	bell.Name = "Bell"
	local bh = bd * 0.95
	local mat = S.BellMat
	local rainbow = L.Tier.Rainbow
	local glow = o >= 5
	local accent = S.Glow or L.Accent
	local lipColor = glow and accent or K.lighter(color, 0.25)
	local lipMat = glow and MAT.Neon or mat
	-- loop on the yoke and the dome crown
	K.cylX(bell, "BellLoop", bd * 0.16, bd * 0.3, CF(0, yp - bd * 0.06, 0), K.darker(color, 0.7), mat, K.SMALL)
	local yTop = yp - bd * 0.36
	K.ball(bell, "BellCrown", bd * 0.6, CF(0, yTop, 0), color, mat)
	-- body: shoulder, a near-straight waist, then a quick flare to the lip (a bell, not a stepped cone)
	local y = yTop
	local function ring(name, dFrac, hFrac, c, m, opts)
		local h = bh * hFrac
		K.cylY(bell, name, bd * dFrac, h, CF(0, y - h / 2, 0), c, m, opts)
		y -= h
	end
	ring("BellShoulder", 0.6, 0.13, color, mat)
	ring("BellWaist", 0.64, 0.34, color, mat)
	local bandY = y
	ring("BellWaist", 0.7, 0.2, K.darker(color, 0.92), mat)
	ring("BellFlare", 0.86, 0.13, color, mat)
	ring("BellLip", 1, 0.11, rainbow and K.RAINBOW[1] or lipColor, (rainbow and MAT.Neon) or lipMat, glow and K.SMALL or nil)
	K.cylY(bell, "BellMouth", bd * 0.8, 0.06, CF(0, y + 0.02, 0), K.BLACK, MAT.SmoothPlastic, K.SMALL)
	K.ball(bell, "BellClapper", bd * 0.22, CF(0, y - bd * 0.06, 0), glow and accent or K.darker(color, 0.55), glow and MAT.Neon or mat, K.SMALL)
	-- Epic+: a band round the waist in the tier colour
	if o >= 4 then
		local c = rainbow and K.RAINBOW[3] or bandColor(K, L, color)
		K.cylY(bell, "BellBand", bd * 0.74 + 0.12, math.max(0.18, bh * 0.07), CF(0, bandY, 0), c, rainbow and MAT.Neon or MAT.Metal, K.SMALL)
	end
	for _, p in ipairs(bell:GetDescendants()) do
		if p:IsA("BasePart") then p.CanCollide = false end
	end
	bell.Parent = model
	return bell, y - bd * 0.17
end

local function buildWarBell(K, item, model)
	local fp = item.Footprint
	local hb = K.hitbox(model, fp)
	local L = K.look(item)
	local t = L.Tier
	local o = t.Order
	local S = BELL_STYLE[item.Style or ""] or BELL_STYLE.Stone
	local color = S.Bell or item.Color or Color3.fromRGB(200, 140, 70)
	local W, H = fp.X, fp.Y
	local y0 = -H / 2
	local wood = S.Gable == true

	-- plinth: a slab and a smaller one on it (a timber deck on sleepers for wood)
	local p1 = math.clamp(0.07 * H, 0.8, 1.5)
	local p2 = p1 * 0.6
	if wood then
		for _, sx in ipairs({ -1, 1 }) do
			K.part(model, "Sleeper", V3(W - 0.1, p1, 1.2), CF(0, y0 + p1 / 2, sx * (W / 2 - 0.65)), K.darker(S.Base, 0.85), MAT.Wood, K.SOLID)
		end
		K.part(model, "Deck", V3(W - 0.6, p2, W - 0.1), CF(0, y0 + p1 + p2 / 2, 0), S.Base, S.BaseMat, K.SOLID)
	else
		K.part(model, "Plinth", V3(W - 0.1, p1, W - 0.1), CF(0, y0 + p1 / 2, 0), S.Base, S.BaseMat, K.SOLID)
		K.part(model, "PlinthTop", V3(W - 1, p2, W - 1), CF(0, y0 + p1 + p2 / 2, 0), K.lighter(S.Base, 0.12), S.BaseMat, K.SOLID)
	end
	local floorY = y0 + p1 + p2

	-- pillars (posts) left and right, the lintel across, the roof over it
	local pw = math.clamp(0.15 * W, 1.1, 2.4)
	local px = W / 2 - 0.5 - pw / 2
	local roofH = (wood and 0.18 or 0.2) * H
	local lh = math.clamp(0.07 * H, 0.8, 1.6)
	local lintelY = H / 2 - roofH - lh / 2
	local pillarTop = lintelY - lh / 2
	local ph = pillarTop - floorY
	for _, sx in ipairs({ -1, 1 }) do
		local pcf = CF(sx * px, floorY + ph / 2, 0)
		if wood then
			K.cylY(model, "Post", pw, ph, pcf, S.Post, S.PostMat, K.SOLID)
			-- braces from the deck up to the post, in front of it and behind it (30 degrees off upright)
			local blen = math.min(ph * 0.45, 3.4)
			for _, sz in ipairs({ -1, 1 }) do
				K.part(model, "Brace", V3(0.45, blen, 0.45), CF(sx * px, floorY + blen * 0.433, sz * (pw / 2 + blen / 4)) * ANG(-sz * RAD(30), 0, 0),
					K.darker(S.Post, 0.85), MAT.Wood)
			end
		else
			K.part(model, "Pillar", V3(pw, ph, pw), pcf, S.Post, S.PostMat, K.SOLID)
			K.part(model, "PillarFoot", V3(pw + 0.4, 0.5, pw + 0.4), CF(sx * px, floorY + 0.25, 0), S.Beam, S.BeamMat)
		end
		-- Epic+: two metal bands round each pillar in the tier colour
		if o >= 4 then
			local c = t.Rainbow and K.RAINBOW[(sx + 3) % #K.RAINBOW + 1] or bandColor(K, L, S.Post)
			for _, f in ipairs({ 0.3, 0.72 }) do
				K.part(model, "PillarBand", V3(pw + 0.24, math.max(0.3, ph * 0.05), pw + 0.24), CF(sx * px, floorY + ph * f, 0), c, t.Rainbow and MAT.Neon or MAT.Metal, K.SMALL)
			end
		end
	end
	K.part(model, "Lintel", V3(W - 0.2, lh, pw + 0.6), CF(0, lintelY, 0), S.Beam, S.BeamMat, K.SOLID)
	local roofBase = lintelY + lh / 2
	if wood then
		-- a plank gable roof along X: two slabs meeting at the ridge
		local half = (pw + 0.6) / 2 + 1.2
		local slope = math.atan2(roofH - 0.3, half)
		local len = math.sqrt(half * half + (roofH - 0.3) ^ 2)
		for _, sz in ipairs({ -1, 1 }) do
			K.part(model, "Roof", V3(W - 0.2, 0.35, len), CF(0, roofBase + (roofH - 0.3) / 2, sz * half / 2) * ANG(sz * slope, 0, 0), S.Roof, S.RoofMat)
		end
		K.part(model, "Ridge", V3(W - 0.1, 0.4, 0.4), CF(0, roofBase + roofH - 0.3, 0), K.darker(S.Roof, 0.8), MAT.Wood)
	else
		K.part(model, "Eave", V3(W - 0.1, 0.35, W - 0.1), CF(0, roofBase + 0.175, 0), S.Beam, S.BeamMat)
		K.pyramid(model, "Roof", W - 0.6, roofH - 0.35, CF(0, roofBase + 0.35, 0), S.Roof, S.RoofMat)
		K.ball(model, "Finial", math.clamp(0.06 * W, 0.6, 1.1), CF(0, H / 2 - 0.1, 0), o >= 5 and (S.Glow or L.Accent) or K.lighter(S.Roof, 0.3), o >= 5 and MAT.Neon or MAT.Metal, K.SMALL)
	end

	-- the yoke under the lintel and the bell hanging from it
	local gap = 2 * (px - pw / 2)
	local bd = math.min(0.8 * gap, 0.42 * H)
	local yokeH = math.clamp(0.1 * bd, 0.35, 0.7)
	K.part(model, "Yoke", V3(math.min(bd * 0.7, gap - 0.4), yokeH, math.clamp(0.18 * bd, 0.6, 1.4)), CF(0, pillarTop - yokeH / 2, 0), K.darker(S.Beam, 0.8), wood and MAT.Wood or MAT.Metal)
	local yp = pillarTop - yokeH
	local pivot = Instance.new("Attachment")
	pivot.Name = "BellPivot"
	pivot.CFrame = CF(0, yp, 0)
	pivot.Parent = hb
	local bell = buildBell(K, model, L, S, yp, bd, color, o)

	-- Legendary+: a light under the bell; Mythic+: shards on the lintel's ends and sparkles; Divine+: a crown of crystals
	if t.Light then K.glowLight(hb, S.Glow or L.Accent, math.min(10 + W, 24)) end
	if o >= 6 then
		for _, sx in ipairs({ -1, 1 }) do
			for _, sz in ipairs({ -1, 1 }) do
				local s = math.clamp(0.05 * W, 0.45, 0.8)
				local c = t.Rainbow and K.RAINBOW[(sx + sz + 4) % #K.RAINBOW + 1] or L.Accent
				-- (in from the end by its turned half-width and its lean, so it stays inside the footprint)
				K.crystal(model, "Shard", s, s * 2.4, CF(sx * (W / 2 - 0.25 - s * 1.1), roofBase + s * 1.2, sz * ((pw + 0.6) / 2 - 0.1)) * ANG(sz * RAD(14), 0, -sx * RAD(14)), c, MAT.Neon, K.SMALL)
			end
		end
		K.sparkles(hb, L, 3 + o * 0.5, 0.5)
	end
	if t.Crystals > 0 then K.crystalRing(model, L, t.Crystals, W * 0.34, H / 2 + 1.2, 0.6) end
	model:SetAttribute("BellSwing", true)
	return bell
end

---------------------------------------------------------------- launch pad

local function chevron(K, parent, tipZ, len, w, y, h, color, mat, opts)
	local a = RAD(45)
	for _, s in ipairs({ -1, 1 }) do
		-- each bar runs back from the tip at 45 degrees (the arrow points -Z)
		local cx, cz = s * math.sin(a) * len / 2, tipZ + math.cos(a) * len / 2
		K.part(parent, "Arrow", V3(w, h, len), CF(cx, y, cz) * ANG(0, s * a, 0), color, mat, opts)
	end
end

local function buildLaunchPad(K, item, model)
	local fp = item.Footprint
	local hb = K.hitbox(model, fp)
	local L = K.look(item)
	local t = L.Tier
	local o = t.Order
	local S = PAD_STYLE[item.Style or ""] or PAD_STYLE.Metal
	local color = S.Plate or item.Color or Color3.fromRGB(80, 170, 235)
	local W, Hp = fp.X, fp.Y
	local y0, top = -Hp / 2, Hp / 2
	local glow = o >= 5
	local rainbow = t.Rainbow

	-- base slab and the corner blocks round the plate
	local baseH = math.min(0.4, Hp * 0.36)
	K.part(model, "Base", V3(W - 0.1, baseH, W - 0.1), CF(0, y0 + baseH / 2, 0), S.Base, S.BaseMat, K.SOLID)
	local inset = math.clamp(0.11 * W, 0.8, 1.6)
	local cb = inset + 0.35
	local cornerC = o >= 4 and (rainbow and K.RAINBOW[2] or bandColor(K, L, S.Base)) or S.Corner
	local cornerM = o >= 4 and (rainbow and MAT.Neon or MAT.Metal) or S.CornerMat
	local ch = top - 0.08 - (y0 + baseH)
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			local cx, cz = sx * (W / 2 - 0.05 - cb / 2), sz * (W / 2 - 0.05 - cb / 2)
			K.part(model, "Corner", V3(cb, ch, cb), CF(cx, y0 + baseH + ch / 2, cz), cornerC, cornerM, K.SOLID)
			if o >= 6 then -- Mythic+: a shard on each corner
				local s = math.clamp(0.06 * W, 0.4, 0.8)
				local c = rainbow and K.RAINBOW[(sx + sz + 4) % #K.RAINBOW + 1] or L.Accent
				K.crystal(model, "Shard", s, s * 2.6, CF(cx, top + s * 1.1, cz) * ANG(sz * RAD(12), 0, -sx * RAD(12)), c, MAT.Neon, K.SMALL)
			end
		end
	end
	-- Epic+: a metal band along the base's edge between the corners
	if o >= 4 then
		local bl = W - 0.1 - 2 * cb
		local c = rainbow and K.RAINBOW[4] or bandColor(K, L, S.Base)
		for _, b in ipairs({ { V3(bl, 0.16, 0.2), CF(0, y0 + baseH + 0.02, W / 2 - 0.15) }, { V3(bl, 0.16, 0.2), CF(0, y0 + baseH + 0.02, -(W / 2 - 0.15)) },
			{ V3(0.2, 0.16, bl), CF(W / 2 - 0.15, y0 + baseH + 0.02, 0) }, { V3(0.2, 0.16, bl), CF(-(W / 2 - 0.15), y0 + baseH + 0.02, 0) } }) do
			K.part(model, "Band", b[1], b[2], c, rainbow and MAT.Neon or MAT.Metal, K.SMALL)
		end
	end

	-- the spring: a coil block with bright stripes, under the plate
	local pwid = W - 2 * inset
	local plateH = math.min(0.3, Hp * 0.28)
	local plateTop = top - 0.1
	local coilBottom = y0 + baseH
	local coilH = plateTop - plateH - coilBottom
	K.part(model, "Coil", V3(pwid - 0.6, coilH, pwid - 0.6), CF(0, coilBottom + coilH / 2, 0), S.Coil, MAT.Metal, K.SOLID)
	for _, f in ipairs({ 0.33, 0.67 }) do
		K.part(model, "CoilStripe", V3(pwid - 0.4, math.max(0.06, coilH * 0.16), pwid - 0.4), CF(0, coilBottom + coilH * f, 0), S.Stripe, glow and MAT.Neon or MAT.Metal, K.SMALL)
	end

	-- the plate (the part that springs up), with the rim and the arrows on it
	local plate = Instance.new("Model")
	plate.Name = "Plate"
	K.part(plate, "PlateTop", V3(pwid, plateH, pwid), CF(0, plateTop - plateH / 2, 0), color, S.PlateMat, K.SOLID)
	local rw = math.clamp(0.05 * W, 0.3, 0.6)
	local rimC = rainbow and K.RAINBOW[5] or (glow and L.Accent or S.Rim)
	local rimM = (glow or rainbow) and MAT.Neon or MAT.SmoothPlastic
	local ry = plateTop + 0.05
	for _, b in ipairs({ { V3(pwid, 0.1, rw), CF(0, ry, pwid / 2 - rw / 2) }, { V3(pwid, 0.1, rw), CF(0, ry, -(pwid / 2 - rw / 2)) },
		{ V3(rw, 0.1, pwid - 2 * rw), CF(pwid / 2 - rw / 2, ry, 0) }, { V3(rw, 0.1, pwid - 2 * rw), CF(-(pwid / 2 - rw / 2), ry, 0) } }) do
		K.part(plate, "Rim", b[1], b[2], rimC, rimM, K.SMALL)
	end
	-- lava cracks on a magma plate: along the sides, clear of the arrows, never past the rim
	if S.Cracks then
		local inner = pwid / 2 - rw - 0.1
		for _, c in ipairs({ { -0.36, -0.2, 12, 0.45 }, { 0.35, 0.12, -16, 0.5 }, { -0.35, 0.26, 48, 0.2 } }) do
			local cx, cz, a = pwid * c[1], pwid * c[2], RAD(c[3])
			local sa, ca = math.abs(math.sin(a)), math.abs(math.cos(a))
			local len = pwid * c[4]
			len = math.min(len, 2 * (inner - math.abs(cx) - 0.11 * ca) / sa, 2 * (inner - math.abs(cz) - 0.11 * sa) / ca)
			if len > 0.4 then
				K.part(plate, "Crack", V3(0.22, 0.06, len), CF(cx, ry - 0.02, cz) * ANG(0, a, 0), L.Accent, MAT.Neon, K.SMALL)
			end
		end
	end
	-- arrows: chevrons pointing -Z (the way it throws), two (three from Legendary)
	local n = glow and 3 or 2
	local len = pwid * 0.3
	local aw = math.clamp(0.07 * W, 0.45, 0.95)
	local arrowC = rainbow and Color3.fromRGB(255, 255, 255) or S.Arrow
	local arrowM = (glow or rainbow) and MAT.Neon or MAT.SmoothPlastic
	local span = pwid * 0.62
	for i = 1, n do
		local tipZ = -span / 2 + (i - 1) * (n > 1 and (span - len * 0.7) / (n - 1) or 0)
		chevron(K, plate, tipZ, len, aw, ry, 0.1, arrowC, arrowM, K.SMALL)
	end
	plate.Parent = model

	if t.Light then K.glowLight(hb, L.Accent, math.min(8 + W, 22)) end
	if t.Particles then K.sparkles(hb, L, 3 + o * 0.5, 0.45) end
	if t.Crystals > 0 then K.crystalRing(model, L, t.Crystals, W * 0.4, top + 1.6, 0.5) end
	model:SetAttribute("PadPlate", true)
	return plate
end

function GadgetModels.Build(item, model, K)
	if item.Kind == "Bell" then
		buildWarBell(K, item, model)
	elseif item.Kind == "LaunchPad" then
		buildLaunchPad(K, item, model)
	end
end

return GadgetModels
