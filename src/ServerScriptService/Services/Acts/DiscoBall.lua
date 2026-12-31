-- Disco Ball (Shared.Turrets.DiscoBall): the ball flies out over the thickest of the crowd and hangs there; its beams turn all
-- the time and burn, on every beat, what they swept over since the last one. When the beat drops everyone in the light
-- is hit and has to dance (as long as each monster's Grit allows).
-- States: Act_Ball = where it hangs (it glides there at Act.Fly studs a second), Act_Drop = server time of the next drop
-- (the build-up starts Act.DropWarn seconds before). The beams' angle is Act.Spin x server time.
-- Shows: Beat(monsters hit, or false); Drop(where on the ground, monsters that dance (at most 12)).
-- Piloted (Act.Pilot): the ball goes where the pointer is, and a press on the beat (the one every client hears: server time) lights a lamp and
-- flashes on everyone under it; the eighth is the drop. State Lamps = how many are lit (none: nobody plays). Shows: Tap(lamps lit, on the beat?).
local V3 = Vector3.new
local Shared = game:GetService("ReplicatedStorage").Shared
local PilotMoves = require(Shared.Util.PilotMoves)
local BPS = require(Shared.Data.TurretShow).Held.BeatsPerSecond
local DiscoBall = {}

function DiscoBall.Start(t)
	t.Spot = t:Edge(t.Front) -- the point on the ground under the ball
	t.Swept = nil
	t.Drop = os.clock() + t.A.DropEvery
end

function DiscoBall.WaveStart(t)
	t.Drop = os.clock() + t.A.DropEvery
end

local function serverTime(now) return now + (workspace:GetServerTimeNow() - os.clock()) end

local function drop(t, seconds: number)
	local A, dancers = t.A, {}
	local list = t:Near(t.Spot, A.Light)
	if #list == 0 then return false end
	t:Share(list, seconds)
	for _, m in ipairs(list) do
		if m.Health > 0 and t:Hold(m, "Dance", A.Dance) > 0 and #dancers < 12 then table.insert(dancers, m) end
	end
	t:Show("Drop", t.Spot, dancers)
	return true
end

function DiscoBall.Act(t, now)
	local A = t.A
	local _, aim = t:Pick("Pack", A.Light)
	if aim then
		t:Aim(aim)
		t.Goal = V3(aim.X, 0, aim.Z)
	end
	-- what a beam passed over since the last beat: everything in the light within half a beam's turn of a beam
	local angle = math.rad(A.Spin) * serverTime(now)
	local turned = t.Swept and math.min(angle - t.Swept, 2 * math.pi / A.Beams) or 0
	t.Swept = angle
	local gap, lit = 2 * math.pi / A.Beams, {}
	for _, m in ipairs(t:Near(t.Spot, A.Light)) do
		local a = math.atan2(m.Position.Z - t.Spot.Z, m.Position.X - t.Spot.X)
		if (angle - a) % gap <= turned or (m.Position - t.Spot).Magnitude < (m.Radius or 2) + 4 then table.insert(lit, m) end
	end
	local n = t:Share(lit, t:Budget(A.Every), { Kind = "Fire" })
	t:Show("Beat", n > 0 and n)
	if now >= t.Drop then
		if drop(t, A.DropShare) then t.Drop = now + A.DropEvery else t.Drop = now + 1 end
	end
	t:Set("Drop", math.floor(serverTime(t.Drop) * 10 + 0.5) / 10)
	return A.Every
end

local function tell(t)
	local sent = t.Sent
	if not sent or (sent - t.Spot).Magnitude > 2 then -- (clients glide it on from there)
		t.Sent = t.Spot
		t:Set("Ball", t.Spot + V3(0, t.A.Hang, 0))
	end
end

function DiscoBall.Step(t, _, dt)
	if not t.Goal then return end
	local d = V3(t.Goal.X - t.Spot.X, 0, t.Goal.Z - t.Spot.Z)
	if d.Magnitude < 0.5 then return end
	local p = t.Spot + d.Unit * math.min(d.Magnitude, t.A.Fly * dt)
	t.Spot = t:Ground(p.X, p.Z)
	tell(t)
end

---------------------------------------------------------------- piloted
local Pilot = {}
DiscoBall.Pilot = Pilot

-- t.Desk = { X, Z = the point under the ball (studs from the foot), N = lamps lit, Beat = the last beat that was tapped, Seen = the last one that is
--   over, Lag = seconds a tap takes to get here, Saved = seconds for the drop, Party = until when }
function Pilot.Start(t, p)
	local L = { X = t.Spot.X - t.Foot.X, Z = t.Spot.Z - t.Foot.Z, N = 0, Lag = t.A.Pilot.Lag[1], Saved = 0, Party = 0 }
	local _, n = PilotMoves.OffBeat(serverTime(os.clock()), BPS)
	L.Beat, L.Seen = n, n
	t.Desk = L
	p:Due(t)
	t:Set("Drop", 0)
	t:Set("Lamps", 0)
end

local function lamps(t, L, n: number)
	L.N = math.max(n, 0)
	t:Set("Lamps", L.N)
end

function Pilot.Press(t, p, now)
	local P, L = t.A.Pilot, t.Desk
	local off, n = PilotMoves.OffBeat(serverTime(now) - L.Lag, BPS)
	local party = now < L.Party
	if not party then
		if math.abs(off) > P.Late or n <= L.Beat then
			-- beside it, or twice on the same one: the record screeches
			p:Score(0, P.Score.Scratch)
			lamps(t, L, L.N - P.Scratch)
			t:Show("Tap", L.N, false)
			return
		end
		L.Lag = math.clamp(L.Lag + off * 0.2, 0, P.Lag[2])
	end
	L.Beat = math.max(L.Beat, n)
	local list, due = t:Near(t.Spot, P.Flash), p:Due(t)
	L.Saved += due * P.Save
	t:Share(list, due * (1 - P.Save), { Kind = "Fire", From = t.Spot + V3(0, t.A.Hang, 0) })
	if party then t:Show("Tap", 0, true) return end
	local _, _, most = PilotMoves.Thickest(t:Seen(), t.Foot.X, t.Foot.Z, 0, math.pi, t.Range, P.Flash)
	local there = math.min(#list / math.clamp(most, 1, P.Most), 1)
	p:Score(there * (math.abs(off) <= P.Sharp and 1 or P.Fair), P.Score.Tap)
	lamps(t, L, L.N + 1)
	t:Show("Tap", L.N, true)
	if L.N >= P.Lamps then
		if drop(t, L.Saved) then p:Score(there, P.Score.Drop) end
		L.Saved = 0
		L.Party = now + P.Party / BPS
		lamps(t, L, 0)
	end
end

function Pilot.Step(t, p, now, dt)
	local P, L = t.A.Pilot, t.Desk
	PilotMoves.Follow(L, p.X, p.Y, dt, P.Fly, P.Soft)
	t.Spot = t:Ground(t.Foot.X + L.X, t.Foot.Z + L.Z)
	t.Goal = V3(t.Spot.X, 0, t.Spot.Z)
	t:Aim(t.Spot)
	tell(t)
	-- a beat that is over, and nobody tapped it
	local over = math.floor((serverTime(now) - L.Lag - P.Late) * BPS)
	if over > L.Seen then
		L.Seen = over
		if L.Beat < over and now >= L.Party then
			if L.N > 0 then lamps(t, L, L.N - P.Miss) end
			p:Score(0, P.Score.Miss)
			-- (the beams go on burning, but only right under the ball)
			local n = t:Share(t:Near(t.Spot, P.Flash * 0.6), p:Due(t), { Kind = "Fire" })
			t:Show("Beat", n > 0 and n)
		end
	end
end

function Pilot.Rest(t)
	t.Desk = nil
	t.Drop = os.clock() + t.A.DropEvery * 0.4
	t:Set("Lamps", nil)
end

return DiscoBall
