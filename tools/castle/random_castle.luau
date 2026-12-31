--!nocheck
-- random_castle.luau: castles built the way a player builds them (Util.CastleJoin.Spot at a random place), for the tests and the
-- picture of castle step 1.
--   local Build = require("./random_castle")(R)      R = require("./rules")
--   Build(seed, n, { Shapes = { ... }?, High = 0..1, Accept = function(ix, part) -> boolean }?) -> ix, list in building order
local rng
local function random(a, b) -- the same on every machine
	rng = (rng * 1103515245 + 12345) % 2147483648
	local f = rng / 2147483648
	if not a then return f end
	return a + math.floor(f * (b - a + 1))
end

return function(R)
	local Grid, Graph, Join, B = R.Grid, R.Graph, R.Join, R.Build
	return function(seed, n, o)
		o = o or {}
		rng = (seed * 7919 + 13) % 2147483648
		for _ = 1, 5 do random() end
		local shapes = o.Shapes or { "Wall", "Wall", "Wall", "SlantWall", "Gate", "Room", "Room", "Room", "TowerRound", "TowerRound", "TowerSquare", "TowerSquare", "Bridge", "Stairs" }
		local ix, list = Graph.Index({}), {}
		local tries = 0
		while #list < n and tries < n * 60 do
			tries += 1
			local shape = shapes[random(1, #shapes)]
			local x, y, z = 0, 0, 0
			if #list > 0 then
				local q = list[random(1, #list)]
				local x0, y0, z0, x1, y1, z1 = Grid.Box(q)
				local up = random() < (o.High or 0.35)
				local reach = up and 4 or 14
				x, z = x0 - reach + random() * (x1 - x0 + 2 * reach), z0 - reach + random() * (z1 - z0 + 2 * reach)
				y = up and y1 or y0
			end
			local spot = Join.Spot(ix, shape, x, y, z, random(0, 3), {})
			if spot.Ok then
				local part = { Id = #list + 1, Shape = spot.Shape, X = spot.X, Z = spot.Z, Level = spot.Level, Turn = spot.Turn }
				if #list == 0 or not o.Accept or o.Accept(ix, part) then
					Graph.Put(ix, part)
					table.insert(list, part)
				end
			end
		end
		return ix, list
	end, random, function(s) rng = s end
end
