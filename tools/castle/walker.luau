--!nocheck
-- walker.luau: a castle as solid cubes, and somebody walking about in it (for ways_tests.luau): the path search that checks
-- Util.CastleWays against what is really solid, not against its own word. It knows nothing of ways but the ladders.
--   local W = require("./walker")(R)
--   local w = W.World(parts, ways, extra?)       every part's CastleGrid.Solids with its cuts, in cubes from the map centre;
--                                                extra(w, part) may fill more (bars)
--   w.Solid(x, y, z)                             is that cube solid?
--   w.From(x, y, z, allowed?) -> { [node] = true }     everywhere one gets from there. A body is 2 studs wide (5 cubes in a cross)
--                                                and 5.25 high, steps up 1.5 studs, and climbs the ladders in the hatches
--   w.Corner = { x, z }: a place on the grass outside
--   w.At(node) -> x, y, z       w.Node(x, z, y) -> node or nil: may one stand in that cube column on a floor at y (or a step off it)?
return function(R)
	local G, B = R.Grid, R.Build
	local ROWS, STEP = B.Rows, B.Step
	local TALL, UP = 7, 2 -- cubes
	local W = {}

	function W.World(parts, ways, extra)
		local w = {}
		local col = {} -- [column] = { [level] = bits of its 16 rows }
		local function ckey(x, z) return (x + 4096) * 8192 + z + 4096 end
		local function fill(x, z, y0, y1)
			local c = col[ckey(x, z)]
			if not c then
				c = {}
				col[ckey(x, z)] = c
			end
			for y = y0, y1 - 1 do
				local l = y // ROWS
				c[l] = bit32.bor(c[l] or 0, bit32.lshift(1, y % ROWS))
			end
		end
		w.Fill = fill
		w.Ladders = {}
		-- the world ends a few studs round the castle
		local lx, lz, hx, hz = math.huge, math.huge, -math.huge, -math.huge
		for _, p in ipairs(parts) do
			local base = p.Level * ROWS
			local sw, sd = G.Size(p.Shape, p.Turn)
			lx, lz, hx, hz = math.min(lx, p.X * STEP), math.min(lz, p.Z * STEP), math.max(hx, (p.X + sw) * STEP), math.max(hz, (p.Z + sd) * STEP)
			for _, b in ipairs(G.Solids(p.Shape, ways and ways.Cuts[p.Id])) do
				if b.Yaw then
					local r = (b[6] - b[3]) / 2
					local mx, mz = (b[1] + b[4]) / 2, (b[3] + b[6]) / 2
					for x = math.floor(mx - r), math.ceil(mx + r) do
						for z = math.floor(mz - r), math.ceil(mz + r) do
							if R.InBox(b, x + 0.5, b[2], z + 0.5) then
								local X, Z = G.ToWorld(p, x + 0.5, z + 0.5)
								fill(math.floor(X), math.floor(Z), base + b[2], base + b[5])
							end
						end
					end
				else
					for x = b[1], b[4] - 1 do
						for z = b[3], b[6] - 1 do
							local X, Z = G.ToWorld(p, x + 0.5, z + 0.5)
							local high = b[5]
							if b.Ramp then high = math.max(1, math.floor((z + 0.5 - b[3]) / (b[6] - b[3]) * (b[5] - b[2]) + 0.5)) end
							if high > b[2] then fill(math.floor(X), math.floor(Z), base + b[2], base + high) end
						end
					end
				end
			end
			if extra then extra(w, p) end
		end
		for _, way in ipairs(ways and ways.List or {}) do
			if (way.Kind == "Hatch" or way.Kind == "Roof") and not way.Shut then table.insert(w.Ladders, way) end
		end
		lx, lz, hx, hz = lx - 8, lz - 8, hx + 8, hz + 8
		w.Corner = { lx + 1, lz + 1 }
		function w.Solid(x, y, z)
			if y < 0 then return true end -- the ground
			local c = col[ckey(x, z)]
			local bits = c and c[y // ROWS]
			return bits ~= nil and bit32.btest(bits, bit32.lshift(1, y % ROWS))
		end
		local solid = w.Solid
		-- may a body stand here, feet at y?
		local fit = {}
		local function nkey(x, y, z) return ((x + 512) * 1024 + z + 512) * 256 + y end
		local function stands(x, y, z)
			if x < lx or z < lz or x >= hx or z >= hz then return false end
			local k = nkey(x, y, z)
			if fit[k] ~= nil then return fit[k] end
			local ok = solid(x, y - 1, z)
			if ok then for i = 0, TALL - 1 do if solid(x, y + i, z) then ok = false break end end end
			if ok then
				for _, o in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
					for i = UP, TALL - 1 do if solid(x + o[1], y + i, z + o[2]) then ok = false break end end
					if not ok then break end
				end
			end
			fit[k] = ok
			return ok
		end
		function w.Node(x, z, y)
			for _, dy in ipairs({ 0, 1, -1, 2, -2 }) do
				if y + dy >= 0 and stands(x, y + dy, z) then return nkey(x, y + dy, z) end
			end
			return nil
		end
		function w.At(n)
			local y = n % 256
			local xz = n // 256
			return xz // 1024 - 512, y, xz % 1024 - 512
		end
		-- the ladders: from any place one can stand on in or right beside the square below, to any beside the hole above
		local ladders = {}
		for _, l in ipairs(w.Ladders) do
			local low, high = {}, {}
			local base = l.Level * ROWS
			for x = l.X - 2, l.X + B.Hatch + 1 do
				for z = l.Z - 2, l.Z + B.Hatch + 1 do
					local inside = x >= l.X and x < l.X + B.Hatch and z >= l.Z and z < l.Z + B.Hatch
					local a = w.Node(x, z, base + 1)
					if a and select(2, w.At(a)) <= base + 1 then table.insert(low, a) end
					if not inside then
						local b = w.Node(x, z, base + ROWS + 1)
						if b and select(2, w.At(b)) <= base + ROWS + 1 then table.insert(high, b) end -- (not on the battlements)
					end
				end
			end
			-- the shaft itself must be free
			local free = true
			for x = l.X, l.X + B.Hatch - 1 do
				for z = l.Z, l.Z + B.Hatch - 1 do
					for y = base + 1, base + ROWS + TALL do free = free and not solid(x, y, z) end
				end
			end
			l.Free = free
			if free then
				for _, a in ipairs(low) do ladders[a] = ladders[a] or {} table.insert(ladders[a], high) end
				for _, b in ipairs(high) do ladders[b] = ladders[b] or {} table.insert(ladders[b], low) end
			end
		end
		function w.From(x, y, z, allowed, came) -- (came: filled with the node each one was reached from)
			local start = w.Node(x, z, y)
			local seen = {}
			if not start then return seen end
			local list = { start }
			seen[start] = true
			local function go(n, from)
				if n and not seen[n] and (not allowed or allowed(w.At(n))) then
					seen[n] = true
					if came then came[n] = from end
					table.insert(list, n)
				end
			end
			while #list > 0 do
				local n = table.remove(list)
				local cx, cy, cz = w.At(n)
				for _, o in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do go(w.Node(cx + o[1], cz + o[2], cy), n) end
				for _, to in ipairs(ladders[n] or {}) do
					for _, m in ipairs(to) do go(m, n) end
				end
			end
			return seen
		end
		return w
	end
	return W
end
