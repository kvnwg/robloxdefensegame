-- Moon Winch (Shared.Turrets.MoonWinch): one pull at the chain every Act.Every seconds while somebody is there; with each one Act.Stones
-- stones come off the moon and fall on the crowd. After Act.Pulls of them it hangs over the thickest of it, and falls. What it threw up
-- comes down round it a moment later, while it lies there; then it is off home and the winding starts again. By night (RunState IsNight) it is wider.
-- Shows: Pull(where it will hang, seconds); Stones(where each comes down, seconds); Drop(where, seconds it hangs, seconds it falls, how wide);
--   Land(where, monsters hit). State: Down = how far it is, 0 (over the horizon) to 1 (over the lane); Night = is it wide.
local RunState = game:GetService("ReplicatedStorage"):WaitForChild("RunState")
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
local ActTurns = require(script.Parent.Parent.ActTurns)
local V3 = Vector3.new
local UP = Vector3.yAxis
local MoonWinch = {}

function MoonWinch.Start(t)
	t.N, t.Since = 0, os.clock()
	t.Night = RunState:GetAttribute("IsNight") == true
	t:Set("Down", 0)
	t:Set("Night", t.Night)
end

local function wide(t)
	return t.A.Radius * (t.Night and t.A.Night or 1)
end

-- stones on n monsters of the crowd round a point (or round the gunner's aim); seconds = what they spend together
local function stones(t, at, r, n, seconds, fly)
	local A = t.A
	local near = t:Near(at + UP, r)
	local list = {}
	for i = 1, n do
		local m = #near > 0 and table.remove(near, t.Rng:NextInteger(1, #near)) or nil
		local p
		if m then
			p = ActAim.Lead(m, fly)
		else
			local a, far = t.Rng:NextNumber(0, math.pi * 2), r * 0.7 * t.Rng:NextNumber() ^ 0.5
			p = at + V3(math.cos(a), 0, math.sin(a)) * far
		end
		list[i] = t:Ground(p.X, p.Z)
	end
	local shot = t:Shot(seconds)
	t:Show("Stones", list, fly)
	t:Later(fly, function()
		for _, p in ipairs(list) do t:Blast(p + UP, A.StoneRadius, shot.Total / n, { Shot = shot, From = p + UP * 30, Kind = "Drop" }) end
		t:Done(shot)
	end)
end

-- never on the castle: it comes down in front of it, its rim at the wall
local function clear(t, aim, r)
	local d = V3(aim.X - t.Foot.X, 0, aim.Z - t.Foot.Z)
	local dir = d.Magnitude > 0.5 and d.Unit or t.Front
	local e = t:Edge(dir) - t.Foot
	local p = t.Foot + dir * math.max(d.Magnitude, V3(e.X, 0, e.Z).Magnitude + r * 0.86)
	return t:Ground(p.X, p.Z)
end

local function drop(t, now, m, aim)
	local A = t.A
	local r = wide(t)
	local all = A.Hang + A.Fall
	if m then aim = ActAim.Crowd(t, m, r, all) end
	local at = clear(t, aim, r)
	local shot = t:Shot(t:Budget(math.min(now - t.Since, A.Bank)) * A.LandShare)
	t.N, t.Since = 0, now + all
	t:Show("Drop", at, A.Hang, A.Fall, r)
	t:Later(all, function()
		t:Show("Land", at, (t:Blast(at + UP, r + 1.5, shot.Total, { Shot = shot, From = at + UP * 40, Kind = "Drop" })))
		t:Done(shot)
		stones(t, at, r + 6, A.After, t:Budget(A.Every) * A.StoneShare, A.Lie)
		t:Set("Down", 0)
	end)
	return all + A.Lie
end

function MoonWinch.Stop(t) ActTurns.Leave(t) end

function MoonWinch.Act(t, now)
	local A = t.A
	local m, aim = t:Pick("Pack", wide(t))
	if not aim then return nil end
	t:Aim(aim)
	local night = RunState:GetAttribute("IsNight") == true
	if night ~= t.Night and t.N < A.Pulls * 0.7 then
		t.Night = night
		t:Set("Night", night)
	end
	if t.N >= A.Pulls then
		return drop(t, now, m, aim)
	end
	-- (one more pull and it hangs over the lane: is somebody else there? Then it stays where it is and they get stones)
	if t.N < A.Pulls - 1 or ActTurns.Ask(t, now, clear(t, aim, wide(t)), wide(t), A.Every + A.Hang + A.Fall + A.Lie) then t.N += 1 end
	t:Set("Down", math.floor(t.N / A.Pulls * 100 + 0.5) / 100)
	t:Show("Pull", clear(t, aim, wide(t)), A.Every)
	stones(t, t:Ground(aim.X, aim.Z), wide(t), A.Stones, t:Budget(A.Every) * A.StoneShare, A.StoneFly)
	return A.Every
end

return MoonWinch
