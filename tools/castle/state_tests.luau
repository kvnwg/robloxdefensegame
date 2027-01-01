--!nocheck
-- Tests of castle step 1, parts 5 to 7: Util.CastleState (health, breaking, falling, building up again, size, toughness) and
-- Util.CastleBody (hitboxes, solids, bars, sight). Run from the repo root: lune run tools/castle/state_tests.luau
local R = require("./rules")
local Build, random = require("./random_castle")(R)
local check, done = R.Checker("state")
local G, Graph, State, Body, Ways, B = R.Grid, R.Graph, R.State, R.Body, R.Ways, R.Build
local C, FALL, CUBE = R.Config, R.Game.Placement.Fall, R.Data.Cube
local roblox = require("@lune/roblox")
local V3 = roblox.Vector3.new

local function count(t) local n = 0 for _ in pairs(t) do n += 1 end return n end
local function near(a, b) return math.abs(a - b) <= 1e-6 * math.max(1, math.abs(a), math.abs(b)) end

---------------------------------------------------------------- size and toughness
check(State.SizeAt(0) == 12 and State.SizeAt(1) == 12 and State.SizeAt(2) == 13 and State.SizeAt(24) == 24, "size: 12, +1 every 2 waves")
check(State.SizeAt(96) == 60 and State.SizeAt(99) == 60 and State.SizeAt(-3) == 12, "size: 60 at the end")
check(State.ToughOf(1e6) > State.ToughOf(1e3) and near(State.ToughOf(1e6, 3), 3 * State.ToughOf(1e6)), "a rarer or a mutated structure is tougher")
check(near(State.ToughOf(1e6) / State.ToughOf(1e3), 1e3 ^ C.Tough.Exponent) and near(State.ToughOf(2e6) / State.ToughOf(1e6), 2 ^ C.Tough.Exponent * C.Tough.Rare), "and from Legendary on by one step more, as turrets")

do
	local st = State.New(0)
	local ids = {}
	for i = 0, 11 do
		local id, why = State.Add(st, { Shape = "Wall", X = -24 + (i % 6) * 8, Z = math.floor(i / 6) * 10, Level = 0, Turn = 0, Owner = i % 2, Style = "Timber" }, {})
		check(id ~= nil, "wall " .. i .. ": " .. tostring(why))
		ids[i] = id
	end
	check(State.Used(st) == 12 and State.Used(st, 1) == 6 and st.Plan.Parts[ids[0]].Style == "Timber", "12 parts, 6 of each")
	local id, why = State.Add(st, { Shape = "Wall", X = -24, Z = 20, Level = 0, Turn = 0 }, {})
	check(not id and why == State.Why.Full, "the 13th doesn't fit")
	State.Resize(st, 2)
	id, why = State.Add(st, { Shape = "Wall", X = -24, Z = 20, Level = 0, Turn = 0, Owner = 1 }, { Owner = 1, Share = 6 })
	check(not id and why == State.Why.Share, "a player's share")
	id = State.Add(st, { Shape = "Wall", X = -24, Z = 20, Level = 0, Turn = 0, Owner = 2 }, { Owner = 2, Share = 6 })
	check(id ~= nil, "somebody else has room")
	-- a broken part keeps its place in the size and on the ground
	st.Fight = true
	State.Hit(st, ids[0], math.huge)
	State.Resize(st, 4)
	check(State.Used(st) == 13, "a broken part still counts")
	local again
	again, why = State.Add(st, { Shape = "Wall", X = -24, Z = 0, Level = 0, Turn = 0 }, {})
	check(not again and why == State.Why.Broken, "nothing new where a broken part comes back: " .. tostring(why))
	check(State.Add(st, { Shape = "Wall", X = -24, Z = 30, Level = 0, Turn = 0 }, {}) ~= nil, "a new part in a fight")
	check(select(2, State.Take(st, ids[1])) == State.Why.Fight, "nothing is taken down in a fight")
	check(select(2, State.Move(st, ids[1], { X = 0, Z = 30, Level = 0, Turn = 0 }, {})) == State.Why.Fight, "nor moved")
	State.Rolled(st, 5e4)
	State.Rolled(st, 0 / 0)
	State.Rolled(st, 100)
	check(st.Tough == C.Tough.Start and near(State.Max(st, ids[1]), C.Tough.Start), "a better roll waits for the break")
	st.Fight = false
	local ev = State.Raise(st)
	check(#ev.Back == 1 and ev.Back[1] == ids[0] and near(st.Health[ids[0]], 5e4) and near(st.Health[ids[3]], 5e4), "all of it whole and tougher")
	-- moving, taking down
	check(State.Move(st, ids[1], { X = 10, Z = -20, Level = 0, Turn = 1 }, {}) and st.Now.Parts[ids[1]].Turn == 1 and st.Now.Parts[ids[1]].X == 10, "moved")
	check(#State.Take(st, ids[1]) == 1 and st.Health[ids[1]] == nil and not table.find(st.Order, ids[1]), "taken down")
	check(select(2, State.Take(st, ids[1])) == State.Why.Gone, "twice")
	check(select(2, State.Add(st, { Shape = "Wall", X = 0.5, Z = 0, Level = 0, Turn = 0 }, {})) == R.Join.Why.Shape, "half steps")
end

do -- what others stand on can't be moved away, but turned under them it can stay
	local st = State.New(0)
	local a = State.Add(st, { Shape = "Room", X = 0, Z = 0, Level = 0, Turn = 0 }, {})
	local b = State.Add(st, { Shape = "Room", X = 0, Z = 0, Level = 1, Turn = 0 }, {})
	local ok, why = State.Move(st, a, { X = 20, Z = 0, Level = 0, Turn = 0 }, {})
	check(not ok and why == State.Why.Holds and st.Plan.Parts[a].X == 0 and next(Graph.Stand(st.Plan)) ~= nil, "it holds the other up")
	check(State.Move(st, a, { X = 0, Z = 0, Level = 0, Turn = 1 }, {}), "turned on the spot")
	check(count(Graph.Stand(st.Plan)) == 2, "both stand")
	check(#State.Take(st, a) == 2 and count(st.Plan.Parts) == 0 and count(st.Now.Parts) == 0, "the lower room taken down takes the upper one along")
end

---------------------------------------------------------------- several at once, taken back, done again
do
	local History = R.History
	local function same(st, was) -- the plan is what it was, and what stands is the plan
		if count(st.Plan.Parts) ~= count(was) or count(st.Now.Parts) ~= count(was) or #st.Order ~= count(was) then return false end
		for id, p in pairs(was) do
			local q, n = st.Plan.Parts[id], st.Now.Parts[id]
			if not q or not n or st.Health[id] ~= State.Max(st, id) or not table.find(st.Order, id) then return false end
			for _, k in ipairs({ "Shape", "X", "Z", "Level", "Turn", "Style", "Owner" }) do if q[k] ~= p[k] or n[k] ~= p[k] then return false end end
		end
		local ix = Graph.Index(st.Plan.Parts)
		for level, at in pairs(ix.At) do
			for k, id in pairs(at) do if st.Plan.At[level][k] ~= id or st.Now.At[level][k] ~= id then return false end end
		end
		return true
	end
	for s = 1, 25 do
		local _, list = Build(700 + s, 30, { High = 0.5 })
		local st = State.New(200)
		-- a whole castle in one go, in any order
		local all = {}
		for _, p in ipairs(list) do
			local q = table.clone(p)
			q.Id, q.Style, q.Owner = nil, "Stone", 1
			table.insert(all, random(1, #all + 1), { To = q })
		end
		local ev, why = State.Change(st, all, { Owner = 1, Share = 60 })
		check(ev and #ev.Added == #list and count(st.Plan.Parts) == #list, "a castle at once: " .. tostring(why))
		check(select(2, next(all)).To.Id == nil, "what it was given stays as it was")
		local h, steps = History.New(), {}
		local plans = {}
		local function snap() local o = {} for id, p in pairs(st.Plan.Parts) do o[id] = table.clone(p) end return o end
		local function note(list2, opts)
			local before, was = snap(), st.Plan
			local e, w = State.Change(st, list2, opts)
			if not e then
				check(same(st, before), "nothing changed when it was refused (" .. tostring(w) .. ")")
				return false
			end
			local step = { Parts = {} }
			for _, id in ipairs(e.Taken) do table.insert(step.Parts, { Id = id, From = table.clone(was.Parts[id]) }) end
			for _, id in ipairs(e.Moved) do table.insert(step.Parts, { Id = id, From = table.clone(was.Parts[id]), To = table.clone(st.Plan.Parts[id]) }) end
			for _, id in ipairs(e.Added) do table.insert(step.Parts, { Id = id, To = table.clone(st.Plan.Parts[id]) }) end
			History.Note(h, step)
			table.insert(plans, before)
			steps[#steps + 1] = step
			return true
		end
		for _ = 1, 60 do
			local ids = {}
			for id in pairs(st.Plan.Parts) do table.insert(ids, id) end
			table.sort(ids)
			local id = ids[random(1, math.max(#ids, 1))]
			local what = random(1, 4)
			if what == 1 and id then -- down with all it holds
				local l = { { Id = id } }
				for _, i in ipairs(Graph.With(st.Plan, id)) do table.insert(l, random(1, #l + 1), { Id = i }) end
				check(note(l), "a part and what stood on it")
			elseif what == 2 and id then -- moved with all it holds
				local dx, dz = random(1, 41) - 21, random(1, 41) - 21
				local l = {}
				local with = Graph.With(st.Plan, id)
				table.insert(with, id)
				for _, i in ipairs(with) do
					local to = table.clone(st.Plan.Parts[i])
					to.X, to.Z = to.X + dx, to.Z + dz
					table.insert(l, random(1, #l + 1), { Id = i, To = to })
				end
				note(l)
			elseif what == 3 then -- a row of walls
				local x, z = random(1, 80) - 40, random(1, 80) - 40
				local l = {}
				for i = 1, random(1, 5) do l[i] = { To = { Shape = "Wall", X = x + i * 8, Z = z, Level = 0, Turn = 0, Style = "Marble", Owner = 1 } } end
				local n = count(st.Plan.Parts)
				if note(l, { Some = true }) then check(count(st.Plan.Parts) > n, "at least one") end
			elseif id then -- another look
				local to = table.clone(st.Plan.Parts[id])
				to.Style = "Timber"
				check(note({ { Id = id, To = to } }), "another look")
			end
			for i in pairs(st.Plan.Parts) do if not Graph.Stand(st.Plan)[i] then check(false, "everything is held up") end end
		end
		local last = snap()
		local back = 0
		while true do
			local step, l = History.Peek(h, true)
			if not step then break end
			local e, w = State.Change(st, l, { Owner = 1 })
			check(e, "taken back: " .. tostring(w))
			History.Done(h, true)
			back += 1
			check(same(st, plans[#plans - back + 1]), "as it was before")
		end
		check(back == math.min(#plans, C.Steps) and back >= 20, "as many steps as there are, at most Steps (" .. back .. ")")
		for i = 1, back do
			local _, l = History.Peek(h, false)
			local e, w = State.Change(st, l, { Owner = 1 })
			check(e, "done again: " .. tostring(w))
			History.Done(h, false)
			check(same(st, plans[#plans - back + 1 + i] or last), "as it was after it")
		end
		check(#h.Redo == 0 and #h.Undo == back, "all of it done again")
		-- never in a fight, but for new ones
		st.Fight = true
		local id = next(st.Plan.Parts)
		check(id == nil or select(2, State.Change(st, { { Id = id } })) == State.Why.Fight, "nothing goes in a fight")
	end
	local h = History.New()
	History.Note(h, { Parts = { { Id = 1, To = {} } } })
	check(not History.Refused(h, true) and #h.Undo == 1 and History.Refused(h, true) and #h.Undo == 0, "nobody is stuck on a step")
	-- the size counts for all of them together
	local st = State.New(0)
	local l = {}
	for i = 1, 13 do l[i] = { To = { Shape = "Wall", X = -40 + (i % 7) * 8, Z = math.floor(i / 7) * 10, Level = 0, Turn = 0 } } end
	check(select(2, State.Change(st, l)) == State.Why.Full and count(st.Plan.Parts) == 0, "13 are too many")
	check(#State.Change(st, l, { Some = true }).Added == 12, "12 of them fit")
end

---------------------------------------------------------------- whole fights
local broke, fell, hits, raised = 0, 0, 0, 0
for s = 1, 60 do
	local _, list = Build(s, 45, { High = 0.45 })
	local st = State.New(200)
	for _, p in ipairs(list) do
		local id, why = State.Add(st, p, {})
		check(id == p.Id, function() return ("castle %d part %d %s: %s"):format(s, p.Id, p.Shape, tostring(why)) end)
	end
	for wave = 1, 3 do
		st.Fight = true
		local health = table.clone(st.Health)
		for _ = 1, 60 do
			-- the lowest parts take most hits, as from monsters
			local up = {}
			for id, p in pairs(st.Now.Parts) do if p.Level == 0 or random() < 0.1 then table.insert(up, id) end end
			table.sort(up)
			if #up == 0 then break end
			local id = up[random(1, #up)]
			local max, had, was = State.Max(st, id), st.Health[id], {}
			for i, p in pairs(st.Now.Parts) do was[i] = p.Level end
			local amount = random() < 0.3 and had * (1 - 1e-9) or max * (random() * 0.6)
			hits += 1
			if amount > 0 then
				local ev = State.Hit(st, id, amount)
				check(ev ~= nil, "it takes the hit")
				if amount < had then
					check(#ev.Broke == 0 and #ev.Fell == 0 and st.Now.Parts[id] ~= nil and near(st.Health[id], had - amount), "it stands to the last bit")
				else
					check(ev.Broke[1] == id and st.Health[id] == 0 and st.Now.Parts[id] == nil and st.Plan.Parts[id] ~= nil, "at 0 it goes, the plan stays")
					check(State.Hit(st, id, 1) == nil, "and takes no more hits")
					broke += #ev.Broke
					for _, i in ipairs(ev.Broke) do check(st.Health[i] == 0 and not st.Now.Parts[i], "broken is broken") end
					for _, f in ipairs(ev.Fell) do
						fell += 1
						local cost = math.min((f.From - f.To) * G.LevelStuds * FALL.DamagePerStud, FALL.MaxDamageFrac)
						check(f.From == was[f.Id] and st.Now.Parts[f.Id].Level == f.To and f.To < f.From, "down from where it was")
						check(st.Health[f.Id] > 0 and st.Health[f.Id] <= health[f.Id] - State.Max(st, f.Id) * cost + 1e-6, "a fall costs health")
					end
					local out = Graph.Stand(st.Now)
					for i in pairs(st.Now.Parts) do check(out[i] ~= nil, "nothing hangs in the air") end
					for i, p in pairs(st.Now.Parts) do
						check(not (p.Landed and p.Level == 0 and p.Shape == "Bridge"), "no bridge on the ground")
						if not table.find(ev.Fell, i) then check(p.Level <= was[i], "nothing goes up") end
					end
				end
			end
			for i, h in pairs(st.Health) do
				check(h <= health[i], "nothing heals in a fight")
				check((h > 0) == (st.Now.Parts[i] ~= nil), "what has health stands, what stands has health")
				health[i] = h
			end
		end
		st.Fight = false
		local ev = State.Raise(st)
		raised += #ev.Back
		check(count(st.Now.Parts) == #list, "all back")
		for id, p in pairs(st.Plan.Parts) do
			local q = st.Now.Parts[id]
			check(q ~= p and q.X == p.X and q.Z == p.Z and q.Level == p.Level and q.Turn == p.Turn and not q.Landed and near(st.Health[id], State.Max(st, id)), "back home and whole")
		end
	end
end
print(("%d hits, %d broken, %d fell and held, %d built up again"):format(hits, broke, fell, raised))

---------------------------------------------------------------- bodies
local function corners(cf, size)
	local out = {}
	for _, x in ipairs({ -1, 1 }) do for _, z in ipairs({ -1, 1 }) do table.insert(out, cf * V3(x * size.X / 2, 0, z * size.Z / 2)) end end
	return out
end
for _, shape in ipairs(B.Order) do
	local S = B.Shapes[shape]
	local item = Body.Item(shape, "Timber")
	check(item.Castle == shape and item.Category == "Structure" and item == Body.Item(shape, "Timber") and item ~= Body.Item(shape, "Marble"), shape .. ": item")
	check(Body.Item(shape, "Junk") == Body.Item(shape, B.Styles[1]), "a look there isn't")
	for turn = 0, 3 do
		local part = { Shape = shape, X = 5, Z = -7, Level = 1, Turn = turn }
		local cf, size = Body.Cells(part)
		local x0, y0, z0, x1, y1, z1 = G.Box(part)
		local lo, hi = V3(1e9, 0, 1e9), V3(-1e9, 0, -1e9)
		for _, p in ipairs(corners(cf, size)) do lo, hi = V3(math.min(lo.X, p.X), 0, math.min(lo.Z, p.Z)), V3(math.max(hi.X, p.X), 0, math.max(hi.Z, p.Z)) end
		check(math.abs(lo.X - x0) < 1e-3 and math.abs(hi.X - x1) < 1e-3 and math.abs(lo.Z - z0) < 1e-3 and math.abs(hi.Z - z1) < 1e-3, shape .. ": the box of its cells")
		check(math.abs(cf.Y - size.Y / 2 - y0) < 1e-3 and math.abs(cf.Y + size.Y / 2 - y1) < 1e-3, shape .. ": height")
		local h, hs = Body.Hitbox(part)
		check(math.abs(h.Y + hs.Y / 2 - y1) < 1e-3, shape .. ": its top")
		-- monsters stay out of all of it, and it isn't much bigger than what one sees
		local body = item.Solids or { { X = 0, Z = 0, W = hs.X, D = hs.Z } }
		for cx = 0, S.Cells[1] - 1 do
			for cz = 0, S.Cells[3] - 1 do
				local wp = cf * V3((cx + 0.5 - S.Cells[1] / 2) * CUBE, 0, (cz + 0.5 - S.Cells[3] / 2) * CUBE)
				local l = h:PointToObjectSpace(V3(wp.X, h.Y, wp.Z))
				local far = 1e9
				for _, b in ipairs(body) do
					local dx, dz = math.max(math.abs(l.X - b.X) - b.W / 2, 0), math.max(math.abs(l.Z - b.Z) - b.D / 2, 0)
					far = math.min(far, math.sqrt(dx * dx + dz * dz))
				end
				if S.Body == "Round" then far = math.max(math.sqrt(l.X * l.X + l.Z * l.Z) - hs.X / 2, 0) end
				if G.Outer(shape, cx, cz) then
					check(far < (S.Body == "Slant" and 2.5 or 1.6), function() -- (the tips of a slanted wall stick out a little)
						 return ("%s turn %d: cube %d, %d lies %.2f outside what monsters bump into"):format(shape, turn, cx, cz, far) end)
				end
			end
		end
		-- sight: boxes inside the hitbox's height
		for _, b in ipairs(item.Sight) do check(b.Y0 >= 0 and b.Y1 <= hs.Y + 1e-6 and b.W <= hs.X + 1e-6 and b.D <= hs.Z + 1e-6, shape .. ": sight") end
	end
end
check(Body.Standing(1) == 1 and Body.Standing(0) == 0 and Body.Standing(1e-9) == 1 / C.Stumps and Body.Standing(0.5) == 0.5 and Body.Standing(0.51) == 0.625, "how high it stands")

-- what one bumps into: the solids of the grid, ladders in their hatches, bars exactly where a doorway is
local function inThing(t, p)
	local l = t.CFrame:PointToObjectSpace(p)
	return math.abs(l.X) < t.Size.X / 2 and math.abs(l.Y) < t.Size.Y / 2 and math.abs(l.Z) < t.Size.Z / 2
end
local bars, ladders = 0, 0
for s = 1, 25 do
	local ix, list = Build(s, 40, { High = 0.45 })
	local ways = Ways.Of(ix, {})
	local gone = {}
	for _ = 1, 8 do gone[list[random(1, #list)].Id] = true end
	local left = {}
	for _, p in ipairs(list) do if not gone[p.Id] then table.insert(left, p) end end
	local shut = Ways.Bars(ways, function(id) return not gone[id] and 0 or nil end, Graph.Index(left))
	for _, p in ipairs(left) do
		local S, cuts = B.Shapes[p.Shape], ways.Cuts[p.Id]
		local half = V3(S.Cells[1], S.Cells[2], S.Cells[3]) / 2
		local function at(x, y, z) return (V3(x, y, z) - half) * CUBE end
		local whole, barred = Body.Things(p.Shape, cuts), Body.Things(p.Shape, cuts, shut[p.Id])
		local n = 0
		for _, t in ipairs(whole) do if t.Kind == "Solid" or t.Kind == "Wedge" then n += 1 end end
		check(n == #G.Solids(p.Shape, cuts), "every solid box is there")
		local up = 0
		for _, t in ipairs(whole) do
			if t.Kind == "Ladder" then
				up += 1
				ladders += 1
				local h = cuts.Up[up]
				local mid = t.CFrame.Position / CUBE + half
				check(mid.X - 1 >= h[1] and mid.X + 1 <= h[1] + B.Hatch and mid.Z - 1 >= h[2] and mid.Z + 1 <= h[2] + B.Hatch, "a ladder in its hatch")
				check(math.abs(t.Size.Y - S.Cells[2] * CUBE) < 1e-6 and t.Size.X == B.Ladder, "from its floor to the next one")
				-- one can stand on it: the rest of the hatch is wide enough for a player (2 studs)
				local free = B.Hatch * CUBE - B.Ladder
				check(h.Lean == nil or free >= 2.9, "room for a player beside the ladder")
			end
		end
		check(up == #cuts.Up, "a ladder for every hatch")
		local hits2 = 0
		for _, b in ipairs(shut[p.Id] or {}) do
			if not b.Down and not b.Pass then
				hits2 += 1
				local a = b.From + B.Door.Width / 2
				local q = b.Side == 1 and at(a, 6, 0.5) or b.Side == 3 and at(a, 6, S.Cells[3] - 0.5) or b.Side == 4 and at(0.5, 6, a) or at(S.Cells[1] - 0.5, 6, a)
				local before, after = false, false
				for _, t in ipairs(whole) do before = before or inThing(t, q) end
				for _, t in ipairs(barred) do after = after or inThing(t, q) end
				if S.Body == "Hollow" then check(not before and after, "bars close the doorway") end
			elseif b.Cut then
				local a = b.From + B.Door.Width / 2
				local q = b.Side == 1 and at(a, 6, 0.5) or b.Side == 3 and at(a, 6, S.Cells[3] - 0.5) or b.Side == 4 and at(0.5, 6, a) or at(S.Cells[1] - 0.5, 6, a)
				local after = false
				for _, t in ipairs(barred) do after = after or inThing(t, q) end
				check(not after, "a way out breaks open")
			end
		end
		bars += hits2
	end
end
print(("%d bars that hold, %d ladders"):format(bars, ladders))

-- hosts: no turret before a doorway, a ladder or in a gate; the middle of a round tower's side is flat enough
do
	local host = Body.HostOf("Room", "Stone", Body.Sides({ { 1, 9 }, { 2, 2 } }), Body.Rects({ { 9, 0, 15, 6 } }))
	check(#host.Doors == 2 and host.Doors[1].Face == "-Z" and near(host.Doors[1].U, 0) and near(host.Doors[2].U, (2 + 3 - 12) * CUBE), "doors")
	check(host.Doors[1].W == 4.5 and #host.Keep == 1 and near(host.Keep[1][1], -2.25 + C.KeepSlack) and near(host.Keep[1][2], -9 + C.KeepSlack), "kept free")
	local gate = Body.HostOf("Gate", "Stone", "", "")
	check(#gate.Doors == 2 and gate.Doors[1].W == 9, "a gate's passage")
	check(Body.HostOf("Bridge", "Stone", "", "").Mode == "Top" and Body.HostOf("Bridge", "Stone", "", "").Y == 2.25, "a bridge is its deck")
	local slanted = Body.HostOf("SlantWall", "Stone", "", Body.Rects({ { 0, 0, 6, 6 } }))
	check(slanted.X > 15 and slanted.Z < 5.5 and slanted.Keep[1][1] < -slanted.X / 2 + 6, "a slanted wall lies along its own wall")
end

---------------------------------------------------------------- cost
do
	local _, list = Build(5, 60, { High = 0.45 })
	local st = State.New(200)
	for _, p in ipairs(list) do State.Add(st, p, {}) end
	st.Fight = true
	local t = os.clock()
	for i = 1, 20000 do State.Hit(st, list[i % #list + 1].Id, 1e-6) end
	print(("a hit that breaks nothing: %.2f us (Lune, no native code)"):format((os.clock() - t) / 20000 * 1e6))
end
done()
