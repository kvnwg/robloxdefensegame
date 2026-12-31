-- The Hungry Chest (Shared.Turrets.HungryChest): throws gold at the thickest crowd; every monster near it goes for it (t:Tempt). Then
-- the jaws: a bite for all round it (t:Share), and up to Swallow of them are gone for a moment (t:Take), are chewed and come out
-- again where they stood, if they live. Each that dies pays extra Coins (t:Coins).
-- Shows: Bait(where, seconds in the air, seconds it lies there, how wide the jaws are); Snap(where, how wide, those it swallowed,
--   where each comes out, seconds till then, monsters bitten); Burp(how many died, how many Coins they left).
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
local HungryChest = {}

local function snap(t, at)
	local A = t.A
	local shot = t:Shot(t:Budget(A.Every))
	local list = t:Near(at, A.Bite)
	local n, dead = t:Share(list, shot.Total * A.Snap, { Shot = shot, Kind = "Bite", From = at })
	table.sort(list, function(a, b) return (a.Position - at).Magnitude < (b.Position - at).Magnitude end)
	local inside, lands, secs = {}, {}, A.Chew
	for _, m in ipairs(list) do
		if #inside >= A.Swallow then break end
		if m.Health > 0 and not m.Gone and not m.Data.IsBoss and m.Radius <= A.Gulp then
			local s, land = t:Take(m, "Eaten", A.Chew)
			if s > 0 then
				table.insert(inside, m)
				table.insert(lands, land)
				secs = math.min(secs, s)
			end
		end
	end
	t:Show("Snap", at, A.Bite, inside, lands, secs, n)
	local function burp()
		t:Done(shot)
		if dead > 0 then t:Show("Burp", dead, t:Coins(dead * A.Gold, at)) end
	end
	-- (nobody fitted: a second bite for those too big or too stubborn)
	local chew = #inside > 0 and inside or list
	if #chew == 0 then burp() return end
	for bite = 1, 2 do
		t:Later(secs * (0.3 + 0.3 * (bite - 1)), function()
			local each = shot.Left / #chew / (3 - bite)
			for _, m in ipairs(chew) do
				if m.Health > 0 then
					local _, killed = t:Hurt(m, each, { Shot = shot, Kind = "Bite", From = at })
					if killed then dead += 1 end
				end
			end
			if bite == 2 then burp() end
		end)
	end
end

function HungryChest.Act(t)
	local A = t.A
	local m, aim = t:Pick("Pack", A.Bite)
	if not aim then return nil end
	t:Aim(aim)
	if m then aim = ActAim.Crowd(t, m, A.Bite, A.Toss) end
	local at = t:Ground(aim.X, aim.Z)
	t:Show("Bait", at, A.Toss, A.Wait, A.Bite)
	t:Later(A.Toss, function()
		for _, x in ipairs(t:Near(at, A.Lure)) do t:Tempt(x, A.Wait + 0.1, at) end
	end)
	t:Later(A.Toss + A.Wait, function() snap(t, at) end)
	return A.Every
end

return HungryChest
