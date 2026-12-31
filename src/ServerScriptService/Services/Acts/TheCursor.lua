-- The Cursor (Shared.Turrets.TheCursor): twice it drags a box round the thickest crowd (hits all in it), picks up to Files of them up
-- (t:Take) and drops them in a bin that stands behind the crowd; the lid slams (they and whoever is round the bin), and they come out
-- beside it. Who is too heavy for that is clicked instead. The third time it hangs: Windows pop up in a row through the
-- crowd and fall over away from the turret, each on whoever stands behind it.
-- Shows: Drag(middle of the box, the way out, which corner first (1 or -1), seconds till it is there, seconds it pulls);
--   Drop(those it has, where each comes out, the bin, seconds they stay, seconds till the slam); Slam(the bin, how many it hits round it);
--   Click(on whom, where); Hang(where the first window stands, the way they go, sideways (studs of one step), how many); Tip(the same):
--   over they go.
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
local V3 = Vector3.new
local TheCursor = {}

local function flat(v) return V3(v.X, 0, v.Z) end
local function away(t, p)
	local d = flat(p - t.Foot)
	return d.Magnitude > 0.5 and d.Unit or t.Front
end

-- those in a rectangle on the ground: mid, the way it is deep, half its depth and width
local function inside(t, mid, way, deep, wide)
	local out = {}
	for _, m in ipairs(t:Near(mid, math.sqrt(deep * deep + wide * wide))) do
		local d = flat(m.Position - mid)
		local r = m.Radius * 0.5
		if math.abs(d:Dot(way)) <= deep + r and math.abs(d.X * way.Z - d.Z * way.X) <= wide + r then table.insert(out, m) end
	end
	return out
end

---------------------------------------------------------------- drag and drop
-- where the bin stands: behind them, on open ground
local function bin(t, mid, way)
	local A = t.A
	for _, side in ipairs({ 0, 14, -14, 26, -26 }) do
		local p = mid + way * (A.Deep / 2 + A.Behind) + V3(-way.Z, 0, way.X) * side
		p = t:Ground(p.X, p.Z)
		if not t:Outside(p + V3(0, 2, 0), t.Front) then return p end
	end
	return t:Ground(mid.X, mid.Z)
end

local function drag(t, m, aim)
	local A = t.A
	local mid = m and ActAim.Crowd(t, m, A.Deep / 2, A.Go + A.Drag) or aim
	mid = t:Ground(mid.X, mid.Z)
	local way = away(t, mid)
	t.Side = -(t.Side or 1)
	t:Show("Drag", mid, way, t.Side, A.Go, A.Drag)
	local shot = t:Shot(t:Budget(A.Every))
	t:Later(A.Go + A.Drag, function()
		local list = inside(t, mid, way, A.Deep / 2, A.Wide / 2)
		t:Share(list, shot.Total * A.Pick, { Shot = shot })
		local at = bin(t, mid, way)
		local files, lands, heavy = {}, {}, nil
		for _, o in ipairs(list) do
			if o.Health > 0 and not o.Gone then
				local s, land = 0, nil
				if #files < A.Files and o.Radius <= A.Big and not o.Data.IsBoss then
					local a = (#files * 0.62 + 0.3) * math.pi
					s, land = t:Take(o, "Binned", A.Stay, { To = t:Ground(at.X + math.cos(a) * A.Out, at.Z + math.sin(a) * A.Out), Over = true, Arc = 24 })
				end
				if s >= A.Stay * 0.9 then
					table.insert(files, o)
					table.insert(lands, land)
				else
					if s > 0 then t:Back(o) end
					if o.Radius > (heavy and heavy.Radius or A.Heavy) then heavy = o end
				end
			end
		end
		if #files == 0 and not heavy then -- (they were all in there a moment ago: then it clicks the strongest)
			for _, o in ipairs(list) do
				if o.Health > (heavy and heavy.Health or 0) and not o.Gone then heavy = o end
			end
		end
		local rest = shot.Left
		if #files > 0 then
			if heavy then rest *= A.Clicked end
			local slam = shot.Left - (heavy and rest or 0)
			t:Show("Drop", files, lands, at, A.Stay, A.Slam)
			t:Later(A.Slam, function()
				for _, o in ipairs(files) do t:Hurt(o, slam * A.Crush / #files, { Shot = shot, Kind = "Bin" }) end
				t:Show("Slam", at, t:Blast(at, A.Round, slam * (1 - A.Crush), { Shot = shot }))
			end)
		end
		for i = 1, heavy and A.Clicks or 0 do
			t:Later(0.15 + (A.Stay - 0.3) * (i - 1) / A.Clicks, function()
				if t:Hurt(heavy, rest / A.Clicks, { Shot = shot }) > 0 then t:Show("Click", heavy, heavy.Position) end
			end)
		end
		t:Later(A.Stay + 0.1, function() -- (what is left of it: they come down hard)
			if #files > 0 then t:Blast(at, A.Round, shot.Left, { Shot = shot }) end
			t:Done(shot)
		end)
	end)
	return A.Every
end

---------------------------------------------------------------- it hangs
local function hang(t, m, aim)
	local A = t.A
	local wait = A.Pop * A.Windows + A.Hang
	local mid = m and ActAim.Crowd(t, m, A.Deep / 2, wait + A.Fall) or aim
	local way = away(t, mid)
	local long = A.Step * (A.Windows - 1) + A.High
	t.Side = -(t.Side or 1)
	local side = V3(-way.Z, 0, way.X) * A.Slip * t.Side
	-- the row goes through the middle of them, but starts outside what the turret stands on
	local far = math.max(flat(mid - t.Foot).Magnitude - long / 2, flat(t:Edge(way) - t.Foot).Magnitude + 3)
	local first = t.Foot + way * far - side * (A.Windows - 1) / 2
	first = t:Ground(first.X, first.Z)
	t:Show("Hang", first, way, side, A.Windows)
	local shot = t:Shot(t:Budget(A.EveryHang))
	t:Later(wait, function() t:Show("Tip", first, way, side, A.Windows) end)
	local function under(i) return inside(t, first + (way * A.Step + side) * (i - 1) + way * A.High / 2, way, A.High / 2, A.Broad / 2) end
	for i = 1, A.Windows do
		t:Later(wait + A.Next * (i - 1) + A.Fall, function()
			local list, more = under(i), 1
			for j = i + 1, A.Windows do more += #under(j) > 0 and 1 or 0 end -- (those that will hit nobody leave their part to the others)
			t:Share(list, shot.Left / more, { Shot = shot, From = first })
			if i == A.Windows then t:Done(shot) end
		end)
	end
	return A.EveryHang
end

function TheCursor.Act(t)
	local A = t.A
	local m, aim = t:Pick("Pack", A.Deep / 2)
	if not aim then return nil end
	t:Aim(aim)
	t.No = (t.No or 0) + 1
	return (t.No % A.Crash == 0 and hang or drag)(t, m, aim)
end

return TheCursor
