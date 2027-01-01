-- The Cursor (Shared.Turrets.TheCursor): twice it drags a box round the thickest crowd (hits all in it), picks up to Files of them up
-- (t:Take) and drops them in a bin that stands behind the crowd; the lid slams (they and whoever is round the bin), and they come out
-- beside it. Who is too heavy for that is clicked instead. The third time it hangs: Windows pop up in a row through the
-- crowd and fall over away from the turret, each on whoever stands behind it.
-- Shows: Drag(middle of the box, the way out, which corner first (1 or -1), seconds till it is there, seconds it pulls);
--   Drop(those it has, where each comes out, the bin, seconds they stay, seconds till the slam); Slam(the bin, how many it hits round it);
--   Click(on whom, where); Hang(where the first window stands, the way they go, sideways (studs of one step), how many); Tip(the same):
--   over they go.
-- Piloted (Pilot, below; docs/design-review/piloting): it is somebody's own mouse. Mine(where the pointer is); Mouse(where); Corner(where the button went
--   down, the way out); Shut(the other corner, how many in it); Grab(those it has, seconds each, which place under the pointer, the bin); Dunk(those, where
--   each comes out, the bin, seconds until the slam, seconds until they are out); Slip(those, where they land, seconds); Busy(one that can't be lifted);
--   Blue(the middle of it, the way out, how wide, how deep, seconds it falls); Fatal(the middle, how many); Mine(nil): it is the mouse's again.
local Util = game:GetService("ReplicatedStorage").Shared.Util
local ActAim = require(Util.ActAim)
local CursorBox = require(Util.CursorBox)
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
	local stay = math.max(A.Stay / math.sqrt(t._rate), A.Slam + 0.45) -- (quicker: it has them more often, so not as long each time)
	t:Later(A.Go + A.Drag, function()
		local list = inside(t, mid, way, A.Deep / 2, A.Wide / 2)
		if t.Hand then -- (somebody has taken the mouse meanwhile: this box is all)
			t:Share(list, shot.Left, { Shot = shot })
			t:Done(shot)
			return
		end
		t:Share(list, shot.Total * A.Pick, { Shot = shot })
		local at = bin(t, mid, way)
		local files, lands, heavy = {}, {}, nil
		for _, o in ipairs(list) do
			if o.Health > 0 and not o.Gone then
				local s, land = 0, nil
				if #files < A.Files and o.Radius <= A.Big and not o.Data.IsBoss then
					local a = (#files * 0.62 + 0.3) * math.pi
					s, land = t:Take(o, "Binned", stay, { To = t:Ground(at.X + math.cos(a) * A.Out, at.Z + math.sin(a) * A.Out), Over = true, Arc = 24 })
				end
				if s >= stay * 0.9 then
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
			t:Show("Drop", files, lands, at, stay, A.Slam)
			t:Later(A.Slam, function()
				for _, o in ipairs(files) do t:Hurt(o, slam * A.Crush / #files, { Shot = shot, Kind = "Bin" }) end
				t:Show("Slam", at, t:Blast(at, A.Round, slam * (1 - A.Crush), { Shot = shot }))
			end)
		end
		for i = 1, heavy and A.Clicks or 0 do
			t:Later(0.15 + (stay - 0.3) * (i - 1) / A.Clicks, function()
				if t:Hurt(heavy, rest / A.Clicks, { Shot = shot }) > 0 then t:Show("Click", heavy, heavy.Position) end
			end)
		end
		t:Later(stay + 0.1, function() -- (what is left of it: they come down hard)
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

---------------------------------------------------------------- piloted
local Pilot = {}
TheCursor.Pilot = Pilot
local MOST = 1.2 -- seconds of its DPS at most for everybody in the box: more wouldn't get through (TurretActRules.Hit), and is kept for the next

-- t.Hand = { Tell, Way = up on its pilot's screen, Owed = seconds of its act there are to pay for, Box = { A = the corner, Way } while the button is down, Load = { List = { { M, I = which place, Till } },
--   Bin, Well, Shot } under the pointer, Row = good ones so far, Busy = until when the computer is }
local function there(t, p) return t:Ground(t.Foot.X + p.X, t.Foot.Z + p.Y) end

function Pilot.Start(t, p)
	local at = there(t, p)
	t.Hand = { Tell = 0, Owed = 0, Row = 0, Busy = 0, Way = away(t, at) }
	t:Show("Mine", at)
end

-- where the bin stands: beside the box, where there is more room; on open ground
local function beside(t, mid, way)
	local P = t.A.Pilot
	local side = V3(-way.Z, 0, way.X)
	local s = #t:Near(mid + side * P.Bin[1], 14) > #t:Near(mid - side * P.Bin[1], 14) and -1 or 1
	for _, far in ipairs(P.Bin) do
		for _, k in ipairs({ s, -s }) do
			local at = t:Ground(mid.X + side.X * far * k, mid.Z + side.Z * far * k)
			if not t:Outside(at + V3(0, 2, 0), t.Front) and ActAim.Wall(t, at) > 7 and flat(at - t.Foot).Magnitude < t.Range then return at end
		end
	end
	return ActAim.Clear(t, mid + side * P.Bin[1] * s, 7)
end

-- up to Files of them hang under the pointer, those nearest to the middle first
local function grab(t, H, p, list, mid, way, now)
	local A, P = t.A, t.A.Pilot
	table.sort(list, function(a, b) return flat(a.Position - mid).Magnitude < flat(b.Position - mid).Magnitude end)
	local L = { List = {}, Bin = beside(t, mid, way) }
	local models, times, places, busy = {}, {}, {}, nil
	for _, m in ipairs(list) do
		if #models >= A.Files then break end
		if m.Health > 0 and not m.Gone then
			local s = 0
			if m.Radius <= A.Big and not m.Data.IsBoss then
				s = t:Take(m, "Binned", P.Carry, { Over = true, Arc = 24, To = function() return there(t, p) end })
			end
			if s > P.Fall then
				table.insert(L.List, { M = m, Till = now + s - P.Fall })
				table.insert(models, m)
				table.insert(times, s)
				table.insert(places, #models)
			elseif m.Data.IsBoss or m.Radius > A.Heavy and not busy then
				busy = m
			end
		end
	end
	if busy and (busy.Data.IsBoss or #models == 0) then t:Show("Busy", busy, busy.Position) end
	if #models == 0 then return end
	H.Load = L
	t:Show("Grab", models, times, places, L.Bin)
end

-- three good ones: the computer has had enough, and its blue screen falls on everybody in the next box
local function crash(t, H, p, box, well, now)
	local P = t.A.Pilot
	local wide = table.clone(box)
	wide.W, wide.D = math.max(box.W, 16) * P.Wider, math.max(box.D, 12) * P.Wider
	t:Show("Blue", box.Mid, box.Way, wide.W, wide.D, P.Crash)
	local shot = t:Shot(t:Budget(math.min(H.Owed, P.Keep * t._rate)))
	H.Owed, H.Busy = math.max(H.Owed - shot.Total, 0), now + P.Crash
	t:Later(P.Crash, function()
		local hit = CursorBox.In(t:Near(box.Mid, math.sqrt(wide.W ^ 2 + wide.D ^ 2)), wide)
		if #hit > 0 then t:Share(hit, math.min(shot.Left, MOST * #hit), { Shot = shot, From = box.Mid + V3(0, 20, 0), Kind = "Bin" }) end
		H.Owed += shot.Left
		t:Done(shot)
		t:Show("Fatal", box.Mid, #hit)
		if p.Playing and #hit > 0 then p:Score(math.max(well, 0.9), P.Score) end
	end)
end

function Pilot.Press(t, p, now)
	local H = t.Hand
	if not H or H.Box or H.Load or now < H.Busy then return end
	local a = there(t, p)
	H.Box = { A = a, Way = H.Way }
	p:Score(p.Skill, 0) -- (nothing changes, but they are at it)
	t:Show("Corner", a, H.Box.Way)
end

function Pilot.Release(t, p, now)
	local H, P = t.Hand, t.A.Pilot
	local B = H and H.Box
	if not B then return end
	H.Box = nil
	local b = there(t, p)
	local box = CursorBox.Of(B.A, b, B.Way, t.A)
	local seen = t:Seen()
	local list = math.max(box.W, box.D) >= P.Least and CursorBox.In(seen, box) or {}
	t:Show("Shut", b, #list)
	if #list == 0 then return end
	local well = math.clamp(#list / (P.Good * math.min(CursorBox.Best(seen, B.Way, t.A), P.Full)), 0, 1)
	H.Row = well >= P.Gold and H.Row + 1 or H.Row
	if H.Row > P.Row then
		H.Row = 0
		crash(t, H, p, box, well, now)
		return
	end
	local shot = t:Shot(t:Budget(math.min(H.Owed, P.Keep * t._rate) * P.Pick))
	H.Owed = math.max(H.Owed - shot.Total, 0)
	t:Share(list, math.min(shot.Left, MOST * #list), { Shot = shot })
	H.Owed += shot.Left
	t:Done(shot)
	p:Score(well, P.Score * (1 - P.Binned))
	grab(t, H, p, list, box.Mid, B.Way, now)
	if H.Load then H.Load.Well = well end
end

-- they are over it: in they go, the lid slams, and after a moment they climb out beside it
local function dunk(t, H, p)
	local A, P, L = t.A, t.A.Pilot, H.Load
	H.Load = nil
	local models, lands = {}, {}
	for i, e in ipairs(L.List) do
		local a = (i * 0.62 + 0.3) * math.pi
		models[i] = e.M
		lands[i] = t:Settle(e.M, t:Ground(L.Bin.X + math.cos(a) * A.Out, L.Bin.Z + math.sin(a) * A.Out)) or e.M.Ground
	end
	t:Show("Dunk", models, lands, L.Bin, P.Slam, P.Slam + P.Burp)
	p:Score(L.Well, P.Score * P.Binned)
	local shot = t:Shot(t:Budget(math.min(H.Owed, P.Keep * t._rate)))
	H.Owed = math.max(H.Owed - shot.Total, 0)
	t:Later(P.Slam, function()
		local slam = shot.Left
		for _, e in ipairs(L.List) do t:Hurt(e.M, slam * P.Crush / #L.List, { Shot = shot, Kind = "Bin" }) end
		t:Show("Slam", L.Bin, #models + t:Blast(L.Bin, P.Round, slam * (1 - P.Crush), { Shot = shot }))
	end)
	t:Later(P.Slam + P.Burp, function()
		for _, e in ipairs(L.List) do t:Back(e.M) end
		H.Owed += shot.Left
		t:Done(shot)
	end)
end

-- too long on the way: they slip off the pointer
local function slip(t, p, list)
	local P, at = t.A.Pilot, there(t, p)
	local models, places = {}, {}
	for i, e in ipairs(list) do
		local a, far = i * 2.4, 2 * math.sqrt(i)
		models[i] = e.M
		places[i] = t:Settle(e.M, t:Ground(at.X + math.cos(a) * far, at.Z + math.sin(a) * far)) or e.M.Ground
	end
	t:Show("Slip", models, places, P.Fall)
	t:Later(P.Fall, function() for _, e in ipairs(list) do t:Back(e.M) end end)
end

function Pilot.Step(t, p, now, dt)
	local A, P, H = t.A, t.A.Pilot, t.Hand
	if not H then return end
	H.Owed = math.min(H.Owed + dt * t._rate, A.Bank * t._rate)
	local at = there(t, p)
	t:Aim(at)
	if not H.Box then H.Way = CursorBox.Turn(H.Way, p.X, p.Y, P.Loose) end
	if now >= H.Tell then
		H.Tell = now + P.Tell
		t:Show("Mouse", at)
	end
	local L = H.Load
	if not L then return end
	local off
	for i = #L.List, 1, -1 do
		local e = L.List[i]
		if now >= e.Till or not e.M.Gone then
			table.remove(L.List, i)
			if e.M.Gone then
				off = off or {}
				table.insert(off, e)
			end
		end
	end
	if off then slip(t, p, off) end
	if #L.List == 0 then
		H.Load = nil
	elseif flat(at - L.Bin).Magnitude <= P.Mouth then
		dunk(t, H, p)
	end
end

-- the mouse has it again; whoever still hangs there comes down first
function Pilot.Rest(t, p)
	local H = t.Hand
	if not H then return end
	if H.Load then slip(t, p, H.Load.List) end
	t.Hand = nil
	t:Show("Mine")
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
