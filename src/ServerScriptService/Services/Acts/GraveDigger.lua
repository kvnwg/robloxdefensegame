-- Grave Digger (Shared.Turrets.GraveDigger): somebody within reach of the shovel: a swing through everyone in front of him. Else he flings
-- a gravestone at the crowd. He counts who dies near him, whoever did it: every tenth gets up where it fell and goes for the others,
-- a helper (Services.TurretHelpers: they share the soldiers' caps) that hits from his purse until the wave is over.
-- Shows: Swing(where he aims, seconds until it hits); Whack(where, monsters hit); Fling(from, to, seconds in the air); Smash(where, monsters hit);
--   Rise(number, where, seconds it climbs out, how big it was, out of which grave?, who lies down for it?); Dead(number, from, a monster or its home, studs a second, seconds it stays out
--   at most); Claw(number, the monster); Rest(number, where).
-- Piloted (Pilot): he walks about in the lane and swings the shovel once round himself; hit five and one of them goes under, and every tenth that dies near
-- the graveyard gets a grave where it fell instead of getting up by itself; a blow beside a grave digs it up.
--   Leap(to, seconds; no `to`: home); Whirl(where he is, monsters hit, graves dug up); Grave(number, where, how big, the one that goes for it?); Sunk(number; none: all of them)
-- State: Count = how many have died since the last one got up (0 to 9); Walk = where he is while he walks about.
local V3 = Vector3.new
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
local EnemyService = require(script.Parent.Parent.EnemyService)
local PilotMoves = require(game:GetService("ReplicatedStorage").Shared.Util.PilotMoves)
local GraveDigger = {}

local function count(t, n)
	t.Count = n
	t:Set("Count", n)
end

local function rise(t, at, size, grave, rests)
	local Z = t.A.Dead
	if not t:Room(Z.Most) then return false end
	local target
	local h = t:Send({ Say = "Dead", At = at, Speed = Z.Speed, Delay = Z.Rise, Life = Z.Life, Reach = Z.Reach, Most = Z.Most,
		OnReach = function(h, m)
			local now = os.clock()
			if now >= (t.Clawed or 0) then -- (eight of them would be sixteen words a second)
				t.Clawed = now + 0.6
				t:Show("Claw", h.No, m.Model)
			end
			t:Hurt(m, t:Budget(Z.Share * Z.Hit), { From = h.At })
			return m.Health > 0 and Z.Hit or 0.15
		end,
		OnHome = function(h) t:Show("Rest", h.No, h.At) end,
	})
	target = h
	if target then t:Show("Rise", target.No, at, Z.Rise, size, grave, rests) end
	return target ~= nil
end

---------------------------------------------------------------- graves (piloted)
local function flat(a, b) return math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2) end

local function bury(t, at, size)
	local P, S = t.A.Pilot, t.Stones
	for _, s in ipairs(S) do if flat(s.At, at) < P.Apart then return false end end
	local old = #S >= P.Most and table.remove(S, 1).No or nil
	t.Buried = (t.Buried or 0) + 1
	table.insert(S, { No = t.Buried, At = at, Ripe = os.clock() + P.Ripe, Size = size })
	t:Show("Grave", t.Buried, at, size, old)
	return true
end
local function sink(t)
	if #(t.Stones or {}) > 0 then t:Show("Sunk") end
	t.Stones = {}
end

function GraveDigger.Start(t)
	count(t, 0)
	t.Stones = {}
	t.Listen = EnemyService.Died.Event:Connect(function(m, byPlayer)
		if not byPlayer then return end
		local at = m.Ground or m.Position
		if V3(at.X - t.Foot.X, 0, at.Z - t.Foot.Z).Magnitude > t.A.Near then return end
		if t.Count + 1 < t.A.Every10 then
			count(t, t.Count + 1)
		elseif t.Walk then
			if bury(t, t:Ground(at.X, at.Z), math.clamp(m.Data.Size or 1, 0.8, 2)) then count(t, 0) end
		elseif rise(t, t:Ground(at.X, at.Z), math.clamp(m.Data.Size or 1, 0.8, 2)) then
			count(t, 0)
		end -- (no room: the next one)
	end)
end

function GraveDigger.Stop(t)
	if t.Listen then t.Listen:Disconnect() end
	t.Listen = nil
end

function GraveDigger.WaveEnd(t)
	for _, h in ipairs(table.clone(t:Helpers())) do
		t:Dismiss(h)
		t:Show("Rest", h.No, h.At)
	end
	sink(t)
	count(t, 0)
end

local function near(t, aim)
	local A = t.A
	local f, d = t.Foot, V3(aim.X - t.Foot.X, 0, aim.Z - t.Foot.Z)
	d = d.Magnitude > 0.1 and d.Unit or t.Front
	local out, cos = {}, math.cos(math.rad(A.Arc))
	for _, m in ipairs(t:Seen(A.Swing)) do
		local to = V3(m.Position.X - f.X, 0, m.Position.Z - f.Z)
		if f.Y - m.Position.Y < A.SwingHigh and (to.Magnitude < 3 or to.Unit:Dot(d) > cos) then table.insert(out, m) end
	end
	return out
end

function GraveDigger.Act(t)
	local A = t.A
	local m, aim = t:Pick("Closest")
	if not aim then return nil end
	if #near(t, aim) > 0 then
		t:Aim(aim)
		t:Show("Swing", aim, A.Windup)
		local spend = t:Budget(A.Every)
		t:Later(A.Windup, function()
			t:Show("Whack", aim, (t:Share(near(t, aim), spend, { From = t.Pos })))
		end)
		return A.Every
	end
	m, aim = t:Pick("Pack", A.Pack)
	if not aim then return nil end
	local from = t:Aim(aim)
	t:Show("Swing", aim, A.Windup)
	t:Later(A.Windup, function()
		local air = math.max((aim - from).Magnitude / A.FlySpeed, A.FlyMin)
		local to = m and m.Health > 0 and ActAim.Crowd(t, m, A.Pack, air) or aim
		to = t:Ground(to.X, to.Z)
		local spend = t:Budget(A.Every)
		t:Show("Fling", from, to, air)
		t:Later(air, function()
			t:Show("Smash", to, (t:Blast(to + V3(0, 1, 0), A.Blast, spend, { From = from })))
		end)
	end)
	return A.Every
end

---------------------------------------------------------------- piloted
local Pilot = {}
GraveDigger.Pilot = Pilot

function Pilot.Start(t, p)
	local P, to = t.A.Pilot, p:Spot(t)
	local dir = V3(to.X - t.Foot.X, 0, to.Z - t.Foot.Z)
	dir = dir.Magnitude > 1 and dir.Unit or t.Front
	local at = t:Edge(dir) + dir * (P.Body + 1.5)
	at = t:Ground(at.X, at.Z)
	t.Walk = { X = at.X, Z = at.Z, VX = 0, VZ = 0, At = at, From = os.clock() + P.Leap, Ready = 0, Tell = 0 }
	t:Set("Walk", at)
	t:Show("Leap", at, P.Leap)
end
function Pilot.Rest(t)
	t.Walk = nil
	t:Set("Walk", nil)
	t:Show("Leap", nil, t.A.Pilot.Leap)
	sink(t)
	t.Next = math.max(t.Next or 0, os.clock() + t.A.Pilot.Leap + 0.2)
end

local function around(t, at, r)
	local out = {}
	for _, m in ipairs(t:Seen()) do
		if flat(m.Position, at) <= r + m.Radius and math.abs(m.Position.Y - at.Y) < t.A.SwingHigh then table.insert(out, m) end
	end
	return out
end

local function whirl(t, p, now)
	local W, P = t.Walk, t.A.Pilot
	W.Want, W.Ready = nil, now + P.Next
	local hit, all = around(t, W.At, P.Radius), {}
	for _, m in ipairs(t:Seen()) do table.insert(all, m.Position) end
	local _, best = PilotMoves.Spots(all, P.Radius, 1)
	-- the graves beside him
	local dug = 0
	for i = #t.Stones, 1, -1 do
		local s = t.Stones[i]
		if dug < P.Dug and now >= s.Ripe and flat(s.At, W.At) <= P.DigIn then
			table.remove(t.Stones, i)
			local h = not t:Room(t.A.Dead.Most) and t:Helpers()[1] or nil -- (the one that has been up longest lies down for it)
			if h then t:Dismiss(h) end
			if rise(t, s.At, s.Size, s.No, h and h.No) then dug += 1 else t:Show("Sunk", s.No) end
		end
	end
	t:Show("Whirl", W.At, #hit, dug)
	if #hit + dug == 0 then
		p:Score(0, P.Score.Miss)
		return
	end
	local n = 0 -- (as the best place is counted)
	for _, m in ipairs(hit) do if flat(m.Position, W.At) <= P.Radius then n += 1 end end
	p:Score(math.min((n + P.Worth * dug) / math.clamp(best, 1, P.Full), 1) ^ P.Sharp, P.Score.Hit)
	if #hit == 0 then return end
	if #hit >= P.Bury then
		local low = hit[1]
		for _, m in ipairs(hit) do if not m.Data.IsBoss and m.Health < low.Health then low = m end end
		bury(t, t:Ground(low.Position.X, low.Position.Z), 1)
	end
	t:Share(hit, t:Budget(p:Due(t)), { From = W.At })
	for _, m in ipairs(hit) do
		if m.Health > 0 and not m.Data.IsBoss then
			local out = V3(m.Ground.X - W.X, 0, m.Ground.Z - W.Z)
			t:Move(m, m.Ground + (out.Magnitude > 0.1 and out.Unit or t.Front) * P.Knock, P.Toss, P.Fly)
		end
	end
end

function Pilot.Press(t, p, now)
	local W = t.Walk
	if not W then return end
	if now >= W.From and now >= W.Ready - 0.05 then whirl(t, p, now) else W.Want = now end
end

function Pilot.Step(t, p, now, dt)
	local W, P = t.Walk, t.A.Pilot
	if not W or now < W.From then return end
	local to = p:Spot(t)
	PilotMoves.Walk(W, to.X, to.Z, dt, P, function(x, z, dx, dz, max)
		local at, n = t:Bounce(V3(x, W.At.Y + 1, z), V3(dx, 0, dz), max, P.Body, true)
		if not at then return nil end
		return math.sqrt((at.X - x) ^ 2 + (at.Z - z) ^ 2), n.X, n.Z
	end)
	W.At = t:Ground(W.X, W.Z)
	if W.Want and now >= W.Ready then
		if now - W.Want < 0.6 then whirl(t, p, now) else W.Want = nil end
	end
	if now >= W.Tell then
		W.Tell = now + P.Tell
		t:Set("Walk", V3(math.round(W.At.X * 10) / 10, math.round(W.At.Y * 10) / 10, math.round(W.At.Z * 10) / 10))
	end
end

return GraveDigger
