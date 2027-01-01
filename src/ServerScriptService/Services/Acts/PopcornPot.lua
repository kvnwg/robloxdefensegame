-- Popcorn Pot (Shared.Turrets.PopcornPot): throws a handful of kernels, each at the feet of one of the crowd. Then they pop one
-- after another, the one with the most monsters round it first; the more monsters round the handful, the quicker.
-- Piloted (Act.Pilot): the pilot keeps the heat (Util.PilotMath Heat) and it rains where they point, a handful every Rain seconds; each kernel pops as
-- it lands.
-- Shows: Rain(seconds in the air, where each lands, heat 0 to 1, did it burn); Toss(handful number, seconds in the air, where each lands); Pop(handful number, which, monsters it hit); a handful
--   still lying there after its time pops all at once.
-- Beside a monster that somebody else set on fire (t:FireAt, only with GameConfig.Combos) the whole handful goes off like mad, and harder.
-- At a castle's Forge (t:Served) the kernels are red hot already: all of them pop as they land.
local RS = game:GetService("ReplicatedStorage")
local ActAim = require(RS.Shared.Util.ActAim)
local PilotMath = require(RS.Shared.Util.PilotMath)
local HOT = require(RS.Shared.Data.Combos).SetOff.Food
local V3 = Vector3.new
local PopcornPot = {}

function PopcornPot.Start(t)
	t.Hands, t.Made = {}, 0
	t.Rains = {}
end

function PopcornPot.Act(t, now)
	local A = t.A
	local m, aim = t:Pick("Pack", 6)
	if not aim then return nil end
	t:Aim(aim)
	local crowd = t:Near(aim, 9)
	local kernels, points = {}, {}
	for i = 1, A.Kernels do
		local o, at = crowd[(i - 1) % math.max(#crowd, 1) + 1], nil
		if o and i <= #crowd then
			at = ActAim.Lead(o, A.Fly)
		else
			local a, r = t.Rng:NextNumber() * 6.28, A.Spread * math.sqrt(t.Rng:NextNumber())
			at = (m and ActAim.Lead(m, A.Fly) or aim) + V3(math.cos(a) * r, 0, math.sin(a) * r)
		end
		at = t:Ground(at.X, at.Z)
		points[i] = at
		kernels[i] = { No = i, At = at }
	end
	t.Made += 1
	table.insert(t.Hands, { No = t.Made, Kernels = kernels, Shot = t:Shot(t:Budget(A.Every)), Down = now + A.Fly, Next = now + A.Fly + (t:Served("Forge") and 0 or 0.1) })
	t:Show("Toss", t.Made, A.Fly, points)
	return A.Every
end

function PopcornPot.Step(t, now)
	local A = t.A
	while t.Rains[1] and now >= t.Rains[1].Down do
		local rain = table.remove(t.Rains, 1)
		local fire = t:FireAt(rain.Spot, A.Spread)
		if fire then t:Cooked(fire, rain.Spot, A.Spread + A.Pilot.Pop, rain.Shot.Left) end
		for _, at in ipairs(rain.Points) do t:Blast(at, A.Pilot.Pop, rain.Shot.Total / #rain.Points, { Shot = rain.Shot }) end
		t:Done(rain.Shot)
	end
	for i = #t.Hands, 1, -1 do
		local hand = t.Hands[i]
		if now >= hand.Next then
			-- the kernel with the most round it, and how many stand round the handful
			local best, most, seen, round = nil, 0, {}, 0
			for _, k in ipairs(hand.Kernels) do
				local list = t:Near(k.At, A.Pop)
				for _, m in ipairs(list) do
					if not seen[m] then seen[m] = true round += 1 end
				end
				if #list > most then best, most = k, #list end
			end
			local late = now >= hand.Down + A.Lie
			if not best and late then best = hand.Kernels[1] end
			if best and not hand.Hot then
				local fire = t:FireAt(best.At, HOT.Reach)
				if fire then
					hand.Hot = true
					t:Cooked(fire, best.At, A.Spread + A.Pop, hand.Shot.Left)
				end
			end
			if best then
				table.remove(hand.Kernels, table.find(hand.Kernels, best))
				local n = t:Blast(best.At, A.Pop, hand.Shot.Total / A.Kernels, { Shot = hand.Shot })
				t:Show("Pop", hand.No, best.No, n)
			end
			hand.Next = now + (t:Served("Forge") and 0 or hand.Hot and HOT.Rattle or late and 0.08 or A.Slow + (A.Fast - A.Slow) * math.min(round / A.Crowd, 1))
			if #hand.Kernels == 0 then
				t:Done(hand.Shot)
				table.remove(t.Hands, i)
			end
		end
	end
end

---------------------------------------------------------------- piloted
local Pilot = {}
PopcornPot.Pilot = Pilot

function Pilot.Start(t)
	t.Flame, t.Heat, t.NextRain = 0, t.A.Pilot.After, 0
end

-- a handful comes down round the pointer: at the feet of those in the ring first
local function rain(t, p, now, burnt: boolean)
	local P = t.A.Pilot
	local spot = p:Spot(t)
	local good = t.Heat >= P.Good[1]
	local wide = burnt and P.Ring[2] or P.Ring[1] + (P.Ring[2] - P.Ring[1]) * t.Heat
	local n = P.Drops[burnt and 3 or good and 2 or 1]
	local crowd = t:Near(spot, wide)
	local points = {}
	local from = t.Rng:NextInteger(1, math.max(#crowd, 1))
	for i = 1, n do
		local at
		if not burnt and i <= #crowd then
			at = ActAim.Lead(crowd[(from + i - 2) % #crowd + 1], P.Fly)
		else
			local a, r = t.Rng:NextNumber() * 6.28, wide * math.sqrt(t.Rng:NextNumber())
			at = spot + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		end
		points[i] = t:Ground(at.X, at.Z)
	end
	t:Show("Rain", P.Fly, points, math.floor(t.Heat * 100 + 0.5) / 100, burnt)
	table.insert(t.Rains, { Down = now + P.Fly, Spot = spot, Points = points, Shot = t:Shot(t:Budget(p:Due(t))) })
	t.NextRain = now + P.Rain
	if burnt then
		p:Score(0, P.Score.Burnt)
	else
		-- how near to the gold it is, and whom it rains on
		local off = math.max(P.Good[1] - t.Heat, t.Heat - P.Good[2], 0)
		local well = math.max(1 - off / 0.25, 0) * math.min(#crowd / math.clamp(#t:Seen(), 1, P.Full), 1)
		p:Score(well, well >= p.Skill and P.Score.Good or P.Score.Bad)
	end
end

function Pilot.Step(t, p, now, dt)
	local P = t.A.Pilot
	t:Aim(p:Spot(t))
	t.Flame, t.Heat = PilotMath.Heat(t.Flame, t.Heat, p.Held, dt, P.Heat)
	if t.Heat >= P.Burns then
		rain(t, p, now, true)
		t.Flame, t.Heat = 0, P.After
	elseif now >= t.NextRain then
		rain(t, p, now, false)
	end
end

return PopcornPot
