-- CastleRooms: what a castle's special rooms do in a fight (Kitchen, Forge, Windmill, Storm Spire ...; numbers Data.CastleRooms, rules
-- Util.RoomRules, plan docs/design-review/castle/COMBOS.md part 11). Only with GameConfig.Castle.On and GameConfig.Combos, both; else Init
-- does nothing. The rooms are parts of the castle: Services.CastleService builds them out of the bag, breaks them and puts them up again.
--   * Whom each serves is worked out again whenever the castle or a turret changes, from what stands at the moment: a broken room does
--     nothing. A turret knows it by obj.Rooms = { [room id] = { Id, Item, Model } } (Services.Combos: Forge, Windmill and Observatory work
--     there, with every hit) and the attribute Rooms = "Forge,Kitchen" on its model.
--   * The Kitchen throws its turrets a snack in turn, each one every R.Every seconds, while it has somebody to shoot at.
--   * The Storm Spire sends a bolt down the wire to its turrets in the same way: their next hit jumps on.
--   * Water Spout, Ice House and Tar Kettle put their coat on who stands before their free outer walls (Util.RoomRules Wets), every R.Every
--     seconds, when somebody does.
--   On a room's model for clients: Serves = "placed id,...", Cook = "placed id|server time it leaves his hand|snack", Strike = "placed id|server
--   time the lightning hits the needle", Spit = server time, Wets = "side,..." (its own sides that spit), and Beat, Blow, Gaze, GazeAt (Services.Combos).
--   CastleRooms:List() -> { room }       for the tests and the bench: { Id, Kind, R, Item, Model, Obj, Serves = { placed thing }, Wets }
--   CastleRooms:Use(list)                these instead of the castle's (the bench: tools/turrets/combo_bench.luau); nil: the castle's again
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"):WaitForChild("CastleRooms"))
local Rules = require(Shared:WaitForChild("Util"):WaitForChild("RoomRules"))
local PlacementService = require(script.Parent:WaitForChild("PlacementService"))
local EnemyService = require(script.Parent:WaitForChild("EnemyService"))
local TurretActs = require(script.Parent:WaitForChild("TurretActs"))
local Combos = require(script.Parent:WaitForChild("Combos"))

local TICK = 0.1    -- seconds between two looks at them
local TURNS = Data.Turns
local AGAIN = 1     -- seconds after which whom they serve is worked out again anyhow (a Copycat has become something else)

local CastleRooms = {}

local CastleService = nil -- (set by Init: the bench runs the rooms without a castle)
local rooms = {}    -- as List
local served = {}   -- [placed turret] = the text of its attribute Rooms
local dirty, seen, nextWork, given = true, -1, 0, nil

function CastleRooms:List() return rooms end

-- the item a turret counts as: the Copycat as what it copies
local function countsAs(obj): string
	return obj.Model:GetAttribute("Copy") or obj.Item.Id
end

local function set(model, name: string, value)
	if model and model:GetAttribute(name) ~= value then model:SetAttribute(name, value) end
end

-- the turrets of each room, and the rooms of each turret
local function work()
	local list, by = {}, {}
	if given then
		list = given
		for _, r in ipairs(list) do
			for _, obj in ipairs(r.Serves) do
				by[obj] = by[obj] or {}
				by[obj][r.Kind] = r
			end
		end
	else
		local st = CastleService and CastleService:State()
		if st then
			local ix, turrets, objs = st.Now, {}, {}
			for _, obj in pairs(PlacementService:GetAll()) do
				if obj.Category == "Turret" and not obj.Dead and (not obj.Host or obj.Host.Castle) then
					objs[obj.Id] = obj
					table.insert(turrets, { Id = obj.Id, Item = countsAs(obj), On = obj.Host and obj.Host.Castle, At = obj.CFrame.Position,
						Half = not obj.Host and math.max(obj.Size.X, obj.Size.Z) / 2 or nil })
				end
			end
			table.sort(turrets, function(a, b) return tostring(a.Id) < tostring(b.Id) end)
			local of = Rules.Work(ix, turrets)
			local was = {}
			for _, r in ipairs(rooms) do was[r.Id] = r end
			for id, ids in pairs(of) do
				local p, rec = ix.Parts[id], CastleService:Rec(id)
				if rec and rec.Obj then
					local kind = Rules.KindOf(p)
					local r = was[id]
					if not r or r.Kind ~= kind then r = { Id = id, Kind = kind, R = Data.Rooms[kind], Next = 0 } end
					r.Item, r.Model, r.Obj, r.Serves = (Rules.Read(p.Room)).Id, rec.Model, rec.Obj, {}
					for i, tid in ipairs(ids) do
						r.Serves[i] = objs[tid]
						by[objs[tid]] = by[objs[tid]] or {}
						by[objs[tid]][kind] = r
					end
					r.Wets = r.R.Coat and Rules.Wets(ix, p) or nil
					table.insert(list, r)
				end
			end
			table.sort(list, function(a, b) return a.Id < b.Id end)
		end
	end
	rooms = list
	for _, r in ipairs(rooms) do
		local ids, sides = {}, {}
		for i, obj in ipairs(r.Serves) do ids[i] = tostring(obj.Id) end
		for i, w in ipairs(r.Wets or {}) do sides[i] = tostring(w.Side) end
		set(r.Model, "Serves", #ids > 0 and table.concat(ids, ",") or nil)
		set(r.Model, "Wets", #sides > 0 and table.concat(sides, ",") or nil)
	end
	for obj in pairs(served) do
		if not by[obj] then
			served[obj], obj.Rooms = nil, nil
			if not obj.Dead then set(obj.Model, "Rooms", nil) end
		end
	end
	for obj, of in pairs(by) do
		local names = {}
		for kind in pairs(of) do table.insert(names, kind) end
		table.sort(names)
		obj.Rooms, served[obj] = of, true
		set(obj.Model, "Rooms", table.concat(names, ","))
	end
end

---------------------------------------------------------------- one after the other
-- With many rooms something would go off somewhere all the time: those with a clock of their own let each other go first, for a moment (Data Turns).
local lastAt = -math.huge
local function myTurn(r, now: number): boolean
	r.Waits = r.Waits or now
	if now < lastAt + TURNS.Gap and now < r.Waits + TURNS.Most then return false end
	lastAt, r.Waits = now, nil
	return true
end

-- who of its turrets comes next: whoever had his longest ago, every R.Every seconds, if he can use it
local function next1(r, now: number)
	local best, since
	for _, obj in ipairs(r.Serves) do
		local t = TurretActs:Get(obj)
		local had = obj.Had and obj.Had[r.Kind] or -math.huge
		if t and now >= had + r.R.Every and Combos.Hungry(t._copy or t, r.Kind) and (not since or had < since) then best, since = obj, had end
	end
	return best
end

-- it takes `seconds` until `what` (attribute, text) is with him, then give(t, room)
local function serve(r, now: number, seconds: number, tell, give)
	if r.Way then -- it is on its way
		if now >= r.Way.Lands then
			local obj = r.Way.Obj
			r.Way = nil
			local t = not obj.Dead and obj.Rooms and obj.Rooms[r.Kind] == r and TurretActs:Get(obj)
			t = t and (t._copy or t)
			if t and Combos.Hungry(t, r.Kind) then give(t, r) end
		end
		return
	end
	if now < r.Next or #r.Serves == 0 then return end
	local obj = next1(r, now)
	if not obj or not myTurn(r, now) then return end
	obj.Had = obj.Had or {}
	obj.Had[r.Kind] = now
	r.Next = now + math.max(r.R.Every / math.max(#r.Serves, 1), seconds + TICK)
	r.Way = { Obj = obj, Lands = now + seconds }
	tell(obj)
end

-- the Kitchen: a snack flies to it
local function cook(r, now: number)
	local R = r.R
	serve(r, now, R.Wind + R.Fly, function(obj)
		set(r.Model, "Cook", ("%s|%.2f|%s"):format(tostring(obj.Id), workspace:GetServerTimeNow() + R.Wind, Data.Snacks[countsAs(obj)] or "Bun"))
	end, function(t) Combos.Feed(t, r.Item) end)
end

-- the Storm Spire: lightning into its needle, and down the wire
local function bolt(r, now: number)
	local R = r.R
	serve(r, now, R.Gather + R.Run, function(obj)
		set(r.Model, "Strike", ("%s|%.2f"):format(tostring(obj.Id), workspace:GetServerTimeNow() + R.Gather))
	end, Combos.Charge)
end

---------------------------------------------------------------- what puts a coat on: Water Spout, Ice House, Tar Kettle
-- those who stand in front of the walls it uses
local function before(r)
	local list = {}
	for _, m in pairs(EnemyService:GetEnemies()) do
		if EnemyService:IsAlive(m) then
			for _, w in ipairs(r.Wets) do
				local l = w.CFrame:PointToObjectSpace(m.Position)
				if math.abs(l.X) < w.Size.X / 2 and math.abs(l.Z) < w.Size.Z / 2 and l.Y < r.R.High then
					table.insert(list, m)
					break
				end
			end
		end
	end
	return list
end

local function spit(r, now: number)
	local R = r.R
	if r.Out then
		if now >= r.Out then
			r.Out = nil
			TurretActs:Coat(before(r), R.Coat, R.Seconds, r.Item)
		end
		return
	end
	if now < r.Next or not r.Wets or #r.Wets == 0 or #before(r) == 0 or not myTurn(r, now) then return end
	r.Next = now + R.Every
	r.Out = now + R.Swell + R.Fly
	set(r.Model, "Spit", workspace:GetServerTimeNow() + R.Swell)
end

local DO = { Kitchen = cook, StormSpire = bolt, WaterSpout = spit, IceHouse = spit, TarKettle = spit }

function CastleRooms:Step(now: number)
	if dirty or now >= nextWork or CastleService and seen ~= CastleService:Version() then
		dirty, seen, nextWork = false, CastleService and CastleService:Version() or -1, now + AGAIN
		work()
	end
	for _, r in ipairs(rooms) do
		if DO[r.Kind] then DO[r.Kind](r, now) end
	end
end

function CastleRooms:Use(list)
	given, dirty = list, true
end

function CastleRooms:Init()
	if not Rules.On() then return end
	CastleService = require(script.Parent.CastleService)
	local function turret(obj) if obj.Category == "Turret" then dirty = true end end
	PlacementService:OnAdded(turret)
	PlacementService:OnRemoved(turret)
	local due = 0
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if now < due then return end
		due = now + TICK
		local ok, err = pcall(self.Step, self, now)
		if not ok then
			due = now + 1
			warn("[CastleRooms] " .. tostring(err))
		end
	end)
end

return CastleRooms
