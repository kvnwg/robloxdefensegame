-- TurretShowController: what the new turrets (items with an Act) look like while they work, on this client
-- (docs/design-review/castle/TURRET-BUILD.md). The server decides and hits (Services.TurretActs); every kind of turret has a show
-- here, Controllers.TurretShows.<Id>, that draws it with a stage `s` (TurretFx.Stage).
--   * Moments: Remotes.TurretShow brings batches of { ShowId, name, args... }; the show's On[name](s, args...) plays it.
--   * States: attributes Act_<Name> on the placed model -> s.State.<Name> and the show's OnSet[Name](s, value).
--   * One loop: every show's Step(s, dt, now), the poses, everything in the air, and one BulkMoveTo for all of it.
--   * Held monsters (dancing, slipping, gone): TurretFx.Held. Coats on them (ice, tar, ...): TurretFx.Coats; what sets those off comes as the
--     message Combo of the turret that did it, for every turret alike: TurretFx.SetOffs.
--   * Many shows at once keep to one budget of parts moved in a frame: TurretFx.Director says who is posed when; TurretFx.Eye what can be seen.
--   * The turret you pilot (Controllers.PilotKit): its messages go to s.Pilot(name, args...) first; true = its pilot has shown that already.
--   * A turret that becomes another one (the Copycat): TurretFx.Copies builds that one here, and its show plays as well.
-- A turret with an Act and no show still turns, throws nothing and gives no error. Numbers: Data.TurretShow, TurretActRules.ShowByTier.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Cfg = require(RS.Shared.Data.TurretShow)
local ItemCatalog = require(RS.Shared.Util.ItemCatalog)
local Eye = require(script.Parent.TurretFx.Eye)
local Director = require(script.Parent.TurretFx.Director)
local Stage = require(script.Parent.TurretFx.Stage)
local Pools = require(script.Parent.TurretFx.Pools)
local Actors = require(script.Parent.TurretFx.Actors)
local Held = require(script.Parent.TurretFx.Held)
local Coats = require(script.Parent.TurretFx.Coats)
local SetOffs = require(script.Parent.TurretFx.SetOffs)
local Pets = require(script.Parent.TurretFx.Pets)
local Copies = require(script.Parent.TurretFx.Copies)
local Lens = require(script.Parent.TurretFx.Lens)
local Replay = require(script.Parent.TurretFx.Replay)
local Kit = require(script.Parent.MonsterFx.Kit)

local TurretShowController = {}

local byModel, byId = {}, {} -- placed model -> stage; ShowId -> stage
local conns = {}             -- placed model -> connections
local NONE = {}              -- the show of a turret that has none

local function showOf(id: string)
	local module = script.Parent.TurretShows:FindFirstChild(id)
	if not module then return NONE end
	local ok, show = pcall(require, module)
	if ok and type(show) == "table" then return show end
	warn("[TurretShow] " .. id .. ": " .. tostring(show))
	return NONE
end

-- One show's code can't stop the others: an error is written once per turret kind and handler.
local told = {}
local function run(what: string, s, fn, ...)
	local ok, err = pcall(fn, ...)
	if ok then return end
	local key = s.Item.Id .. " " .. what
	if not told[key] then
		told[key] = true
		warn("[TurretShow] " .. key .. ": " .. tostring(err))
	end
end

---------------------------------------------------------------- the turrets
local function untrack(model)
	local s = byModel[model]
	if not s then return end
	byModel[model] = nil
	if s.Id and byId[s.Id] == s then byId[s.Id] = nil end
	for _, c in ipairs(conns[model] or NONE) do c:Disconnect() end
	conns[model] = nil
	if s.Copies then run("Copies", s, Copies.Drop, s) end
	run("Cleanup", s, s.Clear, s)
end

-- (item, paint: only for a copy, which isn't quite the item in the catalog)
local track
track = function(model, item, paint)
	if byModel[model] or not model:IsA("Model") or not model:GetAttribute("Act") or not model.PrimaryPart then return end
	item = item or ItemCatalog.ById[model:GetAttribute("ItemId") or model.Name]
	if not item or not item.Act then return end
	local s = Stage.new(model, item, showOf(item.Id))
	s.Paint = paint
	byModel[model] = s
	if item.Act.Copies and not paint then Copies.Watch(s, track, untrack) end
	local function id()
		if s.Id and byId[s.Id] == s then byId[s.Id] = nil end
		s.Id = model:GetAttribute("ShowId")
		if s.Id then byId[s.Id] = s end
	end
	id()
	conns[model] = {
		model.AttributeChanged:Connect(function(name)
			if name == "ShowId" then id() else run(name, s, s.Changed, s, name) end
			if s.Copies then Copies.Changed(s, name) end
		end),
	}
	if s.Show.Setup then run("Setup", s, s.Show.Setup, s) end
end

---------------------------------------------------------------- messages
-- The one place that knows how the server packs them: at = server time it was sent, list = { { ShowId, name, args... }, ... }.
-- A turret this client hasn't got, or a name its show doesn't know, is skipped.
function TurretShowController.Read(at: number, list)
	for _, msg in ipairs(list) do
		local s = byId[msg[1]]
		if s and msg[2] == "Combo" then -- (what it set off together with others: the same for every turret)
			s.At = at
			run("Combo", s, SetOffs.Play, s, table.unpack(msg, 3))
			continue
		end
		local fn = s and s.Show.On and s.Show.On[msg[2]]
		if fn then
			s.At = at
			Director.Begin(s)
			local shown = false
			if s.Pilot then run(msg[2], s, function() shown = s.Pilot(table.unpack(msg, 2)) end) end
			if not shown then run(msg[2], s, fn, s, table.unpack(msg, 3)) end
		end
	end
end

-- the stage of a placed turret (nil: it can have none)
function TurretShowController.StageOf(model)
	track(model)
	return byModel[model]
end

---------------------------------------------------------------- the loop
local parts, cframes, hosts = {}, {}, {}

function TurretShowController.Step(dt: number)
	local now = workspace:GetServerTimeNow()
	table.clear(parts)
	table.clear(cframes)
	table.clear(hosts)
	for _, s in pairs(byModel) do if s.Copies then table.insert(hosts, s) end end
	for _, s in ipairs(hosts) do run("Copies", s, Copies.Step, s, now) end -- (it adds and takes away others)
	Eye.Frame()
	Director.Frame(byModel, dt, now)
	for model, s in pairs(byModel) do
		local at = s.Hitbox.Position -- (Show.Wide = how far from it its show has things that move: a second door, a dragon in the air)
		s.Low = Kit.Low()
		s.Acc += dt
		local go = Director.Turn(s, Kit.Near(at, Cfg.Near))
		run("Play", s, s.Time, s, now, not go)
		if not go then continue end
		local big = s.Big -- (its show's thing that is somewhere else, a moon or a whale: it goes on while that is in view)
		if Kit.Near(at, Cfg.Far) and (Kit.Seen(at, math.max(30 * s.Scale, s.Show.Wide or 0)) or big and big.R and Kit.Seen(big.At, big.R)) then
			if s.Show.Step then run("Step", s, s.Show.Step, s, s.Acc, now) end
			local n = #parts
			s:Pose(parts, cframes)
			s.Duty.Moved += #parts - n
			s.Shown = true
		elseif s.Shown then
			s.Shown = false
			s:Dark()
		end
		s.Acc = 0
	end
	Pools.Step(now, dt, parts, cframes)
	Actors.Step(parts, cframes)
	Pets.Step(parts, cframes)
	local n = #parts
	Replay.Step(now, byModel, parts, cframes)
	Director.Other(#parts - n + Coats.Count())
	Lens.Step(now)
	if #parts > 0 then
		workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function TurretShowController:Start()
	Held.Start()
	task.spawn(function()
		local folder = workspace:WaitForChild("Placed", math.huge)
		folder.ChildAdded:Connect(function(m) task.defer(track, m) end)
		folder.ChildRemoved:Connect(untrack)
		while true do -- (and every 2 s, for models whose attributes came late)
			for _, m in ipairs(folder:GetChildren()) do track(m) end
			task.wait(2)
		end
	end)
	task.spawn(function()
		RS:WaitForChild("Remotes"):WaitForChild("TurretShow", math.huge).OnClientEvent:Connect(TurretShowController.Read)
	end)
	RunService.RenderStepped:Connect(TurretShowController.Step)
end

return TurretShowController
