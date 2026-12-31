-- Chicken Coop (Shared.Turrets.ChickenCoop): lets a chicken out every couple of seconds. It runs to the nearest monster and pecks;
-- monsters that tread on it make it fall, and the egg it leaves goes off with everything the chicken still had. One that lives
-- through its time runs home, and what it had left goes back into the purse.
-- Shows: Hop(chicken's number, from the hatch, to the ground, seconds); Run(number, from, a monster or its home, studs a second,
-- seconds it stays out at most) for every new way (Services.TurretHelpers); Egg(number, where, seconds till it goes off); Bang(where, how wide, hits).
local ChickenCoop = {}

function ChickenCoop.Act(t)
	local A = t.A
	local _, aim = t:Pick("Closest")
	if not aim or not t:Room(A.Hens) then return nil end
	local hatch = t:Aim(aim)
	local foot = t:Edge(aim - t.Foot)
	local out = A.Out + math.max(t.Foot.Y - foot.Y, 0) / A.Fall
	local shot = t:Shot(t:Budget(A.Every))
	local peck = shot.Total * A.Pecks / A.PeckTimes
	local h = t:Send({ Say = "Run", At = foot, Speed = A.Speed, Delay = out, Life = A.Life, Reach = A.Reach, Hearts = A.Hearts, Most = A.Hens,
		OnReach = function(_, m)
			t:Hurt(m, peck, { Shot = shot, Kind = "Peck" })
			return m.Health > 0 and A.PeckEvery or 0
		end,
		OnFall = function(h)
			local at = h.At
			t:Show("Egg", h.No, at, A.Fuse)
			t:Later(A.Fuse, function()
				local n = t:Blast(at, A.Blast, shot.Left, { Shot = shot, Kind = "Egg" })
				t:Done(shot)
				t:Show("Bang", at, A.Blast, n)
			end)
		end,
		OnHome = function() t:Done(shot) end,
	})
	if not h then
		t:Done(shot)
		return nil
	end
	t:Show("Hop", h.No, hatch, foot, out)
	return A.Every
end

return ChickenCoop
