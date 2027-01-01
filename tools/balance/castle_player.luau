--!nocheck
-- castle_player.luau: somebody who knows their way about a castle, for castle_wave.luau and first_run_real.luau: looks round now and then
-- and goes where the fewest monsters get at them: into a room or gate, on top of a part, or a spot on the ground. On foot: from top to
-- top where parts touch, by a ladder from one storey to the next, down off an edge, over the ground and in at a door.
--   local P = require("./castle_player")({ Parts, Shape, Wide, At, Put, Cover })
--     Parts()     -> { [id] = { Obj = placed thing } }, the standing and the fallen     Shape(obj, id)  a castle part's shape (CastleGrid.Shape), nil = no part
--     Wide()      how far out they still go on the ground     At()  where they are (Vector3, 3 studs above their feet)     Put(x, y, z)  feet there
--     Home()      where they would rather be (the middle of their turrets: what comes for them comes into range), nil = anywhere
--     Cover       true = battlements stop shots from below
--   P.Look()      again what stands where (after something was built or broke; they may have to find a new spot)
--   P.Wits(mobs)  decides where to go; mobs = { { x, y, z, Big =, Fly =, Range = }, ... } near them          P.Walk(dt)
--   P.Start()     stands at the best spot at once          P.Danger(at, mobs), P.Going()          P.Clear(x0, y0, z0, x1, y1, z1)
return function(o)
	local recs
	local spots, boxes = {}, {}
	local function link(a, b) -- seconds from a to a neighbour b, nil = no way
		local f, up = math.sqrt((a[1] - b[1]) ^ 2 + (a[3] - b[3]) ^ 2), b[2] - a[2]
		if math.abs(up) < 0.5 then return (a[2] < 1 or f < 21) and f / 20 or nil end
		if up > 0 then return up < 12.5 and f < 18 and f / 20 + up / 8 or nil end
		return f < 21 and f / 20 - up / 40 or nil
	end
	local function look()
		recs = o.Parts()
		spots, boxes = {}, {}
		local wide = o.Wide()
		for id, r in pairs(recs) do
			local o_ = r.Obj
			if o_ and not o_.Dead then
				local cf = o_.CFrame
				local right, back = cf.RightVector, -cf.LookVector
				table.insert(boxes, { cf.X, cf.Y, cf.Z, right.X, right.Z, back.X, back.Z, o_.Size.X / 2, o_.Size.Y / 2, o_.Size.Z / 2 })
				local y0, y1 = cf.Y - o_.Size.Y / 2, cf.Y + o_.Size.Y / 2
				local shape = o.Shape(o_, id)
				if not shape or shape.Body == "Hollow" or shape.Body == "Round" then table.insert(spots, { cf.X, y0, cf.Z, In = true }) end
				if not shape or not shape.Run then table.insert(spots, { cf.X, y1, cf.Z, Top = true }) end
				if y0 < 1 then -- (at its foot, before and behind it: from there it goes up)
					for _, k in ipairs({ -1, 1 }) do
						local d = k * (o_.Size.Z / 2 + 6)
						table.insert(spots, { cf.X + back.X * d, 0, cf.Z + back.Z * d })
					end
				end
			end
		end
		for a = -2, 2 do
			for b = -2, 2 do table.insert(spots, { a * wide / 2, 0, b * wide / 2 }) end
		end
		local keep = {}
		for _, at in ipairs(spots) do -- (not where a part stands)
			local ok = true
			for _, x in ipairs(boxes) do
				local dx, dz = at[1] - x[1], at[3] - x[3]
				if not at.In and math.abs(dx * x[4] + dz * x[5]) < x[8] + 1.5 and math.abs(dx * x[6] + dz * x[7]) < x[10] + 1.5 and math.abs(at[2] + 3 - x[2]) < x[9] then ok = false break end
			end
			if ok then table.insert(keep, at) end
		end
		spots = keep
		for _, a in ipairs(spots) do
			a.To = {}
			for _, b in ipairs(spots) do
				local t = a ~= b and link(a, b)
				if t then table.insert(a.To, { b, t }) end
			end
		end
	end
	local function clear(x0, y0, z0, x1, y1, z1)
		for _, b in ipairs(boxes) do
			local ax, ay, az, dx, dy, dz = x0 - b[1], y0 - b[2], z0 - b[3], x1 - x0, y1 - y0, z1 - z0
			local t0, t1 = 0, 1
			for k = 1, 3 do
				local p = k == 1 and ax * b[4] + az * b[5] or k == 2 and ay or ax * b[6] + az * b[7]
				local d = k == 1 and dx * b[4] + dz * b[5] or k == 2 and dy or dx * b[6] + dz * b[7]
				local h = b[7 + k]
				if math.abs(d) < 1e-9 then
					if math.abs(p) > h then t1 = -1 break end
				else
					local u, v_ = (-h - p) / d, (h - p) / d
					if u > v_ then u, v_ = v_, u end
					t0, t1 = math.max(t0, u), math.min(t1, v_)
					if t0 > t1 then break end
				end
			end
			if t0 <= t1 then return false end
		end
		return true
	end
	local spot, path = nil, {} -- where they are or will be next, what comes after it
	local function danger(at, mobs) -- how much gets at them there
		local n = 0
		local x, y, z = at[1], at[2] + 3, at[3]
		for _, m in ipairs(mobs) do
			local dx, dz = x - m[1], z - m[3]
			local d = math.sqrt(dx * dx + dz * dz)
			if m.Big and d < 28 and y - m[2] < 12 then n += 3 end -- (its slam goes through walls, and one sees it coming)
			if m.Range and d < m.Range + 4 then
				if not (o.Cover and at.Top and not m.Fly) and clear(m[1], m[2] + 1, m[3], x, y, z) then n += m.Big and 5 or 1 end
			elseif m.Fly then
				if d < 24 and not at.In then n += 1 end
			elseif d < 60 and y - m[2] < 12 and not at.In and not (d < 26 and clear(m[1], m[2] + 1, m[3], x, y, z)) then
				n += 0.15 -- (it will be there soon)
			elseif d < 26 and y - m[2] < 12 and clear(m[1], m[2] + 1, m[3], x, y, z) then
				n += (m.Big and 5 or 1) * (d < 12 and 1 or 0.4)
			end
		end
		return n
	end
	local function wits(mobs)
		if not spot then -- (they fell, or it has just begun: the nearest one)
			local here, d0 = o.At(), math.huge
			for _, at in ipairs(spots) do
				local d = (at[1] - here.X) ^ 2 + (at[3] - here.Z) ^ 2 + (at[2] > here.Y - 2 and 1e4 or 0)
				if d < d0 then spot, d0 = at, d end
			end
			path = {}
		end
		local far_, from, done = { [spot] = 0 }, {}, {} -- (the quickest way to each)
		while true do
			local a
			for at, t in pairs(far_) do if not done[at] and (not a or t < far_[a]) then a = at end end
			if not a or far_[a] > 8 then break end
			done[a] = true
			for _, e in ipairs(a.To) do
				local t = far_[a] + e[2]
				if t < (far_[e[1]] or math.huge) then far_[e[1]], from[e[1]] = t, a end
			end
		end
		local best, score
		local home = o.Home and o.Home()
		for at, t in pairs(far_) do
			local off = home and math.max(0, math.sqrt((at[1] - home.X) ^ 2 + (at[3] - home.Z) ^ 2) - 10) * 0.06 or 0
			local v_ = math.min(danger(at, mobs), 8) + off + t * 0.2 + (t == 0 and #path == 0 and -0.7 or 0) - (at.Top and at[2] > 11 and 0.2 or 0)
			if not score or v_ < score or v_ == score and (at[1] < best[1] or at[1] == best[1] and at[3] < best[3]) then best, score = at, v_ end
		end
		path = {}
		while best and best ~= spot do
			table.insert(path, 1, best)
			best = from[best]
		end
	end
	local function walk(dt)
		if not spot then return end
		local here = o.At()
		local dx, dy, dz = spot[1] - here.X, spot[2] + 3 - here.Y, spot[3] - here.Z
		local d = math.sqrt(dx * dx + dz * dz)
		if d < 0.05 and math.abs(dy) < 0.05 then
			if path[1] then spot = table.remove(path, 1) end
			return
		end
		local k = d > 0 and math.min(1, 20 * dt / d) or 1
		o.Put(here.X + dx * k, here.Y - 3 + math.clamp(dy, -40 * dt, 8 * dt), here.Z + dz * k)
	end

	return {
		Look = function() look() spot = nil end, Wits = wits, Walk = walk, Danger = danger, Clear = clear,
		Going = function() return path[#path] or spot end,
		Start = function()
			look()
			spot = nil
			wits({})
			spot = path[#path] or spot
			path = {}
			o.Put(spot[1], spot[2], spot[3])
		end,
	}
end
