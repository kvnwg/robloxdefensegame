--!nocheck
-- planned.luau: the two castles laid out on purpose (Data.CastleParts.Samples), part by part through the real rules
-- (Util.CastleJoin.Check).   local ix, list, opts = require("./planned")(R).Ring()      R = require("./rules"); .Star() likewise
return function(R)
	local P = {}
	for name, rows in pairs(R.Data.Samples) do
		P[name] = function()
			local ix, list = R.Graph.Index({}), {}
			for i, p in ipairs(rows) do
				local part = { Id = i, Shape = p[1], X = p[2], Z = p[3], Level = p[4] or 0, Turn = p[5] or 0, Style = p[6], Roof = p[7] }
				local ok, why = R.Join.Check(ix, part, { Radius = R.Config.BuildRadius })
				if not ok then error(("%s, part %d, %s at %d %d %d: %s"):format(name, i, part.Shape, part.X, part.Z, part.Level, tostring(why))) end
				R.Graph.Put(ix, part)
				table.insert(list, part)
			end
			local open = {}
			for _, way in ipairs(rows.Open or {}) do open[way] = true end
			return ix, list, { Open = open } -- (the last for CastleWays.Of)
		end
	end
	return P
end
