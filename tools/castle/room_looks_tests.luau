--!nocheck
-- room_looks_tests.luau: how the special rooms look (Util.RoomModels): a mill from all around, cloth in the colour of the banners, nothing in two
-- colours in one plane, nothing in a doorway. From the repo root:  lune run tools/castle/room_looks_tests.luau
local R = require("./rules")
local M, V3, CUBE = R.RoomModels, R.V3, R.Data.Cube
local DOOR, ROWS = R.Build.Door, R.Build.Rows
local checks, failed = 0, 0
local function check(what, ok, more)
	checks += 1
	if not ok then
		failed += 1
		print("FAIL", what, more ~= nil and tostring(more) or "")
	end
end
local function text(spots)
	local out = {}
	for i, s in ipairs(spots) do out[i] = s.Side .. ":" .. s.U end
	return table.concat(out, ";")
end

---------------------------------------------------------------- the mill
local ALL, MID = { 1, 2, 4, 3 }, (24 - DOOR.Width) / 2
local function mill(sides, doors, load, roofless) return text(M.Spots("Windmill", sides, doors or {}, load or {}, 2, roofless)) end
check("in the open: sails before and behind", mill(ALL) == "1:0;3:0", mill(ALL))
check("a part against its back: a small one on the roof", mill({ 1, 2, 4 }) == "1:0;3:0.5", mill({ 1, 2, 4 }))
check("and something on its roof: only the front", mill({ 1, 2, 4 }, nil, nil, true) == "1:0", mill({ 1, 2, 4 }, nil, nil, true))
check("something on its roof, its back free: both", mill(ALL, nil, nil, true) == "1:0;3:0")
check("a part before it: the next side and the one across", mill({ 2, 4, 3 }) == "2:0;4:0", mill({ 2, 4, 3 }))
check("a doorway: smaller ones over it", mill(ALL, { { 1, MID } }) == "1:0.25;3:0" and mill(ALL, { { 3, MID } }) == "1:0;3:0.25", mill(ALL, { { 1, MID } }))
check("shut in: none", mill({}) == "")
do
	local at = M.Face("Windmill", 3, 0):PointToWorldSpace(V3(0, 13 * CUBE, -2 * CUBE))
	local gun = { at.X - 1.5, at.Y - 1.5, at.Z - 1.5, at.X + 1.5, at.Y + 1.5, at.Z + 1.5 }
	check("a turret on its back: the small one", mill(ALL, nil, { gun }) == "1:0;3:0.5", mill(ALL, nil, { gun }))
	-- a turret on the corner of the roof where that would stand
	local function corner(u)
		for _, g in ipairs(M.Things("Windmill", { Spots = { { Side = 3, U = u } }, Corner = 0, Serves = 2 })) do if g.Id == "Fan" then return g.Frame.Position end end
	end
	local function on(u)
		local p = corner(u)
		return { p.X - 1.5, ROWS / 2 * CUBE, p.Z - 1.5, p.X + 1.5, ROWS / 2 * CUBE + 4, p.Z + 1.5 }
	end
	check("a turret in that corner: the other corner", mill({ 1, 2, 4 }, nil, { on(0.5) }) == "1:0;3:-0.5", mill({ 1, 2, 4 }, nil, { on(0.5) }))
	check("turrets in both: none", mill({ 1, 2, 4 }, nil, { on(0.5), on(-0.5) }) == "1:0", mill({ 1, 2, 4 }, nil, { on(0.5), on(-0.5) }))
end
-- nothing of the sails comes into a doorway under them, whichever way they stand
for _, u in ipairs({ 0, 0.25 }) do
	for _, g in ipairs(M.Things("Windmill", { Spots = { { Side = 1, U = u } }, Corner = 0, Serves = 2 })) do
		if g.Id == "Sails" then
			local far = 0
			for _, b in ipairs(g.Boxes) do
				for i = 0, 3 do
					local p = b.CFrame:PointToWorldSpace(V3((i % 2 - 0.5) * b.Size.X, (i // 2 - 0.5) * b.Size.Y, 0))
					far = math.max(far, math.sqrt(p.X ^ 2 + p.Y ^ 2))
				end
			end
			local low = (g.Frame.Position.Y - far) / CUBE + ROWS / 2
			check("sails " .. u .. " stay off the ground", low > 0, low)
			if u > 0 then check("a player walks out under them", low * CUBE > 4.4, low * CUBE) end
		end
	end
end
check("the sails cover all of their side, the small one none", #(M.Over("LogHut", "1:0;3:0.5") or {}) == 1 and #(M.Over("LogHut", "1:0;3:0") or {}) == 2)

---------------------------------------------------------------- what moves with what
for _, kind in ipairs({ "Kitchen", "Forge", "Windmill", "WaterSpout" }) do
	for _, ctx in ipairs({ M.Picture(kind, 4), { Spots = { { Side = 1, U = 0 }, { Side = 3, U = 0.5 } }, Corner = 0, Serves = 2 } }) do
		local things, ids = M.Things(kind, ctx), {}
		for _, g in ipairs(things) do
			check(kind .. " has one " .. g.Id, not ids[g.Id])
			ids[g.Id] = true
		end
		for _, g in ipairs(things) do
			if g.With then check(kind .. ": " .. g.Id .. " moves with one that is there", ids[g.With] and g.With ~= g.Id, g.With) end
		end
		-- no two colours in one plane where one sees it (not within the part, nor behind another block of the same thing)
		local cells = R.Build.Shapes[R.RoomData.Rooms[kind].Shape].Cells
		local half = V3(cells[1], ROWS, cells[3]) * CUBE / 2
		for _, g in ipairs(things) do
			local function hidden(at)
				local p = g.Frame * at
				if math.abs(p.X) < half.X and math.abs(p.Y) < half.Y and math.abs(p.Z) < half.Z then return true end
				for _, b in ipairs(g.Boxes) do
					local q = b.CFrame:PointToObjectSpace(at)
					if math.abs(q.X) < b.Size.X / 2 and math.abs(q.Y) < b.Size.Y / 2 and math.abs(q.Z) < b.Size.Z / 2 then return true end
				end
				return false
			end
			for i, a in ipairs(g.Boxes) do
				for j = i + 1, #g.Boxes do
					local b = g.Boxes[j]
					local rel = a.CFrame:ToObjectSpace(b.CFrame)
					local _, _, _, r00, _, _, _, r11, _, _, _, r22 = rel:GetComponents()
					if a.Color ~= b.Color and math.min(r00, r11, r22) > 0.9999 then
						local p, d = rel.Position, (a.Size + b.Size) / 2
						for _, axis in ipairs({ { "X", "Y", "Z" }, { "Y", "X", "Z" }, { "Z", "X", "Y" } }) do
							local n, s, t = axis[1], axis[2], axis[3]
							if d[s] - math.abs(p[s]) > 0.01 and d[t] - math.abs(p[t]) > 0.01 then
								for _, side in ipairs({ -1, 1 }) do
									if math.abs(p[n] + side * (b.Size[n] - a.Size[n]) / 2) < 0.004 then
										local function mid(k) return (math.max(-a.Size[k] / 2, p[k] - b.Size[k] / 2) + math.min(a.Size[k] / 2, p[k] + b.Size[k] / 2)) / 2 end
										local at = { [n] = side * (a.Size[n] / 2 + 0.01), [s] = mid(s), [t] = mid(t) }
										check(("%s %s: two colours in one plane (boxes %d and %d, %s%s)"):format(kind, g.Id, i, j, side < 0 and "-" or "+", n), hidden(a.CFrame * V3(at.X, at.Y, at.Z)))
									end
								end
							end
						end
					end
				end
			end
		end
	end
end

---------------------------------------------------------------- the colour of its cloth
local function has(kind, dye, color)
	local ctx = M.Picture(kind, 2)
	ctx.Dye = dye
	for _, b in ipairs(M.Boxes(kind, ctx)) do if b.Color == color then return true end end
	return false
end
for name, d in pairs(R.Trims.Dyes) do
	for _, kind in ipairs({ "Kitchen", "Windmill" }) do
		check(kind .. " in " .. name, has(kind, name, name == "White" and d.Mark[1] or d.Cloth[1]))
	end
end
check("the banners say which", M.Dye("Stone", "//Green/Axe") == R.Trim.Of("Stone", "//Green/Axe").Flag and M.Dye("Stone", "//Green/Axe") == "Green")
check("no dress at all: still one", R.Trims.Dyes[M.Dye(nil, nil)] ~= nil)
print(("room looks: %d checks, %d failed"):format(checks, failed))
