-- Grave Digger (Shared.Turrets.GraveDigger): somebody within reach of the shovel: a swing through everyone in front of him. Else he flings
-- a gravestone at the crowd. He counts who dies near him, whoever did it: every tenth gets up where it fell and goes for the others,
-- a helper (Services.TurretHelpers: they share the soldiers' caps) that hits from his purse until the wave is over.
-- Shows: Swing(where he aims, seconds until it hits); Whack(where, monsters hit); Fling(from, to, seconds in the air); Smash(where, monsters hit);
--   Rise(number, where, seconds it climbs out, how big it was); Dead(number, from, a monster or its home, studs a second, seconds it stays out
--   at most); Claw(number, the monster); Rest(number, where).
-- State: Count = how many have died since the last one got up (0 to 9).
local V3 = Vector3.new
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
local EnemyService = require(script.Parent.Parent.EnemyService)
local GraveDigger = {}

local function count(t, n)
	t.Count = n
	t:Set("Count", n)
end

local function rise(t, at, size)
	local Z = t.A.Dead
	if not t:Room(Z.Most) then return false end
	local target
	local h = t:Send({ Say = "Dead", At = at, Speed = Z.Speed, Delay = Z.Rise, Life = Z.Life, Reach = Z.Reach, Most = Z.Most,
		OnReach = function(h, m)
			t:Show("Claw", h.No, m.Model)
			t:Hurt(m, t:Budget(Z.Share * Z.Hit), { From = h.At })
			return m.Health > 0 and Z.Hit or 0.15
		end,
		OnHome = function(h) t:Show("Rest", h.No, h.At) end,
	})
	target = h
	if target then t:Show("Rise", target.No, at, Z.Rise, size) end
	return target ~= nil
end

function GraveDigger.Start(t)
	count(t, 0)
	t.Listen = EnemyService.Died.Event:Connect(function(m, byPlayer)
		if not byPlayer then return end
		local at = m.Ground or m.Position
		if V3(at.X - t.Foot.X, 0, at.Z - t.Foot.Z).Magnitude > t.A.Near then return end
		if t.Count + 1 < t.A.Every10 then
			count(t, t.Count + 1)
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

return GraveDigger
