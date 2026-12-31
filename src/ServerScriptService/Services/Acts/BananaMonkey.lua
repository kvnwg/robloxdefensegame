-- Banana Monkey (Shared.Turrets.BananaMonkey): a banana splats over what is round its landing and leaves its peel. A peel keeps
-- the rest of its damage until somebody slips on it, slides into the nearest other monster and hits all of them; a peel nobody
-- steps on gives it back.
-- Shows: Toss(peel number, seconds until it leaves the hand, seconds in the air, where it lands, did it eat it first);
--   Slip(peel number, the monster, where it slides to, seconds); Gone(peel number).
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
local V3 = Vector3.new
local BananaMonkey = {}

function BananaMonkey.Start(t)
	t.Peels, t.Made = {}, 0
end

local function drop(t, i, tell)
	local peel = table.remove(t.Peels, i)
	t:Done(peel.Shot)
	if tell then t:Show("Gone", peel.No) end
end

function BananaMonkey.Act(t, now)
	local A = t.A
	local m, aim = t:Pick("Pack", 4)
	if not aim then return nil end
	m = m or ActAim.Grab(t, aim, A.Grab) -- (a gunner pointed between two)
	local muzzle = t:Aim(aim)
	t.Made += 1
	local eat = t.Made % A.EatEvery == 0
	local wait = eat and A.Munch or 0.12
	local air = math.max((aim - muzzle).Magnitude / A.FlySpeed, A.FlyMin)
	if m then aim = ActAim.Crowd(t, m, A.Splat, wait + air) end
	local at = t:Ground(aim.X, aim.Z)
	if #t.Peels >= A.Peels then drop(t, 1, true) end
	table.insert(t.Peels, { No = t.Made, At = at, Down = now + wait + air, Shot = t:Shot(t:Budget(A.Every)), Part = eat and A.EatPart or A.Part })
	t:Show("Toss", t.Made, wait, air, at, eat)
	return A.Every
end

-- m slipped: it slides into the nearest other monster, or on the way it was going
local function slip(t, peel, m)
	local A = t.A
	local from = m.Ground
	local best, bestD
	for _, o in ipairs(t:Near(from, A.Slide + 1)) do
		if o ~= m then
			local d = (V3(o.Position.X - from.X, 0, o.Position.Z - from.Z)).Magnitude
			if d > 0.5 and d < (bestD or math.huge) then best, bestD = o, d end
		end
	end
	local dir = best and V3(best.Position.X - from.X, 0, best.Position.Z - from.Z).Unit or m.Facing or t.Front
	local far = best and math.clamp(bestD, 2, A.Slide) or A.Slide * 0.7
	local held = t:Hold(m, "Slip", A.Slip)
	local studs = held > 0 and t:Move(m, from + dir * far, 0, far / A.SlideSpeed) or 0
	local to = studs > 0 and from + dir * studs or from
	local secs = studs / A.SlideSpeed
	t:Show("Slip", peel.No, m, to, secs)
	-- they all go down in a heap when it gets there
	t:Later(secs, function()
		t:Blast(to, A.Bump, peel.Shot.Left, { Shot = peel.Shot })
		t:Done(peel.Shot)
	end)
end

function BananaMonkey.Step(t, now)
	local A = t.A
	for i = #t.Peels, 1, -1 do
		local peel = t.Peels[i]
		if now >= peel.Down then
			if not peel.Lies then
				peel.Lies = true
				t:Blast(peel.At, A.Splat, peel.Shot.Total * peel.Part, { Shot = peel.Shot })
			elseif now >= peel.Down + 0.12 then
				local on = t:Near(peel.At, A.Step)
				if #on > 0 then
					table.remove(t.Peels, i)
					slip(t, peel, on[1])
				elseif now >= peel.Down + A.Lie then
					drop(t, i, false)
				end
			end
		end
	end
end

return BananaMonkey
