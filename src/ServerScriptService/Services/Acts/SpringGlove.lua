-- Spring Glove (Shared.Turrets.SpringGlove): pulls back, shoots out along a straight line (a wall stops it) and hits the monster
-- it went for; that one flies back and knocks into those behind it, who take the rest of the punch when it lands.
-- Shows: Punch(where to, seconds it pulls back, seconds it shoots out); Pow(where the glove hit, or false: nobody);
--   Crash(where the monster landed, how many it knocked into).
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
local V3 = Vector3.new
local SpringGlove = {}

local function hit(t, shot, target, at)
	local A = t.A
	-- whoever is at the glove: the one it went for, else the nearest there
	local near = t:Near(at, A.Wide)
	local m = target and table.find(near, target) and target or near[1]
	if not m then
		t:Done(shot)
		t:Show("Pow", false)
		return
	end
	local where = m.Position
	t:Hurt(m, shot.Total * (m.Data.IsBoss and 1 or A.Fist), { Shot = shot, Single = true })
	t:Show("Pow", where)
	local away = V3(where.X - t.Foot.X, 0, where.Z - t.Foot.Z)
	away = away.Magnitude > 0.5 and away.Unit or t.Front
	local function crash(spot)
		local n = t:Blast(spot, A.Crash, shot.Left, { Shot = shot })
		t:Done(shot)
		if n > 0 then t:Show("Crash", spot, n) end
	end
	if m.Health > 0 and t:Move(m, m.Ground + away * A.Throw, A.Arc, A.Air, { Flip = true, OnLand = function(s) crash(s.Ground) end }) > 0 then return end
	crash(where) -- (too heavy, or down: the ones round it take the rest)
end

function SpringGlove.Act(t)
	local A = t.A
	local target, aim = t:Pick("First")
	if not aim then return nil end
	if not target then -- (its gunner points at the ground: whoever is nearest there)
		target = ActAim.Grab(t, aim, A.Grab)
		aim = target and target.Position or aim
	end
	t:Aim(aim)
	local fly = math.max((aim - t.Pos).Magnitude / A.Speed, 0.05)
	-- ahead of a walking monster
	if target and target.Facing and not target.Target then aim += target.Facing * (target.Speed * (A.Windup + fly)) end
	aim = t:Stop(aim)
	t:Show("Punch", aim, A.Windup, fly)
	t:Later(A.Windup + fly, function() hit(t, t:Shot(t:Budget(A.Every)), target, aim) end)
	return A.Every
end

return SpringGlove
