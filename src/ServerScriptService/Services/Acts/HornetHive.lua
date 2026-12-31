-- Hornet Hive (Shared.Turrets.HornetHive): every hornet flies at a monster and stings it, the weakest of the pack first; with more
-- hornets than monsters several go for the same one. Every kill adds a hornet (t:Grow) until the wave is over.
-- Shows: Sting(monsters, one for each hornet, seconds till the first sting); after that one every Act.Apart. State: Swarm = hornets now.
-- Piloted (Act.Pilot): the swarm goes where the pointer is and stings whoever it brushes, nobody twice within Again seconds; stings make it
-- grow too.
-- Shows: Track(where it is), 6 times a second while it moves; Jab(monsters it stung in the last beat).
local PilotMoves = require(game:GetService("ReplicatedStorage").Shared.Util.PilotMoves)
local HornetHive = {}

local function swarm(t, kills)
	local A = t.A
	t.Kills = math.clamp(kills, 0, A.Most - A.Hornets)
	t:Set("Swarm", A.Hornets + math.floor(t.Kills))
	t:Grow(t.Kills / (A.Most - A.Hornets))
end

-- (with somebody on it it kills far more: it needs so many more for the next one, or its growing would count what that is worth twice)
local function hatch(t, kills)
	local p = t._man and t._man.Pilot
	swarm(t, t.Kills + kills / (p and t.A.Pilot.Hatch[p.Playing and 2 or 1] or 1))
end

function HornetHive.Start(t) swarm(t, 0) end
function HornetHive.WaveStart(t) swarm(t, 0) end
function HornetHive.WaveEnd(t) swarm(t, 0) end

function HornetHive.Act(t)
	local A = t.A
	local first, aim = t:Pick("First")
	if not aim then return nil end
	local prey = t:Near(aim, A.Pack)
	if #prey == 0 then
		if not first then return 0.2 end -- (the gunner points at nothing)
		prey = { first }
	end
	table.sort(prey, function(a, b) return a.Health < b.Health end)
	local n = A.Hornets + math.floor(t.Kills)
	local list = table.create(n)
	for i = 1, n do list[i] = prey[(i - 1) % #prey + 1] end
	t:Aim(aim)
	local fly = math.clamp((aim - t.Pos).Magnitude / A.Speed, A.Quick, A.Slow)
	local shot = t:Shot(t:Budget(A.Every))
	local each = shot.Total / n
	t:Show("Sting", list, fly)
	for i = 1, n do
		t:Later(fly + (i - 1) * A.Apart, function()
			local m = list[i]
			if m.Health <= 0 or m.Gone then m = t:Near(aim, A.Pack)[1] end -- (somebody was quicker: the next one)
			if m then
				local _, killed = t:Hurt(m, each, { Shot = shot, Kind = "Sting" })
				if killed then hatch(t, 1) end
			end
			if i == n then t:Done(shot) end
		end)
	end
	return A.Every
end

function HornetHive.Save(t) return { K = t.Kills } end
function HornetHive.Load(t, saved) swarm(t, tonumber(saved.K) or 0) end

---------------------------------------------------------------- piloted
local Pilot = {}
HornetHive.Pilot = Pilot

-- t.Flight = { X, Z = the first of them (studs from the foot), Stung = { [monster] = until }, New = brushed since the last beat, Beat, Shot, Till =
--   the end of this sweep, Tell, Said }
function Pilot.Start(t, _)
	local f = t.Front * 6
	t.Flight = { X = f.X, Z = f.Z, Stung = {}, New = {}, Beat = 0, Till = 0, Tell = 0 }
end

local function beat(t, p, F)
	local P = t.A.Pilot
	local n = #F.New
	if n > 0 then
		local hit, kills = t:Share(F.New, F.Shot.Left, { Shot = F.Shot, Kind = "Sting" })
		hatch(t, kills + hit * P.Hatch[2] / P.Stings)
		if hit > 0 then t:Show("Jab", n > 12 and table.move(F.New, 1, 12, 1, {}) or F.New) end
	end
	-- how many could it have stung?
	local now, fresh = os.clock(), n
	for _, m in ipairs(t:Seen()) do if (F.Stung[m] or 0) <= now then fresh += 1 end end
	if fresh > 0 then p:Score(n / math.clamp(fresh * P.Share, 1, P.Good), P.Score) end
	F.New = {}
end

function Pilot.Step(t, p, now, dt)
	local P, F = t.A.Pilot, t.Flight
	local ax, az = F.X, F.Z
	PilotMoves.Follow(F, p.X, p.Y, dt, P.Fly, P.Soft)
	local foot = t.Foot
	t:Aim(t:Ground(foot.X + F.X, foot.Z + F.Z))
	F.Shot = F.Shot or t:Shot(0)
	if F.Shot.Left < P.Most * t._rate then t:Feed(F.Shot, dt * t._rate) end
	if now >= F.Till then -- (a new sweep: what is left goes on into it)
		F.Till, F.Shot.N, F.Shot.Hit = now + P.Sweep, 0, {}
		for m, till in pairs(F.Stung) do if till <= now then F.Stung[m] = nil end end
	end
	p.PaidAt = now
	local r = P.Touch + P.Wider * (t.A.Hornets + t.Kills)
	for _, m in ipairs(t:Seen()) do
		if (F.Stung[m] or 0) <= now and not m.Gone
			and PilotMoves.Off(m.Position.X - foot.X, m.Position.Z - foot.Z, ax, az, F.X, F.Z) <= r + (m.Radius or 1) then
			F.Stung[m] = now + (m.Data.IsBoss and P.AgainBoss or P.Again)
			table.insert(F.New, m)
		end
	end
	if now >= F.Beat then
		F.Beat = now + P.Beat
		beat(t, p, F)
	end
	if now >= F.Tell then
		F.Tell = now + 0.16
		local at = t:Ground(foot.X + F.X, foot.Z + F.Z)
		if not F.Said or (F.Said - at).Magnitude > 0.4 then
			F.Said = at
			t:Show("Track", at)
		end
	end
end

function Pilot.Rest(t)
	if t.Flight and t.Flight.Shot then t:Done(t.Flight.Shot) end
	t.Flight = nil
end

return HornetHive
