--!nocheck
-- rooms_scenes.luau: small castles with special rooms and turrets on them, for tools/turrets/replay.luau (o.Castle) and film.luau (ROOMS=<name>).
--   local scene = require("./rooms_scenes")(R, name)      R = require("./rules")
--   scene = { Index = CastleGraph's index, Parts = { part }, Ways, Boxes = { { x, y, z, sx, sy, sz, "#colour", neon, yaw } } (their cubes),
--     Turrets = { { Id, On = part id, X, Y (its foot), Z, Yaw } }, Solid = { { X, Z, W, H, D, BaseY, Part } }, Dress(part) -> spots text, corner,
--     View = { cam, at, fov } }
local CUBE
-- parts: { shape, x, z (steps from the middle), level, turn, style, roof, item of the room }; turrets: { id, part number, dx, dz (studs from its middle), yaw }
local SCENES = {
	Kitchen = {
		Parts = { { "Room", -4, 0, 0, 0, "Timber", nil, "TimberShack" }, { "Gate", 4, 0, 0, 0, "Timber" }, { "Wall", -12, 0, 0, 0, "Timber" } },
		Turrets = { { "RockGoat", 1, -4, -4 }, { "ChickenCoop", 3, 0, 0 } },
		View = { cam = { 12, 15, -36 }, at = { -4, 9, -2 }, fov = 46 },
	},
	Forge = {
		Parts = { { "Room", -4, 0, 0, 0, "Sandstone", nil, "ClayBrickWall" }, { "Wall", 4, 0, 0, 0, "Sandstone" }, { "Wall", -12, 0, 0, 0, "Sandstone" } },
		Turrets = { { "LogRoller", 2, 0, 0 }, { "PopcornPot", 1, -4, -4 } },
		View = { cam = { 24, 17, -38 }, at = { 1, 6, -5 }, fov = 46 },
	},
	-- more of what it serves: a spot at every bounce, a cracked ground, a print of a glove
	Anvil = {
		Parts = { { "Room", -4, 0, 0, 0, "Sandstone", nil, "ClayBrickWall" }, { "Wall", 4, 0, 0, 0, "Sandstone" }, { "Wall", -12, 0, 0, 0, "Sandstone" } },
		Turrets = { { "RockGoat", 2, 0, 0 }, { "GraveDigger", 3, 0, 0 }, { "SpringGlove", 1, 0, -4 } }, Even = true,
		View = { cam = { 24, 19, -42 }, at = { 0, 4, -9 }, fov = 46 },
	},
	-- and the big ones: a ring of fire, a train's way, a dragon that is kept warm
	Furnace = {
		Parts = { { "Room", -4, 0, 0, 0, "Stone", nil, "GraniteKeep" }, { "Room", 4, 0, 0, 0, "Stone" }, { "Room", -12, 0, 0, 0, "Stone" } },
		Turrets = { { "CastleGiant", 2, 0, 0 }, { "GhostTrain", 3, 0, 0 }, { "DragonEgg", 1, 0, -4 } }, Even = true,
		View = { cam = { 34, 27, -58 }, at = { 0, 4, -12 }, fov = 48 },
	},
	Windmill = {
		Parts = { { "TowerRound", -4, 0, 0, 0, "Timber" }, { "TowerRound", -4, 0, 1, 0, "Timber", "Pointed", "LogHut" }, { "Wall", 4, 3, 0, 0, "Timber" }, { "Wall", 4, 3, 1, 0, "Timber" } },
		Turrets = { { "PaintPopper", 4, 0, 0 } },
		View = { cam = { 27, 25, -46 }, at = { 2, 13, -4 }, fov = 48 },
	},
	WaterSpout = {
		Parts = { { "TowerSquare", -3, 0, 0, 0, "Stone", nil, "StoneKeep" }, { "Wall", 3, 1, 0, 0, "Stone" }, { "Wall", -11, 1, 0, 0, "Stone" } },
		Turrets = { { "RockGoat", 2, 0, 0 } },
		View = { cam = { 24, 16, -40 }, at = { 0, 6, -8 }, fov = 46 },
	},
	StormSpire = {
		Parts = { { "TowerSquare", -3, 0, 0, 0, "Stone", nil, "StormglassKeep" }, { "Wall", 3, 1, 0, 0, "Stone" }, { "Wall", -11, 1, 0, 0, "Stone" } },
		Turrets = { { "JunkCannon", 2, 0, 0 }, { "GiantToaster", 3, 0, 0 } },
		View = { cam = { 25, 19, -46 }, at = { 0, 12, -6 }, fov = 50 },
	},
	Observatory = {
		Parts = { { "TowerSquare", -7, 0, 0, 0, "Marble", nil, "AuroraDeck" }, { "Room", -1, 0, 0, 0, "Marble" }, { "Wall", -15, 1, 0, 0, "Marble" } },
		Turrets = { { "GenieLamp", 2, 0, 0 } },
		View = { cam = { 58, 27, -50 }, at = { -2, 5, -19 }, fov = 50 },
	},
	IceHouse = {
		Parts = { { "TowerRound", -4, 0, 0, 0, "Stone", nil, "IceBlockFort" }, { "Wall", 4, 3, 0, 0, "Stone" }, { "Wall", -12, 3, 0, 0, "Stone" } },
		Turrets = { { "LogRoller", 2, 0, 0 } },
		View = { cam = { 20, 15, -41 }, at = { 0, 5.5, -9 }, fov = 46 },
	},
	TarKettle = {
		Parts = { { "Gate", -4, 0, 0, 0, "Stone", nil, "DragonboneBarricade" }, { "Wall", 4, 1, 0, 0, "Stone" }, { "Wall", -12, 1, 0, 0, "Stone" } },
		Turrets = { { "GiantToaster", 2, 0, 0 } },
		View = { cam = { 20, 15, -38 }, at = { 0, 7, -8 }, fov = 46 },
	},
	-- all eight in one castle: what shows when everything happens at once
	Eight = {
		Even = true, -- (all its turrets as strong as the first)
		Parts = {
			{ "Gate", -4, 0, 0, 0, "Stone", nil, "DragonboneBarricade" }, { "TowerSquare", 4, -1, 0, 0, "Stone", nil, "StoneKeep" }, { "TowerSquare", -10, -1, 0, 0, "Stone", nil, "StormglassKeep" },
			{ "Room", 10, 0, 0, 0, "Stone", nil, "ClayBrickWall" }, { "Room", -18, 0, 0, 0, "Stone", nil, "MarbleFortress" }, { "TowerRound", 18, 0, 0, 0, "Stone" },
			{ "TowerRound", 18, 0, 1, 0, "Stone", "Pointed", "LogHut" }, { "TowerRound", -26, 0, 0, 0, "Stone", nil, "IceBlockFort" }, { "TowerSquare", -17, 2, 1, 0, "Stone", nil, "AuroraDeck" },
		},
		Turrets = { { "GiantToaster", 1, -4, 0 }, { "LogRoller", 4, -3, -4 }, { "ChickenCoop", 1, 5, 0 }, { "PaintPopper", 6, 4, -4 }, { "JunkCannon", 3, 2.5, -2.5 }, { "GenieLamp", 9, -3, -3 } },
		View = { cam = { 38, 34, -82 }, at = { -1, 11, -8 }, fov = 50 },
	},
	-- a doorway in front and a storey on top: less room for what one knows them by
	Tight = {
		Parts = {
			{ "Room", -12, 0, 0, 0, "Stone", nil, "TimberShack" }, { "Room", -12, 0, 1, 0, "Stone" }, { "Room", -4, 0, 0, 0, "Stone", nil, "ClayBrickWall" }, { "Room", -4, 0, 1, 0, "Stone" },
			{ "TowerSquare", 4, 0, 0, 0, "Stone", nil, "StoneKeep" }, { "TowerSquare", 4, 0, 1, 0, "Stone" },
		},
		Turrets = {},
		View = { cam = { 20, 16, -50 }, at = { 0, 10, 0 }, fov = 50 },
	},
	Tight2 = {
		Parts = {
			{ "TowerSquare", -18, 0, 0, 0, "Stone", nil, "StormglassKeep" }, { "TowerSquare", -18, 0, 1, 0, "Stone" }, { "TowerSquare", -12, 0, 0, 0, "Stone", nil, "AuroraDeck" }, { "TowerSquare", -12, 0, 1, 0, "Stone" },
			{ "TowerRound", -6, 0, 0, 0, "Stone", nil, "IceBlockFort" }, { "TowerRound", -6, 0, 1, 0, "Stone" }, { "Gate", 2, 0, 0, 0, "Stone", nil, "DragonboneBarricade" }, { "Room", 2, 0, 1, 0, "Stone" },
		},
		Turrets = {},
		View = { cam = { 20, 16, -50 }, at = { 0, 10, 0 }, fov = 50 },
	},
	Roofs2 = {
		Parts = {
			{ "TowerSquare", -18, 0, 0, 0, "Sandstone", "Pointed", "StormglassKeep" }, { "TowerSquare", -12, 0, 0, 0, "Marble", "Pointed", "AuroraDeck" }, { "TowerRound", -6, 0, 0, 0, "Timber", "Pointed", "IceBlockFort" },
			{ "Gate", 2, 0, 0, 0, "Stone", "Pointed", "DragonboneBarricade" },
		},
		Turrets = {},
		View = { cam = { 20, 16, -50 }, at = { 0, 10, 0 }, fov = 50 },
	},
	-- two mills with the castle against their backs: one under a roof, one with battlements
	Mills = {
		Parts = {
			{ "TowerRound", -12, 0, 0, 0, "Stone", "Pointed", "LogHut" }, { "Room", -12, 8, 0, 0, "Stone" }, { "TowerRound", 4, 0, 0, 0, "Stone", nil, "LogHut" }, { "Room", 4, 8, 0, 0, "Stone" },
			{ "Room", -4, 0, 0, 0, "Stone" },
		},
		Turrets = {},
		View = { cam = { 26, 22, 62 }, at = { 0, 9, 8 }, fov = 46 },
	},
	-- under pointed roofs
	Roofs = {
		Parts = {
			{ "Room", -12, 0, 0, 0, "Timber", "Pointed", "TimberShack" }, { "Room", -4, 0, 0, 0, "Stone", "Pointed", "ClayBrickWall" }, { "TowerSquare", 4, 0, 0, 0, "Sandstone", "Pointed", "StoneKeep" },
		},
		Turrets = {},
		View = { cam = { 20, 16, -50 }, at = { 0, 10, 0 }, fov = 50 },
	},
	-- the first four in one small castle
	Four = {
		Parts = {
			{ "TowerSquare", -3, 0, 0, 0, "Marble", nil, "StoneKeep" }, { "Room", 3, 0, 0, 0, "Marble", nil, "MarbleFortress" }, { "Room", -11, 0, 0, 0, "Marble", nil, "ClayBrickWall" },
			{ "TowerRound", -19, 0, 0, 0, "Marble" }, { "TowerRound", -19, 0, 1, 0, "Marble", "Pointed", "LogHut" }, { "Wall", 11, 0, 0, 0, "Marble" }, { "Room", -11, 0, 1, 0, "Marble" },
		},
		Turrets = { { "LogRoller", 7, 5, -4 }, { "RockGoat", 2, 4, -4 }, { "PopcornPot", 7, -4, -4 }, { "ChickenCoop", 6, 0, 0 } },
		View = { cam = { 28, 30, -71 }, at = { 1, 11.5, -8 }, fov = 46 },
	},
}

return function(R, name)
	local spec = SCENES[name] or error("no castle " .. tostring(name))
	local Draw = require("./draw")
	CUBE = R.Data.Cube
	local STEP, ROWS = R.Build.Step, R.Build.Rows
	local ix = R.Graph.Index({})
	local S = { Index = ix, Parts = {}, Boxes = {}, Turrets = {}, Solid = {}, View = spec.View, Even = spec.Even }
	for i, p in ipairs(spec.Parts) do
		local part = { Id = i, Shape = p[1], X = p[2], Z = p[3], Level = p[4], Turn = p[5], Style = p[6], Roof = p[7], Seed = i * 7, Room = p[8] and p[8] .. "|||10" or nil }
		local ok, why = R.Join.Check(ix, part, { Radius = R.Config.BuildRadius })
		if not ok then error(("%s, part %d, %s: %s"):format(name, i, part.Shape, tostring(why))) end
		R.Graph.Put(ix, part)
		S.Parts[i] = part
	end
	S.Ways = R.Ways.Of(ix, {})
	local load = {} -- [part id] = boxes of what stands on it, about its middle
	for i, t in ipairs(spec.Turrets) do
		local p = S.Parts[t[2]]
		local x, y, z = R.Grid.Centre(p)
		local top = (p.Level + 1) * ROWS * CUBE
		S.Turrets[i] = { Id = t[1], On = p.Id, X = x + t[3], Y = top, Z = z + t[4], Yaw = t[5] or 0 }
		local half = ROWS / 2 * CUBE
		load[p.Id] = load[p.Id] or {}
		table.insert(load[p.Id], { t[3] - 3, half, t[4] - 3, t[3] + 3, half + 6, t[4] + 3 })
	end
	for i, p in ipairs(S.Parts) do
		local looks = R.Seams.Read(R.Seams.Text(R.Seams.Of(ix, S.Ways, p.Id)))
		local x, _, z = R.Grid.Centre(p)
		local from = #S.Boxes + 1
		Draw.Part(S.Boxes, { Shape = p.Shape, Style = p.Style, Seed = p.Seed, Ways = looks, Roof = p.Roof, At = { x, p.Level * ROWS * CUBE, z }, Turn = p.Turn }, "mesh")
		for k = from, #S.Boxes do -- (whose it is, for a picture of it broken)
			local b = S.Boxes[k]
			b[8], b[9], b[10] = b[8] or false, b[9] or 0, tostring(i)
		end
		local w, d = R.Grid.Size(p.Shape, p.Turn)
		S.Solid[i] = { X = x, Z = z, W = w * STEP * CUBE, D = d * STEP * CUBE, H = ROWS * CUBE, BaseY = p.Level * ROWS * CUBE, Part = p }
	end
	-- as Services.CastleService dresses it
	function S.Dress(p)
		local cuts = S.Ways.Cuts[p.Id]
		local kind = R.RoomRules.KindOf(p)
		local free = table.clone(cuts.Free)
		for _, r in ipairs(cuts.Up) do table.insert(free, { r[1], r[2], r[1] + R.Build.Hatch, r[2] + R.Build.Hatch }) end
		local cells = R.Build.Shapes[p.Shape].Cells
		for cx = 0, cells[1] - STEP, STEP do
			for cz = 0, cells[3] - STEP, STEP do
				if cuts.Covered and cuts.Covered[R.Grid.Key(cx / STEP, cz / STEP)] then table.insert(free, { cx, cz, cx + STEP, cz + STEP }) end
			end
		end
		local spots, out = R.RoomModels.Spots(kind, R.RoomRules.Outer(ix, p), cuts.Doors, load[p.Id] or {}, R.RoomRules.Serves((R.RoomRules.Read(p.Room))), cuts.Covered ~= nil and next(cuts.Covered) ~= nil), {}
		for i, s in ipairs(spots) do out[i] = s.Side .. ":" .. s.U end
		return table.concat(out, ";"), R.RoomModels.Corner(kind, free, load[p.Id] or {})
	end
	return S
end
