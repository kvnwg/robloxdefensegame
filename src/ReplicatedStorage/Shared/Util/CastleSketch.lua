-- CastleSketch: a castle part in a few plain boxes that look like the real one (Util.CastleShapes) from a little way off: the part in
-- your hand and the one that drops in (Controllers.CastleGhost.Draw), and the little pictures (the shelf, saved designs). Plain
-- maths, no Instances.
--   Of(shape, style, cuts?, most?, trim?) -> { { Kind = "Solid" | "Wedge", CFrame, Size, Color } }   in the space of the part's cells
--       (Util.CastleBody.Cells), what matters most first and at most `most` of them (default 40; 12 are enough for a castle in a
--       small picture). cuts = CastleWays' Cuts of the part (doorways, hatches, battlements, Pointed) and Room = a special
--       room, without a flag; trim = what it wears besides its walls, as a part keeps it (Util.CastleTrim)
local Shared = script.Parent.Parent
local Data = require(Shared:WaitForChild("Data"):WaitForChild("CastleParts"))
local Body = require(script.Parent:WaitForChild("CastleBody"))
local Style = require(script.Parent:WaitForChild("CastleStyle"))
local Trim = require(script.Parent:WaitForChild("CastleTrim"))
local Dyes = require(Shared.Data:WaitForChild("CastleTrims")).Dyes
local B, CUBE = Data.Build, Data.Cube
local ROWS = B.Rows

local CastleSketch = {}
CastleSketch.Most = 40

local floor, min, max, pi = math.floor, math.min, math.max, math.pi

-- the colours of a style that stand for the whole
local tones = {}
local function toneOf(style: string)
	if not tones[style] then
		local S = Data.Styles[style]
		tones[style] = {
			Wall = S.Wall[1], Base = S.Base[1], Trim = (S.Band or S.Trim)[1], Frame = (S.Post or S.Trim)[1], Deck = (S.Deck or S.Plank or S.Floor)[1], Floor = S.Floor[1],
			Merlon = (S.Merlon or S.Wall)[1], Cap = (S.Cap or style == "Stone" and S.Trim or style == "Marble" and S.Finial or S.Merlon or S.Trim)[1],
			Roof = S.Roof[1], RoofDark = S.Roof[2], Edge = S.RoofEdge[1], Gold = S.Finial[1], Window = S.Window[1], Cloth = S.Cloth[1],
			ClothTrim = S.ClothTrim[1], Iron = S.Grate[1], Dark = S.Fill[2],
		}
	end
	return tones[style]
end
-- the same in the colours it wears
local worn = {}
local function tonesOf(style: string, wear)
	local key = style .. wear.Paint .. "|" .. wear.Flag
	if not worn[key] then
		local T, paint, flag = table.clone(toneOf(style)), Dyes[wear.Paint], Dyes[wear.Flag]
		if wear.Paint ~= wear.Own.Paint then
			T.Roof, T.RoofDark = paint.Roof[1], paint.Roof[2]
			T.Edge = wear.Own.GoldEdge and T.Edge or paint.Edge[1]
		end
		T.Cloth, T.ClothTrim = flag.Cloth[1], flag.Mark[1]
		worn[key] = T
	end
	return worn[key]
end

-- one tooth in six cells of battlements: { from, to, how high, its colour, how high every other one is if not the same }
local TEETH = {
	Square = { 1, 5, 3, "Cap" }, Steps = { 1.4, 4.6, 3.2, "Cap" }, Stakes = { 0.6, 5.4, 2.4, "Cap" }, Balls = { 2.2, 3.8, 3, "Gold" }, Horns = { 2, 4, 4.2, "Cap" }, 
	Fangs = { 2, 4.2, 5.6, "Cap", 2.6 }, Rocks = { 0.8, 4, 4.8, "Merlon", 2.6 }, Cogs = { 1, 4, 4, "Merlon" },
}
-- how high a roof is, `a` cells in from its edge (n = to its point)
local function rise(form: string, a: number, n: number): number
	if form == "Dome" then return (n + 1) * math.sqrt(1 - ((n + 1 - min(a + 1, n + 1)) / (n + 1)) ^ 2) end
	return form == "Spire" and a + 1.2 * a * a / max(n - 1, 1) or a
end

function CastleSketch.Of(shape: string, style: string?, cuts: any, most: number?, wears: string?)
	local S = B.Shapes[shape]
	local wear = Trim.Of(style, wears)
	local T = tonesOf(Style.Drawn(style), wear)
	local banners = wear.Full and wear.Sign ~= nil
	local w, d = S.Cells[1], S.Cells[3]
	local body, crown, trim, fine = {}, {}, {}, {}
	-- a box from cell x0, y0, z0 to x1, y1, z1 (the part's corner = 0)
	local function box(list, color, x0, y0, z0, x1, y1, z1, yaw)
		local at = CFrame.new(((x0 + x1) - w) / 2 * CUBE, ((y0 + y1) - ROWS) / 2 * CUBE, ((z0 + z1) - d) / 2 * CUBE)
		list[#list + 1] = {
			Kind = "Solid", CFrame = yaw and at * CFrame.Angles(0, yaw, 0) or at, Color = color,
			Size = Vector3.new(x1 - x0, y1 - y0, z1 - z0) * CUBE,
		}
	end
	-- something eight-sided round the part's middle, r cubes to a side; few = only half as many boxes (a star: fine when it is small)
	local function eight(list, color, r, y0, y1, few)
		local half = few and r * 0.76 or r * 0.4142
		for k = 0, few and 1 or 3 do box(list, color, w / 2 - r * (few and 0.88 or 1), y0, d / 2 - (few and r * 0.88 or half), w / 2 + r * (few and 0.88 or 1), y1, d / 2 + (few and r * 0.88 or half), k > 0 and k * pi / 4 or nil) end
	end
	local round, gate, slanted = S.Body == "Round", S.Ends ~= nil, S.Body == "Slant"
	local hollow = S.Body == "Hollow" and not gate
	local doors = cuts and cuts.Doors or {}
	local pointed = cuts ~= nil and cuts.Pointed and (hollow or round or gate)

	-- what is solid, as the rules have it, and the battlements along its edges
	local rails = {}
	for _, t in ipairs(Body.Things(shape, cuts)) do
		if t.Rail then
			table.insert(rails, t)
		elseif not round and t.Kind == "Solid" and not (slanted and #body > 0) and t.CFrame.Y - t.Size.Y / 2 < (ROWS / 2 - 0.1) * CUBE then
			local flat = t.Size.Y < 2 * CUBE
			table.insert(body, { Kind = "Solid", CFrame = t.CFrame, Size = t.Size, Color = flat and (t.CFrame.Y > 0 and T.Deck or T.Floor) or T.Wall })
		end
	end
	if round then
		eight(body, T.Wall, w / 2, 0, ROWS)
		if not pointed then eight(body, T.Deck, w / 2 - 1.2, ROWS, ROWS + 0.1) end
	elseif S.Body == "Stairs" then
		for k = 1, 6 do box(body, T.Deck, 0.5, 0, (k - 1) * S.Run / 6, w - 0.5, k * ROWS / 6 - 1, S.Run) end
		for _, x in ipairs({ 0, w - 1 }) do box(trim, T.Frame, x, 0, 0, x + 1, 2, S.Run) end
	end

	if pointed then
		local high = ROWS
		if round then
			eight(crown, T.Edge, w / 2 + 1.4, ROWS, ROWS + 1.7)
			local steps = wear.Roof == "Dome" and { { 20.5, 11.8 }, { 24.5, 10.6 }, { 27.5, 8.4 }, { 29.6, 5.2 } }
				or wear.Roof == "Spire" and { { 20, 11.6 }, { 24, 8.8 }, { 30, 6.4 }, { 37, 4.2 }, { 44, 2.2 } }
				or { { 21, 11.8 }, { 25, 8.6 }, { 29, 5.9 }, { 32.5, 3.9 }, { 35, 2 } }
			for k, l in ipairs(steps) do
				eight(crown, k % 2 == 1 and T.Roof or T.RoofDark, l[2], high + (k == 1 and 1.7 or 0), l[1], k > 2)
				high = l[1]
			end
		else
			box(crown, T.Edge, -1.6, ROWS, -1.6, w + 1.6, ROWS + 1.6, d + 1.6)
			high += 1.6
			local n = min(w, d) / 2 - 1.5
			local foot = high
			for a = 0, n, 2 do
				local top = foot + max(rise(wear.Roof, min(a + 2, n + 0.5), n), high - foot + 0.5)
				box(crown, a % 4 == 0 and T.Roof or T.RoofDark, a, high, a, w - a, top, d - a)
				high = top
			end
		end
		box(crown, T.Gold, w / 2 - (gate and 6 or 0.9), high, d / 2 - 0.9, w / 2 + (gate and 6 or 0.9), high + (gate and 0.8 or 2.4), d / 2 + 0.9)
		if banners then -- a pennant on its point
			box(crown, T.Dark, w / 2 - 0.3, high, d / 2 - 0.3, w / 2 + 0.3, high + 8, d / 2 + 0.3)
			box(crown, T.Cloth, w / 2 + 0.3, high + 4.5, d / 2 - 0.25, w / 2 + 7, high + 8, d / 2 + 0.25)
		end
	elseif round then -- two teeth on each of its eight sides, where there are battlements
		local tooth = TEETH[wear.Teeth]
		for k = 0, 15 do
			local turn = k // 2 * pi / 4
			local at = CFrame.Angles(0, turn, 0) * Vector3.new((k % 2 * 2 - 1) * 2.7, 0, w / 2 - 0.6)
			local there = false
			for _, t in ipairs(rails) do
				local by = t.CFrame:PointToObjectSpace(Vector3.new(at.X * CUBE, t.CFrame.Y, at.Z * CUBE))
				there = there or math.abs(by.X) < t.Size.X / 2 + 1.6 * CUBE and math.abs(by.Z) < t.Size.Z / 2 + 1.6 * CUBE
			end
			if there then
				local x, z = at.X + w / 2, at.Z + d / 2
				local half = (tooth[2] - tooth[1]) * 0.42
				box(crown, T[tooth[4]], x - half, ROWS, z - 0.6, x + half, ROWS + (k % 2 == 1 and tooth[5] or tooth[3]), z + 0.6, turn)
			end
		end
	else
		local tooth = TEETH[wear.Teeth]
		for _, t in ipairs(rails) do -- a low wall with teeth on it, in the same steps as the real one
			local long = t.Size.X > t.Size.Z
			local n = max(t.Size.X, t.Size.Z) / CUBE
			local lie = t.CFrame
			local foot = -t.Size.Y / 2
			local function piece(list, color, u0, u1, y0, y1, out)
				local mid, len = (u0 + u1) / 2 - n / 2, (u1 - u0) * CUBE
				local size = Vector3.new(len, (y1 - y0) * CUBE, CUBE + out)
				if not long then size = Vector3.new(size.Z, size.Y, size.X) end
				list[#list + 1] = {
					Kind = "Solid", Color = color, Size = size,
					CFrame = lie * CFrame.new(long and mid * CUBE or 0, foot + (y0 + y1) / 2 * CUBE, long and 0 or mid * CUBE),
				}
			end
			if slanted then
				piece(crown, T.Cap, n > 4.5 and 1 or 0.6, n > 4.5 and n - 1 or n - 0.6, 0, 3, 0.02)
			elseif n >= 6 then
				piece(crown, T.Merlon, 0, n, 0, 1, -0.1)
				local lead = (n - floor(n / 6) * 6) / 2
				for k = 0, floor(n / 6) - 1 do
					local u = lead + k * 6
					piece(crown, T[tooth[4]], u + tooth[1], u + tooth[2], 1, k % 2 == 1 and tooth[5] or tooth[3], 0.02)
				end
			elseif n > 2 then
				piece(trim, T.Merlon, 0, n, 0, 2, -0.1)
			else
				piece(fine, T.Merlon, 0, n, 0, 2, -0.1)
			end
		end
	end

	-- a foot of heavier stone, a string course under the top
	if round then
		eight(trim, T.Trim, w / 2 + 0.3, 12.8, 13.8)
		eight(trim, T.Base, w / 2 + 0.3, 0, 1.4)
	elseif slanted then -- its two piers, and the same along the turned wall
		for _, q in ipairs({ { 0, 0, 3, 8 }, { 16, 21, 24, 24 } }) do box(body, T.Wall, q[1], 0, q[2], q[3], ROWS, q[4]) end
		local long = body[1]
		for _, b in ipairs({ { T.Trim, 13, 14 }, { T.Base, 0, 2 } }) do
			trim[#trim + 1] = {
				Kind = "Solid", Color = b[1], CFrame = long.CFrame * CFrame.new(0, ((b[2] + b[3]) - ROWS) / 2 * CUBE, 0),
				Size = Vector3.new(long.Size.X + 0.3, (b[3] - b[2]) * CUBE, long.Size.Z),
			}
			for _, q in ipairs({ { 0, 0, 3, 8 }, { 16, 21, 24, 24 } }) do box(trim, b[1], q[1] - 0.15, b[2], q[2] - 0.15, q[3] + 0.15, b[3], q[4] + 0.15) end
		end
	elseif S.Body == "Solid" and not gate or hollow then
		box(trim, T.Trim, -0.2, 13, -0.2, w + 0.2, 14, d + 0.2)
		if #doors == 0 then box(trim, T.Base, -0.25, 0, -0.25, w + 0.25, 2, d + 0.25) else box(trim, T.Base, -0.2, 0, -0.2, w + 0.2, 0.9, d + 0.2) end
	elseif S.Body == "Arch" then
		box(trim, T.Trim, -0.05, 13.4, -0.2, w + 0.05, 14.2, d + 0.2)
	end

	-- what one knows it by
	local function onSide(s, u0, u1, y0, y1, out, color, list) -- a panel on side s, from cell u0 to u1 along it
		local e = 0.04 + out
		if s == 1 then box(list, color, u0, y0, -e, u1, y1, 0.5)
		elseif s == 3 then box(list, color, u0, y0, d - 0.5, u1, y1, d + e)
		elseif s == 4 then box(list, color, -e, y0, u0, 0.5, y1, u1)
		else box(list, color, w - 0.5, y0, u0, w + e, y1, u1) end
	end
	if banners and round then -- one on each of its slanting sides, one on both sides of a wall
		for k = 0, 3 do
			local turn = pi / 4 + k * pi / 2
			for _, b in ipairs({ { 4, 2, 12, 0.12, T.Cloth }, { 2, 5, 9, 0.24, T.ClothTrim } }) do
				trim[#trim + 1] = {
					Kind = "Solid", Color = b[5], Size = Vector3.new(b[1] * 2, b[3] - b[2], 0.6) * CUBE,
					CFrame = CFrame.Angles(0, turn, 0) * CFrame.new(0, (b[2] + b[3] - ROWS) / 2 * CUBE, -(w / 2 + b[4]) * CUBE),
				}
			end
		end
	elseif banners and S.Body == "Solid" and not gate then
		for _, s in ipairs({ 1, 3 }) do
			onSide(s, w / 2 - 4, w / 2 + 4, 2, 12, 0.24, T.Cloth, crown)
			onSide(s, w / 2 - 2, w / 2 + 2, 5, 9, 0.36, T.ClothTrim, crown)
		end
	elseif banners and hollow and not pointed and #rails > 0 and not (cuts and (cuts.Room or cuts.Covered and next(cuts.Covered))) then -- a flag
		box(crown, T.Dark, w - 2, ROWS, d - 2, w - 1.4, ROWS + 15, d - 1.4)
		box(crown, T.Cloth, w - 12, ROWS + 6, d - 2, w - 2, ROWS + 15, d - 1.5)
		box(crown, T.ClothTrim, w - 9, ROWS + 8.5, d - 2.2, w - 5, ROWS + 12.5, d - 1.3)
	end
	if hollow or round then
		for s = 1, 4 do
			local n = (s == 1 or s == 3) and w or d
			local has = false
			for _, q in ipairs(doors) do
				if q[1] == s then
					has = true
					local a, b = q[2], q[2] + B.Door.Width
					if round then onSide(s, a, b, 1, B.Door.Top - 1, 0.1, T.Dark, trim) end
					onSide(s, a - 1, b + 1, B.Door.Top - 0.4, B.Door.Top + 0.8, 0.3, T.Frame, trim)
				end
			end
			if not has then
				local wide = round and 1.5 or 2.5
				onSide(s, n / 2 - wide - 0.8, n / 2 + wide + 0.8, 4, 11, 0.12, T.Frame, fine)
				onSide(s, n / 2 - wide, n / 2 + wide, 5, 10, 0.24, T.Window, fine)
			end
		end
	elseif gate then
		local a, b = S.Inside[1], S.Inside[3]
		box(trim, T.Iron, a, 7.4, d / 2 - 0.3, b, 8.2, d / 2 + 0.3)
		for k = 1, 2 do
			local x = a + k * (b - a) / 3
			box(trim, T.Iron, x - 0.4, 5, d / 2 - 0.35, x + 0.4, S.Ceiling, d / 2 + 0.35)
		end
		for _, s in ipairs({ 1, 3 }) do
			onSide(s, a - 2, b + 2, S.Ceiling - 1, S.Ceiling + 1, 0.35, T.Cloth, trim) -- the valance and the golden arch
			for _, u in ipairs({ a - 1.5, b + 1.5 }) do onSide(s, u - 0.5, u + 0.5, 1, S.Ceiling - 1, 0.35, T.Gold, trim) end
			for _, u in ipairs({ 2.5, w - 2.5 }) do onSide(s, u - 1.5, u + 1.5, 4, 11, 0.2, T.Cloth, trim) end
		end
		if not pointed and not (cuts and cuts.Covered and next(cuts.Covered)) then
			for s = 1, 3, 2 do -- its crest, on both sides
				local z = s == 1 and -0.05 or d - 1.15
				for k, half in ipairs({ 6, 3.6 }) do box(crown, T.Merlon, w / 2 - half, ROWS + 3 * k - 3, z, w / 2 + half, ROWS + 3 * k, z + 1.2) end
				if wear.Sign then onSide(s, w / 2 - 2.6, w / 2 + 2.6, ROWS + 1, ROWS + 6.4, 0.16, T.Cloth, crown) end
				onSide(s, w / 2 - 1.2, w / 2 + 1.2, ROWS + 1.8, ROWS + 5.6, 0.28, wear.Sign and T.ClothTrim or T.Gold, crown)
			end
			for _, x in ipairs(wear.Sign and { 1.5, w - 1.5 } or {}) do
				box(trim, T.Dark, x - 0.3, ROWS, d / 2 - 0.3, x + 0.3, ROWS + 13, d / 2 + 0.3)
				box(trim, T.Cloth, x < w / 2 and x or x - 5, ROWS + 8.5, d / 2 - 0.2, x < w / 2 and x + 5 or x, ROWS + 12.5, d / 2 + 0.2)
			end
		end
	elseif S.Body == "Solid" then
		for _, s in ipairs({ 1, 3 }) do
			for _, u in ipairs({ 6, 18 }) do onSide(s, u - 1, u + 1, 5, 10, 0.1, T.Dark, fine) end
		end
	end

	local out, limit = {}, most or CastleSketch.Most
	for _, list in ipairs({ body, crown, trim, fine }) do
		for _, b in ipairs(list) do
			if #out >= limit then return out end
			out[#out + 1] = b
		end
	end
	return out
end

return CastleSketch
