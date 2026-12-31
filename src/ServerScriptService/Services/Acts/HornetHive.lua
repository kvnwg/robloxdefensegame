-- Hornet Hive (Shared.Turrets.HornetHive): every hornet flies at a monster and stings it, the weakest of the pack first; with more
-- hornets than monsters several go for the same one. Every kill adds a hornet (t:Grow) until the wave is over.
-- Shows: Sting(monsters, one for each hornet, seconds till the first sting); after that one every Act.Apart. State: Swarm = hornets now.
local HornetHive = {}

local function swarm(t, kills)
	local A = t.A
	t.Kills = math.clamp(kills, 0, A.Most - A.Hornets)
	t:Set("Swarm", A.Hornets + t.Kills)
	t:Grow(t.Kills / (A.Most - A.Hornets))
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
	local n = A.Hornets + t.Kills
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
				if killed then swarm(t, t.Kills + 1) end
			end
			if i == n then t:Done(shot) end
		end)
	end
	return A.Every
end

function HornetHive.Save(t) return { K = t.Kills } end
function HornetHive.Load(t, saved) swarm(t, tonumber(saved.K) or 0) end

return HornetHive
