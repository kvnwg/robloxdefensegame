-- CastleService: the castle of a run (castle step 1, docs/design-review/castle/BUILD.md part F; user, 2026-12-31: "i want it to
-- feel like a gaem where u can actualyl build a sick looking castle"). Only runs with GameConfig.Castle.On; off: Init does
-- nothing, there is no castle and no remote. The rules are plain maths and live in the shared modules (Util.CastleState: plan,
-- health, breaking, falling, building up; CastleJoin, CastleGraph, CastleWays, CastleBody); this script gives them models.
--
-- One castle per run: in co-op everybody builds on it, each up to an even share of its size, and changes only their own parts
-- (or those of someone who left). The server decides everything.
--   CastleService:Build(player, { Shape, X, Z, Level, Turn, Style?, Roof?, Trim? }) -> true or false, message, id
--   CastleService:Row(player, { part }) -> the same, ids       several at once, those that fit
--   CastleService:Move(player, id, to), :Group(player, { { Id, Shape?, X, Z, Level, Turn } }) (all or none), :Take(player, id),
--       :Way(player, key, shut)
--       between waves only (Build and Row: also in a fight, where nothing stands or stood), free, as often as one likes
--   CastleService:Look(player, id, { Reach?, Style?, Top?, Paint?, Flag?, Sign? })      what a part looks like, or its row, all of its kind,
--       everything (Util.CastleLook); at any time, only a roof and battlements take each other's place between waves
--   Build with Uid = a bag entry that is a special room (Util.RoomRules, only with GameConfig.Combos too): a part of that kind, out of the
--       bag; :Room(player, id, uid) makes a part that stands already into it. It takes one of the player's structure slots
--       (PlacementService:CountKinds); taken down, or undone, it is in the bag again. What it does: Services.CastleRooms
--   CastleService:Undo(player, back) -> true or false, message       the last thing this player did taken back (back = true),
--       or done again; turrets that lost their place by it hang where they hung (Util.CastleHistory, GameConfig.Castle.Steps)
--   CastleService:Rolled(item, entry)    a structure was rolled (RollService): the best one of the run is the castle's toughness
--   CastleService:FromOld(checkpoint)    a checkpoint from before there were castles: the best structure in it counts
--   CastleService:State() -> Util.CastleState of this run or nil       CastleService:Ways() -> CastleWays.Of the castle at home
--   CastleService:SaveDesign(player, slot) -> ok, message, plan      :Designs(player) -> ok, { plan or false }      a player's three
--       saved designs (profile CastleDesigns): the castle as it stands, whoever built which part of it
--   CastleService:PutUp(player, slot, quarters, clear)      up again part by part between waves, as far as the castle's size goes, on
--       in the next breaks; turned by quarters, because monsters come from another side in every run. clear: what stands in its
--       way comes down first, else those parts of it wait. The player's turrets are lifted onto it. Slot 0: stop
--   CastleService:Serialize() / :Restore(player, saved)      the castle in the run's checkpoint (ProgressionService)
--   CastleService:Version() goes up when what stands or lies changes (Util.CastleNav works monsters' ways out again)
--   Hand(player, text)     what they have in their hand while they build (Util.CastleHand, "" = nothing): on them as the attribute
--       CastleHand for the others' screens. For clients the RemoteEvent Remotes.CastleHand
--   Remotes.CastleRequest(action, data): the same for clients ("Build", "Row" { List }, "Move", "Group" { List }, "Take", "Look",
--       "Room", "Way", "Undo", "Redo", "Save" { Slot }, "Put" { Slot, Turn, Clear }, "Designs"). Player attributes CastleComing = parts of a
--       design still to come, CastleDesign = "slot:quarters turned" of that design, CastleUndo, CastleRedo = steps to take back / to do again (CastleUndoLook, CastleRedoLook: the next one is only a look). RunState CastleUsed, CastleSize, CastleShut and
--       CastleOpen (ways walled up or opened by hand, "3-7;4@2"), CastleTough = what a wall takes, CastleToughFrom = the roll it
--       comes from ("ItemId|Mutation|Trait", nil: none yet), CastleNext and CastleNextFrom = a better one that counts after this wave
--
-- A standing part is a model in workspace.Placed and a placed thing of PlacementService (:Adopt), so turrets go on it, monsters
-- attack it and it shelters like any structure. A broken one waits in workspace.CastleRuins with Health 0 until the wave is
-- over. What a model has: PrimaryPart "Hitbox" (CastleBody.Hitbox), "Frame" = the box of its cells where that is another one
-- (what is drawn goes by the Frame), invisible "Solid", "Wedge", "Ladder" and "Bars" parts, and attributes: CastleId, Builder (the
-- UserId of who built it), BuiltAt (server time, when it was put there), Shape, Style, Roof (as it looks now: no pointed one under a turret), Seed, Theme, Tier, PartX, PartZ, PartLevel, PartTurn (at home), PartNow (the storey it lies on now),
-- Health, MaxHealth, LastHit, Doors ("side:first cell;..."), Keep, Open, Hatch, HatchBelow, Ladders ("x,z,side;..."), Holes,
-- Bars ("side:first cell:1 = a player gets through;..."), FallDrop and FallAt (studs, server time: it came down)
-- For what is drawn: Seams (what lies round it: Util.CastleSeams), Carry (what stands on it), Lids (hatches whose ladder is down)
-- Style is the look its walls are drawn in, Look the rolled structure's it wears where it does (Util.CastleStyle), Trim what else was
-- chosen for it (Util.CastleTrim). A special room: Room = the bag entry
-- as text (Util.RoomRules), RoomSpots ("side:cubes from its middle;...") and RoomTop (corner of its roof): where its things go
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Data"):WaitForChild("GameConfig"))
local Data = require(Shared.Data:WaitForChild("CastleParts"))
local Util = Shared:WaitForChild("Util")
local Grid = require(Util:WaitForChild("CastleGrid"))
local Graph = require(Util:WaitForChild("CastleGraph"))
local Ways = require(Util:WaitForChild("CastleWays"))
local State = require(Util:WaitForChild("CastleState"))
local Seams = require(Util:WaitForChild("CastleSeams"))
local Body = require(Util:WaitForChild("CastleBody"))
local Plan = require(Util:WaitForChild("CastlePlan"))
local CastleHand = require(Util:WaitForChild("CastleHand"))
local View = require(Util:WaitForChild("CastleView"))
local SideRules = require(Util:WaitForChild("SideRules"))
local History = require(Util:WaitForChild("CastleHistory"))
local MountMath = require(Util:WaitForChild("MountMath"))
local ItemModels = require(Util:WaitForChild("ItemModels"))
local ItemCatalog = require(Util:WaitForChild("ItemCatalog"))
local Tough = require(Util:WaitForChild("CastleTough"))
local Style = require(Util:WaitForChild("CastleStyle"))
local Trim = require(Util:WaitForChild("CastleTrim"))
local Look = require(Util:WaitForChild("CastleLook"))
local Rooms = require(Util:WaitForChild("RoomRules"))
local RoomModels = require(Util:WaitForChild("RoomModels"))
local Rarities = require(Shared.Data:WaitForChild("Rarities"))
local PlacementService = require(script.Parent:WaitForChild("PlacementService"))

local C, B, CUBE = GameConfig.Castle, Data.Build, Data.Cube
local RunState -- set by Init

local CastleService = {}

local st = nil -- the castle (CastleState), nil outside a run
local ways = nil -- CastleWays.Of the castle at home
local recs = {} -- [part id] = { Id, Model, Cells = the box it is drawn in, Obj = the placed thing while it stands, Sig, Hurt }
local ruins = nil
local version = 0
local queued = false
local redo = false -- the ways have to be worked out again
local looks = nil -- the parts as findWays saw them (their roofs)
local waiting = {} -- [Part] = true: solid once nobody stands in it
local designs = {} -- [UserId] = { Plan, Ids = { [i] = Id }, Next, Told = { [way] = true }, Due, Wait }: being put up
local pasts = {} -- [UserId] = Util.CastleHistory: what they did, to take back
local full = false -- (admin: the whole castle size at once)
local hurt = {} -- [rec] = true: its health has changed since the last tick

function CastleService:State() return st end
function CastleService:Ways() return ways end
function CastleService:Version() return version end
function CastleService:Rec(id) return recs[id] end

---------------------------------------------------------------- MODELS

local function invisible(name, class)
	local p = Instance.new(class or "Part")
	p.Name = name
	p.Transparency = 1
	p.Anchored, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false
	return p
end

-- Castle.Plain: the boxes themselves, redder the more they are hurt
local function paint(rec, p)
	local c, hp = Data.Build.Plain[rec.Model:GetAttribute("Shape")], rec.Obj and rec.Obj.Health / rec.Obj.MaxHealth or 1
	p.Transparency = p.Name == "Bars" and 0.4 or 0
	p.Color = Color3.fromRGB(c[1], c[2], c[3]):Lerp(Color3.fromRGB(120, 20, 10), (1 - hp) * 0.8)
	p.Material = Enum.Material.SmoothPlastic
	p.CastShadow = true
end

local function through(p) -- (monsters' paths go through a castle: Util.CastleNav leads them)
	local m = Instance.new("PathfindingModifier")
	m.PassThrough = true
	m.Parent = p
end

local function wear(model, part)
	local style = part.Style
	local drawn = Style.Drawn(style)
	model:SetAttribute("Style", drawn)
	model:SetAttribute("Look", style ~= drawn and style or nil)
	model:SetAttribute("Trim", part.Trim)
end

local lastTheme = nil
local function themeOf(seed)
	local ok, theme = pcall(function() return require(Util:WaitForChild("CastleFurniture")).Theme(seed, { lastTheme }) end)
	lastTheme = ok and theme or nil
	return lastTheme
end

local function newModel(part)
	local S = Grid.Shape(part.Shape)
	local item = Body.Item(part.Shape, part.Style)
	local model = Instance.new("Model")
	model.Name = item.Id
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local cf, size = Body.Hitbox(part)
	local ccf, csize = Body.Cells(part)
	local hb = invisible("Hitbox")
	hb.CanCollide, hb.CanQuery = false, true
	hb.CFrame, hb.Size = cf, size
	hb.Parent = model
	model.PrimaryPart = hb
	local cells = hb
	if S.Body == "Slant" or S.Body == "Arch" then
		cells = invisible("Frame")
		cells.CanCollide = false
		cells.CFrame, cells.Size = ccf, csize
		cells.Parent = model
	end
	for k, v in pairs({
		CastleId = part.Id, Builder = part.Owner, Category = "Structure", Kind = item.Kind, Shape = part.Shape, Seed = part.Seed,
		Theme = part.Theme, Tier = part.Theme and st.Rich or nil, Room = part.Room,
	}) do model:SetAttribute(k, v) end
	wear(model, part)
	return model, cells
end

local function placeAttributes(rec, part)
	local m = rec.Model
	m:SetAttribute("PartX", part.X)
	m:SetAttribute("PartZ", part.Z)
	m:SetAttribute("PartLevel", part.Level)
	m:SetAttribute("PartTurn", part.Turn)
end

-- the part stands (again): a placed thing for everything else in the game
local function stand(rec)
	local part = st.Now.Parts[rec.Id]
	local item = Body.Item(part.Shape, part.Style)
	local hb = rec.Model.PrimaryPart
	local obj = {
		Id = "Castle" .. rec.Id, Model = rec.Model, Item = item, Entry = {}, Owner = nil, Stats = {}, Castle = rec.Id,
		Health = st.Health[rec.Id], MaxHealth = State.Max(st, rec.Id), Category = "Structure", Kind = item.Kind,
		CFrame = hb.CFrame, Size = hb.Size, Children = {}, Kills = 0, Standing = 1, Hit = CastleService.Hit,
		Blocker = part.Level == 0 and item.Kind ~= "Platform",
	}
	rec.Obj = obj
	rec.Model:SetAttribute("PlacedId", obj.Id)
	rec.Model:SetAttribute("Replaced", nil)
	rec.Model.Parent = workspace:FindFirstChild("Placed")
	PlacementService:Adopt(obj)
end

local function pose(rec, part)
	local cf = Body.Hitbox(part)
	rec.Model:PivotTo(cf)
	rec.Model:SetAttribute("PartNow", part.Level)
	if rec.Obj then
		rec.Obj.CFrame = cf
		rec.Obj.Blocker = part.Level == 0 and rec.Obj.Kind ~= "Platform"
	end
end

---------------------------------------------------------------- WAYS THROUGH, SOLIDS

-- a small table as text, the same for the same contents
local function text(t)
	if type(t) ~= "table" then return tostring(t) end
	local keys = {}
	for k in pairs(t) do table.insert(keys, k) end
	table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
	local out = {}
	for i, k in ipairs(keys) do out[i] = tostring(k) .. "=" .. text(t[k]) end
	return "{" .. table.concat(out, ",") .. "}"
end

local function turretsOn(rec, top: boolean?)
	local list = {}
	for _, ch in pairs(rec.Obj and rec.Obj.Children or {}) do
		if ch.Mount and not ch.Dead and (not top or ch.Mount.Face == "Top") then table.insert(list, ch) end
	end
	return list
end

-- the ways of the castle at home, with the roofs as they are and the doorways shut that a turret hangs in front of
local function findWays()
	local ix = Graph.Copy(st.Plan)
	for id, rec in pairs(recs) do
		local p = ix.Parts[id]
		if p and p.Roof == "Pointed" and #turretsOn(rec, true) > 0 then
			p = table.clone(p)
			p.Roof = B.Roofs[1]
			ix.Parts[id] = p
		end
	end
	local shut = table.clone(st.Shut)
	local found
	for _ = 1, 4 do
		found = Ways.Of(ix, { Shut = shut, Open = st.Open })
		local more = false
		for id, rec in pairs(recs) do
			local p = ix.Parts[id]
			for _, ch in ipairs(p and turretsOn(rec) or {}) do
				local foot = ItemModels.Size(ch.Item).X
				local cuts = found.Cuts[id]
				local function check(key, doors, keep)
					if key and not shut[key] and MountMath.OverDoor(Body.HostOf(p.Shape, p.Style, doors, keep), ch.Mount, foot) then
						shut[key], more = true, true
					end
				end
				for _, d in ipairs(cuts.Doors) do check(d.Key, Body.Sides({ d }), "") end
				for _, r in ipairs(cuts.Free) do check(r.Key, "", Body.Rects({ r })) end
			end
		end
		if not more then break end
	end
	return found, ix
end

local function someoneIn(p): boolean
	local half = p.Size / 2 + Vector3.new(1, 2.4, 1) -- (a character standing on it isn't inside)
	for _, pl in ipairs(Players:GetPlayers()) do
		local root = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
		if root then
			local at = p.CFrame:PointToObjectSpace(root.Position)
			if math.abs(at.X) < half.X and math.abs(at.Y) < half.Y and math.abs(at.Z) < half.Z then return true end
		end
	end
	return false
end

-- where a special room's loose things go (Util.RoomModels): clear of doorways, turrets, ladders and what stands on it
local function dress(m, ix, part, cuts, doors, load)
	local kind, out = Rooms.KindOf(part), {}
	local spots, corner = RoomModels.Dress(kind, Rooms.Outer(ix, part), Rooms.Serves((Rooms.Read(part.Room))), cuts, doors, load, m:GetAttribute("RoomTop"))
	for i, s in ipairs(spots) do out[i] = s.Side .. ":" .. s.U end
	m:SetAttribute("RoomSpots", table.concat(out, ";"))
	m:SetAttribute("RoomTop", corner)
	return RoomModels.Rect(kind, corner)
end

local CLASS = { Wedge = "WedgePart", Ladder = "TrussPart" }
local function build(rec, cuts, bars, sig)
	rec.Sig = sig
	for _, p in ipairs(rec.Model:GetChildren()) do
		if CLASS[p.Name] or p.Name == "Solid" or p.Name == "Bars" then
			waiting[p] = nil
			p:Destroy()
		end
	end
	for _, t in ipairs(Body.Things(rec.Model:GetAttribute("Shape"), cuts, bars)) do
		local p = invisible(t.Kind, CLASS[t.Kind])
		p.Size, p.CFrame = t.Size, rec.Cells.CFrame * t.CFrame
		p.CanCollide = false
		if C.Plain then paint(rec, p) end
		through(p)
		p.Parent = rec.Model
		waiting[p] = true
	end
end

local function keysOf(set): string
	local list = {}
	for way in pairs(set) do table.insert(list, way) end
	table.sort(list)
	return table.concat(list, ";")
end

-- Doorways, ladders, battlements and bars of every part, after anything changed. What didn't change isn't touched.
local function refresh()
	queued = false
	if not st then return end
	-- the ways are those of the castle at home: when something breaks they stay, only bars go up
	if redo or not ways then
		ways, looks = findWays()
		redo = false
	end
	local ix = looks
	local bars = {}
	if st.Fight then
		bars = Ways.Bars(ways, function(id)
			local now = st.Now.Parts[id]
			return now and st.Plan.Parts[id].Level - now.Level or nil
		end, st.Now)
	end
	for id, rec in pairs(recs) do
		local part, cuts = ix.Parts[id], ways.Cuts[id]
		if part and cuts then
			local m = rec.Model
			local list = bars[id] or {}
			local doors, ladders, holes, open = {}, {}, {}, {}
			for _, d in ipairs(cuts.Doors) do table.insert(doors, d) end
			for _, b in ipairs(list) do
				if b.Cut then table.insert(doors, { b.Side, b.From, Key = b.Key }) end
			end
			for _, d in ipairs(doors) do table.insert(open, d[1]) end
			for _, h in ipairs(cuts.Up) do table.insert(ladders, ("%g,%g,%d"):format(h[1], h[2], h.Lean or 0)) end
			for _, h in ipairs(cuts.Down) do table.insert(holes, ("%g,%g"):format(h[1], h[2])) end
			m:SetAttribute("Roof", part.Roof)
			m:SetAttribute("Doors", Body.Sides(doors))
			m:SetAttribute("Open", table.concat(open, ","))
			m:SetAttribute("Hatch", #cuts.Up > 0)
			m:SetAttribute("HatchBelow", #cuts.Down > 0)
			m:SetAttribute("Ladders", table.concat(ladders, ";"))
			m:SetAttribute("Holes", table.concat(holes, ";"))
			-- for what is drawn (Controllers.CastleCubesController): Seams, Bars, Lids, and what stands on it (its turrets too)
			local load = {}
			for _, ch in ipairs(rec.Obj and turretsOn(rec) or {}) do
				local at, half = rec.Cells.CFrame:PointToObjectSpace(ch.CFrame.Position), ch.Size / 2
				table.insert(load, { at.X - half.X, at.Y - half.Y, at.Z - half.Z, at.X + half.X, at.Y + half.Y, at.Z + half.Z })
			end
			for name, value in pairs(Seams.Drawn(ix, ways, id, list, st.Now, load)) do m:SetAttribute(name, value) end
			local keep = cuts.Free
			if part.Room then
				keep = table.clone(keep)
				table.insert(keep, dress(m, ix, part, cuts, doors, load))
			elseif m:GetAttribute("RoomSpots") then
				m:SetAttribute("RoomTop", nil)
				m:SetAttribute("RoomSpots", nil)
			end
			m:SetAttribute("Keep", Body.Rects(keep))
			if rec.Obj then
				local sig = text(cuts) .. text(list)
				if sig ~= rec.Sig then build(rec, cuts, list, sig) end
			end
		end
	end
	RunState:SetAttribute("CastleUsed", State.Used(st))
	RunState:SetAttribute("CastleSize", st.Size)
	RunState:SetAttribute("CastleShut", keysOf(st.Shut))
	RunState:SetAttribute("CastleOpen", keysOf(st.Open))
end

local function changed(plan: boolean?) -- plan: something was built, moved, walled up, or a turret goes on or comes off
	version += 1
	redo = redo or plan == true
	if queued then return end
	queued = true
	task.defer(refresh)
end

---------------------------------------------------------------- HITS, BREAKING, FALLING

-- where a monster hit it, in the space of the box it is drawn in: the cubes there go first
local function hitPoint(rec, src)
	if type(src) ~= "table" or typeof(src.Ground) ~= "Vector3" then return nil end
	local half = rec.Cells.Size / 2
	local at = rec.Cells.CFrame:PointToObjectSpace(src.Ground + Vector3.new(0, C.HitHeight, 0))
	return Vector3.new(math.clamp(at.X, -half.X, half.X), math.clamp(at.Y, -half.Y, half.Y), math.clamp(at.Z, -half.Z, half.Z))
end

local function breakPart(id)
	local rec = recs[id]
	local obj = rec.Obj
	rec.Obj, hurt[rec] = nil, nil
	rec.Model:SetAttribute("Health", 0)
	for _, p in ipairs(rec.Model:GetChildren()) do
		if p:IsA("BasePart") then p.CanCollide, p.Transparency = false, 1 end
		waiting[p] = nil
	end
	rec.Sig = nil
	if obj then
		rec.Model:SetAttribute("Replaced", true) -- (clients: nobody picked it up)
		obj.KeepModel = true
		PlacementService:DestroyAndDrop(obj) -- its turrets drop at the end of the frame, when everything lies where it lies
	end
	rec.Model.Parent = ruins
end

local function fallPart(f)
	local rec = recs[f.Id]
	local obj = rec.Obj
	local old, size = obj.CFrame, obj.Size
	local riding = {}
	for _, pl in ipairs(Players:GetPlayers()) do
		local root = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
		if root then
			local l = old:PointToObjectSpace(root.Position)
			if math.abs(l.X) < size.X / 2 and math.abs(l.Z) < size.Z / 2 and l.Y > -size.Y / 2 and l.Y < size.Y / 2 + 4 then
				riding[pl.Character] = root -- (in it or on it: they go down with it)
			end
		end
	end
	pose(rec, st.Now.Parts[f.Id])
	local down = old.Y - obj.CFrame.Y
	rec.Model:SetAttribute("FallDrop", down)
	rec.Model:SetAttribute("FallAt", workspace:GetServerTimeNow())
	for ch in pairs(riding) do ch:PivotTo(ch:GetPivot() - Vector3.new(0, down, 0)) end
	PlacementService:MovePlayersOut(obj.CFrame, size, riding)
	for _, ch in pairs(table.clone(obj.Children)) do PlacementService:Remount(ch) end
	hurt[rec] = true
end

function CastleService.Hit(obj, amount: number, src)
	local rec = recs[obj.Castle]
	if not st or not rec or rec.Obj ~= obj then return end
	local ev = State.Hit(st, rec.Id, amount)
	if not ev then return end
	rec.Hurt = hitPoint(rec, src) or rec.Hurt
	if #ev.Broke == 0 then
		obj.Health = ev.Health
		hurt[rec] = true
		return
	end
	for _, id in ipairs(ev.Broke) do breakPart(id) end
	for _, f in ipairs(ev.Fell) do
		fallPart(f)
		recs[f.Id].Obj.Health = st.Health[f.Id]
	end
	PlacementService:SightChanged()
	changed()
end

local sightDue, sightAt = false, -math.huge
local function tell()
	for rec in pairs(hurt) do
		local obj = rec.Obj
		if obj then
			if rec.Hurt then rec.Model:SetAttribute("LastHit", rec.Hurt) end
			rec.Model:SetAttribute("Health", obj.Health)
			if C.Plain then
				for _, p in ipairs(rec.Model:GetChildren()) do
					if CLASS[p.Name] or p.Name == "Solid" or p.Name == "Bars" then paint(rec, p) end
				end
			end
			local up = Body.Standing(obj.Health / obj.MaxHealth)
			if up ~= obj.Standing then obj.Standing, sightDue = up, true end
		end
	end
	table.clear(hurt)
	if sightDue and os.clock() - sightAt >= C.SightEvery then
		sightDue, sightAt = false, os.clock()
		PlacementService:SightChanged()
	end
end

---------------------------------------------------------------- THE BREAK: EVERYTHING BUILT UP AGAIN

local function inBox(cf, size, ch): boolean
	local at = cf:PointToObjectSpace(ch.CFrame.Position)
	local r = ch.Size.X / 2 - 0.2
	return math.abs(at.X) < size.X / 2 + r and math.abs(at.Z) < size.Z / 2 + r and math.abs(at.Y) < (size.Y + ch.Size.Y) / 2 - 0.1
end

-- the highest top of the castle over a spot
local function topAt(pos): number
	local top = 0
	for _, rec in pairs(recs) do
		local obj = rec.Obj
		if obj then
			local l = obj.CFrame:PointToObjectSpace(Vector3.new(pos.X, obj.CFrame.Y, pos.Z))
			if math.abs(l.X) <= obj.Size.X / 2 and math.abs(l.Z) <= obj.Size.Z / 2 then top = math.max(top, obj.CFrame.Y + obj.Size.Y / 2) end
		end
	end
	return top
end

local function tellTough()
	RunState:SetAttribute("CastleToughFrom", st.ToughFrom)
	RunState:SetAttribute("CastleTough", st.Tough) -- (last: whoever listens finds where it comes from)
	local more = st.Best > st.Tough
	RunState:SetAttribute("CastleNextFrom", more and st.From or nil)
	RunState:SetAttribute("CastleNext", more and st.Best or nil)
end

local function raise()
	local ev = State.Raise(st)
	for _, id in ipairs(ev.Home) do -- (their turrets go up with them)
		local rec = recs[id]
		local from = rec.Obj.CFrame.Y
		pose(rec, st.Now.Parts[id])
		rec.Model:SetAttribute("FallDrop", from - rec.Obj.CFrame.Y)
		rec.Model:SetAttribute("FallAt", workspace:GetServerTimeNow())
		rec.Sig = nil
	end
	for _, id in ipairs(ev.Back) do
		local rec = recs[id]
		pose(rec, st.Now.Parts[id])
		rec.Model:SetAttribute("FallDrop", nil)
		rec.Model:SetAttribute("FallAt", nil)
		stand(rec)
	end
	for id, rec in pairs(recs) do
		local obj = rec.Obj
		obj.Health, obj.MaxHealth, obj.Standing = st.Health[id], State.Max(st, id), 1
		rec.Hurt = nil
		rec.Model:SetAttribute("MaxHealth", obj.MaxHealth)
		rec.Model:SetAttribute("Health", obj.Health)
		if rec.Model:GetAttribute("Theme") then rec.Model:SetAttribute("Tier", st.Rich) end
	end
	table.clear(hurt)
	for _, id in ipairs(ev.Home) do
		for _, ch in pairs(table.clone(recs[id].Obj.Children)) do PlacementService:Remount(ch) end
	end
	-- a turret that lies where a part is built up again goes on top
	local lift = {}
	for _, list in ipairs({ ev.Back, ev.Home }) do
		for _, id in ipairs(list) do
			local obj = recs[id].Obj
			for _, ch in pairs(PlacementService:GetAll()) do
				if ch.Category == "Turret" and not ch.Host and not ch.Dead and inBox(obj.CFrame, obj.Size, ch) then lift[ch] = true end
			end
		end
	end
	for ch in pairs(lift) do PlacementService:PutOn(ch, topAt(ch.CFrame.Position)) end
	tellTough()
	if #ev.Back + #ev.Home > 0 or redo then
		PlacementService:SightChanged()
		changed(true)
	end
	return ev
end
CastleService.Raise = raise

---------------------------------------------------------------- BUILDING

local function running(): boolean
	local s = RunState and RunState:GetAttribute("State")
	return s == "Wave" or s == "Intermission"
end

local function resize()
	if not st then return end
	State.Resize(st, require(script.Parent.LuckService):WavesCleared())
	if full then st.Size = C.Size.Max end
	RunState:SetAttribute("CastleSize", st.Size)
end

local function castle()
	if not st then
		st = State.New(0)
		st.Fight = RunState:GetAttribute("WaveLive") == true
		tellTough()
		RunState:SetAttribute("CastleUsed", 0)
		resize()
	end
	return st
end

local function count(item, entry)
	castle()
	local tier, rich, before = Rarities.ById[item.Rarity], st.Rich, st.Best
	local better = State.Rolled(st, Tough.Of(item, entry.Mutation, entry.Trait), tier and tier.Order, Tough.Write(item, entry.Mutation, entry.Trait))
	if not st.Fight and (better or st.Rich > rich) then CastleService.Raise() elseif better then tellTough() end
	return better and { From = before, To = st.Best, Now = not st.Fight } or nil
end

-- A structure was rolled: the best one of the run makes the whole castle as tough as it is, from the next break on (at once
-- while there is no fight). Its rarity also says how richly the rooms are furnished.
-- -> what it makes of the castle, when it is the best one so far: { From, To, Now = it counts already }, else nil
function CastleService:Rolled(item, entry)
	if not running() then return nil end
	return count(item, entry)
end

-- something that isn't of the castle stands there: a turret, the roll station, a gate
-- (with = the castle parts that go along, and turrets that hang back up: those are in nobody's way; lift = the player whose
-- turrets aren't either: a design takes them up with it)
local function blocked(part, with, lift)
	local cf, size = Body.Hitbox(part)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	local list = {}
	local map = workspace:FindFirstChild("Map")
	for _, f in ipairs({ workspace:FindFirstChild("Placed") or false, map and map:FindFirstChild("CoopShop") or false, map and map:FindFirstChild("Gates") or false }) do
		if f then table.insert(list, f) end
	end
	params.FilterDescendantsInstances = list
	for _, p in ipairs(workspace:GetPartBoundsInBox(cf, size - Vector3.new(0.3, 0.3, 0.3), params)) do
		local m = p:FindFirstAncestorOfClass("Model")
		if m and m.Parent == workspace:FindFirstChild("Placed") then
			if m.PrimaryPart == p and not Body.Of(m) then
				local id = m:GetAttribute("PlacedId")
				local ch = id and PlacementService:Get(id)
				local on = ch and ch.Host and ch.Host.Castle
				local up = lift and ch and ch.Category == "Turret" and ch.Owner == lift
				if not (up or on and (on == part.Id or with and with[on]) or with and id and with[id]) then return Body.InTheWay(m) end
			end
		else
			return "Something is in the way"
		end
	end
	return nil
end

local function options(player)
	return { Blocked = blocked, Owner = player.UserId, Share = math.ceil(st.Size / math.max(#Players:GetPlayers(), 1)) }
end

local function past(player)
	local h = pasts[player.UserId]
	if not h then
		h = History.New()
		pasts[player.UserId] = h
	end
	return h
end
local function tellPast(player)
	local h = past(player)
	player:SetAttribute("CastleUndo", #h.Undo)
	player:SetAttribute("CastleRedo", #h.Redo)
	local a, b = h.Undo[#h.Undo], h.Redo[#h.Redo]
	player:SetAttribute("CastleUndoLook", a and a.Look or nil) -- (only a look: that can be taken back in a fight too)
	player:SetAttribute("CastleRedoLook", b and b.Look or nil)
end

local function mayChange(player, id)
	local p = st and st.Plan.Parts[id]
	if not p then return nil, State.Why.Gone end
	if p.Owner ~= player.UserId and Players:GetPlayerByUserId(p.Owner) then return nil, "Someone else built that" end
	return p
end

local function foundBy(player) -- the structures they have ever rolled: their looks
	local d = require(script.Parent.DataService):GetData(player)
	return d and type(d.Index) == "table" and d.Index.Items or nil
end
local function lookOf(player, look, p) -- of a new part -> its style, roof, trim
	local style, roof, found = look.Style, look.Roof, foundBy(player)
	return Style.May(found, style) and style or p.Style or B.Styles[1], table.find(B.Roofs, roof) and roof or p.Roof or B.Roofs[1], Trim.Allowed(found, look.Trim)
end

---------------------------------------------------------------- THE SPECIAL ROOMS (Util.RoomRules): OUT OF THE BAG AND BACK

local WHY_ROOM = { Gone = "That room isn't in your bag any more", Slots = "Every structure slot is taken" }

-- how many slots this player's rooms take (PlacementService.CastleRooms)
local function roomsOf(player): number
	local n = 0
	for _, p in pairs(st and st.Plan.Parts or {}) do
		if p.Room and p.Owner == player.UserId then n += 1 end
	end
	return n
end

-- which bag entries a change takes and which it gives back -> { Out = { uid }, Back = { text } }, or nil, why
local function swap(player, list, uid)
	local out, back, used = {}, {}, {}
	for _, c in ipairs(list) do
		local was = c.Id and st.Plan.Parts[c.Id]
		local a, b = was and was.Room or nil, nil
		if c.To then
			b = c.To.Room or nil
			if was and c.To.Room == nil then b = a end
		end
		if a ~= b then
			if a then table.insert(back, a) end
			if b then table.insert(out, b) end
		end
	end
	if #out + #back == 0 then return nil end
	if not Rooms.On() then return nil, WHY_ROOM.Gone end
	local run = require(script.Parent.RunPlayerService):Get(player)
	local bag = run and run.Inventory or {}
	for i, text in ipairs(out) do
		local entry
		for _, e in ipairs(bag) do
			if not used[e.Uid] and Rooms.Kind(e.ItemId) and Rooms.Write(e) == text and (not entry or e.Uid == uid) then entry = e end
		end
		if not entry then return nil, WHY_ROOM.Gone end
		used[entry.Uid] = true
		out[i] = entry.Uid
	end
	if #out > #back then
		local _, most = require(script.Parent.LuckService):PlaceLimits(player)
		local _, n = PlacementService:CountKinds(player)
		if n + #out - #back > most then return nil, WHY_ROOM.Slots end
	end
	return { Out = out, Back = back }
end

local function carry(player, load)
	local bag = require(script.Parent.RunPlayerService)
	if #load.Out > 0 then bag:RemoveItems(player, load.Out) end
	for _, text in ipairs(load.Back) do bag:AddItem(player, Rooms.Entry(text)) end
	PlacementService:SyncLimits(player)
end

-- a new part's model. The same after a checkpoint and for a design put up again
local function raiseNew(id)
	local part = st.Now.Parts[id]
	local model, cells = newModel(part)
	local rec = { Id = id, Model = model, Cells = cells }
	recs[id] = rec
	placeAttributes(rec, st.Plan.Parts[id])
	model:SetAttribute("MaxHealth", State.Max(st, id))
	model:SetAttribute("Health", st.Health[id])
	model:SetAttribute("BuiltAt", workspace:GetServerTimeNow())
	if not C.Plain then CollectionService:AddTag(model, Data.Tag) end
	stand(rec)
	local cf, size = Body.Hitbox(part)
	if Grid.Shape(part.Shape).Body ~= "Arch" then PlacementService:MovePlayersOut(cf, size) end
end

local function dressed(rec, p) -- it looks like that now
	wear(rec.Model, p)
	if rec.Obj then rec.Obj.Item = Body.Item(p.Shape, p.Style) end
end

-- Changes the castle and its models: list, opts and what comes back as CastleState.Change's. Then, when the doorways are worked
-- out: a turret whose part went, or became another shape, hangs on in its place where there is one, else it drops (unhurt).
-- hung = the turrets that lost their place when this was undone or done the last time: back to where they hung, if they still
-- lie where they fell. Also returns the step for the history.
local function change(player, list, opts, hung)
	local plan = st.Plan
	local load, no = swap(player, list, opts.Uid)
	if no then return nil, no end
	local ev, why = State.Change(st, list, opts)
	if not ev then return nil, why end
	if load then carry(player, load) end
	local step = { Parts = {}, Ways = {}, Hung = {} }
	local drops = {}
	local function off(id)
		local rec, n = recs[id], #drops
		recs[id], hurt[rec] = nil, nil
		rec.Obj.Model:SetAttribute("Replaced", true)
		PlacementService:TakeOff(rec.Obj, false, drops)
		for i = n + 1, #drops do drops[i].Part, drops[i].Gentle = id, true end
	end
	for _, id in ipairs(ev.Taken) do
		off(id)
		table.insert(step.Parts, { Id = id, From = table.clone(plan.Parts[id]) })
	end
	for _, id in ipairs(ev.Moved) do
		local was, p = plan.Parts[id], st.Plan.Parts[id]
		table.insert(step.Parts, { Id = id, From = table.clone(was), To = table.clone(p) })
		if was.Shape ~= p.Shape then -- a wall turned by 45 degrees is another shape: a new model
			off(id)
			raiseNew(id)
		else
			local rec = recs[id]
			if was.Style ~= p.Style or was.Trim ~= p.Trim then dressed(rec, p) end
			if was.Room ~= p.Room then
				rec.Model:SetAttribute("Room", p.Room)
				rec.Model:SetAttribute("Theme", p.Theme)
				rec.Model:SetAttribute("RoomTop", nil)
			end
			if was.X ~= p.X or was.Z ~= p.Z or was.Level ~= p.Level or was.Turn ~= p.Turn then
				pose(rec, st.Now.Parts[id])
				placeAttributes(rec, p)
				for _, ch in pairs(table.clone(rec.Obj.Children)) do PlacementService:Remount(ch) end
				rec.Sig = nil
			end
		end
	end
	for _, id in ipairs(ev.Added) do
		raiseNew(id)
		table.insert(step.Parts, { Id = id, To = table.clone(st.Plan.Parts[id]) })
	end
	if #ev.Moved + #ev.Taken > 0 then PlacementService:SightChanged() end
	changed(true)
	if #drops > 0 or hung and #hung > 0 then
		task.defer(function()
			if not st then return end
			for _, d in ipairs(drops) do
				local on = recs[d.Part] and recs[d.Part].Obj
				local ch = on and PlacementService:Hang(d, on) or PlacementService:DropTurret(d)
				if ch and not on then table.insert(step.Hung, { Part = d.Part, Mount = d.Mount, Now = ch.Id }) end
			end
			for _, h in ipairs(hung or {}) do
				local on, ch = recs[h.Part] and recs[h.Part].Obj, PlacementService:Get(h.Now)
				if on and ch and not ch.Dead and not PlacementService:HangBack(ch, on, h.Mount) and inBox(on.CFrame, on.Size, ch) then
					PlacementService:PutOn(ch, topAt(ch.CFrame.Position))
				end
			end
		end)
	end
	return ev, step
end

-- the same, and the player can take it back
local function doIt(player, list, opts)
	local ev, step = change(player, list, opts)
	if not ev then return nil, step end
	if #step.Parts > 0 then
		History.Note(past(player), step)
		tellPast(player)
	end
	return ev, step
end

-- makes that part (a new one, or the copy of one) the special room this entry of the bag is
local function intoRoom(player, part, uid): boolean
	local run = require(script.Parent.RunPlayerService):Get(player)
	for _, e in ipairs(run and run.Inventory or {}) do
		if e.Uid == uid then
			local _, R = Rooms.Of(e.ItemId)
			if not R or R.Shape ~= part.Shape then return false end
			part.Room, part.Theme = Rooms.Write(e), R.Theme
			return true
		end
	end
	return false
end

-- what a client wants to build -> a part, or nil
local function newPart(player, want, n)
	if type(want) ~= "table" then return nil end
	local part = { Shape = want.Shape, X = want.X, Z = want.Z, Level = want.Level, Turn = want.Turn, Owner = player.UserId }
	part.Style, part.Roof, part.Trim = lookOf(player, want, part)
	part.Seed = st.Next + n - 1
	local S = Grid.Shape(part.Shape)
	if want.Uid ~= nil then
		if n > 1 or not intoRoom(player, part, want.Uid) then return nil end
	elseif S and (S.Body == "Round" or S.Body == "Hollow") then -- (a gate becomes a guard post: Util.CastleFurniture.ThemeFor)
		part.Theme = themeOf(part.Seed) or ""
	end
	return part
end

function CastleService:Row(player, wants)
	if not running() then return false, "No run in progress" end
	if type(wants) ~= "table" or #wants == 0 or #wants > C.Size.Max then return false, "Bad request" end
	castle()
	if st.Fight and not C.BuildInFight then return false, State.Why.Fight end
	local list = {}
	for i = 1, #wants do
		local part = newPart(player, wants[i], i)
		if not part then return false, "Bad request" end
		list[i] = { To = part }
	end
	local opts = options(player)
	opts.Some = true
	opts.Uid = wants[1].Uid
	local ev, why = doIt(player, list, opts)
	if not ev then return false, why end
	-- (quests: "Place structures"; taking down and building again doesn't count twice)
	local n = State.Used(st)
	if n > (st.Most or 0) then
		require(script.Parent.Stats).Add(player, "StructuresPlaced", math.min(n - (st.Most or 0), #ev.Added))
		st.Most = n
	end
	return true, "Built", ev.Added
end

function CastleService:Build(player, want)
	local ok, why, ids = self:Row(player, { type(want) == "table" and want or nil })
	return ok, why, ids and ids[1]
end

function CastleService:Group(player, wants)
	if not running() then return false, "No run in progress" end
	if type(wants) ~= "table" or #wants == 0 or #wants > C.Size.Max then return false, "Bad request" end
	local list, mine = {}, {}
	for i = 1, #wants do
		local to = wants[i]
		if type(to) ~= "table" then return false, "Bad request" end
		local p, why = mayChange(player, to.Id)
		if not p then return false, why end
		local shape = to.Shape or p.Shape
		if shape ~= p.Shape and Grid.Shape(p.Shape).Slant ~= shape then return false, "Bad request" end
		list[i] = { Id = to.Id, To = { Shape = shape, X = to.X, Z = to.Z, Level = to.Level, Turn = to.Turn } }
		mine[to.Id] = true
	end
	local opts = options(player)
	opts.Blocked = function(part) return blocked(part, mine) end
	local ev, why = doIt(player, list, opts)
	if not ev then return false, why end
	return true, "Moved"
end

function CastleService:Move(player, id, to)
	if type(to) ~= "table" then return false, "Bad request" end
	return self:Group(player, { { Id = id, Shape = to.Shape, X = to.X, Z = to.Z, Level = to.Level, Turn = to.Turn } })
end

function CastleService:Take(player, id)
	if not running() then return false, "No run in progress" end
	local p, why = mayChange(player, id)
	if not p then return false, why end
	if st.Fight then return false, State.Why.Fight end
	local list = { { Id = id } }
	for _, i in ipairs(Graph.With(st.Plan, id)) do
		if not mayChange(player, i) then return false, "Someone else's part stands on it" end
		table.insert(list, { Id = i })
	end
	local ev
	ev, why = doIt(player, list, options(player))
	if not ev then return false, why end
	return true, #list > 1 and ("Took down %d parts"):format(#list) or "Taken down"
end

-- looks only: list = what Util.CastleLook.Change gives. Nothing has to fit for it
local function roofsIn(list): boolean -- does a roof come or go? (then ways change too)
	for _, e in ipairs(list) do
		local p = st.Plan.Parts[e.Id]
		if p and e.Roof ~= p.Roof then return true end
	end
	return false
end
local function dressAll(list)
	local roofs = roofsIn(list)
	local parts = State.Wear(st, list)
	for _, c in ipairs(parts) do dressed(recs[c.Id], c.To) end
	if roofs then changed(true) end
	return parts
end

function CastleService:Look(player, id, want)
	if not running() then return false, "No run in progress" end
	local p, why = mayChange(player, id)
	if not p then return false, why end
	if type(want) ~= "table" then return false, "Bad request" end
	local change = Look.Read(want, foundBy(player))
	local list = Look.Change(st.Plan, id, want.Reach, change, function(i) return mayChange(player, i) ~= nil end, st.Fight)
	if #list == 0 then
		if st.Fight and change.Top then return false, State.Why.Fight end
		return true, "Changed"
	end
	History.Note(past(player), { Parts = dressAll(list), Ways = {}, Hung = {}, Look = true })
	tellPast(player)
	return true, "Changed"
end

function CastleService:Room(player, id, uid)
	if not running() then return false, "No run in progress" end
	local p, why = mayChange(player, id)
	if not p then return false, why end
	if st.Fight then return false, State.Why.Fight end
	local to = table.clone(p)
	if not intoRoom(player, to, uid) then return false, WHY_ROOM.Gone end
	if to.Room == p.Room then return true, "Changed" end
	to.Style = Rooms.Swapped(p, (Rooms.Read(to.Room)))
	local opts = options(player)
	opts.Blocked, opts.Uid = nil, uid
	local ev
	ev, why = doIt(player, { { Id = id, To = to } }, opts)
	if not ev then return false, why end
	return true, "Changed"
end

-- RECALL ALL (PlacementService:RecallAll): this player's special rooms, at most so many, the rarest first, go back into the bag and
-- plain ones stand in their place. One step to take back. -> how many, why none
function CastleService:RoomsBack(player, most: number): (number, string?)
	if not st or most < 1 then return 0 end
	if st.Fight then return 0, State.Why.Fight end
	local ids, worth, list = {}, {}, {}
	for id, p in pairs(st.Plan.Parts) do
		if p.Room and p.Owner == player.UserId then
			local item = Rooms.Read(p.Room)
			worth[id] = item and item.Chance or 0
			table.insert(ids, id)
		end
	end
	table.sort(ids, function(a, b) if worth[a] ~= worth[b] then return worth[a] > worth[b] end return a < b end)
	for i = 1, math.min(#ids, most) do
		local to = table.clone(st.Plan.Parts[ids[i]])
		to.Room, to.Theme = false, themeOf(to.Seed) or ""
		list[i] = { Id = ids[i], To = to }
	end
	if #list == 0 then return 0 end
	local opts = options(player)
	opts.Blocked = nil
	local ev, why = doIt(player, list, opts)
	return ev and #list or 0, not ev and why or nil
end

function CastleService:Undo(player, back)
	if not st or not running() then return false, State.Why.Gone end
	local h = past(player)
	local step, list = History.Peek(h, back)
	if not step then return false, back and "Nothing to take back" or "Nothing to do again" end
	if designs[player.UserId] and designs[player.UserId].Step == step then -- (it stops growing)
		designs[player.UserId] = nil
		player:SetAttribute("CastleComing", nil)
		player:SetAttribute("CastleDesign", nil)
	end
	local why
	local mine = {}
	for _, c in ipairs(list) do
		if st.Plan.Parts[c.Id] then
			if not mayChange(player, c.Id) then why = "Someone else built that" end
			mine[c.Id] = true
		elseif not c.To then
			History.Drop(h, back) -- (it isn't there any more: nothing to take back)
			tellPast(player)
			return false, State.Why.Gone
		end
	end
	for _, h2 in ipairs(step.Hung) do mine[h2.Now] = true end
	if not why and #list > 0 then
		local opts = options(player)
		opts.Blocked = function(part) return blocked(part, mine) end
		if step.Look then
			for _, c in ipairs(list) do c.To.Id = c.Id end
			local looks = {}
			for i, c in ipairs(list) do looks[i] = c.To end
			if st.Fight and roofsIn(looks) then why = State.Why.Fight else dressAll(looks) end
		else
			local ev, now = change(player, list, opts, step.Hung)
			if ev then step.Hung = now.Hung else why = now end
		end
	elseif not why and st.Fight then
		why = State.Why.Fight
	end
	if why then
		if why ~= State.Why.Fight then History.Refused(h, back) end
		tellPast(player)
		return false, why
	end
	for _, w in ipairs(step.Ways) do
		local to = back and w.From or w.To
		st.Shut[w.Key], st.Open[w.Key] = to[1], to[2]
		changed(true)
	end
	History.Done(h, back)
	tellPast(player)
	return true, back and "Taken back" or "Done again"
end

-- shut (or open again) one of the castle's ways by hand; a door to the outside where there is none is opened the same way
function CastleService:Way(player, key, shut)
	if not st or not running() then return false, State.Why.Gone end
	if st.Fight then return false, State.Why.Fight end
	local from = type(key) == "string" and { st.Shut[key], st.Open[key] }
	local ok, why = State.Way(st, ways, key, shut == true, function(id) return mayChange(player, id) ~= nil end)
	if not ok then return false, why end
	History.Note(past(player), { Parts = {}, Ways = { { Key = key, From = from, To = { st.Shut[key], st.Open[key] } } }, Hung = {} })
	tellPast(player)
	changed(true)
	return true, shut and "Walled up" or "Opened"
end

---------------------------------------------------------------- SAVED: DESIGNS, CHECKPOINTS

local function saved(player)
	local d = require(script.Parent.DataService):GetData(player)
	if d and type(d.CastleDesigns) ~= "table" then d.CastleDesigns = {} end
	return d and d.CastleDesigns
end

local function slotOf(slot)
	return type(slot) == "number" and slot == math.floor(slot) and slot >= 1 and slot <= C.Designs and tostring(slot) or nil
end

-- CastleComing = how many parts of a design are still to come, CastleDesign = which one: "slot:quarters turned"
local function coming(player, design)
	local n = design and #design.Plan.Parts or 0
	for _ in pairs(design and design.Ids or {}) do n -= 1 end
	player:SetAttribute("CastleComing", n > 0 and n or nil)
	player:SetAttribute("CastleDesign", n > 0 and design.Name or nil)
	return n
end

-- the whole castle, whoever built which part of it
function CastleService:SaveDesign(player, slot)
	local key, all = slotOf(slot), saved(player)
	if not key or not all then return false, "Bad request" end
	local plan = st and Plan.Pack(st)
	if not plan or #plan.Parts == 0 then return false, "There is nothing to save yet" end
	for _, p in ipairs(plan.Parts) do p.I = nil end
	local from = SideRules.SpotOf(RunState, 1) -- (where the monsters come from first in this run)
	plan.Front = from and View.Quarter(View.Heading(from.X, from.Z)) or nil
	all[key] = plan
	local up = designs[player.UserId]
	if up and string.match(up.Name or "", "^%d+") == key then -- (the one that was saved there before)
		designs[player.UserId] = nil
		coming(player, nil)
	end
	return true, ("Saved: %d parts"):format(#plan.Parts), Plan.Clean(plan)
end

function CastleService:Designs(player)
	local all, out = saved(player), {}
	if not all then return false, "Not loaded yet" end
	for i = 1, C.Designs do out[i] = Plan.Clean(all[tostring(i)]) or false end
	return true, out
end

local function putUp(player, plan, name, clear)
	local step
	if clear then -- what stands in its way comes down first; that is part of the same step
		local list, why = Plan.Room(plan, st.Plan, function(id) return mayChange(player, id) ~= nil end)
		if not list then return false, why end
		for i, id in ipairs(list) do list[i] = { Id = id } end
		if #list > 0 then
			local ev
			ev, step = doIt(player, list, options(player))
			if not ev then return false, step end
		end
	end
	local design = { Plan = plan, Ids = {}, Next = 1, Told = {}, Due = 0, Step = step, Name = name } -- (Step: the whole of it is one step to take back)
	local there = {} -- (parts of it that stand already)
	for id, p in pairs(st.Plan.Parts) do there[Plan.Place(p)] = id end
	for i in ipairs(plan.Parts) do design.Ids[i] = there[Plan.Place(Plan.Part(plan, i))] end
	designs[player.UserId] = design
	local n = coming(player, design)
	if n == 0 then designs[player.UserId] = nil end
	return true, n == 0 and "It stands already" or ("%d parts are going up"):format(n), n
end

-- slot 0: it stops. quarters: turned round the middle. clear: what stands in its way and isn't part of it comes down
function CastleService:PutUp(player, slot, quarters, clear)
	if slot == 0 then
		designs[player.UserId] = nil
		coming(player, nil)
		return true, "Stopped"
	end
	if not running() then return false, "No run in progress" end
	castle()
	if st.Fight then return false, State.Why.Fight end
	local key, all = slotOf(slot), saved(player)
	local plan = key and all and Plan.Clean(all[key])
	if not plan then return false, "Nothing is saved there" end
	local turned = type(quarters) == "number" and quarters == math.floor(quarters) and quarters % 4 or 0
	return putUp(player, Plan.Turned(plan, turned), key .. ":" .. turned, clear == true)
end

-- admin TOOLS "Castle" (RunManager DEBUG.Castle): one of Data.CastleParts.Samples, whatever the castle's size; "Clear"; "Report"
function CastleService:Sample(player, name)
	if not C.On then return false, "Castle.On is off (GameConfig)" end
	if not running() then return false, "No run in progress" end
	castle()
	if name == "Report" then
		local n = 0
		for _, rec in pairs(recs) do if rec.Obj then n += 1 end end
		local hunt = require(script.Parent.CastleHunt):Stats()
		print(("[Castle] %d of %d parts stand, size %d, toughness %d, %d ways; monsters: %d maps, %d fields, %d steps of work, %d jams")
			:format(n, #st.Order, st.Size, st.Tough, ways and #ways.List or 0, hunt.Maps, hunt.Fields, hunt.Work, hunt.Jams))
		return true
	end
	if st.Fight then return false, State.Why.Fight end
	if name == "Clear" then
		designs[player.UserId] = nil
		coming(player, nil)
		local list = {}
		for _, id in ipairs(st.Order) do table.insert(list, { Id = id }) end
		return #list == 0 or doIt(player, list, options(player)) ~= nil
	end
	local rows = Data.Samples[name]
	if not rows then return false end
	full = true
	resize()
	local plan = { Parts = {} }
	for i, r in ipairs(rows) do plan.Parts[i] = { S = r[1], X = r[2], Z = r[3], L = r[4] or 0, T = r[5] or 0, Y = r[6], R = r[7] } end
	plan.Open = rows.Open
	return putUp(player, Plan.Clean(plan))
end

-- the ways that were walled up or opened by hand, as soon as their parts stand (once: the player may change them again)
local function tellWays(plan, ids, told)
	local shut, open = Plan.Keys(plan, ids)
	for name, set in pairs({ Shut = shut, Open = open }) do
		for way in pairs(set) do
			if not told[way] then st[name][way], told[way] = true, true end
		end
	end
end

-- their turrets where a new part of their design stands now: up onto it (as soon as its doorways and ladders are known)
local function lift(player, id, design)
	task.defer(function()
		local on = recs[id] and recs[id].Obj
		if not on then return end
		for _, ch in pairs(table.clone(PlacementService:GetAll())) do
			if ch.Category == "Turret" and ch.Owner == player and not ch.Dead and ch.Host ~= on and inBox(on.CFrame, on.Size, ch) then
				-- (one that stands half beside it too: onto it)
				local l, half = on.CFrame:PointToObjectSpace(ch.CFrame.Position), on.Size / 2 - Vector3.new(0.1, 0, 0.1)
				local over = on.CFrame * Vector3.new(math.clamp(l.X, -half.X, half.X), l.Y, math.clamp(l.Z, -half.Z, half.Z))
				local new = PlacementService:PutOn(ch, topAt(over), over)
				for _, h in ipairs(design.Step and design.Step.Hung or {}) do -- (taken back it still hangs where it hung before)
					if h.Now == ch.Id and new then h.Now = new.Id end
				end
			end
		end
	end)
end

-- the next part of a design, one after the other so that one sees it grow
local function putNext(uid, design, now)
	local player = Players:GetPlayerByUserId(uid)
	if not player then designs[uid] = nil return end
	local state = version .. ":" .. st.Size
	if now < design.Due or design.Wait == state then return end
	design.Due = now + C.DesignEvery
	local parts = design.Plan.Parts
	local opts = options(player)
	opts.Blocked = function(part) return blocked(part, nil, player) end
	for _ = 1, #parts do
		local i = design.Next
		design.Next = i % #parts + 1
		if not design.Ids[i] then
			local part = Plan.Part(design.Plan, i)
			part.Owner = uid
			-- (a special room: with the like of it out of the bag, if there is one and a slot for it; else it goes up as a plain one)
			local text, load = part.Room, nil
			part.Room = nil
			if text and Rooms.On() then
				local run = require(script.Parent.RunPlayerService):Get(player)
				local e = Rooms.Find(run and run.Inventory or {}, text)
				if e and intoRoom(player, part, e.Uid) then load = swap(player, { { To = part } }, e.Uid) end
				if not load then part.Room = nil end
			end
			local found = foundBy(player)
			if not Style.May(found, part.Style) then part.Style = Style.Drawn(part.Style) end
			part.Trim = Trim.Allowed(found, part.Trim)
			local id, why = State.Add(st, part, opts)
			if id then
				if load then carry(player, load) end
				design.Ids[i] = id
				raiseNew(id)
				lift(player, id, design)
				local h = past(player)
				if design.Step then
					History.More(h, design.Step, id, st.Plan.Parts[id])
				else
					design.Step = { Parts = { { Id = id, To = table.clone(st.Plan.Parts[id]) } }, Ways = {}, Hung = {} }
					History.Note(h, design.Step)
					tellPast(player)
				end
				tellWays(design.Plan, design.Ids, design.Told)
				changed(true)
				if coming(player, design) == 0 then designs[uid] = nil end
				return
			elseif why == State.Why.Full or why == State.Why.Share then
				design.Next = i
				break
			end
		end
	end
	design.Wait = state -- (nothing more fits: again when the castle is bigger or something has changed)
end

function CastleService:Serialize()
	if not st or not next(st.Plan.Parts) and st.Best <= C.Tough.Start then return nil end
	local plan = Plan.Pack(st)
	plan.Best, plan.Rich, plan.BestFrom = st.Best, st.Rich, st.From
	return plan
end

-- into a fresh run, before its turrets (they look for their part by its Id)
function CastleService:Restore(player, from)
	if not C.On or type(from) ~= "table" then return end
	castle()
	if type(from.Best) == "number" and from.Best == from.Best and from.Best < math.huge and from.Best > st.Best then
		st.Best, st.From = from.Best, type(from.BestFrom) == "string" and from.BestFrom or nil
	end
	if type(from.Rich) == "number" then st.Rich = math.clamp(math.floor(from.Rich), 1, #Rarities.List) end
	st.Tough, st.ToughFrom = st.Best, st.From
	tellTough()
	local plan = Plan.Clean(from)
	if not plan then return end
	st.Size = C.Size.Max -- (the run's wave isn't set yet)
	local ids = {}
	for _ = 1, 3 do
		for i, p in ipairs(plan.Parts) do
			if not ids[i] then
				local part = Plan.Part(plan, i)
				part.Owner = player.UserId
				if part.Room and not Rooms.On() then
					-- (the special rooms are switched off: it is a plain one, and what it was is in the bag)
					require(script.Parent.RunPlayerService):AddItem(player, Rooms.Entry(part.Room))
					part.Room, p.M = nil, nil
				end
				ids[i] = State.Add(st, part, { Id = p.I })
				if ids[i] then raiseNew(ids[i]) end
			end
		end
	end
	tellWays(plan, ids, {})
	resize()
	changed(true)
end

-- A checkpoint from before there were castles (ProgressionService, instead of Restore): its rooms and walls go
-- (PlacementService:Restore), but the best structure in it, placed or in the bag, is how tough the castle starts.
function CastleService:FromOld(cp)
	if not C.On or type(cp) ~= "table" then return end
	castle()
	for _, list in ipairs({ cp.Placed or {}, cp.Inventory or {} }) do
		for _, e in ipairs(list) do
			local item = type(e) == "table" and ItemCatalog.Get(e.ItemId)
			if item and item.Category == "Structure" then count(item, e) end
		end
	end
end

---------------------------------------------------------------- THE RUN

function CastleService:Clear()
	st, ways, looks, redo = nil, nil, nil, false
	table.clear(designs)
	table.clear(pasts)
	full = false
	for _, pl in ipairs(Players:GetPlayers()) do
		for _, name in ipairs({ "CastleComing", "CastleDesign", "CastleUndo", "CastleRedo", "CastleUndoLook", "CastleRedoLook", "CastleHand" }) do pl:SetAttribute(name, nil) end
	end
	for _, rec in pairs(recs) do rec.Model:Destroy() end
	table.clear(recs)
	table.clear(hurt)
	table.clear(waiting)
	version += 1
	for _, name in ipairs({ "CastleUsed", "CastleSize", "CastleTough", "CastleToughFrom", "CastleNext", "CastleNextFrom", "CastleShut", "CastleOpen" }) do RunState:SetAttribute(name, nil) end
end

-- what a player has in their hand (Util.CastleHand), so that the others see it coming: on them as the attribute CastleHand
local hands = setmetatable({}, { __mode = "k" }) -- [player] = { since when, how many }
function CastleService:Hand(player, text)
	if not C.On or type(text) ~= "string" then return false end
	if text == "" or not running() then
		player:SetAttribute("CastleHand", nil)
		return text == ""
	end
	local now, h = os.clock(), hands[player]
	if not h or now - h[1] >= 1 then
		h = { now, 0 }
		hands[player] = h
	end
	h[2] += 1
	if h[2] > C.HandsASecond or not CastleHand.Read(text) then return false end
	player:SetAttribute("CastleHand", text)
	return true
end

local ACTIONS = {
	Build = function(player, d) return CastleService:Build(player, d) end,
	Row = function(player, d) return CastleService:Row(player, d.List) end,
	Group = function(player, d) return CastleService:Group(player, d.List) end,
	Undo = function(player) return CastleService:Undo(player, true) end,
	Redo = function(player) return CastleService:Undo(player, false) end,
	Move = function(player, d) return CastleService:Move(player, d.Id, d) end,
	Take = function(player, d) return CastleService:Take(player, d.Id) end,
	Look = function(player, d) return CastleService:Look(player, d.Id, d) end,
	Room = function(player, d) return CastleService:Room(player, d.Id, d.Uid) end,
	Way = function(player, d) return CastleService:Way(player, d.Key, d.Shut) end,
	Save = function(player, d) return CastleService:SaveDesign(player, d.Slot) end,
	Put = function(player, d) return CastleService:PutUp(player, d.Slot, d.Turn, d.Clear) end,
	Designs = function(player) return CastleService:Designs(player) end,
}

function CastleService:Init()
	if not C.On then return end
	RunState = ReplicatedStorage:WaitForChild("RunState")
	ruins = Instance.new("Folder")
	ruins.Name = "CastleRuins"
	ruins.Parent = workspace

	PlacementService.OnCleared = function() self:Clear() end
	PlacementService.CastleHost = function(id) return recs[id] and recs[id].Obj or nil end
	PlacementService.CastleRooms = roomsOf
	PlacementService.CastleRoomsBack = function(player, most) return self:RoomsBack(player, most) end
	-- a turret goes on a part or comes off: a pointed roof makes way for it, a doorway behind it is walled up
	local function turret(obj)
		if obj.Category ~= "Turret" or not obj.Host or not obj.Host.Castle or not st then return end
		-- one that is lost or drops in a fight changes nothing before the break
		if st.Fight and not PlacementService:Get(obj.Id) then redo = true else changed(true) end
	end
	PlacementService:OnAdded(turret)
	PlacementService:OnRemoved(turret)

	RunState:GetAttributeChangedSignal("WaveLive"):Connect(function()
		if not st then return end
		local live = RunState:GetAttribute("WaveLive") == true
		if live == st.Fight then return end
		st.Fight = live
		if not live and running() then raise() end
		for _, design in pairs(designs) do design.Wait = nil end -- (what was in the way may be gone)
	end)

	for _, name in ipairs({ "Wave", "WaveLive", "Mode", "GambleWave" }) do
		RunState:GetAttributeChangedSignal(name):Connect(resize)
	end
	-- (from the start of a run on: the build screen shows how big the castle may be before the first part stands)
	RunState:GetAttributeChangedSignal("State"):Connect(function() if running() then castle() end end)

	local remote = Instance.new("RemoteFunction")
	remote.Name = "CastleRequest"
	remote.Parent = ReplicatedStorage:WaitForChild("Remotes")
	local hand = Instance.new("RemoteEvent")
	hand.Name = "CastleHand"
	hand.Parent = remote.Parent
	hand.OnServerEvent:Connect(function(player, text) self:Hand(player, text) end)
	local RateLimit = require(script.Parent.RateLimit)
	remote.OnServerInvoke = function(player, action, d)
		local fn = type(action) == "string" and ACTIONS[action]
		if not fn or type(d) ~= "table" then return false, "Bad request" end
		if not RateLimit(player, "Castle", C.RequestGap) then return false, "Slow down" end
		local ok, a, b, c = pcall(fn, player, d)
		if not ok then warn("[CastleService] " .. tostring(a)) return false, "That didn't work" end
		return a, b, c
	end

	task.spawn(function()
		while true do
			task.wait(C.Tick)
			if next(hurt) or sightDue then tell() end
			if st and not st.Fight and next(designs) and running() then
				for uid, design in pairs(table.clone(designs)) do putNext(uid, design, os.clock()) end
			end
			for p in pairs(waiting) do
				if not p.Parent then
					waiting[p] = nil
				elseif not someoneIn(p) then
					p.CanCollide = true
					waiting[p] = nil
				end
			end
		end
	end)
end

return CastleService
