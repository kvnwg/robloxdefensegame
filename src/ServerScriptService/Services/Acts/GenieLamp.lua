-- Genie Lamp (Shared.Turrets.GenieLamp): a wish for every wave, by its number, so everybody can learn what comes next.
--   Fist    a fist of smoke comes down out of the sky on the thickest crowd, left and right in turn
--   Anvils  a handful of anvils falls on the crowd, one after another
--   You     three golden copies of the owner run out and whirl their swords (Services.TurretHelpers); the genie claps meanwhile
-- State: Wish = "Fist", "Anvils" or "You". Shows: Fist(where, seconds until it lands, 1 or -1: which hand); Hit(where, how wide,
--   monsters hit); Anvil(where, seconds it falls); Clang(where, monsters hit); You(number, from, a monster or its home, studs a second, seconds it
--   stays out at most); Whirl(number, where, monsters hit); Poof(number, where); Clap(the monster, where).
local V3 = Vector3.new
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
local GenieLamp = {}

local function wish(t, n)
	local W = t.A.Wishes
	t.Wish = W[(n - 1) % #W + 1]
	t:Set("Wish", t.Wish)
end

local function sendHome(t)
	for _, h in ipairs(table.clone(t:Helpers())) do
		t:Dismiss(h)
		t:Show("Poof", h.No, h.At)
	end
end

function GenieLamp.Start(t)
	t.Hand = 1
	wish(t, 1)
end
function GenieLamp.WaveStart(t, n)
	sendHome(t)
	wish(t, n)
end
function GenieLamp.WaveEnd(t, n)
	sendHome(t)
	wish(t, n + 1) -- (he shows already what comes next)
end

local WISH = {}

function WISH.Fist(t)
	local F = t.A.Fist
	local m, aim = t:Pick("Pack", F.Pack)
	if not aim then return false end
	if m then aim = ActAim.Crowd(t, m, F.Pack, F.Warn) end
	t:Aim(aim)
	local at = t:Ground(aim.X, aim.Z)
	t.Hand = -t.Hand
	t:Show("Fist", at, F.Warn, t.Hand)
	local spend = t:Budget(t.A.Every)
	t:Later(F.Warn, function()
		t:Show("Hit", at, F.Radius, (t:Blast(at + V3(0, 1, 0), F.Radius, spend, { From = at + V3(0, 30, 0) })))
	end)
	return true
end

function WISH.Anvils(t)
	local R = t.A.Anvils
	local m, aim = t:Pick("Pack", R.Spread)
	if not aim then return false end
	t:Aim(aim)
	local shot = t:Shot(t:Budget(t.A.Every))
	local prey = t:Near(aim, m and R.Spread or R.Radius * 2)
	t.Rng:Shuffle(prey)
	local apart = t.A.Every / R.Count
	for i = 1, R.Count do
		t:Later((i - 1) * apart, function()
			local o = prey[(i - 1) % math.max(#prey, 1) + 1]
			local to = o and o.Health > 0 and ActAim.Lead(o, R.Fall) or aim + V3((i % 3 - 1) * R.Radius, 0, (i % 2) * R.Radius)
			local at = t:Ground(to.X, to.Z)
			t:Show("Anvil", at, R.Fall)
			t:Later(R.Fall, function()
				t:Show("Clang", at, (t:Blast(at + V3(0, 1, 0), R.Radius, shot.Total / R.Count, { Shot = shot, From = at + V3(0, 20, 0) })))
				if i == R.Count then t:Done(shot) end
			end)
		end)
	end
	return true
end

function WISH.You(t)
	local Y = t.A.You
	local m, aim = t:Pick("First")
	if not aim then return false end
	t:Aim(aim)
	if #t:Helpers() < Y.Count and t:Room(Y.Count) then
		local h = t:Send({ Say = "You", At = t:Edge(aim - t.Foot), Speed = Y.Speed, Delay = 0.5, Life = Y.Life, Reach = Y.Reach, Most = Y.Count,
			OnReach = function(h)
				local n = t:Blast(h.At + V3(0, 1, 0), Y.Radius, t:Budget(Y.Share * Y.Swing), { From = h.At })
				t:Show("Whirl", h.No, h.At, n)
				return Y.Swing
			end,
			OnHome = function(h) t:Show("Poof", h.No, h.At) end,
		})
		if h then return true end
	end
	m = m or t:Near(aim, Y.Clap)[1]
	if m then aim = m.Position end
	t:Show("Clap", m and m.Model, aim)
	-- (whatever the three don't use: far ones they can't reach, a flyer, a wall in the way)
	t:Blast(aim, Y.Clap, t:Budget(t.A.Every * math.max(1 - Y.Share * #t:Helpers(), 0.1)))
	return true
end

function GenieLamp.Act(t)
	return WISH[t.Wish](t) and t.A.Every or nil
end

return GenieLamp
