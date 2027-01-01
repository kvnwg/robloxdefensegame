-- CastleBuildController: the castle's build screen (castle step 2, docs/design-review/castle/BUILD.md part G; user, 2026-12-31: "i want
-- it to feel like a gaem where u can actualyl build a sick looking castle"). Only with GameConfig.Castle.On: STRUCTURES and B open it.
-- What you do and what is asked of the server is here; the buttons are CastleBuildUI, what is drawn at the castle CastleGhost,
-- the castle itself CastleMirror, the maths Util.CastlePreview. Numbers: Data.CastleBuild.
--
--   A shape in your hand: the ghost clicks onto the castle under the pointer. Click: it is placed, the next one is in your hand.
--   Press on a wall, slanted wall or bridge and pull: a row of them; let go: they are placed. R turns (walls by 45 degrees).
--   Standing still, the ghost shows the doorways and ladders that will come, where there will be none and why, and where turrets
--   can hang. E / Q: only on this floor. 1 to 7: the shapes. Right click: put it away.
--   Nothing in your hand: point at a part (white), click: MOVE, TURN, DOORS, LOOK, TAKE DOWN; or pull it straight to where you want it.
--   What only it holds up goes along. X takes down what you point at. Z and Y: undo, redo.
--   The two last cards of the shelf turn it over. ROLLED (8): what was rolled and is placed as it is: rings, bells, arches, fences, barracks.
--   One in your hand is BuildController's (Begin with this screen as opts.Screen): its rules, its ghost, this screen's hands. Nothing
--   in your hand: a click on one of your own that stands (a turret too): MOVE, TO BAG; X: back into the bag.
--   Special rooms (Util.RoomRules: Kitchen, Forge ...) lie there too, but are parts of the castle: in your hand they click on like any other, lines of
--   cubes run to what they will work with (CastleLinks). No room for one more: pointed at a plain part of yours of the same shape, they move
--   in there. TAKE DOWN brings one back into the bag.
--   LOOK (CastleLookUI): its walls, what is on top, its colours, the sign on its banners; for this part, its row, all of its kind or
--   everything (Util.CastleLook). Also in a fight. New parts wear what was picked last. Looks never change strength.
--   SAVED (9): three saved castles. An empty card saves what stands, a full one takes the whole castle in your hand: green goes up now, white
--   when the castle has grown, red can't. R turns it by a quarter, a click (BUILD IT, the tick) puts it up part by part, asked twice when something
--   has to come down for it; SAVE (X) writes over it. A run with nothing built yet opens with the last one in your hand.
--   From above: the camera flies over the castle (CastleCamera; V or the button beside the floors: on foot and back). A break opens that
--   way, a fight on foot; a hit in a fight brings you back to yourself. Over the floor one builds on everything is see-through.
--   Phone: the grip under the ghost moves it, the one at its end pulls a row, a tap on the ground brings it there, the green tick places.
--   Gamepad: the middle of the screen points. R2 places (hold and turn: a row), Y turns, X takes down, d-pad: floors and shapes,
--   L1 and R1 undo and redo, B puts away and leaves.
--
-- PUBLIC: On() -> is this how one builds now?   IsOpen(), Open(shape?), Close(), Toggle()   and what the keys do (also for the tests):
--   Hold(shape or nil), Turn(by?), Floor(by), Press(), Release(), Place(), Undo(back), Take(), Act(name), Aim(viewport point or nil),
--   Side("Parts", "Rolled" or "Saved"), Item(key), Room(bag entry): a special room into your hand, opens the screen; Wear({ Style, Top, Paint, Flag, Sign }: one or more), Reach(), View(above?), Slot(i), PutUp(), Save()
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")

local Shared = RS:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Data"):WaitForChild("GameConfig"))
local ItemCatalog = require(Shared:WaitForChild("Util"):WaitForChild("ItemCatalog"))
local B = require(Shared.Data:WaitForChild("CastleParts")).Build
local BUILD = require(Shared.Data:WaitForChild("CastleBuild"))
local Util = Shared:WaitForChild("Util")
local Grid = require(Util:WaitForChild("CastleGrid"))
local Graph = require(Util:WaitForChild("CastleGraph"))
local Join = require(Util:WaitForChild("CastleJoin"))
local State = require(Util:WaitForChild("CastleState"))
local Body = require(Util:WaitForChild("CastleBody"))
local Preview = require(Util:WaitForChild("CastlePreview"))
local Plan = require(Util:WaitForChild("CastlePlan"))
local ItemStat = require(Util:WaitForChild("ItemStat"))
local Tough = require(Util:WaitForChild("CastleTough"))
local Rooms = require(Util:WaitForChild("RoomRules"))
local RoomModels = require(Util:WaitForChild("RoomModels"))
local Style = require(Util:WaitForChild("CastleStyle"))
local Trim = require(Util:WaitForChild("CastleTrim"))
local Look = require(Util:WaitForChild("CastleLook"))
local ROOMS = require(Shared.Data:WaitForChild("CastleRooms"))
local SideRules = require(Util:WaitForChild("SideRules"))
local View = require(Util:WaitForChild("CastleView"))
local UIKit = require(script.Parent.UIKit)
local Mirror = require(script.Parent.CastleMirror)
local Ghost = require(script.Parent.CastleGhost)
local Build = require(script.Parent.BuildController)
local Fade = require(script.Parent.CastleFade)
local Camera = require(script.Parent.CastleCamera)
local Picture = require(script.Parent.CastlePicture)
local Hands = require(script.Parent.CastleHands)
local Links = require(script.Parent.CastleLinks)

local WORK, SAY, HANDLE = BUILD.Work, BUILD.Say, BUILD.Handle
local LEVEL = Grid.LevelStuds
local C = UIKit.T.Color
local player = Players.LocalPlayer

local Controller = {}
local ui = nil
local S = nil -- while the screen is open: { Shape, Turn, Floor, Look, Sel, Carry, Hover, From (pressed here), Aim, ... }
local lastShape, lastTurn = "Wall", 0
local look = { Style = B.Styles[1], Roof = B.Roofs[1] } -- what new parts look like (Util.CastleLook.New)
local reach = "One" -- how far a look goes
local above = true -- how one likes to build between waves
local lastView, lastCount = nil, 0 -- where the camera was over this castle, and how many parts it had
local closed = 0 -- when the screen was closed
local request

function Controller.On() return GameConfig.Castle.On end
function Controller.IsOpen() return S ~= nil end

local function runState() return RS:FindFirstChild("RunState") end
local function canBuild()
	local rs = runState()
	local state = rs and rs:GetAttribute("State")
	return rs ~= nil and rs:GetAttribute("Mode") ~= "Lobby" and (state == "Intermission" or state == "Wave")
end

local function sfx(name, o)
	pcall(function() require(script.Parent.AudioController).Play(name, o) end)
end
local function buzz(name)
	pcall(function() require(script.Parent.HapticController).Play(name) end)
end

---------------------------------------------------------------- WORK SPREAD OVER FRAMES

local jobs = {} -- { Key, Co }
local deadline = 0
local function pause()
	if os.clock() > deadline then coroutine.yield() end
end
local function job(key, fn)
	for i = #jobs, 1, -1 do
		if jobs[i].Key == key then table.remove(jobs, i) end
	end
	table.insert(jobs, { Key = key, Co = coroutine.create(fn) })
end
local function work()
	deadline = os.clock() + WORK.Budget
	while #jobs > 0 do
		local j = jobs[1]
		local ok, err = coroutine.resume(j.Co)
		if not ok then warn("[CastleBuild] " .. tostring(err)) end
		if coroutine.status(j.Co) == "dead" then
			local i = table.find(jobs, j)
			if i then table.remove(jobs, i) end
		end
		if os.clock() > deadline then return end
	end
end

---------------------------------------------------------------- ASKING THE SERVER

local queue, asking = {}, false
local function ask(action, data, done) -- one after the other, in the order they were done
	table.insert(queue, { action, data, done })
	if asking then return end
	asking = true
	task.spawn(function()
		while #queue > 0 do
			local q = table.remove(queue, 1)
			local ok, yes, message, ids = pcall(request.InvokeServer, request, q[1], q[2])
			if ok and not yes and message == "Slow down" then
				task.wait(WORK.Gap)
				ok, yes, message, ids = pcall(request.InvokeServer, request, q[1], q[2])
			end
			if q[3] then q[3](ok and yes == true, ok and message or SAY.Slow, ids) end
			if #queue > 0 then task.wait(WORK.Gap) end
		end
		asking = false
	end)
end

local SHORT = { [State.Why.Full] = SAY.Full }
local function short(why) return SHORT[why] or why end

-- a line for a moment, at a point of the castle or over the shelf
local function say(text, kind, at)
	if S then S.Said = { short(text), kind or "No", at, os.clock() + 2.2 } end
end

---------------------------------------------------------------- WHERE THE POINTER IS

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include

local function screenPoint()
	if S.Aim then return S.Aim end
	local vp = workspace.CurrentCamera.ViewportSize
	if UIS.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then return UIS:GetMouseLocation() end
	return Vector2.new(vp.X / 2, vp.Y * WORK.Pointer)
end

-- what the pointer is on: a point, and the part of the castle it is on (skip = { [Id] = true }: looked through)
local function pointed(skip)
	local at = screenPoint()
	local ray = workspace.CurrentCamera:ViewportPointToRay(at.X, at.Y)
	local list = { workspace.Terrain }
	local parts = Mirror.State().Plan.Parts
	for _, m in ipairs(workspace.Placed:GetChildren()) do
		local id = m:GetAttribute("CastleId")
		local over = id and (S.Near and S.Near[id] or S.Floor and parts[id] and parts[id].Level > S.Floor)
		if id and not over and not (skip and skip[id]) then table.insert(list, m) end
	end
	rayParams.FilterDescendantsInstances = list
	local dir = ray.Direction.Unit * WORK.Reach
	local hit = workspace:Raycast(ray.Origin, dir, rayParams)
	local id
	if hit and hit.Instance ~= workspace.Terrain then
		local m = hit.Instance:FindFirstAncestorOfClass("Model")
		id = m and m:GetAttribute("CastleId")
	end
	local pos = hit and hit.Position
	if S.Floor and not S.Hand then
		-- the floor one builds on: where the pointer meets it, unless the castle comes first at that height
		local y = S.Floor * LEVEL
		if not (pos and id and pos.Y >= y - 0.1 and pos.Y <= y + LEVEL + 0.1) then
			local down = -ray.Direction.Unit.Y
			local far = down > 0.02 and (ray.Origin.Y - y - 0.5) / down or nil
			pos = far and far > 0 and far < WORK.Reach and ray.Origin + ray.Direction.Unit * far or pos
		end
	end
	return pos, id
end

local function toScreen(v)
	local p, on = workspace.CurrentCamera:WorldToViewportPoint(v)
	return Vector2.new(p.X, p.Y), on and p.Z > 0
end

---------------------------------------------------------------- WHAT IS IN YOUR HAND

-- phone: where the grip hangs: under a box, clear of it; and to its left, for when the shelf is in the way there
local function under(cf, size)
	local mid = toScreen(cf.Position)
	local low, left, off = -math.huge, math.huge, HANDLE.Gap + HANDLE.Size / 2
	for i = 0, 7 do
		local p = toScreen(cf * Vector3.new((i % 2 - 0.5) * size.X, (i // 4 - 0.5) * size.Y, (i // 2 % 2 - 0.5) * size.Z))
		left = math.min(left, p.X)
		if i < 4 then low = math.max(low, p.Y) end
	end
	return Vector2.new(mid.X, low + off), Vector2.new(left - off, mid.Y)
end

local function riders(id)
	local set = { [id] = true }
	for _, i in ipairs(Graph.With(Mirror.State().Plan, id)) do set[i] = true end
	return set
end

local function modelsOf(set)
	local list = {}
	for id in pairs(set) do
		local m = Mirror.Model(id)
		if m then table.insert(list, m) end
	end
	return list
end

-- see-through: what is being moved, where it stands; what is over the floor one builds on; what the camera has flown into. And what hangs on it
local function fade()
	local with, floor = S.Carry and S.Carry.With or S.Into and { [S.Into] = true } or S.Saved and S.Saved.With, S.Floor
	local parts, want = Mirror.State().Plan.Parts, {}
	S.Near = nil
	if Camera.On() then
		local at, by = workspace.CurrentCamera.CFrame.Position, BUILD.View.Through
		for id, p in pairs(parts) do
			local x0, y0, z0, x1, y1, z1 = Grid.Box(p)
			if at.X > x0 - by and at.X < x1 + by and at.Y > y0 - by and at.Y < y1 + by and at.Z > z0 - by and at.Z < z1 + by then
				S.Near = S.Near or {}
				S.Near[id] = true
			end
		end
	end
	if not with and not floor and not S.Near then return Fade.Set(nil) end
	for _, m in ipairs(workspace.Placed:GetChildren()) do
		local id = m:GetAttribute("CastleId") or tonumber(string.match(m:GetAttribute("ManHost") or "", "^Castle(%d+)$"))
		if id and with and with[id] then
			want[m] = BUILD.Fade.Carry
		elseif id and (S.Near and S.Near[id] or floor and parts[id] and parts[id].Level > floor) then
			want[m] = BUILD.Fade.Above
		end
	end
	Fade.Set(want)
end

local function nothing() -- no ghost
	S.R, S.Key, S.Info = nil, nil, nil
	Ghost.Parts(nil)
	Ghost.Ways(nil)
	Ghost.Pegs(nil)
	Links.Hide("Castle")
	if S.Into then
		S.Into = nil
		fade()
	end
end

-- a special room in your hand (or on the one that is chosen): where its cook, its bellows ... go there, and what lies on the cook's plates
local function loose(ix, part, cuts, turrets)
	local kind = Rooms.KindOf(part)
	if not kind then return nil end
	local item, load, snacks = Rooms.Read(part.Room), {}, {}
	local cells = Body.Cells(part)
	for _, t in ipairs(turrets) do
		if t.On == part.Id then
			local at, half = cells:PointToObjectSpace(t.At), t.Model.PrimaryPart.Size / 2
			table.insert(load, { at.X - half.X, at.Y - half.Y, at.Z - half.Z, at.X + half.X, at.Y + half.Y, at.Z + half.Z })
		end
	end
	local spots, corner = RoomModels.Dress(kind, Rooms.Outer(ix, part), Rooms.Serves(item), cuts, cuts and cuts.Doors or {}, load)
	for i, id in ipairs(ROOMS.Rooms[kind].Goes == "Eats" and Rooms.Work(ix, turrets)[part.Id] or {}) do
		for _, t in ipairs(turrets) do if t.Id == id then snacks[i] = ROOMS.Snacks[t.Item] or "Bun" end end
	end
	return { Spots = spots, Corner = corner, Serves = Rooms.Serves(item), Snacks = snacks }
end

-- what it would work with where it hangs now: lines of cubes; and the rooms among it dressed for that place
local function linked(R)
	if not Rooms.On() then return end
	local parts, any = {}, false
	for id in pairs(R.Ok and R.Parts or {}) do parts[id], any = true, true end
	if not any then return Links.Hide("Castle") end
	local moved = {}
	for id, p in pairs(R.Parts) do
		local was = Mirror.State().Plan.Parts[id]
		if was then moved[id] = Body.Cells(p) * Body.Cells(was):Inverse() end
	end
	R.Turrets = Links.Turrets(moved)
	for _, d in ipairs(R.Draw) do if d.Ok then d.Loose = loose(R.Plan, R.Parts[d.Part.Id], d.Cuts, R.Turrets) end end
	Links.Parts("Castle", R.Plan, parts, moved)
end

local function slots() return (player:GetAttribute("StructureLimit") or 3) - (player:GetAttribute("StructuresPlaced") or 0) end
local function placeKey(p) return ("%s,%d,%d,%d,%d"):format(p.Shape, p.X, p.Z, p.Level, p.Turn) end

-- the ghost for where the pointer is now
local function evaluate(force)
	if not force then
		if S.Quiet then
			if os.clock() < S.Quiet[1] and (screenPoint() - S.Quiet[2]).Magnitude < WORK.Pull then return end
			S.Quiet = nil
		end
		if UIS.PreferredInput == Enum.PreferredInput.KeyboardAndMouse and not S.From and not S.First and ui.Over(screenPoint()) then
			if S.R then nothing() end
			return
		end
	end
	if S.First and (S.From or S.Aim or (screenPoint() - S.First).Magnitude >= WORK.Pull) then S.First = nil end
	local st = Mirror.State()
	local carry = S.Carry
	local skip = carry and carry.With
	-- (a phone: where it was tapped or pulled to; it stays there while the camera goes round)
	local pos, on = S.World, S.WorldOn
	if S.Aim or not pos then
		pos, on = pointed(skip)
		if S.First then pos, on = Vector3.zero, nil end
	end
	if UIS.PreferredInput == Enum.PreferredInput.Touch then S.World, S.WorldOn, S.Aim = pos, on, nil end
	if not pos then
		if not S.R then return end
		return nothing()
	end
	if S.Pull then pos = S.Pull end
	local version = Mirror.Version()
	local again = force or S.Version ~= version or S.Seen == nil or (pos - S.Seen).Magnitude > WORK.Move
	if not again then return end
	S.Seen, S.Version = pos, version

	local opts = Mirror.Options(skip)
	local list, row, turn
	if carry then
		local p = st.Plan.Parts[carry.Id]
		if not p then return Controller.Hold(nil) end
		-- (the castle without what is in your hand)
		if carry.Version ~= version then
			carry.Version, carry.Rest = version, Graph.Copy(st.Plan)
			for id in pairs(carry.With) do
				if carry.Rest.Parts[id] then Graph.Take(carry.Rest, carry.Rest.Parts[id]) end
			end
		end
		local spot = Join.Spot(carry.Rest, carry.Shape, pos.X, pos.Y, pos.Z, S.Turn, { Radius = opts.Radius, Blocked = opts.Blocked, Level = S.Floor })
		list = Preview.Carry(st, carry.Id, spot)
		row = {}
		for i, e in ipairs(list) do row[i] = e.To end
		if not spot.Ok then S.SpotWhy = spot.Why else S.SpotWhy = nil end
	else
		local from = S.From or pos
		opts.Level, opts.Cache = S.Floor, S.From and S.Cache or {}
		row, turn = Preview.Line(st, S.Shape, { from.X, from.Y, from.Z }, { pos.X, pos.Y, pos.Z }, S.Turn, opts)
		list = {}
		for i, p in ipairs(row) do list[i] = { To = { Shape = p.Shape, X = p.X, Z = p.Z, Level = p.Level, Turn = p.Turn } } end
		for _, e in ipairs(list) do e.To.Style, e.To.Roof, e.To.Trim = Look.New(look, e.To.Shape) end
	end
	local room = S.Room
	if room then list[1].To.Style, list[1].To.Room = room.Item.Id, room.Text end
	local keys = {}
	for i, p in ipairs(row) do keys[i] = placeKey(p) end
	local key = table.concat(keys, ";") .. "@" .. version .. (room and "@" .. tostring(on) or "")
	if key == S.Key then return end
	S.Key, S.Still, S.Info = key, os.clock(), nil

	opts.Some = #row > 1 and not carry
	local R = Preview.Try(st, list, opts)
	local into = nil
	local full = room and slots() <= 0
	if full then R = { Ok = false, Why = SAY.Swap, Plan = st.Plan, Parts = {}, Left = {}, Used = R.Used } end
	local old = room and not R.Ok and on and st.Plan.Parts[on]
	-- (no room for one more: this one becomes it; no slot left: only one that has one already)
	if old and old.Shape == room.Shape and old.Room ~= room.Text and (old.Room or not full) and Mirror.Mine(on) then
		local to = table.clone(old)
		to.Room, to.Style = room.Text, Rooms.Swapped(old, room.Item)
		local two = Preview.Try(st, { { Id = on, To = to } }, { Owner = opts.Owner, Share = opts.Share })
		if two.Ok then
			R, into, list, row = two, on, { { Id = on, To = to } }, { to }
			keys[1] = placeKey(to)
		end
	end
	if into ~= S.Into then
		S.Into = into
		fade()
	end
	local ok = {}
	if R.Ok then for id, p in pairs(R.Parts) do ok[placeKey(p)] = id end end
	local draw, send = {}, {}
	for i, p in ipairs(row) do
		local id = ok[keys[i]]
		-- (where it can't go it still looks like itself)
		local from = carry and st.Plan.Parts[list[i].Id] or list[i].To
		local part = R.Ok and id and setmetatable({ Id = id }, { __index = R.Parts[id] }) or setmetatable({ Style = from.Style, Roof = from.Roof, Trim = from.Trim, Room = from.Room }, { __index = p })
		draw[i] = { Part = part, Ok = id ~= nil }
		if id then table.insert(send, list[i]) end
	end
	R.Row, R.Draw, R.Send = row, draw, send
	R.Touch = row[1].Touches and row[1].Touches > 0
	S.R = R
	linked(R)
	Ghost.Parts(draw)
	Ghost.Ways(nil)
	Ghost.Pegs(nil)
	-- a tick when it catches somewhere else
	if S.LastRow and S.LastRow ~= keys[1] .. #row and (R.Touch or #row > 1 or carry) then
		sfx("RollTick", { Volume = 0.35, Speed = 0.8 + math.min(#row, 12) * 0.05 })
		buzz("PlaceTick")
	end
	S.LastRow = keys[1] .. #row
end

-- it stands still: the ways that will come, or why there is none
local function rest()
	local R = S.R
	if not R or S.Info or not R.Ok or #R.Send == 0 or os.clock() - S.Still < WORK.Rest then return end
	local key = S.Key
	S.Info = "asked"
	job("Ways", function()
		local st = Mirror.State()
		local before = Mirror.Ways(pause)
		if not (before and S and S.Key == key) then return end
		local info = Preview.Ways(st, R, before, pause)
		if not (S and S.Key == key and S.R == R) then return end
		info.Before = before
		R.Info, S.Info = info, info
		for _, d in ipairs(R.Draw) do
			d.Cuts = d.Part.Id and info.Ways.Cuts[d.Part.Id] or nil
			if d.Ok and R.Turrets then d.Loose = loose(R.Plan, R.Parts[d.Part.Id], d.Cuts, R.Turrets) end
		end
		Ghost.Parts(R.Draw)
		Ghost.Ways(info)
		if #R.Row == 1 then
			local id = R.Draw[1].Part.Id
			Ghost.Pegs(Preview.Pegs(R.Plan, R.Plan.Parts[id], info.Ways.Cuts[id]))
		end
	end)
end

---------------------------------------------------------------- PLACING

local function thud(part, i)
	local x, y, z = Grid.Centre(part)
	pcall(function()
		require(script.Parent.AudioController).PlayAt("AssembleLock", Vector3.new(x, y, z), { Speed = (part.Shape == "Wall" or part.Shape == "SlantWall") and 1.05 or 0.86, Volume = i == 1 and 1 or 0.6 })
	end)
	if i == 1 then
		buzz("PlaceLock")
		pcall(function() require(script.Parent.CameraShakeController).Shake(BUILD.Land.Shake, 0.12) end)
	end
end

local function wire(p) return { Shape = p.Shape, X = p.X, Z = p.Z, Level = p.Level, Turn = p.Turn, Style = p.Style, Roof = p.Roof, Trim = p.Trim, Uid = p.Room and S.Room and S.Room.Entry.Uid or nil } end

local function nope(why)
	ui.Nope()
	sfx("Error", { Volume = 0.5 })
	if why then say(why) end
end

-- phone: the next one hangs beside the one just placed, the way the last two went (else to the right), so that the tick alone builds on
local function axis(d)
	if math.abs(d.X) > math.abs(d.Z) then return Vector3.new(math.sign(d.X), 0, 0) end
	return Vector3.new(0, 0, d.Z < 0 and -1 or 1)
end
local function onward(part)
	local cf, size = Body.Hitbox(part)
	local at = cf.Position
	local function long(d) return math.abs(d:Dot(cf.RightVector)) * size.X + math.abs(d:Dot(cf.LookVector)) * size.Z end
	local dir = axis(workspace.CurrentCamera.CFrame.RightVector)
	local went = S.Put and at - S.Put
	if went and went.Magnitude > 1 and (went - axis(went) * long(axis(went))).Magnitude < 1 then dir = axis(went) end
	S.Put = at
	S.World, S.Aim = Vector3.new(at.X, at.Y - size.Y / 2, at.Z) + dir * long(dir), nil
end

local fill, putAway -- (what was rolled: below)
local gone = {} -- [Uid] = until when: asked for, still in the bag here

function Controller.Place()
	if not S then return end
	if S.Rolled then return task.spawn(Build.Confirm) end
	if S.Saved then return Controller.PutUp() end
	evaluate(true)
	local R = S.R
	if not R then return end
	if not R.Ok or #R.Send == 0 then return nope() end
	local carry = S.Carry
	local drop = {}
	for _, d in ipairs(R.Draw) do if d.Ok then table.insert(drop, { Part = d.Part, Cuts = d.Cuts, Loose = d.Loose }) end end
	local room, into = S.Room, S.Into
	local changes, parts = {}, {}
	for i, e in ipairs(R.Send) do
		changes[i] = { Id = e.Id, To = e.To }
		parts[i] = e.Id and { Id = e.Id, Shape = e.To.Shape, X = e.To.X, Z = e.To.Z, Level = e.To.Level, Turn = e.To.Turn } or wire(e.To)
	end
	if carry then
		S.Carry, S.Hand = nil, true
		fade()
	end
	S.From, S.Cache, S.Pull = nil, nil, nil
	local token = Mirror.Expect(changes)
	local landing = Ghost.Land(drop, { Ways = R.Info, OnDown = thud, Real = function(i)
		local m = Mirror.Find(drop[i].Part)
		return m
	end })
	local x, y, z = Grid.Centre(drop[1].Part)
	if room then gone[room.Entry.Uid] = os.clock() + WORK.Wait end
	ask(into and "Room" or carry and "Group" or "Row", into and { Id = into, Uid = room.Entry.Uid } or { List = parts }, function(ok, message)
		Mirror.Settle(token, ok)
		if room and not ok then
			gone[room.Entry.Uid] = nil
			fill()
		end
		if not ok then
			landing.Refuse()
			sfx("Error", { Volume = 0.5 })
			say(message, "No", Vector3.new(x, y + 7, z))
		end
	end)
	nothing()
	if room then
		putAway()
		fill()
	end
	if ui.IsTouch() and not carry and not room then onward(drop[#drop].Part) end
	S.LastRow = nil
	S.Quiet = { os.clock() + WORK.Quiet, screenPoint() }
	if carry then ui.Hold(nil) end
end

---------------------------------------------------------------- WHAT WAS ROLLED

local bag = 0 -- how much is in it

function fill() -- the other side of the shelf: what is in the bag
	if not S then return end
	local list = {}
	for i, g in ipairs(Build.Groups(function(item) return item.Category == "Structure" and not Tough.Replaced(item) end, function(e) return not (gone[e.Uid] and os.clock() < gone[e.Uid]) end)) do
		local stat, unit = ItemStat.Of(g.Item, g.Entry.Mutation, g.Entry.Trait)
		local label, role = Rooms.Label(g.Item)
		list[i] = { Key = g.Key, Item = g.Item, Mutation = g.Entry.Mutation, Count = g.Count, Entry = g.Entry, Room = label,
			Line = label and string.upper(label .. " \u{2022} " .. role) or unit .. " " .. stat }
	end
	S.Things = list
	ui.Items(list)
	if S.Room then
		local there = false
		for _, e in ipairs(list) do there = there or e.Entry.Uid == S.Room.Entry.Uid end
		if not there then putAway() end -- (sold, or gone out of a full bag)
	end
end

-- what BuildController shows of the one in your hand (it asks this of BuildUI otherwise)
local hands = {}
local function heldKey()
	if S and S.Room then return S.Room.Key end
	local e, moving = Build.Held()
	return e and not moving and tostring(e.ItemId) .. "|" .. tostring(e.Mutation or "") or nil
end
function hands.Show()
	S.Hand = false
	ui.HoldItem(heldKey())
end
function hands.SetCount() ui.HoldItem(heldKey()) end -- (the next one of them may be another mutation)
function hands.Hide()
	if not S then return end
	S.Hand, S.Spot = true, nil
	ui.HoldItem(nil)
end
function hands.SetStatus(valid, text) S.Spot = { valid, text } end
function hands.SetBusy() end
function hands.SetGrid() end
function hands.Flash(text, good)
	if good then S.Still = os.clock() + WORK.Quiet else nope(text) end
end
function hands.Ray()
	local at = screenPoint()
	if UIS.PreferredInput == Enum.PreferredInput.Touch then
		if not S.Aim then return nil end -- (it stays where it was tapped or pulled to)
		S.Aim = nil
	elseif UIS.PreferredInput == Enum.PreferredInput.KeyboardAndMouse and ui.Over(at) then
		return nil
	end
	return workspace.CurrentCamera:ViewportPointToRay(at.X, at.Y)
end

local thingParams = RaycastParams.new()
thingParams.FilterType = Enum.RaycastFilterType.Include
local function pointedThing() -- one of your own that stands there: turrets too, not the castle
	local at = screenPoint()
	local ray = workspace.CurrentCamera:ViewportPointToRay(at.X, at.Y)
	thingParams.FilterDescendantsInstances = { workspace.Placed }
	local hit = workspace:Raycast(ray.Origin, ray.Direction.Unit * WORK.Reach, thingParams)
	local m = hit and hit.Instance
	while m and m.Parent ~= workspace.Placed do m = m.Parent end
	return m and m:GetAttribute("PlacedId") and not m:GetAttribute("CastleId") and m:GetAttribute("Owner") == player.UserId and m or nil
end

local function chooseThing(m) -- nil: none
	S.Thing = m
	local item = m and ItemCatalog.Get(m:GetAttribute("ItemId"))
	local mutation = m and m:GetAttribute("Mutation")
	ui.Thing(item and { Item = item, Mutation = mutation ~= "" and mutation or nil } or nil)
end

function putAway()
	if S.Room then
		S.Room, S.Shape = nil, nil
		S.Rolled, S.Hand, S.Seen, S.LastRow = true, true, nil, nil
		nothing()
		ui.HoldItem(nil)
	end
	Build.Stop(true)
	S.Down = nil
	if S.Thing then chooseThing(nil) end
	S.Hover = nil
	Ghost.Point(nil)
end

local function toBag(m)
	if bag >= (player:GetAttribute("InventoryMax") or math.huge) then return nope(SAY.BagFull) end
	sfx("BuildClose", { Volume = 0.35, Speed = 1.15 })
	RS.Remotes.PickupRequest:FireServer(m:GetAttribute("PlacedId"))
	chooseThing(nil)
end

local function swaps(shape): boolean -- is there a special room of yours of that shape, for one more to take its place?
	for id, p in pairs(Mirror.State().Plan.Parts) do if p.Room and p.Shape == shape and Mirror.Mine(id) then return true end end
	return false
end

local sideNow

function Controller.Item(key) -- into your hand, or away again
	if not S or sideNow() ~= "Rolled" then return end
	local same = heldKey() == key
	putAway()
	if same then return end
	for _, e in ipairs(S.Things) do
		if e.Key == key then
			local kind, R = Rooms.Of(e.Item)
			if slots() <= 0 and not (kind and swaps(R.Shape)) then return nope(SAY.Slots) end
			if UIS.PreferredInput == Enum.PreferredInput.Touch and not S.Aim then
				local vp = workspace.CurrentCamera.ViewportSize
				S.Aim = Vector2.new(vp.X / 2, vp.Y * 0.42)
			end
			if not kind then return Build.Begin(e.Entry, { Screen = hands }) end
			S.Room = { Key = key, Entry = e.Entry, Item = e.Item, Kind = kind, Shape = R.Shape, Text = Rooms.Write(e.Entry) }
			S.Rolled, S.Shape, S.Hand, S.Down, S.Spot = nil, R.Shape, false, nil, nil
			S.From, S.Cache, S.Pull, S.Seen, S.LastRow, S.Quiet = nil, nil, nil, nil, nil, nil
			if ui.IsTouch() then S.TickSig = nil end
			return ui.HoldItem(key)
		end
	end
end

function Controller.Room(entry) -- out of the bag's panel: into your hand, with the screen
	if not S then Controller.Open() end
	if not S then return end
	Controller.Side("Rolled")
	local key = tostring(entry.ItemId) .. "|" .. tostring(entry.Mutation or "")
	if heldKey() ~= key then Controller.Item(key) end
end

local function rolledStep()
	if S.Thing and not S.Thing.Parent then chooseThing(nil) end
	if S.Hand then
		if S.Down then
			local m = S.Down.Thing
			if m and m.Parent and (screenPoint() - S.Down.At).Magnitude > WORK.Pull then -- (pulled away: it comes along)
				if S.Thing then chooseThing(nil) end
				Ghost.Point(nil)
				S.Hover = nil
				Build.BeginMove(m, hands)
				S.Down = { Moving = true }
			end
			return
		end
		local m
		if UIS.PreferredInput ~= Enum.PreferredInput.Touch and not ui.Over(screenPoint()) then m = pointedThing() end
		if m ~= S.Hover or S.Pointed ~= S.Thing then
			S.Hover, S.Pointed = m, S.Thing
			Ghost.Point({ S.Thing or m, S.Thing and m ~= S.Thing and m or nil })
		end
	elseif heldKey() and slots() <= 0 then
		Build.Stop(true) -- (that was the last there is room for)
	end
end

---------------------------------------------------------------- SAVED CASTLES

local SLOTS = GameConfig.Castle.Designs
local designs = nil -- [slot] = Util.CastlePlan or false, once the server has told
local pictures = {} -- [slot] = { Plan, Aspect } of the picture on its card
local lastSlot = nil

local function going() -- the one that is going up: its slot, how it is turned, how many parts are still to come
	local slot, turn = string.match(player:GetAttribute("CastleDesign") or "", "^(%d+):(%d+)$")
	return tonumber(slot), tonumber(turn), player:GetAttribute("CastleComing") or 0
end

local function fetch()
	ask("Designs", {}, function(ok, list) if ok then designs = list end end)
end

-- how the castle of that slot has to be turned so that its front looks at the monsters that come first
local function facing(plan)
	local at = SideRules.SpotOf(runState(), 1)
	return at and plan.Front and (View.Quarter(View.Heading(at.X, at.Z)) - plan.Front) % 4 or 0
end

local function sides()
	local rs, list = runState(), {}
	for i = 1, tonumber(rs:GetAttribute("SidesOpen")) or 0 do
		local at = SideRules.SpotOf(rs, i)
		if at then table.insert(list, at) end
	end
	return list
end

local function holdSlot(i, turn) -- nil: none
	local d = S.Saved
	table.clear(d)
	Ghost.Down(nil)
	ui.HoldSlot(i)
	if not i then
		Ghost.Design(nil)
		return fade()
	end
	lastSlot = i
	local plan = designs[i]
	d.Slot, d.Turn, d.Plan = i, turn or facing(plan), plan
	-- (what is quite covered shows nothing round its roof)
	local list = {}
	for n in ipairs(plan.Parts) do
		list[n] = Plan.Part(plan, n)
		list[n].Id = n
	end
	local ix = Graph.Index(list)
	d.Parts, d.Bare = list, {}
	for n, p in ipairs(list) do
		local over, bare = ix.At[p.Level + 1], true
		for _, c in ipairs(Grid.Mask(p.Shape, p.Turn)) do
			if not (over and over[Grid.Key(p.X + c[1], p.Z + c[2])]) then bare = false break end
		end
		d.Bare[n] = bare
	end
	-- from above: all of it and all that stands on the screen
	local v = Camera.Now()
	if v then
		local all = Plan.Turned(plan, d.Turn)
		list = {}
		for n in ipairs(all.Parts) do list[n] = Plan.Part(all, n) end
		for _, p in pairs(Mirror.State().Plan.Parts) do table.insert(list, p) end
		local cam = workspace.CurrentCamera
		Camera.Go(View.Open(list, sides(), { Fov = cam.FieldOfView, Aspect = cam.ViewportSize.X / math.max(cam.ViewportSize.Y, 1), Yaw = v.Yaw, Pitch = math.min(v.Pitch, math.rad(BUILD.View.Pitch.First)), Down = ui.Free() }))
	end
	fade()
end

local GHOST = { Now = "Good", Later = "Later", No = "Bad" }
local function savedStep()
	local d = S.Saved
	local slot, turn, left = going()
	local fight = Mirror.State().Fight
	-- the cards
	local some = next(Mirror.State().Plan.Parts) ~= nil
	local sig = ("%s:%d:%s:%s"):format(tostring(slot), left, tostring(some), tostring(d.Told == designs))
	if sig ~= d.Sig or d.Told ~= designs then
		d.Sig, d.Told = sig, designs
		local list = {}
		for i = 1, SLOTS do
			local p = designs and designs[i]
			list[i] = p and { Parts = #p.Parts, Stand = i == slot and math.max(#p.Parts - left, 0) or nil } or false
		end
		ui.Slots(list, some)
	end
	for i = 1, SLOTS do
		local p = designs and designs[i] or nil
		local stage, aspect = ui.Stage(i)
		local has = pictures[i]
		if (has and has.Plan) ~= p or has and math.abs(has.Aspect / aspect - 1) > 0.05 then
			if has and has.Frame then has.Frame:Destroy() end
			local e = { Plan = p, Aspect = aspect }
			pictures[i] = e
			if p then
				job("Picture" .. i, function()
					e.Frame = Picture.Castle(stage, p, aspect, pause)
					if pictures[i] ~= e and e.Frame then e.Frame:Destroy() elseif e.Frame then UIKit.popIn(e.Frame) end
				end)
			end
		end
	end
	-- the one in your hand: what of it can go up now
	local mine = d.Slot ~= nil and slot == d.Slot and turn == d.Turn
	if d.Slot then
		local key = ("%d:%d:%s"):format(Mirror.Version(), d.Turn, tostring(mine))
		if key ~= d.Key then
			d.Key = key
			job("Design", function()
				local with = {}
				local o = Mirror.Options()
				o.Blocked, o.With, o.May, o.Keep, o.Pause = Mirror.Blocked(with, true), with, Mirror.Mine, mine, pause
				local look = Preview.Design(Mirror.State(), Plan.Turned(d.Plan, d.Turn), o)
				if not (S and S.Saved == d and d.Key == key) then return end
				d.Look, d.With, d.Sure = look, with, nil
				Ghost.Down(nil)
				local list = {}
				for i, p in ipairs(d.Parts) do list[i] = { Part = p, State = GHOST[look.State[i]], Bare = d.Bare[i] } end
				d.List = list
				Ghost.Design(list, d.Turn)
				fade()
			end)
		end
	end
	if d.Sure and os.clock() > d.Sure then
		d.Sure = nil
		Ghost.Down(nil)
	end
	if d.Over and os.clock() > d.Over then d.Over = nil end
	local L = d.Look
	d.Mine = mine
	local state = nil
	if L then
		if mine and left > 0 or d.Asked and os.clock() < d.Asked then state = "Stop"
		elseif L.Here == #d.Parts then state = "Stands"
		elseif fight or L.Now + L.Later == 0 then state = "No"
		else state = d.Sure and "Sure" or "Go" end
	end
	if state ~= d.State or not d.Shown then
		d.State, d.Shown = state, true
		ui.Build(state)
	end
	local can = some and (d.Over and "Sure" or "On") or nil
	if can ~= d.Can or not d.CanShown then
		d.Can, d.CanShown = can, true
		ui.Save(can)
	end
end

function Controller.Slot(i) -- a card: into your hand, or away again; an empty one: what stands is saved there
	if not (S and S.Saved and designs) then return end
	if not designs[i] then return Controller.Save(i) end
	local slot, turn = going()
	if S.Saved.Slot == i then holdSlot(nil) else holdSlot(i, slot == i and turn or nil) end
end

function Controller.PutUp()
	local d = S and S.Saved
	if not (d and d.Look) then return end
	local L = d.Look
	if d.State == "Stop" then
		if d.Asked and os.clock() < d.Asked then return end -- (a second press by mistake)
		sfx("UIClick")
		return ask("Put", { Slot = 0 })
	elseif d.State == "Stands" then
		return
	elseif d.State == "No" then
		return nope(Mirror.State().Fight and SAY.Fight or L.Why or SAY.NoRoom)
	elseif #L.Down > 0 and not d.Sure then
		d.Sure = os.clock() + WORK.Confirm
		Ghost.Down(modelsOf(d.With))
		return sfx("UIClick")
	end
	d.Sure, d.Asked = nil, os.clock() + WORK.Twice
	Ghost.Down(nil)
	sfx("BuildOpen", { Volume = 0.6 })
	buzz("PlaceLock")
	ask("Put", { Slot = d.Slot, Turn = d.Turn, Clear = #L.Down > 0 or nil }, function(ok, message)
		if ok then return end
		d.Asked = nil
		if S and S.Saved == d then nope(message) end
	end)
end

function Controller.Save(i) -- nil: into the one in your hand, else into the first empty one
	local d = S and S.Saved
	if not (d and designs) then return end
	if next(Mirror.State().Plan.Parts) == nil then return nope(SAY.NoSave) end
	i = i or d.Slot
	for n = 1, SLOTS do if not i and not designs[n] then i = n end end
	if not i then return nope(SAY.Pick) end
	if designs[i] and not d.Over then
		d.Over = os.clock() + WORK.Confirm
		return sfx("UIClick")
	end
	d.Over = nil
	ask("Save", { Slot = i }, function(ok, message, plan)
		if not ok or type(plan) ~= "table" then return S and nope(message) end
		designs = table.clone(designs)
		designs[i], lastSlot = plan, i
		sfx("AssembleLock", { Volume = 0.8 })
		buzz("PlaceLock")
		if S and S.Saved then holdSlot(i, 0) end
	end)
end

---------------------------------------------------------------- THE SIDES OF THE SHELF

function sideNow() return (S.Rolled or S.Room) and "Rolled" or S.Saved and "Saved" or "Parts" end

-- the shelf turns over: the castle's parts (with this shape in your hand), what was rolled, the saved castles
function Controller.Side(to, shape)
	if not S then return end
	local was = sideNow()
	if was == to then return end
	if was == "Rolled" then putAway() elseif was == "Saved" then holdSlot(nil) else Controller.Hold(nil) end
	S.Rolled, S.Saved, S.Spot, S.Down, S.TickSig = nil, nil, nil, nil, nil
	if S.Floor then
		S.Floor = nil
		Camera.Rise(nil)
		fade()
	end
	if to == "Rolled" then
		S.Rolled = true
		fill()
	elseif to == "Saved" then
		S.Saved = {}
	end
	ui.Side(to)
	if to == "Parts" then return Controller.Hold(shape or lastShape) end
	if ui.IsTouch() then ui.Tick(nil) end
	local slot, turn = going()
	if to == "Saved" and slot and designs and designs[slot] then holdSlot(slot, turn) end
end

---------------------------------------------------------------- A PART THAT STANDS

local function choose(id) -- nil: none
	S.Sel, S.Sure, S.Doors, S.Looks = id, nil, nil, nil
	ui.Looks(nil)
	if not (S.Shape or S.Carry) then Links.Hide("Castle") end
	Ghost.Marks(nil)
	Ghost.Down(nil)
	ui.Marks(nil)
	S.Marks = nil
	S.Asked = false
end

local function pick(id, shape) -- into your hand
	S.Carry = { Id = id, Shape = shape or Mirror.State().Plan.Parts[id].Shape, With = riders(id) }
	S.Turn = Mirror.State().Plan.Parts[id].Turn
	fade()
	choose(nil)
	S.Hand = false
	S.Seen = nil
	Ghost.Point(nil)
end

local function mayTouch(id) -- else it says why
	if Mirror.State().Fight then nope(SAY.Fight) return false end
	if not Mirror.Mine(id) then nope(SAY.Yours) return false end
	return true
end

local clear
local function takeDown(id)
	if not mayTouch(id) then return end
	local set = riders(id)
	local n = 0
	for _ in pairs(set) do n += 1 end
	if n > 1 and not (S.Sure and S.Sure[1] == id and os.clock() < S.Sure[2]) then
		-- all of these come down: shown first
		S.Sure = { id, os.clock() + WORK.Confirm }
		S.Sel = id
		Ghost.Down(modelsOf(set))
		sfx("UIClick")
		return
	end
	local changes = {}
	for i in pairs(set) do table.insert(changes, { Id = i }) end
	local x, y, z = Grid.Centre(Mirror.State().Plan.Parts[id])
	local token = Mirror.Expect(changes)
	choose(nil)
	sfx("Break", { Volume = 0.5 })
	ask("Take", { Id = id }, function(ok, message)
		Mirror.Settle(token, ok)
		if not ok then
			sfx("Error", { Volume = 0.5 })
			say(message, "No", Vector3.new(x, y + 7, z))
		end
	end)
end

-- the ways of the chosen part that can be walled up or opened
local function doorsOf(id)
	local st, ways = Mirror.State(), Mirror.Ways()
	local list = {}
	if not ways then return list end
	for _, w in ipairs(ways.List) do
		if w.A == id or w.B == id then
			if State.CanWay(st, ways, w.Key, not w.Shut) then
				local f = Preview.Frame(ways, w)
				table.insert(list, { Key = w.Key, Open = not w.Shut, CFrame = f.CFrame, Size = f.Size, Kind = f.Kind, Color = w.Shut and C.TextFaint or C.Teal, Pos = f.CFrame.Position })
			end
		end
	end
	-- a side with no way: one can break one open there
	local p = st.Plan.Parts[id]
	local shape = p and B.Shapes[p.Shape]
	local taken = {} -- (not where a neighbour stands)
	for _, t in ipairs(p and Graph.Touching(st.Plan, p) or {}) do taken[Grid.LocalSide(t.Side, p.Turn)] = true end
	for side = 1, p and p.Level == 0 and 4 or 0 do
		local key = id .. "@" .. side
		if not taken[side] and shape and shape.Doors and not ways.ByKey[key] and State.CanWay(st, ways, key, false) then
			local f = Preview.Side(p, side)
			table.insert(list, { Key = key, Open = false, CFrame = f.CFrame, Size = f.Size, Kind = "Door", Color = C.TextFaint, Pos = f.CFrame.Position })
		end
	end
	return list
end

function Controller.Mark(i)
	local m = S and S.Marks and S.Marks[i]
	if not m or not mayTouch(S.Sel) then return end
	sfx("AssembleLock", { Volume = 0.5, Speed = m.Open and 0.8 or 1.2 })
	ask("Way", { Key = m.Key, Shut = m.Open }, function(ok, message)
		if not ok then say(message, "No", m.Pos) end
	end)
end

function Controller.Act(name)
	if S and S.Thing then
		local m = S.Thing
		if name == "ThingMove" then
			chooseThing(nil)
			Ghost.Point(nil)
			S.Hover = nil
			if UIS.PreferredInput == Enum.PreferredInput.Touch then S.Aim = toScreen(m:GetPivot().Position) end
			Build.BeginMove(m, hands)
		elseif name == "ThingBag" then
			toBag(m)
		end
		return
	end
	local id = S and S.Sel
	if not id or not Mirror.State().Plan.Parts[id] then return end
	if name == "Take" then return takeDown(id) end
	if name == "Look" then
		if not S.Looks and not Mirror.Mine(id) then return nope(SAY.Yours) end
		S.Looks, S.Pointed = not S.Looks, nil
		if S.Looks and S.Doors then return Controller.Act("Doors") end
		S.Asked = false
		if S.Looks then clear(id) else ui.Looks(nil) end
		return
	end
	if not mayTouch(id) then return end
	if name == "Move" then
		pick(id)
	elseif name == "Doors" then
		S.Doors = not S.Doors
		if S.Doors then
			S.Looks = nil
			ui.Looks(nil)
		end
		S.Asked = false
		if not S.Doors then
			Ghost.Marks(nil)
			ui.Marks(nil)
			S.Marks = nil
		end
	elseif name == "Turn" then
		local st = Mirror.State()
		local shape = st.Plan.Parts[id].Shape
		local list, R
		for by = 1, B.Shapes[shape].Slant and 1 or 3 do -- (the first way round there is room for)
			list, R = Preview.Turn(st, id, by, Mirror.Options(riders(id)))
			if R.Ok then break end
		end
		if not R.Ok then return nope(R.Why) end
		local changes, parts, drop = {}, {}, {}
		for i, e in ipairs(list) do
			changes[i] = { Id = e.Id, To = e.To }
			parts[i] = { Id = e.Id, Shape = e.To.Shape, X = e.To.X, Z = e.To.Z, Level = e.To.Level, Turn = e.To.Turn }
		end
		sfx("RollTick", { Volume = 0.5 })
		local token = Mirror.Expect(changes)
		ask("Group", { List = parts }, function(ok, message)
			Mirror.Settle(token, ok)
			if not ok then nope(message) end
		end)
	end
end

-- a look for the part that is chosen, as far as it reaches, and for what you build from now on
local function found()
	local d = require(script.Parent.ProfileController).Get()
	return type(d.Index) == "table" and d.Index.Items or nil
end
local function reached(id) -- how far it goes from this part: Util.CastleLook.Reaches, which of them
	local list = Look.Reaches(Mirror.State().Plan, id, Mirror.Mine)
	local at = 1
	for i, e in ipairs(list) do if e.Reach == reach then at = i end end
	return list, at
end
function Controller.Wear(change)
	local id = S and S.Sel
	local st = Mirror.State()
	local p = id and st.Plan.Parts[id]
	if not p then return end
	if not Mirror.Mine(id) then return nope(SAY.Yours) end
	local all, at = reached(id)
	local list = Look.Change(st.Plan, id, all[at].Reach, change, Mirror.Mine, st.Fight)
	if #list == 0 and st.Fight and change.Top then return nope(SAY.Fight) end
	look = Look.Learn(look, change)
	sfx("AssembleLock", { Volume = 0.45, Speed = 1.25 })
	if #list == 0 then return end
	local to = {}
	for i, e in ipairs(list) do
		local new = table.clone(st.Plan.Parts[e.Id])
		new.Style, new.Roof, new.Trim = e.Style, e.Roof, e.Trim or ""
		to[i] = { Id = e.Id, To = new }
	end
	local token = Mirror.Expect(to)
	ask("Look", { Id = id, Reach = all[at].Reach, Style = change.Style, Top = change.Top, Paint = change.Paint, Flag = change.Flag, Sign = change.Sign }, function(ok, message)
		Mirror.Settle(token, ok)
		if not ok then nope(message) end
	end)
end
function clear(id) -- from above: the part comes out from under the strip of looks
	local v, m = Camera.Now(), Mirror.Model(id)
	if not v or not m or not m.PrimaryPart then return end
	local cam, at = workspace.CurrentCamera, m.PrimaryPart.Position
	local p, V = toScreen(at), BUILD.Looks.Clear
	local size = cam.ViewportSize
	if p.Y < size.Y * V.Low and p.X > size.X * V.Side and p.X < size.X * (1 - V.Side) then return end
	local back = (cam.CFrame.Position - at) * Vector3.new(1, 0, 1)
	local to = at + (back.Magnitude > 1 and back.Unit or Vector3.zero) * v.Zoom * V.Up
	v = table.clone(v)
	v.X, v.Z = to.X, to.Z
	Camera.Go(v)
end
function Controller.Reach() -- the next one there is from here
	local id = S and S.Sel
	if not id or not Mirror.State().Plan.Parts[id] then return end
	local list, at = reached(id)
	reach = list[at % #list + 1].Reach
	sfx("UIClick")
	S.Asked, S.Pointed = false, nil
end

function Controller.Take()
	if not S then return end
	if S.Rolled then
		local m = S.Hand and (S.Thing or S.Hover)
		if m then toBag(m) else putAway() end
		return
	end
	if S.Saved then return Controller.Save() end
	if S.Shape or S.Carry then return Controller.Hold(nil) end
	local id = S.Sel or S.Hover
	if id then takeDown(id) end
end

function Controller.Undo(isBack)
	if not S then return end
	if Mirror.State().Fight and not player:GetAttribute(isBack and "CastleUndoLook" or "CastleRedoLook") then return nope(SAY.Fight) end
	if (player:GetAttribute(isBack and "CastleUndo" or "CastleRedo") or 0) == 0 then return end
	choose(nil)
	sfx("BuildClose", { Volume = 0.35, Speed = isBack and 0.9 or 1.15 })
	ask(isBack and "Undo" or "Redo", {}, function(ok, message)
		if not ok then nope(message) end
	end)
end

---------------------------------------------------------------- WHAT THE BUTTONS AND KEYS DO

function Controller.Hold(shape)
	if not S then return end
	if shape and sideNow() ~= "Parts" then return Controller.Side("Parts", shape) end
	if S.Rolled or S.Room then return putAway() end
	if S.Saved then return holdSlot(nil) end
	if S.Carry then
		S.Carry = nil
		fade()
	end
	choose(nil)
	S.From, S.Cache, S.Pull, S.Seen, S.LastRow, S.Quiet = nil, nil, nil, nil, nil, nil
	S.Shape, S.Hand = shape, shape == nil
	nothing()
	if shape then
		lastShape = shape
		if not B.Shapes[shape].Slant and S.Turn == nil then S.Turn = 0 end
	end
	Ghost.Point(nil)
	S.Hover = nil
	ui.Hold(shape == "SlantWall" and "Wall" or shape)
end

function Controller.Turn(by)
	if not S then return end
	if S.Rolled then
		if S.Hand then return end
		sfx("RollTick", { Volume = 0.45, Speed = 1.2 })
		return Build.Rotate()
	end
	if S.Saved then
		local d = S.Saved
		if not d.Slot then return end
		d.Turn = (d.Turn + (by or 1)) % 4
		d.Sure = nil
		Ghost.Down(nil)
		if d.List then Ghost.Design(d.List, d.Turn) end -- (it swings at once; what of it fits comes with the next frame)
		return sfx("RollTick", { Volume = 0.6, Speed = 0.9 })
	end
	if S.Sel and S.Hand then return Controller.Act("Turn") end
	by = by or 1
	if S.Carry then
		if #Graph.With(Mirror.State().Plan, S.Carry.Id) > 0 and B.Shapes[S.Carry.Shape].Slant then by *= 2 end -- (what it carries turns by quarters)
		S.Carry.Shape, S.Turn = Join.Turned(S.Carry.Shape, S.Turn, by)
	elseif S.Shape then
		S.Shape, S.Turn = Join.Turned(S.Shape, S.Turn, by)
		lastTurn = S.Turn
		if not S.Room then lastShape = S.Shape end
	else
		return
	end
	if S.Cache then S.Cache = {} end
	S.Key = nil
	sfx("RollTick", { Volume = 0.45, Speed = 1.2 })
	evaluate(true)
end

local function topFloor()
	local top = 0
	for _, p in pairs(Mirror.State().Plan.Parts) do top = math.max(top, p.Level + 1) end
	return math.min(top, B.Levels - 1)
end
function Controller.Floor(by)
	if not S then return end
	if S.Rolled then return ui.Page() end
	if S.Saved then return end
	local now = S.Floor
	if by > 0 then
		S.Floor = math.min(now and now + 1 or 0, topFloor())
	else
		S.Floor = now and now > 0 and now - 1 or nil
	end
	S.Seen = nil
	fade()
	Camera.Rise(S.Floor and S.Floor * LEVEL or nil)
	if S.Floor ~= now then sfx("RollTick", { Volume = 0.4, Speed = by > 0 and 1.1 or 0.9 }) end
end

function Controller.Press()
	if not S then return end
	if S.Rolled then
		if not S.Hand then return Controller.Place() end
		S.Down = { Thing = pointedThing(), At = screenPoint() }
		return
	end
	if S.Saved then -- (a click in the world never stops it)
		if S.Saved.State ~= "Stop" or UIS.PreferredInput == Enum.PreferredInput.Gamepad then Controller.PutUp() end
		return
	end
	if S.Hand then
		local _, id = pointed()
		S.Down = { Id = id, At = screenPoint() }
		return
	end
	if S.Shape and Preview.Lines[S.Shape] then
		evaluate(true)
		if S.Seen then S.From, S.Cache = S.Seen, {} end
		return
	end
	Controller.Place()
end
function Controller.Release()
	if not S then return end
	local d = S.Down
	S.Down = nil
	if S.Rolled then
		if d and d.Moving then return Controller.Place() end
		if d and S.Hand then
			if d.Thing then sfx("UIClick") end
			chooseThing(d.Thing ~= S.Thing and d.Thing or nil)
		end
		return
	end
	if S.Saved then return end
	if d and S.Hand then
		if d.Id then sfx("UIClick") end
		return choose(d.Id ~= S.Sel and d.Id or nil)
	end
	if S.From or d then
		evaluate(true)
		Controller.Place()
	end
end

-- phone: a grip at the ghost
local function onGrip(name, phase, at)
	if not S then return end
	if phase == "Up" then
		S.Grip = nil
		return
	end
	S.Grip = name
	if name == "Move" then
		S.From, S.Cache, S.Pull = nil, nil, nil
		S.Aim = at - Vector2.new(0, HANDLE.Finger) -- (over the finger)
	else
		if not S.From then
			evaluate(true)
			S.From, S.Cache = S.Seen, {}
		end
		S.Aim = at - Vector2.new(0, HANDLE.Finger * 0.4)
		S.Pull, S.Aim = pointed() or S.Pull, nil -- (the row reaches there; its first part stays)
	end
end

---------------------------------------------------------------- EVERY FRAME

local function near(ids) -- their models, the nearest to the camera first
	local eye, list = workspace.CurrentCamera.CFrame.Position, {}
	for _, id in ipairs(ids) do
		local m = Mirror.Model(id)
		if m and m.PrimaryPart then table.insert(list, m) end
	end
	table.sort(list, function(a, b) return (a.PrimaryPart.Position - eye).Magnitude < (b.PrimaryPart.Position - eye).Magnitude end)
	return list
end
local function hover()
	if S.Down then
		-- pulled away with the button down: it comes along
		if S.Down.Id and (screenPoint() - S.Down.At).Magnitude > WORK.Pull then
			local id = S.Down.Id
			if not mayTouch(id) then
				S.Down = nil
				return
			end
			pick(id)
			S.Down = { Id = id, At = screenPoint() }
		end
		return
	end
	local id
	if not UIS.TouchEnabled or UIS.PreferredInput ~= Enum.PreferredInput.Touch then _, id = pointed() end
	if id and ui.Over(screenPoint()) then id = nil end
	if id ~= S.Hover or S.Pointed ~= S.Sel then
		S.Hover, S.Pointed = id, S.Sel
		local list = {}
		if S.Sel and S.Looks and Mirror.State().Plan.Parts[S.Sel] then -- (all that the look goes to)
			local all, at = reached(S.Sel)
			list = near(all[at].Ids)
		elseif S.Sel then
			table.insert(list, Mirror.Model(S.Sel))
		end
		if id and id ~= S.Sel then table.insert(list, Mirror.Model(id)) end
		Ghost.Point(list)
	end
end

local function chosen() -- the buttons of the part that is chosen
	local st = Mirror.State()
	if S.Sel and not st.Plan.Parts[S.Sel] then choose(nil) end
	local id = S.Sel
	local key = id and ("%d:%d:%s:%s:%s:%s"):format(id, Mirror.Version(), tostring(S.Doors), tostring(S.Sure ~= nil), tostring(S.Looks), tostring(st.Fight))
	if key == S.Asked then return end
	S.Asked = key
	if not id then
		if S.Shown then ui.Act(nil) end
		S.Shown = nil
		return
	end
	S.Shown = true
	local p = st.Plan.Parts[id]
	local room, mutation = nil, nil
	if p.Room then room, mutation = Rooms.Read(p.Room) end
	ui.Act({ Count = 1 + #Graph.With(st.Plan, id), Shape = p.Shape, Sure = S.Sure ~= nil, Doors = S.Doors, Looks = S.Looks, Fight = st.Fight,
		Item = room, Mutation = mutation, Room = room and table.concat({ Rooms.Label(room) }, " \u{2022} ") })
	Links.Parts("Castle", st.Plan, { [id] = true })
	if S.Looks then
		local all, at = reached(id)
		local have, e = found(), all[at]
		ui.Looks({ Id = id, Shape = p.Shape, Style = p.Style or B.Styles[1], Roof = p.Roof, Trim = p.Trim, Styles = Style.Owned(have), Tops = Trim.Tops(have), Signs = Trim.Signs(have),
			Reach = { Reach = e.Reach, Name = Look.Name(p.Shape, e.Reach), Count = #e.Ids, Many = #all > 1 }, Fight = st.Fight })
	else
		ui.Looks(nil)
	end
	if S.Doors then
		job("Doors", function()
			if not Mirror.Ways(pause) then
				if S then S.Asked = false end -- (it changed meanwhile: once more)
				return
			end
			if not (S and S.Sel == id and S.Doors) then return end
			S.Marks = doorsOf(id)
			Ghost.Marks(S.Marks)
		end)
	end
end

local function words()
	local R = S.R
	local text, kind, at
	if S.Rolled then
		local _, target = Build.Preview()
		at = target and target.Position + Vector3.new(0, LEVEL / 2, 0)
	end
	if S.Said and os.clock() < S.Said[4] then
		text, kind, at = S.Said[1], S.Said[2], S.Said[3] or at
	elseif S.Rolled then
		if S.Spot and not S.Spot[1] and os.clock() > (S.Still or 0) then text, kind = S.Spot[2], "No" end
	elseif S.Saved then
		local L = S.Saved.Look
		if not L or L.Here == #S.Saved.Parts then -- (nothing to say)
		elseif L.Why then text, kind = L.Why, "No"
		elseif L.No > 0 then text, kind = SAY.SomeNo:format(L.No), "No"
		elseif #L.Down > 0 then text, kind = SAY.InWay:format(#L.Down), "Know"
		elseif L.Later > 0 and (L.Now == 0 or not S.Saved.Mine) then text, kind = SAY.More:format(L.Later), "Know" end
	elseif R then
		S.Said = nil
		if not R.Ok then
			text, kind = short(S.Carry and S.SpotWhy or R.Why), "No"
		elseif #R.Send < #R.Row then
			text, kind = short(R.Why), "No"
		elseif type(S.Info) == "table" and S.Info.None[1] then
			text, kind = S.Info.None[1].Why, "Know"
		end
	end
	ui.Words(text, kind)
	if not text then return end
	local p = R and R.Draw[#R.Draw].Part
	if not at and p then at = Ghost.Centre(p, 3) end
	if at then
		local s, on = toScreen(at)
		if on then
			local mid = at - Vector3.new(0, LEVEL / 2, 0)
			local wide = (toScreen(mid + workspace.CurrentCamera.CFrame.RightVector * (p and Preview.Long(p) or 9) * 0.62) - toScreen(mid)).Magnitude
			local m = toScreen(mid)
			return ui.WordsAt(s, { m.X - wide, m.X + wide, m.Y })
		end
	end
	if S.Saved then return ui.WordsAt(nil) end
	local vp = workspace.CurrentCamera.ViewportSize
	ui.WordsAt(Vector2.new(vp.X / 2, vp.Y))
end

local function step(dt)
	Fade.Step(dt)
	if not S then
		if not Ghost.Step(dt) and os.clock() > closed + BUILD.Fade.Seconds + 0.1 then RunService:UnbindFromRenderStep("CastleBuild") end
		return
	end
	local st = Mirror.State()
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local health = hum and hum.Health or 0
	if st.Fight and Camera.On() and health < (S.Health or 0) - 0.5 then Controller.View(false) end -- (something bites you: back to yourself)
	S.Health = health
	if (S.Floor or S.Carry or S.Near or Camera.On()) and os.clock() > (S.Faded or 0) then -- (parts come and go, turrets are hung up)
		S.Faded = os.clock() + 0.1
		fade()
	end
	if S.Rolled then
		rolledStep()
	elseif S.Saved then
		savedStep()
	elseif S.Shape or S.Carry then
		evaluate()
		rest()
	else
		hover()
	end
	if S.Sure and os.clock() > S.Sure[2] then
		S.Sure = nil
		Ghost.Down(nil)
	end
	chosen()
	work()
	-- what the others are about to build, and what they see of yours
	local R, d = S.R, S.Saved
	if d and d.Look then
		Hands.Mine("Saved" .. d.Key .. d.Slot, function()
			local list, all = {}, Plan.Turned(d.Plan, d.Turn)
			for i in ipairs(all.Parts) do if d.Look.State[i] ~= "Here" then table.insert(list, Plan.Part(all, i)) end end
			return list
		end)
	elseif not d then
		Hands.Mine(R and S.Key or "", function()
			local list = {}
			for i, e in ipairs(R and R.Draw or {}) do list[i] = e.Part end
			return list
		end)
	else
		Hands.Mine("", function() end)
	end
	ui.Names(Hands.Step(toScreen))
	Ghost.Step(dt)
	-- the screen
	local used = State.Used(st)
	R = S.R
	local after = R and R.Ok and not S.Carry and st.Size - R.Used or nil
	local left, total = st.Size - used, st.Size
	local rolled = sideNow() == "Rolled"
	if rolled then
		left, total = slots(), player:GetAttribute("StructureLimit") or 3
		after = (S.Room and R and R.Ok or S.Spot and S.Spot[1] and heldKey()) and left - 1 or nil
	end
	local L = S.Saved and S.Saved.Look
	if L and S.Saved.State ~= "Stop" then after = left + #L.Down - L.Now end
	local sig = left .. "/" .. total .. "/" .. tostring(after) .. tostring(rolled)
	if sig ~= S.SizeSig then
		S.SizeSig = sig
		ui.Size(left, after, total, rolled and SAY.SlotsLeft or SAY.PartsLeft)
	end
	local a, b = player:GetAttribute("CastleUndo") or 0, player:GetAttribute("CastleRedo") or 0
	local past = a .. "/" .. b .. tostring(st.Fight) .. tostring(player:GetAttribute("CastleUndoLook")) .. tostring(player:GetAttribute("CastleRedoLook"))
	if past ~= S.PastSig then
		S.PastSig = past
		ui.Past(a > 0 and (not st.Fight or player:GetAttribute("CastleUndoLook")), b > 0 and (not st.Fight or player:GetAttribute("CastleRedoLook")))
	end
	local top = topFloor()
	local fl = tostring(S.Floor) .. "/" .. top
	if fl ~= S.FloorSig then
		S.FloorSig = fl
		ui.Floor(S.Floor, top)
	end
	words()
	ui.Coming(player:GetAttribute("CastleComing") or 0)
	if S.Marks then
		local list = {}
		for i, m in ipairs(S.Marks) do list[i] = { Point = toScreen(m.Pos), Open = m.Open } end
		ui.Marks(list)
	end
	if S.Saved then
		ui.Grips(nil, nil)
	elseif ui.IsTouch() then
		local good = not S.Hand and (R ~= nil and R.Ok and #R.Send > 0) -- (nil: nothing in the hand)
		if S.Rolled and S.Spot then good = S.Spot[1] end
		if S.Hand then good = nil end
		if tostring(good) ~= S.TickSig then
			S.TickSig = tostring(good)
			ui.Tick(good)
		end
		local move, pull, beside
		local _, target = Build.Preview()
		if S.Rolled and target then
			local item = Build.Preview()
			move, beside = under(target, item.Footprint)
		elseif R then
			local x, y, z = Grid.Centre(R.Row[1])
			move, beside = under(Body.Hitbox(R.Row[1]))
			if S.Shape and Preview.Lines[S.Shape] then
				local last = R.Row[#R.Row]
				local lx, ly, lz = Grid.Centre(last)
				local cf = Body.Hitbox(last)
				-- (at the end that lies more to the right, or where the row ends)
				local side = cf.RightVector * (Preview.Long(last) / 2 + 3)
				local mid = Vector3.new(lx, ly, lz)
				local p1, p2 = toScreen(mid + side), toScreen(mid - side)
				if #R.Row > 1 then
					local dir = mid - Vector3.new(x, y, z)
					pull = dir:Dot(side) > 0 and p1 or p2
				else
					pull = p1.X > p2.X and p1 or p2
				end
				if (pull - move).Magnitude < HANDLE.Size * 1.15 then pull = move + (pull - move).Unit * HANDLE.Size * 1.15 end
			end
		end
		ui.Grips(move, pull, beside)
	else
		ui.Grips(nil, nil)
	end
end

---------------------------------------------------------------- KEYS

local KEYS = {
	{ "Turn", { Enum.KeyCode.R, Enum.KeyCode.ButtonY }, function() Controller.Turn(UIS:IsKeyDown(Enum.KeyCode.LeftShift) and -1 or 1) end },
	{ "Up", { Enum.KeyCode.E, Enum.KeyCode.DPadUp }, function() Controller.Floor(1) end },
	{ "Down", { Enum.KeyCode.Q, Enum.KeyCode.DPadDown }, function() Controller.Floor(-1) end },
	{ "Take", { Enum.KeyCode.X, Enum.KeyCode.Delete, Enum.KeyCode.ButtonX }, function() Controller.Take() end },
	{ "Undo", { Enum.KeyCode.Z, Enum.KeyCode.ButtonL1 }, function() Controller.Undo(true) end },
	{ "Redo", { Enum.KeyCode.Y, Enum.KeyCode.ButtonR1 }, function() Controller.Undo(false) end },
	{ "Away", { Enum.KeyCode.ButtonB, Enum.KeyCode.Backspace }, function()
		if S.Shape or S.Carry or S.Sel or S.Rolled and (S.Thing or not S.Hand) or S.Saved and S.Saved.Slot then Controller.Hold(nil) else Controller.Close() end
	end },
	{ "View", { Enum.KeyCode.V, Enum.KeyCode.ButtonL3 }, function() Controller.View() end },
	{ "Next", { Enum.KeyCode.DPadRight }, function() Controller.Step(1) end },
	{ "Last", { Enum.KeyCode.DPadLeft }, function() Controller.Step(-1) end },
}
local DIGITS = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Five, Enum.KeyCode.Six, Enum.KeyCode.Seven, Enum.KeyCode.Eight, Enum.KeyCode.Nine }
for i, id in ipairs(BUILD.Shelf.Order) do
	table.insert(KEYS, { "Shape" .. i, { DIGITS[i] }, function()
		sfx("UIClick") -- (buttons click by themselves)
		if S.Saved then return i <= SLOTS and Controller.Slot(i) end
		if sideNow() == "Parts" then return Controller.Pick(id) end
		local key = ui.At(i)
		if key == "Page" then ui.Page() elseif key then Controller.Item(key) end
	end })
end
local function over(which) if S then Controller.Side(sideNow() == which and "Parts" or which) end end
for i, which in ipairs({ "Rolled", "Saved" }) do
	table.insert(KEYS, { "Over" .. which, { DIGITS[#BUILD.Shelf.Order + i] }, function()
		sfx("UIClick")
		over(which)
	end })
end

-- a shape from the shelf: into your hand, or away again
function Controller.Pick(id)
	if not S then return end
	local same = S.Shape and (S.Shape == id or B.Shapes[S.Shape].Slant and id == "Wall")
	Controller.Hold(not same and id or nil)
end
function Controller.Step(by) -- gamepad: the next card, over all sides of the shelf
	if not S then return end
	local list = {} -- { side, what is on that card or nil: that side is empty }
	for _, id in ipairs(BUILD.Shelf.Order) do table.insert(list, { "Parts", id }) end
	for _, e in ipairs(S.Things[1] and S.Things or { {} }) do table.insert(list, { "Rolled", e.Key }) end
	local n = #list
	for i = 1, SLOTS do if designs and designs[i] then table.insert(list, { "Saved", i }) end end
	if #list == n then table.insert(list, { "Saved" }) end
	local side, at = sideNow(), nil
	local held = side == "Rolled" and heldKey() or S.Saved and S.Saved.Slot or side == "Parts" and (S.Shape == "SlantWall" and "Wall" or S.Shape) or nil
	for i, e in ipairs(list) do
		if e[1] == side then
			if e[2] == held then at = i break end
			if by < 0 then at = i + 1 elseif not at then at = i - 1 end -- (nothing in your hand: the first or the last of this side)
		end
	end
	local e = list[(at - 1 + by) % #list + 1]
	if e[1] == "Parts" then return Controller.Hold(e[2]) end
	Controller.Side(e[1])
	if e[1] == "Rolled" then
		if e[2] and slots() > 0 then Controller.Item(e[2]) end
	elseif e[2] and S.Saved.Slot ~= e[2] then
		Controller.Slot(e[2])
	end
end
function Controller.Aim(at)
	if S then S.Aim = at end
end

local function bind(on)
	for _, k in ipairs(KEYS) do
		if on then
			ContextActionService:BindActionAtPriority("Castle" .. k[1], function(_, state)
				if state == Enum.UserInputState.Begin and S then k[3]() end
				return Enum.ContextActionResult.Sink
			end, false, Enum.ContextActionPriority.High.Value, table.unpack(k[2]))
		else
			ContextActionService:UnbindAction("Castle" .. k[1])
		end
	end
	if on then
		ContextActionService:BindActionAtPriority("CastlePlace", function(_, state)
			if state == Enum.UserInputState.Begin then Controller.Press() elseif state == Enum.UserInputState.End then Controller.Release() end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonR2)
	else
		ContextActionService:UnbindAction("CastlePlace")
	end
end

---------------------------------------------------------------- FROM ABOVE

-- no jumping on a phone while one builds (the tick stands where that button is, and this hides it), nor while the camera is up
local jumper = nil -- { humanoid, could it jump before }
local function jumping(on)
	if on and jumper then
		pcall(function() jumper[1]:SetStateEnabled(Enum.HumanoidStateType.Jumping, jumper[2]) end)
		jumper = nil
	elseif not on and not jumper then
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if not hum then return end
		jumper = { hum, hum:GetStateEnabled(Enum.HumanoidStateType.Jumping) ~= false }
		pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, false) end)
	end
end

local function feet() jumping(not S or not Camera.On() and UIS.PreferredInput ~= Enum.PreferredInput.Touch) end

local function newView()
	local cam = workspace.CurrentCamera
	return View.Open(Mirror.State().Plan.Parts, sides(), { Fov = cam.FieldOfView, Aspect = cam.ViewportSize.X / math.max(cam.ViewportSize.Y, 1) })
end

local function count()
	local n = 0
	for _ in pairs(Mirror.State().Plan.Parts) do n += 1 end
	return n
end
local function leave(now)
	local v = Camera.Leave(now)
	if v then lastView, lastCount = v, count() end
end

function Controller.View(up) -- nil: the other one
	if up == nil then up = not (S and Camera.On()) end
	if not (S and Mirror.State().Fight) then above = up end
	if not S or up == Camera.On() then return end
	if up then
		Camera.Rise(S.Floor and S.Floor * LEVEL or nil)
		Camera.Enter(lastView or newView())
	else
		leave()
	end
	feet()
	ui.View(Camera.On())
end

---------------------------------------------------------------- OPEN, CLOSE

local hidden = {} -- guis that are off while the screen is open
local function others(off)
	local pg = player:WaitForChild("PlayerGui")
	for _, name in ipairs({ "RollUI", "InventoryUI", "RevealUI" }) do
		local g = pg:FindFirstChild(name)
		if off and g and g.Enabled then
			hidden[name] = true
			g.Enabled = false
		elseif not off and hidden[name] then
			hidden[name] = nil
			if g then g.Enabled = name ~= "InventoryUI" end
		end
	end
	if off then
		player:SetAttribute("HudHidden", true)
	else
		task.spawn(function()
			while player:GetAttribute("CutsceneUp") == true do task.wait(0.1) end -- (a cutscene puts it back as it found it)
			if not S then player:SetAttribute("HudHidden", false) end
		end)
	end
end

function Controller.Open(shape)
	if S or not Controller.On() or not canBuild() or not request then return end
	Mirror.Listen()
	S = { Turn = lastTurn, Hand = true, Open = os.clock() }
	local thumbs = UIS.PreferredInput == Enum.PreferredInput.Touch
	local first = next(Mirror.State().Plan.Parts) == nil
	if first or math.abs(count() - lastCount) >= BUILD.View.Again then lastView = nil end
	local v = lastView or newView()
	if thumbs then
		local vp = workspace.CurrentCamera.ViewportSize
		S.Aim = Vector2.new(vp.X / 2, vp.Y * 0.42)
	end
	player:SetAttribute("CastleBuilding", true)
	others(true)
	ui.Side("Parts")
	ui.Show(true)
	ui.Act(nil)
	ui.View(false)
	fill()
	Ghost.Sides(sides())
	if above and not Mirror.State().Fight then
		Controller.View(true)
		-- (the camera is still on its way: the first ghost doesn't wait for it)
		if thumbs then S.Aim, S.World = nil, first and Vector3.zero or v.Near end
	end
	feet()
	if first then -- nothing stands yet: the first part hangs in the middle, across the way the monsters come
		S.Turn = View.Quarter(v.Yaw)
		if not thumbs then S.First = screenPoint() end
	end
	local back = lastSlot
	for i = 1, SLOTS do if designs and designs[i] and not (back and designs[back]) then back = i end end
	if first and not shape and back and not Mirror.State().Fight then -- (the castle you saved: one press and it goes up)
		Controller.Side("Saved")
		if not S.Saved.Slot then holdSlot(back) end
	else
		Controller.Hold(shape or first and "Wall" or lastShape)
	end
	if not designs then fetch() end
	bind(true)
	sfx("BuildOpen")
	RunService:BindToRenderStep("CastleBuild", Enum.RenderPriority.Camera.Value + 2, step)
end

function Controller.Close()
	if not S then return end
	if S.Rolled or S.Room then putAway() end
	Links.Hide("Castle")
	Fade.Set(nil)
	leave(not canBuild())
	closed = os.clock()
	bind(false)
	Hands.Clear()
	ui.Names(nil)
	Ghost.Clear()
	table.clear(jobs)
	for i, e in pairs(pictures) do if e.Plan and not e.Frame then pictures[i] = nil end end
	S = nil
	ui.Grips(nil, nil)
	ui.Marks(nil)
	ui.Words(nil)
	ui.Show(false)
	others(false)
	feet()
	player:SetAttribute("CastleBuilding", nil)
	sfx("BuildClose")
end

function Controller.Toggle() -- (B and the STRUCTURES button; a gamepad's B: the d-pad, which means floors while one builds)
	if not S then Controller.Open() elseif UIS.PreferredInput ~= Enum.PreferredInput.Gamepad then Controller.Close() end
end

function Controller:Start()
	if not GameConfig.Castle.On then return end
	request = RS:WaitForChild("Remotes"):WaitForChild("CastleRequest", 60)
	if not request then return end
	Mirror.Listen()
	ui = require(script.Parent.CastleBuildUI).Create({
		Shape = Controller.Pick, Turn = Controller.Turn, Undo = function() Controller.Undo(true) end, Redo = function() Controller.Undo(false) end,
		Done = Controller.Close, Floor = Controller.Floor, Place = Controller.Place, Act = Controller.Act, Grip = onGrip, Mark = Controller.Mark,
		View = function() Controller.View() end, Over = over, Slot = Controller.Slot, Save = function() Controller.Save() end, Item = Controller.Item, Wear = Controller.Wear, Reach = Controller.Reach, Look = not GameConfig.Castle.Plain or nil, Page = function() ui.Page() end,
		Sell = function()
			Controller.Close()
			require(script.Parent.InventoryController).Toggle("Structure")
		end,
	})
	RS.Remotes:WaitForChild("InventoryUpdate").OnClientEvent:Connect(function(list)
		bag = type(list) == "table" and #list or 0
		task.defer(fill) -- (BuildController has it by then)
	end)
	local left = 0 -- a saved castle goes up: each part clicks into its place
	player:GetAttributeChangedSignal("CastleComing"):Connect(function()
		local now = player:GetAttribute("CastleComing") or 0
		if S and now == left - 1 then
			sfx("AssembleLock", { Volume = now == 0 and 0.9 or 0.45, Speed = now == 0 and 0.8 or 0.95 + left % 5 * 0.05 })
			if now == 0 then buzz("PlaceLock") end
		end
		left = now
	end)
	local right = nil -- a short right click puts away what you hold; a long one turns the camera as always
	UIS.InputBegan:Connect(function(input, processed)
		if not S or processed or UIS.PreferredInput == Enum.PreferredInput.Touch then return end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			Controller.Press()
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			right = { os.clock(), UIS:GetMouseLocation() }
		end
	end)
	UIS.InputEnded:Connect(function(input)
		if not S or UIS.PreferredInput == Enum.PreferredInput.Touch then return end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			Controller.Release()
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 and right then
			if os.clock() - right[1] < 0.25 and (UIS:GetMouseLocation() - right[2]).Magnitude + (Camera.On() and Camera.Dragged() or 0) < WORK.Pull then Controller.Hold(nil) end
			right = nil
		end
	end)
	UIS.TouchTapInWorld:Connect(function(at, processed)
		if not S or S.Saved or processed then return end
		S.Aim = at + GuiService:GetGuiInset()
		if S.Rolled then
			if not S.Hand then return end
			local m = pointedThing()
			S.Aim = nil
			chooseThing(m ~= S.Thing and m or nil)
		elseif S.Hand then
			local _, id = pointed()
			S.Aim = nil
			choose(id ~= S.Sel and id or nil)
		else
			S.From, S.Cache, S.Pull = nil, nil, nil
		end
	end)
	if canBuild() then fetch() end
	runState():GetAttributeChangedSignal("State"):Connect(function()
		if canBuild() then
			if not designs then fetch() end
			return
		end
		if S then Controller.Close() end
		lastView = nil -- (the next castle is another one)
	end)
	runState():GetAttributeChangedSignal("SidesOpen"):Connect(function()
		task.defer(function() if S then Ghost.Sides(sides()) end end)
	end)
	player.CharacterRemoving:Connect(Controller.Close)
end

return Controller
