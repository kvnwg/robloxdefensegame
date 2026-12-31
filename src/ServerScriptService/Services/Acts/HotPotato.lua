-- Hot Potato (Shared.Turrets.HotPotato): throws a ticking potato into the crowd. Whoever catches it burns his fingers and throws it to
-- the nearest one that hasn't had it; every throw makes the bang stronger and wider. After Throws of them it goes off where it is.
-- One that somebody else set on fire (t:FireAt, only with GameConfig.Combos) can't throw it on: it goes off in its hands, as wide as it gets.
-- Shows: Toss(potato number, monster or false, where, seconds till it leaves the mitt, seconds in the air);
--   Pass(potato number, monster or false, where, seconds in the air, throws so far); Bang(potato number, where, studs, throws).
local Shared = game:GetService("ReplicatedStorage").Shared
local ActAim = require(Shared.Util.ActAim)
local HOT = require(Shared.Data.Combos).SetOff.Food
local V3 = Vector3.new
local HotPotato = {}

function HotPotato.Start(t) t.Spuds, t.Made = {}, 0 end

local function lives(m) return m ~= nil and m.Health > 0 and m.Model.Parent ~= nil and not m.Gone end

-- the nearest one to a point, first one that hasn't had it yet
local function nearest(t, at, r, spud, but)
	local best, bestD
	for _, m in ipairs(t:Near(at, r)) do
		if m ~= but and lives(m) then
			local d = V3(m.Position.X - at.X, 0, m.Position.Z - at.Z).Magnitude + (spud.Had[m] and 100 or 0)
			if d < (bestD or math.huge) then best, bestD = m, d end
		end
	end
	return best
end

function HotPotato.Act(t, now)
	local A = t.A
	local m, aim = t:Pick("Pack", A.Bang + A.Wider * A.Throws)
	if not aim then return nil end
	t:Aim(aim)
	t.Made += 1
	local at = m and ActAim.Lead(m, A.Windup + A.Fly) or t:Ground(aim.X, aim.Z)
	table.insert(t.Spuds, { No = t.Made, M = m, At = at, Air = true, Next = now + A.Windup + A.Fly, N = 0, Had = {}, Shot = t:Shot(t:Budget(A.Every)) })
	t:Show("Toss", t.Made, m, at, A.Windup, A.Fly)
	return A.Every
end

local function bang(t, p)
	local A = t.A
	local r = A.Bang + A.Wider * p.N
	t:Show("Bang", p.No, p.At, r, p.N)
	t:Blast(p.At, r, p.Shot.Left * (A.Weak + (1 - A.Weak) * p.N / A.Throws), { Shot = p.Shot, Kind = "Fire" })
	t:Done(p.Shot)
end

function HotPotato.Step(t, now)
	local A = t.A
	for i = #t.Spuds, 1, -1 do
		local p = t.Spuds[i]
		if lives(p.M) and not p.Air then p.At = p.M.Position end
		if now >= p.Next then
			if p.Air then
				-- caught, by whoever stands there when the one it was for is gone
				if not lives(p.M) then p.M = nearest(t, p.At, A.Reach * 0.6, p, nil) end
				if p.M then
					p.Air, p.At, p.Next = false, p.M.Position, now + A.Keep
					p.Had[p.M] = true
					local fire = t:FireAt(p.At, HOT.Hands)
					t:Hurt(p.M, p.Shot.Total * A.Burn, { Shot = p.Shot, Kind = "Fire" })
					if fire then
						p.N = A.Throws
						table.remove(t.Spuds, i)
						t:Cooked(fire, p.At, A.Bang + A.Wider * p.N, p.Shot.Left)
						bang(t, p)
					end
				else -- nobody there: it goes off where it lies
					table.remove(t.Spuds, i)
					bang(t, p)
				end
			elseif p.N >= A.Throws then
				table.remove(t.Spuds, i)
				bang(t, p)
			else
				-- on to the next one; all alone it goes up and comes down again
				p.M = nearest(t, p.At, A.Reach, p, p.M) or lives(p.M) and p.M or nil
				p.N += 1
				p.Air, p.Next = true, now + A.Hand
				if p.M then p.At = p.M.Position end
				t:Show("Pass", p.No, p.M, p.At, A.Hand, p.N)
			end
		end
	end
end

return HotPotato
