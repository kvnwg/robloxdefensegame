-- The Junk Cannon (Shared.Turrets.JunkCannon): lobs one piece of junk at a time into the crowd. It comes down, hits everybody round it
-- and bounces on away from the castle, how often and how far depends on what it is. t:Junk() is the next item its owner's full
-- bag deleted: a Common is a pebble, an Epic or rarer a bomb, else a block (a structure) or a cog (a turret). None: boots and pans.
-- The damage of a shot is always the same, shared out evenly over its bounces: the crowd where it first comes down sets it (shot.Of).
-- Shows: Fire(what it is, the item's id or false, from, where it comes down each time, seconds in the barrel, seconds in the air,
--   seconds between two bounces). State Full: how many items are waiting (0 to 4).
-- Piloted (Act.Pilot): its junk (Pilot.Pieces of them, each with a number) lies on the lane. While the button is held it draws up what lies round
-- the pointer, one after the other; let go and all it has comes down there at once: the more, the wider and stronger. Then they lie there
-- again. Held for too long it sneezes: all over the place.
-- Shows: Spill(what each is, the items' ids or false, where each lies, seconds); Nozzle(where it draws, the numbers it drew up just now);
--   Salvo(their numbers, where, where each lies then, studs round it, a sneeze?); Mine(number, what it is now, the item's id): an item your
--   bag deleted takes its place; Puff(): nothing in it; Tidy(): nobody at it any more, they go away.
local Shared = game:GetService("ReplicatedStorage").Shared
local ActAim = require(Shared.Util.ActAim)
local ActPath = require(Shared.Util.ActPath)
local ItemCatalog = require(Shared.Util.ItemCatalog)
local Rarities = require(Shared.Data.Rarities)
local PilotMoves = require(Shared.Util.PilotMoves)
local JunkCannon = {}

function JunkCannon.Start(t) t.Shots = 0 end

local function sortOf(t, id: string?): string
	local item = id and ItemCatalog.Get(id)
	if not item then return t.A.Trash[t.Shots % #t.A.Trash + 1] end
	local tier = Rarities.ById[item.Rarity].Order
	if tier >= t.A.Bomb then return "Bomb" elseif tier == 1 then return "Pebble" end
	return item.Category == "Structure" and "Block" or "Cog"
end

function JunkCannon.Act(t)
	local A = t.A
	local m, aim = t:Pick("Pack", 7)
	if not aim then return nil end
	local id, left = t:Junk()
	t.Shots += 1
	t:Set("Full", math.min(left, 4))
	local sort = sortOf(t, id)
	local S = A.Sorts[sort]
	if m then aim = ActAim.Crowd(t, m, 7, A.Load + A.Fly) end
	local from = t:Aim(aim)
	-- it bounces on away from the castle, not into a wall
	local at = t:Ground(aim.X, aim.Z)
	local points = { at }
	if S.Bounces > 1 then
		local way = t:Path(at, Vector3.new(at.X - t.Foot.X, 0, at.Z - t.Foot.Z), S.Step * (S.Bounces - 1), 1, 0)
		local far = ActPath.Length(way)
		for i = 2, S.Bounces do points[i] = ActPath.At(way, math.min(S.Step * (i - 1), far)) end
	end
	t:Show("Fire", sort, id, from, points, A.Load, A.Fly, S.Gap)
	local shot = t:Shot(t:Budget(A.Every))
	for i, p in ipairs(points) do
		t:Later(A.Load + A.Fly + S.Gap * (i - 1), function()
			if i == 1 then shot.Of = #t:Near(p, A.Around) end
			-- shared by the bounces that find somebody; what one couldn't use, the next ones have
			local more = 0
			for j = i + 1, #points do if #t:Near(points[j], S.Radius) > 0 then more += 1 end end
			t:Blast(p, S.Radius, shot.Left / (more + 1), { Shot = shot, Kind = "Junk", From = from })
			if i == #points then t:Done(shot) end
		end)
	end
	return A.Every
end

---------------------------------------------------------------- piloted
local Pilot = {}
JunkCannon.Pilot = Pilot

-- where a piece comes to lie: from where it came down on, never in a wall, and never where the draught doesn't get to
local function lies(t, x: number, z: number, dx: number, dz: number, on: number): Vector3
	local way = t:Path(t:Ground(x, z), Vector3.new(dx, 0, dz), on, 1, 1)
	local at = ActPath.At(way, math.min(on, ActPath.Length(way)))
	local ox, oz = at.X - t.Foot.X, at.Z - t.Foot.Z
	local far = math.sqrt(ox * ox + oz * oz) / (t.Range * 0.94)
	return far > 1 and t:Ground(t.Foot.X + ox / far, t.Foot.Z + oz / far) or at
end

function Pilot.Start(t, p)
	local P, L = t.A.Pilot, { In = {}, Sucks = 0, FreeAt = 0, Tell = 0, New = {}, X = p.X, Z = p.Y }
	t.Heap = L
	local front = math.atan2(-t.Front.X, -t.Front.Z)
	local sorts, ids, spots = {}, {}, {}
	for i = 1, P.Pieces do
		t.Shots += 1
		local id = i <= 4 and t:Junk() or nil
		-- all over the front, each in a field of its own
		local a = front + 1.9 * ((i * 0.618) % 1 - 0.5)
		local d = t.Range * (P.Spill[1] + (P.Spill[2] - P.Spill[1]) * ((i * 0.414 + 0.2) % 1))
		local at = lies(t, t.Foot.X - math.sin(a) * d, t.Foot.Z - math.cos(a) * d, -math.sin(a), -math.cos(a), 1)
		L[i] = { X = at.X, Z = at.Z, From = os.clock() + P.Out }
		sorts[i], ids[i], spots[i] = sortOf(t, id), id or false, at
	end
	t:Show("Spill", sorts, ids, spots, P.Out)
end

-- all it has goes to x, z (studs from its foot)
local function fire(t, p, now: number, sneeze: boolean?)
	local A, P, L = t.A, t.A.Pilot, t.Heap
	local n, list = #L.In, L.In
	L.In, L.Sucks, L.First, L.FreeAt = {}, 0, nil, now + P.Next
	t:Set("Full", 0)
	if n == 0 then
		t:Show("Puff")
		if p.Playing then p:Score(0, P.Score.Puff) end
		return
	end
	local at = t:Ground(t.Foot.X + p.X, t.Foot.Z + p.Y)
	local from = t:Aim(at)
	local wide = (P.Wide[1] + (P.Wide[2] - P.Wide[1]) * n / P.Pieces) * (sneeze and P.Sneeze or 1)
	local id = t:Junk() -- (what your bag deleted meanwhile)
	if id then t:Show("Mine", list[1], sortOf(t, id), id) end
	local spots = {}
	for i, k in ipairs(list) do
		local dx, dz = PilotMoves.Scatter(i, n, wide * 0.85)
		local on = P.On[1] + (P.On[2] - P.On[1]) * ((k * 0.618) % 1)
		local lie = lies(t, at.X + dx, at.Z + dz, dx, dz, on)
		spots[i] = lie
		L[k].X, L[k].Z, L[k].From, L[k].In = lie.X, lie.Z, now + P.Fly + P.Ripple + P.Lie, nil
	end
	t:Show("Salvo", list, at, spots, wide, sneeze or false)
	-- it is one hit in three ripples, the same for every sort
	local shot, best = t:Shot(p:Due(t)), 0
	for i = 0, 2 do
		t:Later(P.Fly + P.Ripple * i / 2, function()
			if i == 0 then
				local near = t:Near(at, wide)
				shot.Of, best = #near, #near
				-- as good as the thickest place there is
				local _, _, most = PilotMoves.Thickest(t:Seen(), t.Foot.X, t.Foot.Z, 0, math.pi, t.Range, wide)
				if p.Playing then
					p:Score(math.min(best / math.clamp(most, 1, P.Good), 1) ^ 1.5 * math.min(n / P.Enough, 1), sneeze and P.Score.Sneeze or P.Score.Fire)
				end
			end
			t:Blast(at, wide, shot.Left / (3 - i), { Shot = shot, Kind = "Junk", From = from })
			if i == 2 then t:Done(shot) end
		end)
	end
end

function Pilot.Press(t, _, now)
	t.Heap.On = math.max(now, t.Heap.FreeAt)
end

function Pilot.Release(t, p, now)
	if not t.Heap.On then return end -- (it sneezed)
	t.Heap.On = nil
	fire(t, p, now)
end

function Pilot.Step(t, p, now, dt)
	local P, L = t.A.Pilot, t.Heap
	local ax, az = L.X, L.Z
	L.X, L.Z = p.X, p.Y
	local at = t:Ground(t.Foot.X + p.X, t.Foot.Z + p.Y)
	t:Aim(at)
	if not L.On and p.Held and now >= L.FreeAt + P.Sorry then L.On = now end -- (the button is still down after a sneeze: on it goes)
	if not L.On or now < L.On then return end
	-- what lies near the way the pointer took since the last step, the nearest first
	L.Sucks = math.min(L.Sucks + dt / P.Gulp, 2)
	while L.Sucks >= 1 and #L.In < P.Pieces do
		local best, bestD
		for i = 1, P.Pieces do
			local c = L[i]
			if not c.In and now >= c.From then
				local d = PilotMoves.Off(c.X - t.Foot.X, c.Z - t.Foot.Z, ax, az, p.X, p.Y)
				if d <= P.Nozzle and d < (bestD or math.huge) then best, bestD = i, d end
			end
		end
		if not best then break end
		L.Sucks -= 1
		L[best].In = true
		table.insert(L.In, best)
		table.insert(L.New, best)
		L.First = L.First or now
		t:Set("Full", math.min(math.ceil(#L.In / 3), 4))
	end
	if now >= L.Tell then
		L.Tell = now + 0.15
		if #L.New > 0 or not L.Said or (L.Said - at).Magnitude > 1 or now >= L.SaidAt + 0.45 then
			L.Said, L.SaidAt = at, now
			t:Show("Nozzle", at, L.New)
			L.New = {}
		end
	end
	if L.First and now - L.First >= P.Choke then
		L.On = nil
		fire(t, p, now, true)
	end
end

-- what it has goes off, and the rest is swept up
function Pilot.Rest(t, p)
	local L = t.Heap
	if L and #L.In > 0 then fire(t, p, os.clock()) end
	t.Heap = nil
	t:Show("Tidy")
end

return JunkCannon
