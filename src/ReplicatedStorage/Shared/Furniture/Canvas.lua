-- Canvas: what a piece of castle furniture is drawn on (docs/design-review/castle/BUILD.md part D). A grid of small cubes
-- (Data.CastleFurniture.Cube, 0.375 studs) that a piece's Draw(v) fills with colours by name, then merged into few boxes.
-- No Instances and no chance: the same piece is the same on every machine. Used by Util.CastleFurniture only.
--
-- Cells are counted from 0 as someone standing in front of the piece sees it: x to the right, y up, z away from you (z 0 =
-- the front; the back stands against the wall). What is drawn later replaces what was there. Colours: a name from
-- Data.CastleFurniture (Colors, or one that follows the style and the tier: wood, trim, cloth, accent, glow, rock), with
-- "+1" to "+4" / "-1" to "-4" behind it for a lighter / darker shade: "wood-1".
--   v.box(x, y, z, w, h, d, color)         a block; v.cut(x, y, z, w, h, d) takes cells away; v.dot(x, y, z, color) one cube
--   v.ball(x, y, z, w, h, d, color)        the ellipsoid that fills that block; v.tube(..., axis) a round bar along "x" | "y" | "z"
--   v.front(x, y, z, rows, map, d?)        a picture seen from the front, one letter a cube, the top row first; d = how deep
--   v.plan(x, y, z, rows, map, h?)         one seen from above, the back row first; h = how high
--   v.side(x, y, z, rows, map, w?)         one seen from the left side: letters run from the front to the back, the top row first
--   v.legs(x, z, w, d, h, color)           four legs under a block of w x d; v.books(x, y, z, w, h, d, seed) a row of books
--   v.mirror()                             copies the left half onto the right half
--   v.pick(a, b, c) = the one for this rank (1 simple, 2 rich, 3 unreal); v.rich() = rank 2 or 3, v.unreal() = 3; v.W, v.H, v.D
-- Letters: map = { x = "wood", ... }; "." and " " leave a cell as it is, "_" empties it.
local Canvas = {}

local floor, min, max = math.floor, math.min, math.max

function Canvas.new(size: { number }, rank: number)
	local W, H, D = size[1], size[2], size[3]
	local cells = {} -- [index] = colour name
	local v = { W = W, H = H, D = D, usedRank = false, outside = 0, cells = cells } -- usedRank: it looks different per rank

	local function put(x, y, z, c)
		if x < 0 or y < 0 or z < 0 or x >= W or y >= H or z >= D then
			v.outside += 1
			return
		end
		cells[1 + x + W * (y + H * z)] = c
	end
	v.dot = put

	function v.box(x, y, z, w, h, d, c)
		for k = z, z + d - 1 do
			for j = y, y + h - 1 do
				for i = x, x + w - 1 do put(i, j, k, c) end
			end
		end
	end
	function v.cut(x, y, z, w, h, d) v.box(x, y, z, w, h, d, nil) end

	local function round(x, y, z, w, h, d, c, fx, fy, fz)
		for k = 0, d - 1 do
			for j = 0, h - 1 do
				for i = 0, w - 1 do
					local a, b, e = (i + 0.5) / w * 2 - 1, (j + 0.5) / h * 2 - 1, (k + 0.5) / d * 2 - 1
					if a * a * fx + b * b * fy + e * e * fz <= 1.02 then put(x + i, y + j, z + k, c) end
				end
			end
		end
	end
	function v.ball(x, y, z, w, h, d, c) round(x, y, z, w, h, d, c, 1, 1, 1) end
	function v.tube(x, y, z, w, h, d, c, axis)
		round(x, y, z, w, h, d, c, axis == "x" and 0 or 1, (axis or "y") == "y" and 0 or 1, axis == "z" and 0 or 1)
	end

	local function letters(rows, map, each)
		for r, row in ipairs(rows) do
			for i = 1, #row do
				local ch = string.sub(row, i, i)
				if ch == "_" then
					each(r, i, nil)
				elseif ch ~= "." and ch ~= " " then
					each(r, i, map[ch] or error("no colour for the letter " .. ch))
				end
			end
		end
	end
	function v.front(x, y, z, rows, map, d)
		letters(rows, map, function(r, i, c)
			for k = 0, (d or 1) - 1 do put(x + i - 1, y + #rows - r, z + k, c) end
		end)
	end
	function v.plan(x, y, z, rows, map, h)
		letters(rows, map, function(r, i, c)
			for k = 0, (h or 1) - 1 do put(x + i - 1, y + k, z + #rows - r, c) end
		end)
	end
	function v.side(x, y, z, rows, map, w)
		letters(rows, map, function(r, i, c)
			for k = 0, (w or 1) - 1 do put(x + k, y + #rows - r, z + i - 1, c) end
		end)
	end

	function v.legs(x, z, w, d, h, c)
		for _, a in ipairs({ x, x + w - 1 }) do
			for _, b in ipairs({ z, z + d - 1 }) do v.box(a, 0, b, 1, h, 1, c) end
		end
	end

	-- a row of books, every one its own height and colour; one now and then is left out
	local BOOKS = { "cloth", "accent", "teal", "cloth-2", "bone", "purple", "leaf", "red", "blue", "orange" }
	function v.books(x, y, z, w, h, d, seed)
		local s, before = (seed or 1) * 7919 + 13, 0
		local i = 0
		while i < w do
			s = (s * 16807) % 2147483647
			local thick = (s % 5 == 0 and i + 2 <= w) and 2 or 1
			local c = 1 + (s // 7) % #BOOKS
			if c == before then c = c % #BOOKS + 1 end
			before = c
			local tall = h - (s // 11) % 2
			if (s // 3) % 11 ~= 0 then v.box(x + i, y, z, thick, tall, d, BOOKS[c]) end
			i += thick
		end
	end

	function v.mirror()
		for k = 0, D - 1 do
			for j = 0, H - 1 do
				for i = 0, W // 2 - 1 do
					cells[1 + (W - 1 - i) + W * (j + H * k)] = cells[1 + i + W * (j + H * k)]
				end
			end
		end
	end

	function v.pick(a, b, c)
		v.usedRank = true
		if rank <= 1 then return a end
		if rank == 2 then return b == nil and a or b end
		return c == nil and (b == nil and a or b) or c
	end
	function v.rich()
		v.usedRank = true
		return rank >= 2
	end
	function v.unreal()
		v.usedRank = true
		return rank >= 3
	end
	return v
end

---------------------------------------------------------------- merging
-- The cells as few boxes { x, y, z, w, h, d, colour }: every box one colour. A cell nobody can see (all six sides built on; the
-- floor, the wall or the ceiling it is fixed to counts as built) may lie in a box of any colour, and boxes of one colour may
-- overlap: both save boxes and neither can be seen.
function Canvas.merge(v, mount: string)
	local W, H, D, cells = v.W, v.H, v.D, v.cells
	local WH = W * H
	local n = WH * D
	local seen = table.create(n, false)
	for z = 0, D - 1 do
		for y = 0, H - 1 do
			for x = 0, W - 1 do
				local i = 1 + x + W * y + WH * z
				if cells[i] then
					seen[i] = (x == 0 or not cells[i - 1]) or (x == W - 1 or not cells[i + 1])
						or (y == 0 and mount ~= "Floor") or (y > 0 and not cells[i - W])
						or (y == H - 1 and mount ~= "Ceiling") or (y < H - 1 and not cells[i + W])
						or z == 0 or not cells[i - WH] or (z == D - 1 and mount ~= "Wall") or (z < D - 1 and not cells[i + WH])
				end
			end
		end
	end
	local done, boxes = table.create(n, false), {}
	local size = { W, H, D }
	local step = { 1, W, WH }
	local ORDERS = { { 1, 2, 3 }, { 1, 3, 2 }, { 2, 1, 3 }, { 2, 3, 1 }, { 3, 1, 2 }, { 3, 2, 1 } }
	for i = 1, n do
		local c = cells[i]
		if c and seen[i] and not done[i] then
			local at = { (i - 1) % W, ((i - 1) // W) % H, (i - 1) // WH }
			local best, bestLo, bestHi = 0, nil, nil
			for _, order in ipairs(ORDERS) do
				local lo, hi = { at[1], at[2], at[3] }, { at[1], at[2], at[3] }
				for _, a in ipairs(order) do
					local b, e = a % 3 + 1, (a + 1) % 3 + 1
					local function slab(k) -- may the box grow over the cells with coordinate k along a?
						for p = lo[b], hi[b] do
							for q = lo[e], hi[e] do
								local j = 1 + k * step[a] + p * step[b] + q * step[e]
								local o = cells[j]
								if not o or (o ~= c and seen[j]) then return false end
							end
						end
						return true
					end
					while hi[a] + 1 < size[a] and slab(hi[a] + 1) do hi[a] += 1 end
					while lo[a] > 0 and slab(lo[a] - 1) do lo[a] -= 1 end
				end
				local gain = 0
				for z = lo[3], hi[3] do
					for y = lo[2], hi[2] do
						for x = lo[1], hi[1] do
							local j = 1 + x + W * y + WH * z
							if seen[j] and not done[j] then gain += 1 end
						end
					end
				end
				if gain > best then best, bestLo, bestHi = gain, lo, hi end
			end
			-- draw it in to what it still has to cover
			local lo, hi = { W, H, D }, { -1, -1, -1 }
			for z = bestLo[3], bestHi[3] do
				for y = bestLo[2], bestHi[2] do
					for x = bestLo[1], bestHi[1] do
						local j = 1 + x + W * y + WH * z
						if seen[j] and not done[j] and cells[j] == c then
							done[j] = true
							lo[1], lo[2], lo[3] = min(lo[1], x), min(lo[2], y), min(lo[3], z)
							hi[1], hi[2], hi[3] = max(hi[1], x), max(hi[2], y), max(hi[3], z)
						end
					end
				end
			end
			boxes[#boxes + 1] = { lo[1], lo[2], lo[3], hi[1] - lo[1] + 1, hi[2] - lo[2] + 1, hi[3] - lo[3] + 1, c }
		end
	end
	return boxes
end

return Canvas
