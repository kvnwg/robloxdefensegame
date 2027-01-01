-- CastleRooms: what a castle's special rooms do in a fight (Kitchen, Forge, Windmill, Water Spout; numbers Data.CastleRooms, rules
-- Util.RoomRules, plan docs/design-review/castle/COMBOS.md part 11). Only with GameConfig.Castle.On and GameConfig.Combos, both; else Init
-- does nothing. The rooms are parts of the castle: Services.CastleService builds them out of the bag, breaks them and puts them up again.
--   * Whom each serves is worked out again whenever the castle or a turret changes, from what stands at the moment: a broken room does
--     nothing. A turret knows it by obj.Rooms = { [room id] = { Id, Item, Model } } (Services.Combos: Forge and Windmill work there, with
--     every hit) and the attribute Rooms = "Forge,Kitchen" on its model.
--   * The Kitchen throws its turrets a snack in turn, each one every R.Every seconds, while it has somebody to shoot at.
--   * The Water Spout soaks who stands before its free outer walls (Util.RoomRules Wets), every R.Every seconds, when somebody does.
--   On a room's model for clients: Serves = "placed id,...", Cook = "placed id|server time it leaves his hand|snack", Spit = server time,
--   Wets = "side,..." (its own sides that spit), and Beat, Blow (Services.Combos).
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
				if obj.Category == "Turret" and not obj.Dead and obj.Host and obj.Host.Castle then
					objs[obj.Id] = obj
					table.insert(turrets, { Id = obj.Id, Item = countsAs(obj), On = obj.Host.Castle, At = obj.CFrame.Position })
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

---------------------------------------------------------------- the Kitchen
-- somebody hungry whose turn it is: whoever ate longest ago
local function cook(r, now: number)
	local R = r.R
	if r.Throw then -- it is in the air
		if now >= r.Throw.Lands then
			local obj = r.Throw.Obj
			r.Throw = nil
			local t = not obj.Dead and obj.Rooms and obj.Rooms.Kitchen == r and TurretActs:Get(obj)
			t = t and (t._copy or t)
			if t and Combos.Hungry(t) then Combos.Feed(t, r.Item) end
		end
		return
	end
	if now < r.Next or #r.Serves == 0 then return end
	local best, since
	for _, obj in ipairs(r.Serves) do
		local t = TurretActs:Get(obj)
		local at = obj.FedAt or -math.huge
		if t and now >= at + R.Every and Combos.Hungry(t._copy or t) and (not since or at < since) then best, since = obj, at end
	end
	if not best then return end
	best.FedAt = now
	r.Next = now + math.max(R.Every / math.max(#r.Serves, 1), R.Wind + R.Fly + TICK)
	r.Throw = { Obj = best, Lands = now + R.Wind + R.Fly }
	set(r.Model, "Cook", ("%s|%.2f|%s"):format(tostring(best.Id), workspace:GetServerTimeNow() + R.Wind, Data.Snacks[countsAs(best)] or "Bun"))
end

---------------------------------------------------------------- the Water Spout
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
	if r.Wet then
		if now >= r.Wet then
			r.Wet = nil
			for _, m in ipairs(before(r)) do TurretActs:Wet(m, R.Seconds, r.Item) end
		end
		return
	end
	if now < r.Next or not r.Wets or #r.Wets == 0 or #before(r) == 0 then return end
	r.Next = now + R.Every
	r.Wet = now + R.Swell + R.Fly
	set(r.Model, "Spit", workspace:GetServerTimeNow() + R.Swell)
end

local DO = { Kitchen = cook, WaterSpout = spit }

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
