-- Snow Globe (Shared.Turrets.SnowGlobe): snow clouds fly from it and burst over the crowd; every Act.ShakeEvery seconds a dome of glass
-- comes down over the thickest of it and the lane in there is upside down: who his Grit lets go falls up (held, kind "Upside",
-- drawn by TurretFx.Held), bumps his head on the glass, and falls down again. The ground stays where it is. Who is too heavy
-- (bosses, Tanks) gets the same hits from the snow.
-- Shows: Snow(from, to, seconds); Flurry(where, monsters hit); Shake(where, seconds until it turns over, seconds they are up); Bump(where, monsters hit);
--   Fall(where, monsters hit).
local V3 = Vector3.new
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
local SnowGlobe = {}

function SnowGlobe.Start(t)
	t.Next, t.Busy = os.clock() + 2, 0
end
function SnowGlobe.WaveStart(t)
	t.Next = os.clock() + 2
end

local function living(list)
	local out = {}
	for _, m in ipairs(list) do if m.Health > 0 then table.insert(out, m) end end
	return out
end

local function shake(t, now, m, aim)
	local A = t.A
	if m then aim = ActAim.Crowd(t, m, A.Radius, A.Warn) end
	t:Aim(aim)
	local at = t:Ground(aim.X, aim.Z)
	t.Next, t.Busy = now + A.ShakeEvery, now + A.Warn + A.Up
	local shot = t:Shot(t:Budget(A.ShakeEvery) * A.ShakeShare)
	t:Show("Shake", at, A.Warn, A.Up)
	t:Later(A.Warn, function()
		local list = t:Near(at + V3(0, 1, 0), A.Radius)
		for _, o in ipairs(list) do t:Hold(o, "Upside", A.Up) end
		t:Later(A.Up * 0.35, function()
			t:Show("Bump", at, (t:Share(living(list), shot.Total * A.TopShare, { Shot = shot, From = at })))
		end)
		t:Later(A.Up, function()
			t:Show("Fall", at, (t:Share(living(list), shot.Left, { Shot = shot, Kind = "Snow", From = at + V3(0, 30, 0) })))
			t:Done(shot)
		end)
	end)
end

function SnowGlobe.Act(t, now)
	local A = t.A
	local m, aim = t:Pick("Pack", A.Radius)
	if not aim then return nil end
	if now >= t.Next then
		shake(t, now, m, aim)
		return A.Every
	end
	-- (while it is upside down the snow comes out of it by itself; the head stays on the lane it shakes)
	local from = now < t.Busy and t.Pos + V3(0, 4, 0) or t:Aim(aim)
	if m then aim = ActAim.Crowd(t, m, A.SnowRadius, A.SnowFly) end
	local at = t:Ground(aim.X, aim.Z)
	t:Show("Snow", from, at, A.SnowFly)
	local spend = t:Budget(A.Every) * A.SnowShare
	t:Later(A.SnowFly, function()
		t:Show("Flurry", at, (t:Blast(at + V3(0, 1, 0), A.SnowRadius, spend, { Kind = "Snow", From = at + V3(0, 20, 0) })))
	end)
	return A.Every
end

return SnowGlobe
