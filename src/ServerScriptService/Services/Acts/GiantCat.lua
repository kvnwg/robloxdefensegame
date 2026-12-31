-- The Giant Cat (Shared.Turrets.GiantCat): Swats swats with a huge paw at the thickest crowd, then Naps lazy ones in its sleep, then it
-- jumps down onto the crowd with what it has saved: a slam, and Purrs smaller hits on whoever is still under it.
-- Shows: Swat(where, seconds till it hits, is it asleep, which paw (1 or -1)); Jump(where to, seconds: wiggling, in the air, lying
--   there, going home). State Asleep.
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
local V3 = Vector3.new
local GiantCat = {}

function GiantCat.Start(t) t.Beat, t.Side = 0, 1 end

local function swat(t, asleep)
	local A = t.A
	local r = asleep and A.Limp or A.Paw
	local m, aim = t:Pick("Pack", r)
	if not aim then return nil end
	t:Aim(aim)
	if m then aim = ActAim.Crowd(t, m, r, A.Wind) end
	local at = t:Ground(aim.X, aim.Z)
	t.Side = -t.Side
	t:Set("Asleep", asleep or nil)
	t:Show("Swat", at, A.Wind, asleep, t.Side)
	local spend = t:Budget(asleep and A.NapFor or A.SwatFor)
	t:Later(A.Wind, function() t:Blast(at, r, spend, { Kind = "Swat" }) end)
	return asleep and A.Nap or A.Every
end

local function jump(t)
	local A = t.A
	local m, aim = t:Pick("Pack", A.Land)
	if not aim then return nil end
	if m then aim = ActAim.Crowd(t, m, A.Land, A.Wiggle + A.Air) end
	local way = V3(aim.X - t.Foot.X, 0, aim.Z - t.Foot.Z)
	if way.Magnitude > A.Leap then way = way.Unit * A.Leap end
	local to = t:Ground(t.Foot.X + way.X, t.Foot.Z + way.Z)
	t:Aim(to)
	t:Set("Asleep", nil)
	t:Show("Jump", to, A.Wiggle, A.Air, A.Lie, A.Home)
	local all = A.Wiggle + A.Air + A.Lie + A.Home
	t:Later(A.Wiggle + A.Air, function()
		local shot = t:Shot(t:Budget(all))
		t:Blast(to, A.Land, shot.Total * A.Slam, { Shot = shot, Kind = "Flop" })
		for i = 1, A.Purrs do
			t:Later(A.Lie * i / (A.Purrs + 1), function()
				t:Blast(to, A.Land * 0.8, shot.Left / (A.Purrs - i + 1), { Shot = shot, Kind = "Flop" })
				if i == A.Purrs then t:Done(shot) end
			end)
		end
	end)
	return all + 0.1
end

function GiantCat.Act(t)
	local A = t.A
	local beat = t.Beat % (A.Swats + A.Naps + 1)
	local wait
	if beat < A.Swats then wait = swat(t, false) elseif beat < A.Swats + A.Naps then wait = swat(t, true) else wait = jump(t) end
	if wait then t.Beat += 1 end
	return wait
end

return GiantCat
