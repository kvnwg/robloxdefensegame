-- Human Cannonball (Shared.Turrets.HumanCannonball): fires whoever climbed into it (t:Ride) at their aim: one big slam where they land.
-- Nobody in it, or nowhere safe to land near there: the dummy flies into the crowd, slams down and bounces on for a second one.
-- Shows: Fire(where it comes down, where it bounces to or false, seconds in the air, studs high, is it a player, seconds to the next).
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
local ActPath = require(game:GetService("ReplicatedStorage").Shared.Util.ActPath)
local HumanCannonball = {}

function HumanCannonball.Act(t)
	local A = t.A
	local m, aim = t:Pick("Pack", A.Slam)
	if not aim then return nil end
	t:Aim(aim)
	local shot = t:Shot(t:Budget(A.Every))
	local you = t:Ride(aim, A.High, A.Fly)
	if you then
		t:Show("Fire", you, false, A.Fly, A.High, true, A.Every)
		t:Later(A.Fly, function()
			t:Blast(you, A.You, shot.Total, { Shot = shot, Kind = "Crash" })
			t:Done(shot)
		end)
		return A.Every
	end
	if m and not t:Manned() then aim = ActAim.Crowd(t, m, A.Slam, A.Fly) end
	local at = t:Ground(aim.X, aim.Z)
	-- it bounces on away from the castle, not into a wall
	local way = t:Path(at, Vector3.new(at.X - t.Foot.X, 0, at.Z - t.Foot.Z), A.Bounce, 1, 0)
	local on = ActPath.At(way, ActPath.Length(way))
	t:Show("Fire", at, on, A.Fly, A.High, false, A.Every)
	t:Later(A.Fly, function() t:Blast(at, A.Slam, shot.Total * A.First, { Shot = shot, Kind = "Crash" }) end)
	t:Later(A.Fly + A.Hop, function()
		t:Blast(on, A.Bump, shot.Left, { Shot = shot, Kind = "Crash" })
		t:Done(shot)
	end)
	return A.Every
end

return HumanCannonball
