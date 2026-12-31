-- Popcorn Pot (Shared.Turrets.PopcornPot): throws a handful of kernels, each at the feet of one of the crowd. Then they pop one
-- after another, the one with the most monsters round it first; the more monsters round the handful, the quicker.
-- Shows: Toss(handful number, seconds in the air, where each lands); Pop(handful number, which, monsters it hit); a handful
--   still lying there after its time pops all at once.
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
local V3 = Vector3.new
local PopcornPot = {}

function PopcornPot.Start(t)
	t.Hands, t.Made = {}, 0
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
	table.insert(t.Hands, { No = t.Made, Kernels = kernels, Shot = t:Shot(t:Budget(A.Every)), Down = now + A.Fly, Next = now + A.Fly + 0.1 })
	t:Show("Toss", t.Made, A.Fly, points)
	return A.Every
end

function PopcornPot.Step(t, now)
	local A = t.A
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
			if best then
				table.remove(hand.Kernels, table.find(hand.Kernels, best))
				local n = t:Blast(best.At, A.Pop, hand.Shot.Total / A.Kernels, { Shot = hand.Shot })
				t:Show("Pop", hand.No, best.No, n)
			end
			hand.Next = now + (late and 0.08 or A.Slow + (A.Fast - A.Slow) * math.min(round / A.Crowd, 1))
			if #hand.Kernels == 0 then
				t:Done(hand.Shot)
				table.remove(t.Hands, i)
			end
		end
	end
end

return PopcornPot
