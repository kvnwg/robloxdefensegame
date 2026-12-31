--!nocheck
-- draw.luau: a castle part as the boxes the controller draws it with, for the pictures (export.luau, shapes_export.luau ..).
--   Draw.Part(out, p, mode, on?) -> cubes, boxes   adds them to the list `out`: { x, y, z, sx, sy, sz, "#colour", neon, yaw }
--     p = { Shape, Style, Seed, Roof, Ways, At = { x, y, z } (the middle of its foot, studs), Turn (quarter turns), Health (share),
--           Hits, Carried (Util.CastleParts.Order), Keep = function(cubes, i) -> only these cubes, Lift = 0..1 (how far a grate is up) }
--     mode = "mesh" (what is whole: the boxes its meshes are merged from; what is broken: stone by stone), "cubes" (every cube
--       on its own) or "plain" (few boxes, when nothing can be merged). on(box) may change a box or drop it (return false)
local load = require("./load")
local CastleParts, Data, Masonry, Shapes, Grid = load.load()

local Draw = { Parts = CastleParts, Data = Data, Masonry = Masonry, Shapes = Shapes, Grid = Grid }
local C = Data.Cube

local function byte(v) return math.clamp(math.floor(v * 255 + 0.5), 0, 255) end
function Draw.Hex(c) return string.format("#%02x%02x%02x", byte(c.R), byte(c.G), byte(c.B)) end

function Draw.Part(out, p, mode, on)
	local ways, roof = p.Ways, p.Roof
	local plan = CastleParts.Plan(p.Shape, p.Style, p.Seed or 1, roof, nil, ways or p.Shape == "Room" and { Doors = {} } or nil)
	local at, turn = p.At or { 0, 0, 0 }, (p.Turn or 0) % 4
	local h2 = plan.Cells[2] * C / 2
	local boxes = 0
	local function push(x, y, z, sx, sy, sz, color, neon, yaw)
		for _ = 1, turn do -- as CFrame.Angles(0, 90 degrees, 0)
			x, z = z, -x
			if yaw then yaw += math.pi / 2 else sx, sz = sz, sx end
		end
		local b = { at[1] + x, at[2] + y + h2, at[3] + z, sx, sy, sz, Draw.Hex(color), neon == true, yaw }
		if on and on(b) == false then return end
		boxes += 1
		table.insert(out, b)
	end
	local broken = (p.Health and p.Health < 1) or p.Keep
	if mode == "mesh" and not broken then
		for l, look in ipairs(plan.Looks) do
			local ox, oy, oz, t = CastleParts.LookAt(plan, l)
			if look.Lift and p.Lift then oy += look.Lift * C * p.Lift end
			local c, s = ({ 1, 0, -1, 0 })[t + 1], ({ 0, 1, 0, -1 })[t + 1]
			for n, list in ipairs({ CastleParts.Mesh(plan, l) }) do
				for _, b in ipairs(list) do
					local yaw, sx, sz = b[9], b[4], b[6]
					if yaw then yaw -= t * math.pi / 2 elseif t % 2 == 1 then sx, sz = sz, sx end
					push(ox + b[1] * c - b[3] * s, oy + b[2], oz + b[1] * s + b[3] * c, sx, b[5], sz, b[7], n == 2, yaw)
				end
			end
		end
		return plan, boxes
	end
	local cubes = CastleParts.Fill(plan)
	local standing = nil
	if broken then
		local order = CastleParts.Order(cubes, p.Hits or {}, p.Carried)
		standing = {}
		for i = #order - CastleParts.Standing(order, p.Health or 1) + 1, #order do
			if not p.Keep or p.Keep(cubes, order[i]) then standing[order[i]] = true end
		end
	end
	for k, section in ipairs(cubes.Sections) do
		if mode == "plain" then
			local first = k == cubes.Looks[section.Look].Sections[1] -- (a whole look is one set of boxes)
			local every = setmetatable({}, { __index = function() return true end }) -- (hidden stones a break laid open)
			local list = standing and CastleParts.Plain(cubes, k, standing, every) or first and CastleParts.Plain(cubes, cubes.Looks[section.Look].Sections) or {}
			for _, b in ipairs(list) do push(b[1], b[2], b[3], b[4], b[5], b[6], b[7], b[8], b[9]) end
			continue
		end
		for _, s in ipairs(section.Stones) do
			local st = cubes.Stones[s]
			if standing or not st.Hidden then
				local color, neon = CastleParts.StoneColor(cubes, s), st.Role == "Window"
				if mode == "cubes" then
					for i = cubes.First[s], cubes.First[s + 1] - 1 do
						if not standing or standing[i] then
							local x, y, z, sx, sy, sz, yaw = CastleParts.CubeFrame(cubes, i)
							push(x, y, z, sx, sy, sz, color, neon, yaw)
						end
					end
				else
					for _, b in ipairs(standing and CastleParts.StoneBoxes(cubes, s, standing) or { false }) do
						local x, y, z, sx, sy, sz, yaw = CastleParts.StoneFrame(cubes, s, b or nil)
						push(x, y, z, sx, sy, sz, color, neon, yaw)
					end
				end
			end
		end
		for _, b in ipairs(CastleParts.Core(cubes, k, standing)) do push(b[1], b[2], b[3], b[4], b[5], b[6], CastleParts.Color(p.Style, "Core", 1), false, b[9]) end
	end
	return cubes, boxes
end

return Draw
