-- The Baby Volcano (Shared.Turrets.BabyVolcano): throws lumps of lava at the crowd (t:Blast where they land); each leaves a pool, and
-- every Tick all that stand in a pool share what the pools have to give. With every wave it stands it is angrier (t:Grow).
-- Shows: Burp(where each lump lands, seconds till they come out, seconds in the air, how wide the pools are, is it a tantrum).
--   State Angry = 0 to 1.
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
local V3 = Vector3.new
local BabyVolcano = {}

local function anger(t)
	t.Angry = math.clamp((t.Waves - 1) / t.A.AngryAfter, 0, 1)
	t:Set("Angry", math.floor(t.Angry * 100 + 0.5) / 100)
	t:Grow(t.Angry)
end

function BabyVolcano.Start(t)
	t.Lava, t.Count, t.NextTick = {}, 0, 0
	anger(t)
end
function BabyVolcano.WaveStart(t) anger(t) end

function BabyVolcano.Act(t, now)
	local A = t.A
	local m, aim = t:Pick("Pack", 8)
	if not aim then return nil end
	t:Aim(aim)
	local big = t.Count % A.Tantrum == A.Tantrum - 1
	t.Count += 1
	local n = big and A.TantrumGlobs or A.Globs + math.floor(A.GlobsMore * t.Angry + 0.5)
	local wide, fly = A.Pool + A.PoolMore * t.Angry, A.Swell + A.Fly
	-- the first on the thickest crowd, the others on monsters round it that no lump is meant for yet
	local crowd, points = t:Near(aim, A.Around), {}
	local function free(p)
		for _, q in ipairs(points) do if V3(p.X - q.X, 0, p.Z - q.Z).Magnitude < wide * 1.3 then return false end end
		return true
	end
	for i = 1, n do
		local at
		if i == 1 then at = m and ActAim.Crowd(t, m, A.Splash, fly) or aim else
			for _ = 1, 8 do
				local o = crowd[t.Rng:NextInteger(1, math.max(#crowd, 1))]
				local p = o and ActAim.Lead(o, fly)
				if p and free(p) then at = p break end
			end
			if not at then
				local a, r = t.Rng:NextNumber() * 6.28, A.Around * (0.45 + 0.55 * t.Rng:NextNumber())
				at = points[1] + V3(math.cos(a) * r, 0, math.sin(a) * r)
			end
		end
		points[i] = t:Ground(at.X, at.Z)
	end
	t:Show("Burp", points, A.Swell, A.Fly, wide, big)
	local shot = t:Shot(t:Budget(A.Every) * A.Direct)
	for i, at in ipairs(points) do
		t:Later(fly + (i - 1) * 0.05, function()
			t:Blast(at, A.Splash, shot.Total / n, { Shot = shot, Kind = "Fire" })
			if i == n then t:Done(shot) end
			table.insert(t.Lava, { At = at, R = wide, Ends = os.clock() + A.Stay })
			if #t.Lava > A.Pools then table.remove(t.Lava, 1) end
		end)
	end
	return A.Every
end

function BabyVolcano.Step(t, now)
	local A = t.A
	if now < t.NextTick or #t.Lava == 0 then return end
	t.NextTick = now + A.Tick
	local list, seen = {}, {}
	for i = #t.Lava, 1, -1 do
		local pool = t.Lava[i]
		if now >= pool.Ends then table.remove(t.Lava, i) else
			for _, m in ipairs(t:Near(pool.At, pool.R)) do
				if not seen[m] and not m.Data.Flying then seen[m] = true table.insert(list, m) end
			end
		end
	end
	if #list > 0 then t:Share(list, t:Budget(A.Tick) * (1 - A.Direct), { Kind = "Fire", From = t.Lava[1].At }) end
end

return BabyVolcano
