-- TrapModels: the models of the structures that hurt monsters by doing something you can see (Data.Traps; user
-- request 2026-12-16, "i just need u to come up with more creative ideas thatn just blocks of buildings"). Built by
-- ItemModels.Build with the helpers it hands over as K (this module can't require ItemModels). Shapes and sizes come
-- from Util.TrapRules (item.Axe / item.Fence / item.Brazier); everything stays inside item.Footprint, the hitbox.
--   Pendulum Axe Arch (Kind "AxeArch"): two legs (the only parts that block monsters, item.Solids) under a lintel;
--     each blade hangs from an axle under the lintel. A blade is an invisible anchored part "BladeRoot<n>" on its
--     pivot with the haft and the crescent head welded to it (WeldConstraint, unanchored, Massless):
--     StructureFxController swings it by moving only the root. Built swung part way, so a still picture reads as a
--     swinging axe. A Trail on the head ("SwingTrail") draws the swoosh.
--   Lightning Fence (Kind "ShockFence"): two pylons (the solids) with glowing orbs on top and insulators facing each
--     other, one thin glowing wire per arc, and attachments "ArcA_<i>" / "ArcB_<i>" on the hitbox at the insulator
--     tips (X axis up) for the crackling Beams the client draws round the wires.
--   Flame Brazier (Kind "Brazier"): a round stand (item.Round: a disc to monsters) with a bowl of coals and a low-poly
--     flame; attachment "FlameAt" with the "Flame" and "Embers" emitters, a "BurstFx" emitter (Rate 0: the client
--     emits it on each burst) and the "FireLight".
-- Rarity, as on the other structures: Epic+ metal bands in the tier colour, Legendary+ glowing edges and a light,
-- Mythic+ shards and sparkles, Divine+ floating crystals, Infinite rainbow.
--   TrapModels.ArcColor(item), TrapModels.FlameColors(item) -> core, outer, TrapModels.SparkColor(item): the colours
--   the client draws a trap's effects in.

local TrapModels = {}
TrapModels.Kinds = { AxeArch = true, ShockFence = true, Brazier = true }

local MAT = Enum.Material
local SP = MAT.SmoothPlastic
local V3, CF, ANG, RAD = Vector3.new, CFrame.new, CFrame.Angles, math.rad
local TAU = 2 * math.pi
local SOLID = { solid = true }
local SMALL = { shadow = false }

local WHITE = Color3.new(1, 1, 1)
local STEEL = Color3.fromRGB(206, 214, 226)    -- a blade's edge
local CERAMIC = Color3.fromRGB(238, 230, 214)  -- insulators
local COPPER = Color3.fromRGB(214, 126, 70)
local COAL = Color3.fromRGB(44, 34, 32)
local RAINBOW = {
	Color3.fromRGB(255, 90, 90), Color3.fromRGB(255, 200, 70), Color3.fromRGB(110, 255, 130),
	Color3.fromRGB(80, 200, 255), Color3.fromRGB(190, 100, 255),
}
TrapModels.RAINBOW = RAINBOW

-- the arcs of a fence by its style
local ARC = {
	Wood = Color3.fromRGB(150, 228, 255), Metal = Color3.fromRGB(110, 186, 255), Ice = Color3.fromRGB(120, 255, 214),
	Sky = Color3.fromRGB(200, 210, 255), Crystal = Color3.fromRGB(206, 130, 255),
}
-- a brazier's fire by its style: { core, outer }
local FLAME = {
	Metal = { Color3.fromRGB(255, 226, 120), Color3.fromRGB(255, 118, 34) },
	Stone = { Color3.fromRGB(255, 238, 160), Color3.fromRGB(255, 170, 46) },
	Magma = { Color3.fromRGB(255, 196, 96), Color3.fromRGB(236, 56, 28) },
	Marble = { Color3.fromRGB(255, 250, 214), Color3.fromRGB(255, 186, 64) },
	Crystal = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(196, 120, 255) },
}

function TrapModels.ArcColor(item)
	return ARC[item and item.Style or ""] or ARC.Metal
end

function TrapModels.FlameColors(item)
	local f = FLAME[item and item.Style or ""] or FLAME.Metal
	return f[1], f[2]
end

-- sparks where an axe bites: hot metal, embers for magma, the edge's glow for the glowing ones
function TrapModels.SparkColor(item)
	local st = item and item.Style or ""
	if st == "Magma" then return Color3.fromRGB(255, 150, 60) end
	if st == "Marble" then return Color3.fromRGB(214, 240, 255) end
	if st == "Crystal" then return Color3.fromRGB(255, 236, 255) end
	return Color3.fromRGB(255, 236, 180)
end

local function weld(root, p)
	p.Anchored = false
	p.Massless = true
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = root, p
	w.Parent = p
end

local function rainbowAt(i) return RAINBOW[(i - 1) % #RAINBOW + 1] end

-- a band colour that shows on its part: the tier colour, gold where the two would blend (as on the spiked rings)
local function bandOn(K, L, under)
	local c = L.Tier.Color
	if math.abs(K.lum(c) - K.lum(under)) < 0.12 then c = K.C.GOLD end
	return c
end

---------------------------------------------------------------- Pendulum Axe Arch

-- legs, lintel and blade colours and materials by style
local function archLook(K, L, o)
	local C = K.C
	local k = {
		Leg = L.Main, LegMat = L.MainMat, Frame = L.Frame, FrameMat = L.FrameMat, Base = L.Frame, BaseMat = L.Base,
		Lintel = L.Main, LintelMat = L.MainMat, Band = C.IRON, BandMat = MAT.Metal,
		Haft = C.IRON, HaftMat = MAT.Metal, Head = Color3.fromRGB(92, 96, 108), HeadMat = MAT.Metal,
		Edge = STEEL, EdgeMat = MAT.Metal, Hang = C.IRON,
	}
	local st = L.Style
	if st == "Wood" then -- a woodcutter's axe on a timber frame
		k.Haft, k.HaftMat = Color3.fromRGB(112, 76, 44), MAT.Wood
		k.Head = Color3.fromRGB(86, 90, 100)
	elseif st == "Stone" then -- an iron blade in a stone gate
		k.Band = Color3.fromRGB(74, 76, 86)
	elseif st == "Magma" then -- an obsidian cleaver with a molten edge in a basalt gate
		k.Head, k.HeadMat = Color3.fromRGB(40, 32, 36), MAT.Basalt
		k.Haft, k.HaftMat = Color3.fromRGB(56, 46, 50), MAT.Slate
	elseif st == "Marble" then -- silver crescent moons on gold hafts
		k.Haft = C.GOLD
		k.Head = C.SILVER
		k.Hang = C.GOLD
	elseif st == "Crystal" then -- pale crystal on a dark haft
		k.Haft, k.HaftMat = K.darker(L.Item, 0.32), SP
		k.Head, k.HeadMat = K.lighter(L.Item, 0.25), SP
		k.Frame = K.darker(L.Item, 0.55)
	end
	if o >= 4 then k.Band, k.BandMat = bandOn(K, L, k.Leg), MAT.Metal end
	if o >= 5 then k.Edge, k.EdgeMat = L.Accent, MAT.Neon end -- Legendary+: a glowing edge
	return k
end

-- the blade's thickness and the haft's (both grow with the arm)
function TrapModels.BladeSizes(A)
	return math.clamp(0.06 * A.Arm, 0.45, 0.9), math.clamp(0.05 * A.Arm + 0.2, 0.55, 1.15)
end

-- One blade: everything in the frame of its root (the pivot), hanging straight down at angle 0.
local function buildBlade(K, model, L, k, A, b, bz, y0)
	local t, o = L.Tier, L.Tier.Order
	local R, hh, ch = A.Arm, A.HeadH, A.Chord
	local th, ht = TrapModels.BladeSizes(A)
	local a0 = A.Theta * 0.6 * (b == 1 and 1 or -1) -- the pose it is built in
	local rootCF = CF(0, y0 + A.Pivot, bz) * ANG(0, 0, a0)
	local root = K.part(model, "BladeRoot" .. b, V3(0.4, 0.4, 0.4), rootCF, WHITE, SP, { transp = 1, shadow = false })
	local parts = {}
	local function add(p) table.insert(parts, p) return p end
	local ye = -R               -- the edge's lowest point
	local yt = -R + hh          -- the head's top
	local haftLen = R - hh * 0.8 + 0.05 -- its top stays under the lintel all through the swing
	add(K.part(model, "Haft", V3(ht, haftLen, ht), rootCF * CF(0, 0.05 - haftLen / 2, 0), k.Haft, k.HaftMat))
	if o >= 4 then -- Epic+: two bands round the haft
		for j = 1, 2 do
			local c = t.Rainbow and rainbowAt(j + b) or k.Band
			add(K.part(model, "HaftBand", V3(ht + 0.16, 0.28, ht + 0.16), rootCF * CF(0, -haftLen * (j == 1 and 0.3 or 0.62), 0),
				c, t.Rainbow and MAT.Neon or k.BandMat, SMALL))
		end
	end
	add(K.part(model, "Eye", V3(ht * 1.9, hh * 0.34, th * 1.3), rootCF * CF(0, yt - hh * 0.05, 0), k.Hang, MAT.Metal))
	-- the crescent: a middle plate and two wings rising to the tips, each with a thinner edge strip under it
	local cw = ch * 0.44
	local eh = math.clamp(hh * 0.17, 0.35, 0.75)
	local ph = hh * 0.86 - eh
	local plate = add(K.part(model, "Head", V3(cw, ph, th), rootCF * CF(0, ye + eh + ph / 2, 0), k.Head, k.HeadMat))
	local function edgeColor(i) return t.Rainbow and rainbowAt(i) or k.Edge end
	local edgeMat = t.Rainbow and MAT.Neon or k.EdgeMat
	local edge = add(K.part(model, "Edge", V3(cw + 0.04, eh, th * 0.7), rootCF * CF(0, ye + eh / 2 - 0.03, 0), edgeColor(3), edgeMat, SMALL))
	local ang = RAD(26)
	local half = (ch - cw) / 2
	local sl = half / math.cos(ang)
	local rise = half * math.tan(ang)
	local wh = hh * 0.62
	for i, s in ipairs({ -1, 1 }) do
		local mid = rootCF * CF(s * (cw / 2 + half / 2), ye + rise / 2, 0) * ANG(0, 0, s * ang)
		add(K.part(model, "Head", V3(sl + 0.06, wh - eh, th * 0.92), mid * CF(0, eh + (wh - eh) / 2, 0), k.Head, k.HeadMat))
		add(K.part(model, "Edge", V3(sl + 0.04, eh, th * 0.7), mid * CF(0, eh / 2 - 0.03, 0), edgeColor(i * 2), edgeMat, SMALL))
	end
	if o >= 6 then -- Mythic+: a glowing gem set in the head
		add(K.point(model, "Gem", math.min(hh * 0.3, cw * 0.5), th * 1.12, rootCF * CF(0, ye + eh + ph * 0.5, 0),
			t.Rainbow and RAINBOW[4] or L.Accent, MAT.Neon, SMALL))
	end
	-- the swoosh while it swings (clients only: the blade never moves on the server)
	local a1 = Instance.new("Attachment")
	a1.Name = "TrailLow"
	a1.CFrame = CF(0, -eh / 2, 0)
	a1.Parent = edge
	local a2 = Instance.new("Attachment")
	a2.Name = "TrailHigh"
	a2.CFrame = CF(0, ph * 0.45, 0)
	a2.Parent = plate
	local tr = Instance.new("Trail")
	tr.Name = "SwingTrail"
	tr.Attachment0, tr.Attachment1 = a1, a2
	tr.Lifetime = 0.18
	tr.MinLength = 0.05
	tr.FaceCamera = false
	tr.LightEmission = 0.6
	tr.Color = t.Rainbow and K.rainbowSeq() or ColorSequence.new(o >= 5 and L.Accent or WHITE)
	tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
	tr.Parent = plate
	for _, p in ipairs(parts) do weld(root, p) end
	return root
end

local function buildAxe(item, model, K)
	local C = K.C
	local fp, A = item.Footprint, item.Axe
	K.hitbox(model, fp)
	local hb = model.PrimaryPart
	local L = K.look(item)
	local t = L.Tier
	local o = t.Order
	local k = archLook(K, L, o)
	local W, Lw, D = A.Opening, A.Leg, A.Depth
	local y0 = -fp.Y / 2
	local legX = W / 2 + Lw / 2
	local pl = math.clamp(0.12 * A.Clear, 0.8, 1.5)  -- plinth
	local cap = math.clamp(0.09 * A.Clear, 0.7, 1.2) -- capital
	local inset = math.clamp(0.12 * Lw, 0.25, 0.45)
	local shaftH = A.Clear - pl - cap

	-- legs: plinth, an inset shaft and a capital (the solids monsters bump into)
	for i, s in ipairs({ -1, 1 }) do
		local x = s * legX
		K.part(model, "Plinth", V3(Lw, pl, D), CF(x, y0 + pl / 2, 0), k.Base, k.BaseMat, SOLID)
		K.part(model, "Leg", V3(Lw - 2 * inset, shaftH + 0.1, D - 2 * inset), CF(x, y0 + pl + shaftH / 2, 0), k.Leg, k.LegMat, SOLID)
		K.part(model, "Capital", V3(Lw, cap, D), CF(x, y0 + A.Clear - cap / 2, 0), k.Frame, k.FrameMat, SOLID)
		for j = 1, 2 do -- straps round the shaft: iron, the tier colour from Epic
			local c = t.Rainbow and rainbowAt(i * 2 + j) or k.Band
			K.part(model, "Band", V3(Lw - 2 * inset + 0.3, 0.55, D - 2 * inset + 0.3), CF(x, y0 + pl + shaftH * (j == 1 and 0.3 or 0.68), 0), c,
				t.Rainbow and MAT.Neon or k.BandMat, SMALL)
		end
		if t.Glow then -- Epic+: glowing seams up the leg's front and back
			for _, z in ipairs({ -1, 1 }) do
				K.part(model, "Seam", V3(math.max(0.18, Lw * 0.08), shaftH * 0.8, 0.1),
					CF(x, y0 + pl + shaftH / 2, z * (D / 2 - inset + 0.04)), L.Accent, MAT.Neon, SMALL)
			end
		end
	end

	-- lintel: a beam set back a little under a capping slab, and a keystone in the middle
	local ly = y0 + A.Clear
	local capT = math.max(0.3, A.Lintel * 0.22)
	K.part(model, "Lintel", V3(fp.X, A.Lintel - capT + 0.02, D - 0.24), CF(0, ly + (A.Lintel - capT) / 2, 0), k.Lintel, k.LintelMat, SOLID)
	K.part(model, "LintelCap", V3(fp.X, capT, D), CF(0, ly + A.Lintel - capT / 2, 0), L.Trim, L.TrimMat, SOLID)
	local top = ly + A.Lintel
	local ksW = math.clamp(W * 0.12, 1.4, 2.6)
	K.part(model, "Keystone", V3(ksW, A.Lintel + 0.45, D - 0.08), CF(0, ly + (A.Lintel + 0.45) / 2, 0), k.Frame, k.FrameMat, SMALL)

	-- braces in the opening's top corners (clear of the swing: the harness checks it)
	local bl = math.clamp(0.2 * W, 2.4, 4.5)
	for _, s in ipairs({ -1, 1 }) do
		local p0 = V3(s * W / 2, ly - bl, 0)
		local p1 = V3(s * (W / 2 - bl), ly, 0)
		local len = (p1 - p0).Magnitude + 0.5
		K.part(model, "Brace", V3(0.55, len, math.min(D * 0.55, 2.4)), CF((p0 + p1) / 2) * ANG(0, 0, s * RAD(45)), k.Frame, k.FrameMat, SMALL)
	end

	-- the crest over each leg: end caps; finials in the accent colour from Epic
	local crown = fp.Y / 2 - top
	for i, s in ipairs({ -1, 1 }) do
		local x = s * legX
		if o >= 4 then
			local fh = math.min(crown - 0.05, 1.2 + 0.25 * (o - 4))
			K.part(model, "FinialBase", V3(Lw * 0.8, 0.35, math.min(D * 0.8, Lw * 0.8)), CF(x, top + 0.175, 0), k.Frame, k.FrameMat, SMALL)
			K.pyramid(model, "Finial", Lw * 0.6, fh - 0.35, CF(x, top + 0.35, 0), t.Rainbow and rainbowAt(i) or L.Accent,
				(t.Glow or t.Rainbow) and MAT.Neon or L.AccentMat, SMALL)
		else
			K.part(model, "EndCap", V3(Lw * 0.9, 0.45, D * 0.9), CF(x, top + 0.225, 0), k.Frame, k.FrameMat, SMALL)
		end
	end
	if o >= 4 then -- a glowing diamond on the keystone
		K.point(model, "Crest", 0.9, D * 0.5, CF(0, top + 0.62, 0), t.Rainbow and RAINBOW[2] or L.Accent, MAT.Neon, SMALL)
	end
	if o >= 6 then -- Mythic+: shards along the lintel
		for _, s in ipairs({ -1, 1 }) do
			K.crystal(model, "Shard", 0.4, 0.9, CF(s * W * 0.25, top + 0.45, 0) * ANG(0, 0, s * RAD(12)), t.Rainbow and rainbowAt(3 + s) or L.Accent, MAT.Neon, SMALL)
		end
	end

	-- blades: each hangs from an axle between two hangers under the lintel
	local th = TrapModels.BladeSizes(A)
	for b, bz in ipairs(A.Blades) do
		local py = y0 + A.Pivot
		K.cylZ(model, "Axle", 0.62, th + 0.9, CF(0, py, bz), k.Hang, MAT.Metal, SMALL)
		for _, s in ipairs({ -1, 1 }) do
			K.part(model, "Hanger", V3(0.9, (ly - py) + 0.55, 0.22), CF(0, (ly + py) / 2 - 0.2 + 0.05, bz + s * (th / 2 + 0.3)), k.Hang, MAT.Metal, SMALL)
		end
		buildBlade(K, model, L, k, A, b, bz, y0)
	end

	if t.Light then K.glowLight(hb, L.Accent, math.min(W / 2 + 6, 18)) end
	if t.Particles then K.sparkles(hb, L, 3 + o * 0.5, 0.45) end
	if t.Crystals > 0 then K.crystalRing(model, L, t.Crystals, math.min(D / 2 - 0.5, W * 0.18), top + 2.2, 0.5) end
end

---------------------------------------------------------------- Lightning Fence

-- pylon colours and materials by style
local function fenceLook(K, L, o)
	local k = { Base = L.Frame, BaseMat = L.Base, Shaft = L.Main, ShaftMat = L.MainMat, Cap = L.Trim, CapMat = L.TrimMat }
	local st = L.Style
	if st == "Wood" then -- wooden poles with copper coils
		k.Base, k.BaseMat = Color3.fromRGB(120, 118, 112), MAT.Slate
		k.Shaft, k.ShaftMat = Color3.fromRGB(128, 88, 54), MAT.Wood
		k.Cap, k.CapMat = COPPER, MAT.Metal
	elseif st == "Metal" then -- steel lattice towers
		k.Shaft, k.ShaftMat = Color3.fromRGB(104, 112, 130), MAT.Metal
		k.Base, k.BaseMat = Color3.fromRGB(70, 74, 86), MAT.DiamondPlate
	elseif st == "Crystal" then -- dark pylons, the glow does the talking
		k.Base = K.darker(L.Item, 0.3)
		k.Shaft = K.darker(L.Item, 0.55)
	end
	if o >= 4 then k.Band, k.BandMat = bandOn(K, L, k.Shaft), MAT.Metal end
	return k
end

local function buildFence(item, model, K)
	local fp, F = item.Footprint, item.Fence
	K.hitbox(model, fp)
	local hb = model.PrimaryPart
	local L = K.look(item)
	local t = L.Tier
	local o = t.Order
	local k = fenceLook(K, L, o)
	local P, H = F.Pylon, F.Height
	local y0 = -fp.Y / 2
	local px = (F.Length - P) / 2
	local arc = TrapModels.ArcColor(item)
	local bh = math.clamp(0.1 * H, 1, 1.6)
	local orbD = math.clamp(P * 0.6, 1.3, 2.2)
	local orbY = y0 + H - orbD / 2 + 0.2 -- its top stays inside the footprint
	local capH = 0.55
	local capTop = orbY - orbD * 0.3
	local shaftTop = capTop - capH
	local sw = P * 0.66
	local ins = math.clamp(0.28 * P, 0.7, 1.1) -- how far the insulators reach into the gap

	for i, s in ipairs({ -1, 1 }) do
		local cx = s * px
		K.part(model, "PylonBase", V3(P, bh, P), CF(cx, y0 + bh / 2, 0), k.Base, k.BaseMat, SOLID)
		K.part(model, "PylonStep", V3(P * 0.84, 0.4, P * 0.84), CF(cx, y0 + bh + 0.2, 0), K.darker(k.Base, 0.9), k.BaseMat, SOLID)
		K.part(model, "Pylon", V3(sw, shaftTop - (y0 + bh) + 0.05, sw), CF(cx, (shaftTop + y0 + bh) / 2, 0), k.Shaft, k.ShaftMat, SOLID)
		K.part(model, "PylonCap", V3(P * 0.92, capH, P * 0.92), CF(cx, shaftTop + capH / 2, 0), k.Cap, k.CapMat, SOLID)
		-- the orb on top, in four prongs
		K.ball(model, "Orb", orbD, CF(cx, orbY, 0), t.Rainbow and rainbowAt(i) or arc, MAT.Neon)
		for j = 0, 3 do
			local a = j * TAU / 4 + RAD(45)
			K.part(model, "Prong", V3(0.22, orbD * 0.55, 0.22), CF(cx + math.cos(a) * orbD * 0.42, capTop + orbD * 0.18, math.sin(a) * orbD * 0.42)
				* ANG(math.sin(a) * RAD(-18), 0, math.cos(a) * RAD(18)), k.Cap, k.CapMat, SMALL)
		end
		if L.Style == "Wood" then -- copper coils wound round the top of the pole
			for j = 1, 4 do
				K.cylY(model, "Coil", P * 0.82, 0.16, CF(cx, shaftTop - 0.45 - (j - 1) * 0.42, 0), COPPER, MAT.Metal, SMALL)
			end
		end
		if o >= 4 then -- Epic+: bands in the tier colour, glowing strips up the front and back
			for j = 1, 2 do
				K.part(model, "Band", V3(sw + 0.24, 0.5, sw + 0.24), CF(cx, y0 + bh + (shaftTop - y0 - bh) * (j == 1 and 0.3 or 0.62), 0),
					t.Rainbow and rainbowAt(i + j) or k.Band, t.Rainbow and MAT.Neon or k.BandMat, SMALL)
			end
			for _, z in ipairs({ -1, 1 }) do
				K.part(model, "Seam", V3(0.2, (shaftTop - y0 - bh) * 0.8, 0.1), CF(cx, (shaftTop + y0 + bh) / 2, z * (sw / 2 + 0.04)), L.Accent, MAT.Neon, SMALL)
			end
		end
		if o >= 6 then -- Mythic+: glowing shards round the foot
			for j = 0, 3 do
				local a = j * TAU / 4 + RAD(45)
				local r = sw / 2 + 0.32
				K.crystal(model, "Shard", 0.34, 0.9, CF(cx + math.cos(a) * r, y0 + bh + 0.6, math.sin(a) * r) * ANG(0, a, 0),
					t.Rainbow and rainbowAt(j + 1) or L.Accent, MAT.Neon, SMALL)
			end
		end
		if t.Crystals > 0 then -- Divine+: crystals floating round the orb
			local n = math.max(2, math.floor(t.Crystals * 0.75 + 0.5))
			local w = 0.42
			local r = math.max(0.3, P / 2 - w * 0.75 - 0.05)
			for j = 1, n do
				local a = j / n * TAU + 0.6
				K.crystal(model, "TierCrystal", w, w * 2, CF(cx + math.cos(a) * r, orbY + orbD / 2 + 0.75 + (j % 2) * 0.35, math.sin(a) * r)
					* ANG(0, a, RAD(10)), t.Rainbow and rainbowAt(j) or L.Accent, MAT.Neon, SMALL)
			end
		end
		if t.Particles then
			local orb = model:FindFirstChild("Orb") -- the first one is enough
			if orb and i == 1 then K.sparkles(orb, L, 2 + o * 0.4, 0.4) end
		end
		-- insulators: a rod with two ceramic discs and a glowing terminal at each wire's height
		local xFace = s * (F.Length / 2 - P + (P - sw) / 2)
		local xTip = s * (F.Length / 2 - P - ins)
		for w, h in ipairs(F.Wires) do
			local y = y0 + h
			K.cylX(model, "Insulator", 0.3, math.abs(xFace - xTip) + 0.1, CF((xFace + xTip) / 2, y, 0), CERAMIC, SP, SMALL)
			for d = 1, 2 do
				K.cylX(model, "InsulatorDisc", 0.86 - 0.14 * d, 0.22, CF(xFace + (xTip - xFace) * (0.28 + 0.34 * (d - 1)), y, 0), CERAMIC, SP, SMALL)
			end
			K.ball(model, "Terminal", 0.46, CF(xTip, y, 0), arc, MAT.Neon, SMALL)
			local att = Instance.new("Attachment")
			att.Name = (s < 0 and "ArcA_" or "ArcB_") .. w
			att.CFrame = CFrame.fromMatrix(V3(xTip, y, 0), Vector3.yAxis, Vector3.zAxis) -- X axis up: the arcs bend up and down
			att.Parent = hb
		end
	end
	-- the wires: thin glowing lines the arcs crackle round
	local span = F.Length - 2 * P - 2 * ins
	for w, h in ipairs(F.Wires) do
		K.part(model, "Wire", V3(span, 0.14, 0.14), CF(0, y0 + h, 0), t.Rainbow and rainbowAt(w) or arc, MAT.Neon, { shadow = false, transp = 0.2 })
	end
	local light = Instance.new("PointLight")
	light.Name = "ArcLight"
	light.Color = arc
	light.Range = math.clamp(F.Length * 0.5, 10, 20)
	light.Brightness = o >= 5 and 1.6 or 1.1
	light.Shadows = false
	light.Parent = hb
end

---------------------------------------------------------------- Flame Brazier

local function brazierLook(K, L, o)
	local C = K.C
	local k = { Base = L.Frame, BaseMat = L.Base, Stand = L.Main, StandMat = L.MainMat, Bowl = L.Main, BowlMat = L.MainMat,
		Rim = L.Trim, RimMat = L.TrimMat }
	local st = L.Style
	if st == "Metal" then -- an iron fire bowl on a tripod
		k.Stand, k.StandMat = C.IRON, MAT.Metal
		k.Bowl, k.BowlMat = Color3.fromRGB(78, 80, 92), MAT.Metal
		k.Base, k.BaseMat = Color3.fromRGB(118, 114, 108), MAT.Slate
		k.Rim, k.RimMat = Color3.fromRGB(56, 58, 68), MAT.Metal
	elseif st == "Magma" then
		k.Bowl, k.BowlMat = Color3.fromRGB(46, 38, 42), MAT.Basalt
	elseif st == "Marble" then -- a gold bowl on a marble column
		k.Bowl, k.BowlMat = C.GOLD, MAT.Metal
	elseif st == "Crystal" then
		k.Base = K.darker(L.Item, 0.3)
		k.Stand = K.darker(L.Item, 0.5)
		k.Bowl = K.darker(L.Item, 0.4)
	end
	if o >= 4 then k.Band, k.BandMat = bandOn(K, L, k.Stand), MAT.Metal end
	return k
end

-- a straight leg between two points (local), d thick
local function legBetween(K, model, name, a, b, d, color, mat)
	local mid = (a + b) / 2
	local dir = b - a
	local up = dir.Unit
	local side = up:Cross(Vector3.zAxis)
	if side.Magnitude < 0.1 then side = up:Cross(Vector3.xAxis) end
	side = side.Unit
	local back = side:Cross(up)
	return K.part(model, name, V3(d, dir.Magnitude, d), CFrame.fromMatrix(mid, side, up, back), color, mat, SOLID)
end

local function buildBrazier(item, model, K)
	local C = K.C
	local fp, B = item.Footprint, item.Brazier
	K.hitbox(model, fp)
	local hb = model.PrimaryPart
	local L = K.look(item)
	local t = L.Tier
	local o = t.Order
	local k = brazierLook(K, L, o)
	local core, outer = TrapModels.FlameColors(item)
	local S = B.Stand
	local y0 = -fp.Y / 2
	local rim = y0 + B.Height
	local ph = math.clamp(0.13 * B.Height, 0.6, 1.0)
	-- a stepped round plinth
	K.cylY(model, "Plinth", S, ph, CF(0, y0 + ph / 2, 0), k.Base, k.BaseMat, SOLID)
	K.cylY(model, "PlinthStep", S * 0.78, ph * 0.55, CF(0, y0 + ph * 1.27, 0), K.darker(k.Base, 0.92), k.BaseMat, SOLID)
	local foot = y0 + ph * 1.55
	local bowlH = math.clamp(0.22 * B.Height, 1, 1.8)
	local bowlBottom = rim - bowlH
	if L.Style == "Metal" then
		-- three iron legs splaying out, held by a ring halfway up
		for i = 1, 3 do
			local a = (i - 1) * TAU / 3 + RAD(30)
			legBetween(K, model, "TripodLeg", V3(math.cos(a) * S * 0.34, foot - 0.1, math.sin(a) * S * 0.34),
				V3(math.cos(a) * S * 0.16, bowlBottom + 0.25, math.sin(a) * S * 0.16), 0.36, k.Stand, k.StandMat)
		end
		K.cylY(model, "Collar", S * 0.5, 0.26, CF(0, (foot + bowlBottom) / 2 - 0.2, 0), k.Rim, k.RimMat, SMALL)
	else
		-- a column with a capital, banded from Epic, glowing cracks or strips from Epic
		local cd = S * 0.4
		local colH = bowlBottom - foot + 0.1
		K.cylY(model, "Column", cd, colH, CF(0, foot + colH / 2 - 0.05, 0), k.Stand, k.StandMat, SOLID)
		K.cylY(model, "ColumnCap", cd * 1.3, 0.35, CF(0, bowlBottom - 0.05, 0), k.Rim, k.RimMat, SMALL)
		if k.Band then
			for j = 1, 2 do
				K.cylY(model, "Band", cd + 0.16, 0.26, CF(0, foot + colH * (j == 1 and 0.28 or 0.64), 0),
					t.Rainbow and rainbowAt(j) or k.Band, t.Rainbow and MAT.Neon or k.BandMat, SMALL)
			end
		end
		if t.Glow then
			for j = 0, 3 do
				local a = j * TAU / 4
				K.part(model, "Seam", V3(0.12, colH * 0.7, 0.18), CF(math.cos(a) * cd / 2, foot + colH * 0.46, math.sin(a) * cd / 2) * ANG(0, -a, 0),
					t.Rainbow and rainbowAt(j + 1) or L.Accent, MAT.Neon, SMALL)
			end
		end
	end
	-- the bowl: a foot, the wide bowl, the rim and the coals glowing on top
	K.cylY(model, "BowlFoot", S * 0.5, bowlH * 0.45, CF(0, bowlBottom + bowlH * 0.225, 0), k.Bowl, k.BowlMat, SOLID)
	K.cylY(model, "Bowl", S * 0.88, bowlH * 0.6, CF(0, rim - 0.16 - bowlH * 0.3, 0), k.Bowl, k.BowlMat, SOLID)
	K.cylY(model, "Rim", S, 0.32, CF(0, rim - 0.16, 0), k.Rim, k.RimMat, SOLID)
	if t.Glow then K.cylY(model, "RimGlow", S * 0.9, 0.12, CF(0, rim - 0.4, 0), t.Rainbow and RAINBOW[2] or L.Accent, MAT.Neon, SMALL) end
	K.cylY(model, "Coals", S * 0.8, 0.14, CF(0, rim + 0.06, 0), outer, MAT.Neon, SMALL)
	for i = 1, 4 do
		local a = i * TAU / 4 + 0.5
		K.part(model, "Coal", V3(0.55, 0.42, 0.5) * math.clamp(S / 5, 0.8, 1.4), CF(math.cos(a) * S * 0.27, rim + 0.16, math.sin(a) * S * 0.27)
			* ANG(RAD(20 * i), a, RAD(15)), COAL, MAT.Slate, SMALL)
	end
	-- a low-poly flame: a round glowing bulb in the coals, a tall core and three lower tongues leaning out
	local fl = B.Flame
	K.ball(model, "FlameBulb", S * 0.42, CF(0, rim + 0.25, 0), t.Rainbow and RAINBOW[2] or outer, MAT.Neon, SMALL)
	K.pyramid(model, "FlameCore", S * 0.34, fl - 0.12, CF(0, rim + 0.1, 0) * ANG(0, RAD(20), 0), t.Rainbow and WHITE or core, MAT.Neon, SMALL)
	for i = 1, 3 do
		local a = i * TAU / 3 + 0.7
		local r = S * 0.18
		K.pyramid(model, "Flame", S * 0.24, fl * (0.5 + 0.1 * i), CF(math.cos(a) * r, rim + 0.08, math.sin(a) * r) * ANG(0, a, 0)
			* CFrame.fromAxisAngle(V3(-math.sin(a), 0, math.cos(a)), -RAD(10)), t.Rainbow and rainbowAt(i * 2) or outer, MAT.Neon, SMALL)
	end
	if L.Style == "Marble" then -- wings of gold flame either side of the bowl
		for _, s in ipairs({ -1, 1 }) do
			local w = Instance.new("WedgePart")
			w.Name = "Wing"
			w.Size = V3(0.3, math.min(fl * 0.9, 2.2), S * 0.32)
			w.CFrame = CF(s * (S * 0.34 - 0.05), rim + w.Size.Y / 2 - 0.1, 0) * ANG(0, s > 0 and 0 or math.pi, 0) * ANG(0, RAD(90), 0)
			w.Color, w.Material = outer, MAT.Neon
			w.Anchored, w.CanCollide, w.CanQuery, w.CanTouch, w.CastShadow = true, false, false, false, false
			w.Parent = model
		end
	end
	if o >= 6 then -- Mythic+: three glowing shards rising out of the coals, leaning out
		for i = 1, 3 do
			local a = (i - 1) * TAU / 3 + 0.5
			local h = math.clamp(S * 0.22, 1.1, 1.6)
			K.crystal(model, "Shard", 0.42, h, CF(math.cos(a) * S * 0.36, rim + h / 2 - 0.3, math.sin(a) * S * 0.36)
				* CFrame.fromAxisAngle(V3(-math.sin(a), 0, math.cos(a)), -RAD(22)), t.Rainbow and rainbowAt(i) or L.Accent, MAT.Neon, SMALL)
		end
	end
	if t.Crystals > 0 then K.crystalRing(model, L, t.Crystals, S * 0.33, rim + fl + 1, 0.5) end

	-- fire: steady flames and embers, a burst emitter for the client, and the firelight
	local at = Instance.new("Attachment")
	at.Name = "FlameAt"
	at.CFrame = CF(0, rim + 0.3, 0)
	at.Parent = hb
	local flame = Instance.new("ParticleEmitter")
	flame.Name = "Flame"
	flame.Texture = "rbxasset://textures/particles/fire_main.dds"
	flame.Color = t.Rainbow and K.rainbowSeq() or ColorSequence.new(core, outer)
	flame.LightEmission = 1
	flame.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, S * 0.32), NumberSequenceKeypoint.new(1, 0) })
	flame.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) })
	flame.Lifetime = NumberRange.new(0.45, 0.8)
	flame.Speed = NumberRange.new(2.5, 4.5)
	flame.SpreadAngle = Vector2.new(10, 10)
	flame.EmissionDirection = Enum.NormalId.Top
	flame.Rate = 14
	flame.Rotation = NumberRange.new(0, 360)
	flame.RotSpeed = NumberRange.new(-60, 60)
	flame.Parent = at
	local embers = Instance.new("ParticleEmitter")
	embers.Name = "Embers"
	embers.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	embers.Color = ColorSequence.new(core)
	embers.LightEmission = 1
	embers.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.22), NumberSequenceKeypoint.new(1, 0) })
	embers.Lifetime = NumberRange.new(0.8, 1.5)
	embers.Speed = NumberRange.new(2, 5)
	embers.SpreadAngle = Vector2.new(25, 25)
	embers.EmissionDirection = Enum.NormalId.Top
	embers.Acceleration = V3(0, 1.5, 0)
	embers.Rate = 3 + o * 0.4
	embers.Parent = at
	local burst = Instance.new("ParticleEmitter")
	burst.Name = "BurstFx"
	burst.Texture = "rbxasset://textures/particles/fire_main.dds"
	burst.Color = t.Rainbow and K.rainbowSeq() or ColorSequence.new(core, outer)
	burst.LightEmission = 1
	burst.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, S * 0.5), NumberSequenceKeypoint.new(1, 0) })
	burst.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	burst.Lifetime = NumberRange.new(0.35, 0.6)
	burst.Speed = NumberRange.new(8, 14)
	burst.SpreadAngle = Vector2.new(35, 35)
	burst.EmissionDirection = Enum.NormalId.Top
	burst.Rate = 0
	burst.Parent = at
	local light = Instance.new("PointLight")
	light.Name = "FireLight"
	light.Color = outer
	light.Range = math.clamp(S * 2.4 + 4, 10, 20)
	light.Brightness = 1.5
	light.Shadows = false
	light.Parent = at
	if t.Particles then K.sparkles(hb, L, 2 + o * 0.4, 0.4) end
end

---------------------------------------------------------------- dispatch

local BUILD = { AxeArch = buildAxe, ShockFence = buildFence, Brazier = buildBrazier }

-- ItemModels.Build hands over its helpers as K (part, cylX/Y/Z, ball, crystal, point, cornerWedge, pyramid, hitbox,
-- look, darker, lighter, lum, sparkles, glowLight, crystalRing, rainbowSeq, C = colours)
function TrapModels.Build(item, model, K)
	local build = BUILD[item.Kind]
	if not build then return false end
	build(item, model, K)
	return true
end

return TrapModels
