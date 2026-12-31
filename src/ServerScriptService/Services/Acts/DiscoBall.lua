-- Disco Ball (Shared.Turrets.DiscoBall): the ball flies out over the thickest of the crowd and hangs there; its beams turn all
-- the time and burn, on every beat, what they swept over since the last one. When the beat drops everyone in the light
-- is hit and has to dance (as long as each monster's Grit allows).
-- States: Act_Ball = where it hangs (it glides there at Act.Fly studs a second), Act_Drop = server time of the next drop
-- (the build-up starts Act.DropWarn seconds before). The beams' angle is Act.Spin x server time.
-- Shows: Beat(monsters hit, or false); Drop(where on the ground, monsters that dance (at most 12)).
local V3 = Vector3.new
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

local function drop(t)
	local A, dancers = t.A, {}
	local list = t:Near(t.Spot, A.Light)
	if #list == 0 then return false end
	t:Share(list, A.DropShare)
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
		if drop(t) then t.Drop = now + A.DropEvery else t.Drop = now + 1 end
	end
	t:Set("Drop", math.floor(serverTime(t.Drop) * 10 + 0.5) / 10)
	return A.Every
end

function DiscoBall.Step(t, _, dt)
	if not t.Goal then return end
	local d = V3(t.Goal.X - t.Spot.X, 0, t.Goal.Z - t.Spot.Z)
	if d.Magnitude < 0.5 then return end
	local p = t.Spot + d.Unit * math.min(d.Magnitude, t.A.Fly * dt)
	t.Spot = t:Ground(p.X, p.Z)
	local sent = t.Sent
	if not sent or (sent - t.Spot).Magnitude > 2 then -- (clients glide it on from there)
		t.Sent = t.Spot
		t:Set("Ball", t.Spot + V3(0, t.A.Hang, 0))
	end
end

return DiscoBall
