-- CastleHunt: where monsters go when there is a castle (castle step 1, part 8: docs/design-review/castle/BUILD.md part F; PROPOSAL
-- rule 6: "to your gate, if your walls close. No gate: the weakest wall. So you choose where the fight happens"). Only with
-- GameConfig.Castle.On; off: Init does nothing and EnemyService never hears of it. The maths is Util.CastleNav; this script
-- works its map and fields out bit by bit (Nav.Work steps a frame, in one coroutine) and hands every monster its way.
--
-- One map for the whole castle, worked out again when what stands changes; one field for each place monsters are after (a
-- player's spot in the open, the gates of the castle they are in) and size of monster, shared by all of them. A monster only
-- looks at the few spots around it, every Nav.Every seconds. Until the new map is ready they go by the old one.
--
-- EnemyService calls (EnemyService:SetCastle):
--   Look(state, ground, now)       with its look for targets: which way, or which part it breaks (state.Target)
--   Walk(state, ground, now)       -> the point it walks to in this frame, nil = as without a castle
--   Behind(state, target, tp)      -> true: a wall of the castle is between them, it can't be after that
--   Fly(state, ground, dt)         flyers rise over the castle (state.Over = studs)
--   Near(ground, radius)           -> false: no castle part is near enough to touch (pushOut skips them all)
-- Ground monsters: round and in where there is a way; else to the gate, no gate: the weakest wall in the way; one that has
-- started on a part stays on it until it is gone. Flyers fly over the castle and reach every roof; a player with a roof over
-- them is safe until that roof is gone. Ghosts pass through as ever, leapers leap, burrowers dig under the walls.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Data"):WaitForChild("GameConfig"))
local Util = Shared:WaitForChild("Util")
local Nav = require(Util:WaitForChild("CastleNav"))
local Grid = require(Util:WaitForChild("CastleGrid"))
local Graph = require(Util:WaitForChild("CastleGraph"))
local EnemyService = require(script.Parent:WaitForChild("EnemyService"))
local PlacementService = require(script.Parent:WaitForChild("PlacementService"))
local CastleService = require(script.Parent:WaitForChild("CastleService"))

local N = GameConfig.Castle.Nav
local REACH = GameConfig.Placement.EnemyAttackRange
local STEP, MOST = Nav.StepStuds, Nav.Reach - 1

local CastleHunt = {}

local RunState, TP -- set by Init (TP = PlacementService's target provider for monsters)
local world = nil -- { Map, Places = { [root] = place }, Fields = { [key] = { Field, Used } }, Ask = { [key] = { Goal, Need, At } }, Tops }
local ground = 0 -- goes up when something that isn't of the castle is put on the ground or goes
local seen, seenGround = -1, -1 -- what the world was made of
local looked = -math.huge -- when a monster last asked
local stats = { Maps = 0, Fields = 0, Work = 0 }

function CastleHunt:World() return world end
function CastleHunt:Stats() return stats end

---------------------------------------------------------------- WORKING IT OUT, A LITTLE EVERY FRAME

local budget = 0
local function pause(n)
	budget -= n
	stats.Work += n
	if budget <= 0 then coroutine.yield() end
end

-- turrets and today's structures on the ground: obstacles that aren't of the castle
local function others()
	local list = {}
	for _, b in ipairs(EnemyService:Solids() or {}) do
		if not b.Castle and math.abs(b.X) < N.Radius and math.abs(b.Z) < N.Radius then
			local right = b.CF.RightVector
			table.insert(list, { X = b.X, Z = b.Z, Yaw = math.atan2(-right.Z, right.X), HX = b.HX, HZ = b.HZ, Round = b.Round, Obj = b.Obj })
		end
	end
	return list
end

local function goalAt(map, root)
	local at = root.Position
	return Nav.Goal(map, at.X, at.Y, at.Z)
end

local function keyOf(goal, need) return goal.Key .. ":" .. need end

local function findField(w, goal, need)
	local key = keyOf(goal, need)
	if not w.Fields[key] then
		w.Fields[key] = { Field = Nav.Field(w.Map, goal, need, pause), Used = os.clock() }
		stats.Fields += 1
	end
	w.Ask[key] = nil
end

local function newWorld(old)
	seen, seenGround = CastleService:Version(), ground
	local st = CastleService:State()
	if not st then return nil end
	-- (what stands now: it may go on changing while this is worked out)
	local ix = Graph.Copy(st.Now)
	local left = {}
	for id in pairs(ix.Parts) do left[id] = st.Health[id] / st.Tough end
	ix.Weak = function(id) return left[id] or 1 end
	ix.Down = {}
	for id, p in pairs(st.Plan.Parts) do
		if not ix.Parts[id] and Grid.Shape(p.Shape).Gate then table.insert(ix.Down, p) end
	end
	local map = Nav.Map(ix, others(), pause)
	if not map.Any then return nil end
	stats.Maps += 1
	local w = { Seen = seen, Map = map, Places = {}, Fields = {}, Ask = {}, Tops = {} }
	for id, p in pairs(map.Parts) do
		local _, y = Grid.Centre(p)
		w.Tops[id] = y + Grid.LevelStuds / 2
	end
	-- the ways that are in use, before the monsters change over
	for root, place in pairs(old and old.Places or {}) do
		if root.Parent and os.clock() - place.Used < N.Forget then
			local goal = goalAt(map, root)
			for need in pairs(place.Last) do findField(w, goal, need) end
		end
	end
	return w
end

local function clean(w, now)
	for key, f in pairs(w.Fields) do
		if now - f.Used > N.Forget then w.Fields[key] = nil end
	end
	for root, place in pairs(w.Places) do
		if now - place.Used > N.Forget then w.Places[root] = nil end
	end
end

local function job()
	while true do
		local now = os.clock()
		local due = nil
		if world then
			for key, ask in pairs(world.Ask) do
				if now - ask.At > N.Every * 2 then world.Ask[key] = nil elseif not due or ask.At < due.At then due = ask end
			end
		end
		if now - looked > N.Forget and RunState:GetAttribute("WaveLive") ~= true then
			coroutine.yield()
		elseif seen ~= CastleService:Version() or seenGround ~= ground then
			world = newWorld(world)
		elseif due then
			findField(world, due.Goal, due.Need)
		else
			if world then clean(world, now) end
			coroutine.yield()
		end
	end
end

---------------------------------------------------------------- ONE MONSTER

local function placeOf(w, root, now)
	local place = w.Places[root]
	if not place then
		place = { Next = 0, Since = -math.huge, Last = {}, Used = now, Hit = -math.huge }
		w.Places[root] = place
	end
	place.Used = now
	if now >= place.Next then
		place.Next = now + N.PlaceEvery
		local goal = goalAt(w.Map, root)
		-- (one who runs about in the open doesn't get a new field with every step)
		if not place.Goal or goal.Key ~= place.Goal.Key and (not (goal.X and place.Goal.X) or now - place.Since >= N.FieldEvery) then
			place.Goal, place.Since = goal, now
		end
		local at = root.Position
		local a, b = math.floor(at.X / STEP), math.floor(at.Z / STEP)
		place.Roof = nil -- the part over their head
		if math.abs(a) < MOST and math.abs(b) < MOST then
			local n = Nav.Node(a, b)
			local over = w.Map.Over[n]
			if over and not w.Map.Soft[n] and at.Y < w.Tops[over] and Grid.Shape(w.Map.Parts[over].Shape).Body ~= "Stairs" then
				place.Roof = over
			end
		end
	end
	return place
end

local function fieldOf(w, place, goal, need, now)
	local key = keyOf(goal, need)
	local f = w.Fields[key]
	if f then
		f.Used = now
		place.Last[need] = f.Field
		return f.Field
	end
	local ask = w.Ask[key]
	if ask then ask.At = now else w.Ask[key] = { Goal = goal, Need = need, At = now } end
	return place.Last[need] -- (the way to where they were just now)
end

local function thing(w, id) -- the placed thing of an obstacle, and its middle
	if id > 0 then
		local rec = CastleService:Rec(id)
		local x, _, z = Grid.Centre(w.Map.Parts[id])
		return rec and rec.Obj, x, z
	end
	local o = w.Map.Others[-id]
	return not o.Obj.Dead and o.Obj or nil, o.X, o.Z
end

local function outside(x, z) return x * x + z * z > (N.Radius - 2 * STEP) ^ 2 end

function CastleHunt.Behind(s, t, tp): boolean
	local w = world
	if not w or s.Phase or (type(t) == "table" and t.Castle) then return false end
	if s.Data.Flying then
		local ch = typeof(t) == "Instance" and t.Character or type(t) == "table" and t.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		return root ~= nil and placeOf(w, root, os.clock()).Roof ~= nil
	end
	local g = s.Ground
	local at = tp.ClosestPoint(t, g)
	return at ~= nil and not Nav.Clear(w.Map, g.X, g.Z, at.X, at.Z)
end

local function flyerLook(w, s, g, now)
	local root = EnemyService:NearestPlayer(g)
	local place = root and placeOf(w, root, now)
	local rec = place and place.Roof and CastleService:Rec(place.Roof)
	local obj = rec and rec.Obj
	-- the roof over the player's head; it flies there by itself
	if obj and TP.Distance(obj, g) <= s.Radius + REACH then
		s.Target, s.TP = obj, TP
	elseif s.Target and s.Target.Castle then
		s.Target = nil
	end
end

function CastleHunt.Look(s, g, now)
	looked = now
	local w = world
	s.NavAim, s.NavRoot = nil, nil
	if not w or s.Phase or s.Burrowed then
		if s.Target and s.Target.Castle and not TP.Alive(s.Target, s) then s.Target = nil end
		return
	end
	local t = s.Target
	if t and CastleHunt.Behind(s, t, s.TP) then s.Target, t = nil, nil end
	if s.Data.Flying then return flyerLook(w, s, g, now) end
	if outside(g.X, g.Z) then return end
	local root = EnemyService:NearestPlayer(g)
	if not root then return end
	local place = placeOf(w, root, now)
	-- one that has started on a part stays on it until it is gone
	if t and t.Castle then
		local d = TP.Distance(t, g)
		if d <= s.Radius + REACH then place.Hit, s.JamFrom = now, nil end
		if d <= s.Radius + REACH + N.Keep then return end
		s.Target = nil
	end
	-- it wants to walk and can't: it hits the wall it stands at (not in the crowd before a gate, where others are at work, nor
	-- one that is where it wants to be)
	local at = root.Position
	local dx, dz = at.X - g.X, at.Z - g.Z
	local near = dx * dx + dz * dz
	if not s.JamFrom or (g - s.JamFrom).Magnitude > N.Jam or now - place.Hit < N.JamSeconds or near < N.There * N.There and place.Goal.X
		or s.Target and s.TP.Distance(s.Target, g) <= s.Radius + REACH + 1 then
		s.JamFrom, s.JamAt = g, now
	elseif now - s.JamAt > N.JamSeconds and s.CastleAt and not s.CastleAt.Dead and TP.Distance(s.CastleAt, g) <= s.Radius + REACH then
		s.Target, s.TP, s.JamFrom = s.CastleAt, TP, nil
		stats.Jams = (stats.Jams or 0) + 1
		return
	end
	local goal = place.Goal
	if goal.Then and Nav.Inside(w.Map, goal, g.X, g.Z) then goal = goal.Then end
	if goal.X and near < N.Direct * N.Direct and Nav.Clear(w.Map, g.X, g.Z, at.X, at.Z) then
		s.NavRoot = root
		return
	end
	local field = fieldOf(w, place, goal, Nav.Need(s.Radius), now)
	if not field then return end
	local x, z, id = Nav.Steer(field, g.X, g.Z)
	if not x then return end
	if id then
		local obj, cx, cz = thing(w, id)
		if not obj then
			x, z = cx, cz -- (it has just gone: through where it stood)
		elseif (x - g.X) ^ 2 + (z - g.Z) ^ 2 < 1 or TP.Distance(obj, g) <= s.Radius + REACH + N.Keep then
			s.Target, s.TP = obj, TP
			return
		end
	end
	s.NavAim = Vector3.new(x, g.Y, z)
end

function CastleHunt.Walk(s, g, _now)
	local root = s.NavRoot
	if root then return root.Parent and root.Position or nil end
	local aim = s.NavAim
	if not aim then return nil end
	local dx, dz = aim.X - g.X, aim.Z - g.Z
	if dx * dx + dz * dz < 0.36 then s.NextScan = 0 end -- (there: on at once)
	return aim
end

-- flyers rise over what stands under them and a little ahead
function CastleHunt.Fly(s, g, dt)
	local want = 0
	local w = world
	if w then
		for i = 0, 1 do
			local f = i == 1 and s.Facing
			local x = math.floor((g.X + (f and f.X * N.FlyAhead or 0)) / STEP)
			local z = math.floor((g.Z + (f and f.Z * N.FlyAhead or 0)) / STEP)
			if math.abs(x) < MOST and math.abs(z) < MOST then
				local over = w.Map.Over[Nav.Node(x, z)]
				if over then want = math.max(want, w.Tops[over]) end
			end
		end
	end
	local has = s.Over or 0
	if want ~= has then
		s.Over = want > has and math.min(want, has + N.FlyUp * dt) or math.max(want, has - N.FlyDown * dt)
	end
end

function CastleHunt.Near(g, radius: number): boolean
	local w = world
	if not w or w.Seen ~= CastleService:Version() then return true end
	local x, z = math.floor(g.X / STEP + 0.5), math.floor(g.Z / STEP + 0.5)
	if math.abs(x) >= MOST or math.abs(z) >= MOST then return false end
	-- (clear = whole steps to the nearest obstacle in the wider of the two directions, seen from the nearest corner; the
	-- hitbox of a slanted wall reaches past its steps by less than one)
	return (w.Map.Clear[Nav.Node(x, z)] - 1.5) * STEP <= radius
end

---------------------------------------------------------------- INIT

function CastleHunt:Init()
	if not GameConfig.Castle.On then return end
	RunState = ReplicatedStorage:WaitForChild("RunState")
	local function moved(obj)
		if not obj.Castle and obj.Blocker then ground += 1 end
	end
	PlacementService:OnAdded(moved)
	PlacementService:OnRemoved(moved)
	TP = EnemyService:SetCastle(CastleHunt)
	local co = coroutine.create(job)
	RunService.Heartbeat:Connect(function()
		budget = N.Work
		local ok, why = coroutine.resume(co)
		if not ok then -- (never leave the monsters without: start afresh)
			warn("[CastleHunt] " .. tostring(why))
			world, co = nil, coroutine.create(job)
		end
	end)
end

return CastleHunt
