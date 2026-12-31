-- Hot Potato (Shared.Turrets.HotPotato): throws a ticking potato into the crowd. Whoever catches it burns his fingers and throws it to
-- the nearest one that hasn't had it; every throw makes the bang stronger and wider. After Throws of them it goes off where it is.
-- One that somebody else set on fire (t:FireAt, only with GameConfig.Combos) can't throw it on: it goes off in its hands, as wide as it gets.
-- Shows: Toss(potato number, monster or false, where, seconds till it leaves the mitt, seconds in the air);
--   Pass(potato number, monster or false, where, seconds in the air, throws so far); Bang(potato number, where, studs, throws).
-- Piloted (Act.Pilot): a press throws it at whoever is nearest to the pointer, and every next one says who gets it next (t.Rally). Whoever has it
-- too long has it go off in their hands; after Pilot.Throws it is the last one's (and at once in those of one that somebody else set on fire). The
-- same Shows, and Lob for Toss.
local Shared = game:GetService("ReplicatedStorage").Shared
local ActAim, PilotMoves = require(Shared.Util.ActAim), require(Shared.Util.PilotMoves)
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

---------------------------------------------------------------- piloted
local Pilot = {}
HotPotato.Pilot = Pilot

function Pilot.Start(t)
	t.Rally, t.Want, t.FreeAt = nil, nil, 0
	-- those it threw by itself go off: one potato at a time
	for i = #t.Spuds, 1, -1 do bang(t, table.remove(t.Spuds, i)) end
end

-- who gets it, out of a list: the nearest to the pointer; one who had it already only when nobody else is about
local function chosen(t, p, list, R)
	local x, z = t.Foot.X + p.X, t.Foot.Z + p.Y
	local best, bestD
	for _, m in ipairs(list) do
		if lives(m) and not (R and m == R.M) then
			local d = math.sqrt((m.Position.X - x) ^ 2 + (m.Position.Z - z) ^ 2) - m.Radius + (R and R.Had[m] and t.A.Pilot.Again or 0)
			if d < (bestD or math.huge) then best, bestD = m, d end
		end
	end
	return best
end

local function toss(t, p, now: number)
	local P = t.A.Pilot
	t.Want = nil
	local m = chosen(t, p, t:Seen())
	local at = m and ActAim.Lead(m, P.Windup + P.Fly) or t:Ground(t.Foot.X + p.X, t.Foot.Z + p.Y)
	t:Aim(at)
	t.Made += 1
	t.Rally = { No = t.Made, M = m, At = at, Air = true, Next = now + P.Windup + P.Fly, N = 0, Had = {}, Shot = t:Shot(p:Due(t)) }
	t:Show("Lob", t.Made, m or false, at, P.Windup, P.Fly)
end

-- it flies on: to m, or up and down again
local function on(t, R, m, now: number, seconds: number)
	R.M, R.Air, R.Next, R.Want = m, true, now + seconds, nil
	if m then R.At = m.Position end
	t:Show("Pass", R.No, m or false, R.At, seconds, R.N)
end

local function pass(t, p, now: number)
	local P, R = t.A.Pilot, t.Rally
	local m = chosen(t, p, t:Near(R.At, P.Reach), R) or lives(R.M) and R.M or nil
	if p.Playing then
		-- somebody new, and quickly
		local left = math.clamp((R.Due - now) / (R.Due - R.Caught), 0, 1)
		p:Score((P.Score.Slow + (1 - P.Score.Slow) * left) * (m and R.Had[m] and m ~= R.M and 0.5 or 1), P.Score.Pass)
	end
	R.N += 1
	on(t, R, m, now, P.Hand)
end

local function off(t, p, now: number, late: boolean, fire)
	local P, R = t.A.Pilot, t.Rally
	t.Rally, t.FreeAt = nil, now + P.Next
	if fire then R.N = P.Throws end
	local much = math.min(R.N / P.Throws, 1)
	local r = P.Bang[1] + (P.Bang[2] - P.Bang[1]) * much
	local near = t:Near(R.At, r)
	if p.Playing then
		local _, _, most = PilotMoves.Thickest(t:Seen(), t.Foot.X, t.Foot.Z, 0, math.pi, t.Range, r)
		p:Score(much * math.min(#near / math.clamp(most, 1, P.Good), 1), P.Score.Bang)
	end
	t:Show("Bang", R.No, R.At, r, R.N, late)
	t:Feed(R.Shot, p:Due(t))
	if fire then t:Cooked(fire, R.At, r, R.Shot.Left) end
	t:Share(near, R.Shot.Left, { Shot = R.Shot, Kind = "Fire", From = R.At })
	t:Done(R.Shot)
end

function Pilot.Press(t, p, now)
	local R = t.Rally
	if not R then
		if now >= t.FreeAt then toss(t, p, now) else t.Want = now end
	elseif R.N < t.A.Pilot.Throws then
		if not R.Air and now >= R.Caught + t.A.Pilot.Hop then pass(t, p, now) else R.Want = now end
	else
		t.Want = now -- (it is the last one's: this is for the next potato)
	end
end

function Pilot.Step(t, p, now)
	local P, R = t.A.Pilot, t.Rally
	if not R then
		t:Aim(t:Ground(t.Foot.X + p.X, t.Foot.Z + p.Y))
		if t.Want and now >= t.FreeAt then
			if now - t.Want < P.Early then toss(t, p, now) else t.Want = nil end
		end
		return
	end
	if R.Air then
		if now < R.Next then return end
		if not lives(R.M) then R.M = nearest(t, R.At, P.Reach * 0.4, R) end
		if not R.M then return off(t, p, now, false) end -- nobody there: it goes off where it lies
		R.Air, R.At, R.Caught = false, R.M.Position, now
		R.Had[R.M] = true
		local fire = t:FireAt(R.At, HOT.Hands)
		if fire then return off(t, p, now, false, fire) end
		R.Due = now + (R.N >= P.Throws and P.UhOh or P.Fuse[1] + (P.Fuse[2] - P.Fuse[1]) * R.N / P.Throws)
		local due = p:Due(t)
		t:Feed(R.Shot, due)
		t:Blast(R.At, P.Splash, due * P.Burn, { Shot = R.Shot, Kind = "Fire" })
	elseif not lives(R.M) then
		-- it falls out of their hands, to somebody beside them
		local m = nearest(t, R.At, P.Reach * 0.4, R)
		if m then on(t, R, m, now, P.Hand * 0.6) else off(t, p, now, false) end
	else
		R.At = R.M.Position
		if R.N >= P.Throws then
			if now >= R.Due then off(t, p, now, false) end
		elseif R.Want and now >= R.Caught + P.Hop then
			pass(t, p, now)
		elseif now >= R.Due + P.Slack then
			off(t, p, now, true)
		end
	end
end

function Pilot.Rest(t, p)
	if t.Rally then off(t, p, os.clock(), true) end
	t.Want = nil
end

return HotPotato
