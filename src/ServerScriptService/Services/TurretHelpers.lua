-- TurretHelpers: what comes out of a new turret on its own feet (chickens, gnomes; later the Grave Digger's dead, a boss on a
-- leash; user request 2026-12-31, "replace all previous turrets with these ideas"). An act sends one out with t:Send; it goes for
-- monster after monster, does there what the act says, and comes home or falls. How to use it: TURRET-BUILD.md "Helpers".
--   * Straight lines at an even speed (Util.HelperMath), no physics, no Instances here: clients draw them from one message for
--     every new way they take (Say(number, from, a monster or a point, studs a second, seconds it stays out at most)).
--   * What they do to monsters is the turret's own t:Hurt / t:Blast out of its purse, under the same limits as anything else.
--   * Monsters never stop or turn for them. Ones with Hearts fall when walking monsters touched them for so long (added up over
--     every monster that does; a boss counts Boss times).
--   * They share the soldiers' caps (Data.Barracks MaxPerPlayer / MaxPerServer): each counts as Cost of a soldier. A turret may
--     always have Least of them, so a cap never makes it useless.
-- Numbers: Data.TurretActRules Helpers.
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Data, Util = Shared:WaitForChild("Data"), Shared:WaitForChild("Util")
local H = require(Data:WaitForChild("TurretActRules")).Helpers
local Barracks = require(Data:WaitForChild("Barracks"))
local HelperMath = require(Util:WaitForChild("HelperMath"))
local EnemyService = require(script.Parent.EnemyService)
local V3 = Vector3.new

local TurretHelpers = {}
local out = {} -- [t] = its helpers that are out

-- BarracksService puts its own count here: fn(player) -> his living soldiers, everybody's
TurretHelpers.Soldiers = nil

---------------------------------------------------------------- how many
-- What a player's helpers, and everybody's, count for in the soldiers' caps.
function TurretHelpers.Weight(owner): (number, number)
	local mine, all = 0, 0
	for t, list in pairs(out) do
		all += #list
		if t.Owner == owner then mine += #list end
	end
	return mine * H.Cost, all * H.Cost
end

-- May this turret send out one more (it wants at most `most` at once)?
function TurretHelpers.Room(t, most: number?): boolean
	local n = out[t] and #out[t] or 0
	if n >= math.min(most or H.PerTurret, H.PerTurret) then return false end
	if n < H.Least then return true end
	local mine, all = TurretHelpers.Weight(t.Owner)
	local his, everybody = 0, 0
	if TurretHelpers.Soldiers then his, everybody = TurretHelpers.Soldiers(t.Owner) end
	return his + mine + H.Cost <= Barracks.MaxPerPlayer and everybody + all + H.Cost <= Barracks.MaxPerServer
end

function TurretHelpers.List(t)
	return out[t] or {}
end

---------------------------------------------------------------- one helper
local function alive(m)
	return m ~= nil and not m.Gone and EnemyService:GetEnemies()[m.Model] == m
end

-- the nearest monster it can walk to that no other helper of the turret goes for (or, with none like that, any): one the turret
-- sees, on foot, with no building between
local function nearest(t, h)
	local taken = {}
	for _, x in ipairs(out[t]) do if x ~= h and x.Target then taken[x.Target] = (taken[x.Target] or 0) + 1 end end
	local aim = t:Manned()
	local best, bestD
	for _, m in ipairs(t:Seen()) do
		if not m.Data.Flying and not (h.Shun and h.Shun[m]) then
			local g = aim or h.At
			local dx, dz = m.Ground.X - g.X, m.Ground.Z - g.Z
			local d = math.sqrt(dx * dx + dz * dz) + (taken[m] or 0) * H.Apart
			if d < (bestD or math.huge) then
				local way = m.Ground - h.At
				if not t:Bounce(h.At + V3(0, 1, 0), way, math.max(V3(way.X, 0, way.Z).Magnitude - m.Radius, 0.1)) then best, bestD = m, d end
			end
		end
	end
	return best
end

local function say(t, h, to)
	t:Show(h.Say, h.No, h.At, to, h.Speed, math.max(h.Ends - os.clock(), 0) + H.HomeSeconds)
end

local function go(t, h, m, now)
	h.Target, h.Homing = m, m == nil
	h.Ask = now + H.Ask
	say(t, h, m or h.Home)
end

-- Sends one out. o = {
--   Say = the show message for its ways, Speed (studs a second), Life (seconds it stays out at most),
--   At (where it comes down; without it: just outside the building, in front), Home (where it goes at the end; without it: At),
--   Delay (seconds before it runs: it hops down), Reach (studs from a monster's edge at which it is there), Hearts (nil: can't fall),
--   Most (at most so many of this turret out at once), Next = fn(h, now) -> the monster to go for (without it: the nearest),
--   OnReach = fn(h, m, now) -> seconds till it does something again (nil or 0: it looks for another one), OnFall = fn(h), OnHome = fn(h) }
-- Returns the helper { No, At, Target, ... } (your own fields are welcome) or nil when no more may go out.
function TurretHelpers.Send(t, o)
	if not TurretHelpers.Room(t, o.Most) then return nil end
	local now = os.clock()
	t._helped = (t._helped or 0) + 1
	local h = table.clone(o)
	h.No, h.At = t._helped, o.At or t:Edge(t.Front)
	h.Home = o.Home or h.At
	h.From = now + (o.Delay or 0)
	h.Ends = h.From + (o.Life or 10)
	h.Wait, h.Felt, h.Hurt = 0, now, 0
	local list = out[t] or {}
	out[t] = list
	table.insert(list, h)
	return h
end

-- It is gone (fallen, home, gone up in smoke): no message, the act says what it looks like.
function TurretHelpers.Drop(t, h)
	local list = out[t]
	local i = list and table.find(list, h)
	if not i then return end
	table.remove(list, i)
	h.Out = true
	if #list == 0 then out[t] = nil end
end

local function touched(t, h, now)
	local n = 0
	for _, m in ipairs(t:Near(h.At + V3(0, 1, 0), H.Touch)) do
		if not m.Data.Flying then n += m.Data.IsBoss and H.Boss or 1 end
	end
	h.Hurt += n * (now - h.Felt)
	h.Felt = now
	return h.Hurt >= h.Hearts
end

local function step(t, h, now, dt)
	if now < h.From then return end
	if h.Hearts and now - h.Felt >= H.Feel and touched(t, h, now) then
		TurretHelpers.Drop(t, h)
		if h.OnFall then h.OnFall(h) end
		return
	end
	if now >= h.Ends and not h.Homing then
		go(t, h, nil, now)
	elseif not h.Homing and not alive(h.Target) or h.Homing and now >= h.Ask and now < h.Ends then
		if not h.Target or now >= h.Ask then
			local m
			if h.Next then m = h.Next(h, now) else m = nearest(t, h) end
			if m or not h.Homing then go(t, h, m, now) end
			h.Ask = now + H.Ask
		end
	end
	if h.Out or now < h.Wait then return end
	local m = h.Target
	local to = m and m.Ground or h.Homing and h.Home
	if not to or m and not alive(m) then return end
	local x, z, there = HelperMath.Walk(h.At.X, h.At.Z, to.X, to.Z, m and m.Radius + (h.Reach or 1) or 0.3, h.Speed * dt)
	h.At = t:Ground(x, z)
	if not there then return end
	if h.Homing then
		TurretHelpers.Drop(t, h)
		if h.OnHome then h.OnHome(h) end
		return
	end
	local rest = h.OnReach and h.OnReach(h, m, now)
	if type(rest) == "number" and rest > 0 then
		h.Wait = now + rest
	elseif not h.Out then
		h.Target, h.Ask = nil, now
	end
end

-- 30 times a second (TurretActs).
function TurretHelpers.Step(t, now: number, dt: number)
	for _, h in ipairs(table.clone(out[t] or {})) do
		if not h.Out then step(t, h, now, dt) end
	end
end

-- The turret went: so do they.
function TurretHelpers.Clear(t)
	for _, h in ipairs(out[t] or {}) do h.Out = true end
	out[t] = nil
end

TurretHelpers.Nearest = nearest

return TurretHelpers
