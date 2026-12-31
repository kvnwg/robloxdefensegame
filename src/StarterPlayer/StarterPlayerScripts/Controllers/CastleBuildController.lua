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
--   The last card of the shelf (8) turns it over to what was rolled and is placed as it is: rings, bells, arches, fences, barracks.
--   One in your hand is BuildController's (Begin with this screen as opts.Screen): its rules, its ghost, this screen's hands. Nothing
--   in your hand: a click on one of your own that stands (a turret too): MOVE, TO BAG; X: back into the bag.
--   From above: the camera flies over the castle (CastleCamera; V or the button beside the floors: on foot and back). A break opens that
--   way, a fight on foot; a hit in a fight brings you back to yourself. Over the floor one builds on everything is see-through.
--   Phone: the grip under the ghost moves it, the one at its end pulls a row, a tap on the ground brings it there, the green tick places.
--   Gamepad: the middle of the screen points. R2 places (hold and turn: a row), Y turns, X takes down, d-pad: floors and shapes,
--   L1 and R1 undo and redo, B puts away and leaves.
--
-- PUBLIC: On() -> is this how one builds now?   IsOpen(), Open(shape?), Close(), Toggle()   and what the keys do (also for the tests):
--   Hold(shape or nil), Turn(by?), Floor(by), Press(), Release(), Place(), Undo(back), Take(), Act(name), Aim(viewport point or nil),
--   Side(rolled?), Item(key), View(above?)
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
local ItemStat = require(Util:WaitForChild("ItemStat"))
local Tough = require(Util:WaitForChild("CastleTough"))
local SideRules = require(Util:WaitForChild("SideRules"))
local View = require(Util:WaitForChild("CastleView"))
local UIKit = require(script.Parent.UIKit)
local Mirror = require(script.Parent.CastleMirror)
local Ghost = require(script.Parent.CastleGhost)
local Build = require(script.Parent.BuildController)
local Fade = require(script.Parent.CastleFade)
local Camera = require(script.Parent.CastleCamera)

local WORK, SAY, HANDLE = BUILD.Work, BUILD.Say, BUILD.Handle
local LEVEL = Grid.LevelStuds
local C = UIKit.T.Color
local player = Players.LocalPlayer

local Controller = {}
local ui = nil
local S = nil -- while the screen is open: { Shape, Turn, Floor, Look, Sel, Carry, Hover, From (pressed here), Aim, ... }
local lastShape, lastTurn = "Wall", 0
local look = { Style = B.Styles[1], Roof = B.Roofs[1] } -- what new parts look like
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
	local with, floor = S.Carry and S.Carry.With, S.Floor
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
end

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
	local pos = S.World
	if S.Aim or not pos then pos = S.First and Vector3.zero or pointed(skip) end
	if UIS.PreferredInput == Enum.PreferredInput.Touch then S.World, S.Aim = pos, nil end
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
		for i, p in ipairs(row) do list[i] = { To = { Shape = p.Shape, X = p.X, Z = p.Z, Level = p.Level, Turn = p.Turn, Style = look.Style, Roof = look.Roof } } end
	end
	local keys = {}
	for i, p in ipairs(row) do keys[i] = placeKey(p) end
	local key = table.concat(keys, ";") .. "@" .. version
	if key == S.Key then return end
	S.Key, S.Still, S.Info = key, os.clock(), nil

	opts.Some = #row > 1 and not carry
	local R = Preview.Try(st, list, opts)
	local ok = {}
	if R.Ok then for id, p in pairs(R.Parts) do ok[placeKey(p)] = id end end
	local draw, send = {}, {}
	for i, p in ipairs(row) do
		local id = ok[keys[i]]
		draw[i] = { Part = setmetatable({ Id = id }, { __index = R.Ok and id and R.Parts[id] or p }), Ok = id ~= nil }
		if id then table.insert(send, list[i]) end
	end
	R.Row, R.Draw, R.Send = row, draw, send
	R.Touch = row[1].Touches and row[1].Touches > 0
	S.R = R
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
		for _, d in ipairs(R.Draw) do d.Cuts = d.Part.Id and info.Ways.Cuts[d.Part.Id] or nil end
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

local function wire(p) return { Shape = p.Shape, X = p.X, Z = p.Z, Level = p.Level, Turn = p.Turn, Style = p.Style, Roof = p.Roof } end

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

function Controller.Place()
	if not S then return end
	if S.Rolled then return task.spawn(Build.Confirm) end
	evaluate(true)
	local R = S.R
	if not R then return end
	if not R.Ok or #R.Send == 0 then return nope() end
	local carry = S.Carry
	local drop = {}
	for _, d in ipairs(R.Draw) do if d.Ok then table.insert(drop, { Part = d.Part, Cuts = d.Cuts }) end end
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
	ask(carry and "Group" or "Row", { List = parts }, function(ok, message)
		Mirror.Settle(token, ok)
		if not ok then
			landing.Refuse()
			sfx("Error", { Volume = 0.5 })
			say(message, "No", Vector3.new(x, y + 7, z))
		end
	end)
	nothing()
	if ui.IsTouch() and not carry then onward(drop[#drop].Part) end
	S.LastRow = nil
	S.Quiet = { os.clock() + WORK.Quiet, screenPoint() }
	if carry then ui.Hold(nil) end
end

---------------------------------------------------------------- WHAT WAS ROLLED

local bag = 0 -- how much is in it
local function slots() return (player:GetAttribute("StructureLimit") or 3) - (player:GetAttribute("StructuresPlaced") or 0) end

local function fill() -- the other side of the shelf: what is in the bag
	if not S then return end
	local list = {}
	for i, g in ipairs(Build.Groups(function(item) return item.Category == "Structure" and not Tough.Replaced(item) end)) do
		local stat, unit = ItemStat.Of(g.Item, g.Entry.Mutation, g.Entry.Trait)
		list[i] = { Key = g.Key, Item = g.Item, Mutation = g.Entry.Mutation, Count = g.Count, Stat = stat, Unit = unit, Entry = g.Entry }
	end
	S.Things = list
	ui.Items(list)
end

-- what BuildController shows of the one in your hand (it asks this of BuildUI otherwise)
local hands = {}
local function heldKey()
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

local function putAway()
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

-- the shelf turns over: what was rolled, or the castle's parts (with this shape in your hand)
function Controller.Side(rolled, shape)
	if not S or (S.Rolled == true) == rolled then return end
	if rolled then
		Controller.Hold(nil)
		S.Rolled, S.Floor, S.Down = true, nil, nil
		fill()
		ui.Rolled(true)
	else
		putAway()
		S.Rolled, S.Spot = nil, nil
		ui.Rolled(false)
		Controller.Hold(shape or lastShape)
	end
end

function Controller.Item(key) -- into your hand, or away again
	if not (S and S.Rolled) then return end
	local same = heldKey() == key
	putAway()
	if same then return end
	for _, e in ipairs(S.Things) do
		if e.Key == key then
			if slots() <= 0 then return nope(SAY.Slots) end
			if UIS.PreferredInput == Enum.PreferredInput.Touch and not S.Aim then
				local vp = workspace.CurrentCamera.ViewportSize
				S.Aim = Vector2.new(vp.X / 2, vp.Y * 0.42)
			end
			Build.Begin(e.Entry, { Screen = hands })
		end
	end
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

---------------------------------------------------------------- A PART THAT STANDS

local function choose(id) -- nil: none
	S.Sel, S.Sure, S.Doors = id, nil, nil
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
	if not mayTouch(id) then return end
	if name == "Move" then
		pick(id)
	elseif name == "Doors" then
		S.Doors = not S.Doors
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

function Controller.Take()
	if not S then return end
	if S.Rolled then
		local m = S.Hand and (S.Thing or S.Hover)
		if m then toBag(m) else putAway() end
		return
	end
	if S.Shape or S.Carry then return Controller.Hold(nil) end
	local id = S.Sel or S.Hover
	if id then takeDown(id) end
end

function Controller.Undo(isBack)
	if not S then return end
	if Mirror.State().Fight then return nope(SAY.Fight) end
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
	if S.Rolled then
		if shape then return Controller.Side(false, shape) end
		return putAway()
	end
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
	if S.Sel and S.Hand then return Controller.Act("Turn") end
	by = by or 1
	if S.Carry then
		if #Graph.With(Mirror.State().Plan, S.Carry.Id) > 0 and B.Shapes[S.Carry.Shape].Slant then by *= 2 end -- (what it carries turns by quarters)
		S.Carry.Shape, S.Turn = Join.Turned(S.Carry.Shape, S.Turn, by)
	elseif S.Shape then
		S.Shape, S.Turn = Join.Turned(S.Shape, S.Turn, by)
		lastShape, lastTurn = S.Shape, S.Turn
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
		if S.Sel then table.insert(list, Mirror.Model(S.Sel)) end
		if id and id ~= S.Sel then table.insert(list, Mirror.Model(id)) end
		Ghost.Point(list)
	end
end

local function chosen() -- the buttons of the part that is chosen
	local st = Mirror.State()
	if S.Sel and not st.Plan.Parts[S.Sel] then choose(nil) end
	local id = S.Sel
	local key = id and ("%d:%d:%s:%s"):format(id, Mirror.Version(), tostring(S.Doors), tostring(S.Sure ~= nil))
	if key == S.Asked then return end
	S.Asked = key
	if not id then
		if S.Shown then ui.Act(nil) end
		S.Shown = nil
		return
	end
	S.Shown = true
	ui.Act({ Count = 1 + #Graph.With(st.Plan, id), Shape = st.Plan.Parts[id].Shape, Sure = S.Sure ~= nil, Doors = S.Doors, Fight = st.Fight })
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
	Ghost.Step(dt)
	-- the screen
	local used = State.Used(st)
	local R = S.R
	local after = R and R.Ok and not S.Carry and st.Size - R.Used or nil
	local left, total = st.Size - used, st.Size
	if S.Rolled then
		left, total = slots(), player:GetAttribute("StructureLimit") or 3
		after = S.Spot and S.Spot[1] and heldKey() and left - 1 or nil
	end
	local sig = left .. "/" .. total .. "/" .. tostring(after) .. tostring(S.Rolled)
	if sig ~= S.SizeSig then
		S.SizeSig = sig
		ui.Size(left, after, total, S.Rolled and SAY.SlotsLeft or SAY.PartsLeft)
	end
	local a, b = player:GetAttribute("CastleUndo") or 0, player:GetAttribute("CastleRedo") or 0
	local past = a .. "/" .. b .. tostring(st.Fight)
	if past ~= S.PastSig then
		S.PastSig = past
		ui.Past(a > 0 and not st.Fight, b > 0 and not st.Fight)
	end
	local top = topFloor()
	local fl = tostring(S.Floor) .. "/" .. top
	if fl ~= S.FloorSig then
		S.FloorSig = fl
		ui.Floor(S.Floor, top)
	end
	words()
	if S.Marks then
		local list = {}
		for i, m in ipairs(S.Marks) do list[i] = { Point = toScreen(m.Pos), Open = m.Open } end
		ui.Marks(list)
	end
	if ui.IsTouch() then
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
		if S.Shape or S.Carry or S.Sel or S.Rolled and (S.Thing or not S.Hand) then Controller.Hold(nil) else Controller.Close() end
	end },
	{ "View", { Enum.KeyCode.V, Enum.KeyCode.ButtonL3 }, function() Controller.View() end },
	{ "Next", { Enum.KeyCode.DPadRight }, function() Controller.Step(1) end },
	{ "Last", { Enum.KeyCode.DPadLeft }, function() Controller.Step(-1) end },
}
local DIGITS = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Five, Enum.KeyCode.Six, Enum.KeyCode.Seven, Enum.KeyCode.Eight }
for i, id in ipairs(BUILD.Shelf.Order) do
	table.insert(KEYS, { "Shape" .. i, { DIGITS[i] }, function()
		sfx("UIClick") -- (buttons click by themselves)
		if not S.Rolled then return Controller.Pick(id) end
		local key = ui.At(i)
		if key == "Page" then ui.Page() elseif key then Controller.Item(key) end
	end })
end
table.insert(KEYS, { "Over", { DIGITS[#BUILD.Shelf.Order + 1] }, function()
	sfx("UIClick")
	Controller.Side(not S.Rolled)
end })

-- a shape from the shelf: into your hand, or away again
function Controller.Pick(id)
	if not S then return end
	local same = S.Shape and (S.Shape == id or B.Shapes[S.Shape].Slant and id == "Wall")
	Controller.Hold(not same and id or nil)
end
function Controller.Step(by)
	if not S then return end
	local order = BUILD.Shelf.Order
	if S.Rolled then
		local at, held = by > 0 and 0 or #S.Things + 1, heldKey()
		for i, e in ipairs(S.Things) do if e.Key == held then at = i end end
		local e = S.Things[at + by]
		if e then return Controller.Item(e.Key) end
		return Controller.Hold(by > 0 and order[1] or order[#order])
	end
	local at = (table.find(order, S.Shape == "SlantWall" and "Wall" or S.Shape or "") or (by > 0 and 0 or #order + 1)) + by
	if order[at] then return Controller.Hold(order[at]) end
	Controller.Side(true) -- (past the last one: the other side)
	local e = S.Things[by > 0 and 1 or #S.Things]
	if e and slots() > 0 then Controller.Item(e.Key) end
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

local function sides()
	local rs, list = runState(), {}
	for i = 1, tonumber(rs:GetAttribute("SidesOpen")) or 0 do
		local at = SideRules.SpotOf(rs, i)
		if at then table.insert(list, at) end
	end
	return list
end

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
	ui.Rolled(false)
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
	Controller.Hold(shape or first and "Wall" or lastShape)
	bind(true)
	sfx("BuildOpen")
	RunService:BindToRenderStep("CastleBuild", Enum.RenderPriority.Camera.Value + 2, step)
end

function Controller.Close()
	if not S then return end
	if S.Rolled then putAway() end
	Fade.Set(nil)
	leave(not canBuild())
	closed = os.clock()
	bind(false)
	Ghost.Clear()
	table.clear(jobs)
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
		View = function() Controller.View() end, Over = function() if S then Controller.Side(not S.Rolled) end end, Item = Controller.Item, Page = function() ui.Page() end,
		Sell = function()
			Controller.Close()
			require(script.Parent.InventoryController).Toggle("Structure")
		end,
	})
	RS.Remotes:WaitForChild("InventoryUpdate").OnClientEvent:Connect(function(list)
		bag = type(list) == "table" and #list or 0
		task.defer(fill) -- (BuildController has it by then)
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
		if not S or processed then return end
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
	runState():GetAttributeChangedSignal("State"):Connect(function()
		if canBuild() then return end
		if S then Controller.Close() end
		lastView = nil -- (the next castle is another one)
	end)
	runState():GetAttributeChangedSignal("SidesOpen"):Connect(function()
		task.defer(function() if S then Ghost.Sides(sides()) end end)
	end)
	player.CharacterRemoving:Connect(Controller.Close)
end

return Controller
