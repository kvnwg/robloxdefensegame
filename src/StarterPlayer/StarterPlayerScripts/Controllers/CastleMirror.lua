-- CastleMirror: the castle of this run as this client sees it, read from the models Services.CastleService puts up (helper for
-- the build screen, no Start; castle step 2, docs/design-review/castle/BUILD.md part G). What this player has just asked for
-- counts as done until the server answers, so the next part clicks onto the one still on its way.
--
--   Listen()                      starts reading (safe to call often)
--   State() -> st                 Plan, Now (CastleGraph indexes; a part also has Builder), Next, Size, Fight, Shut, Open: what
--                                 Util.CastlePreview and CastleState.Try need. The same table until something changes
--   Version() -> number           goes up whenever State() would be another one
--   Ways(pause?) -> ways or nil   CastleWays.Of the castle as it is; with pause (see CastleWays) call it in a coroutine
--   HasWays() -> are they there without working?
--   Model(id) -> its model or nil          Broken(id) -> does it lie in ruins?
--   Find(part) -> the model that stands exactly there, or nil
--   Blocked(with) -> function(part) -> why or nil      what else stands there (as the server asks): turrets, the roll station
--                                 with = { [part id] = true } parts whose turrets come along; lift = true: one's own turrets
--                                 are in nobody's way (a design takes them up with it)
--   Expect(list) -> token         { { Id?, To } } as CastleState.Change takes it: asked for, not there yet
--   Settle(token, ok)             the server answered
--   Mine(id) -> may this player change it?       Options(with) -> opts for CastleState.Try
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local Shared = RS:WaitForChild("Shared")
local B = require(Shared:WaitForChild("Data"):WaitForChild("CastleParts")).Build
local WORK = require(Shared.Data:WaitForChild("CastleBuild")).Work
local Util = Shared:WaitForChild("Util")
local Graph = require(Util:WaitForChild("CastleGraph"))
local State = require(Util:WaitForChild("CastleState"))
local CastleWays = require(Util:WaitForChild("CastleWays"))
local Body = require(Util:WaitForChild("CastleBody"))
local ItemCatalog = require(Util:WaitForChild("ItemCatalog"))

local player = Players.LocalPlayer
local CastleMirror = {}

local st, ways = nil, nil
local version, dirty = 0, true
local models, broken = {}, {}
local expects = {} -- { List, Until }
local fresh = 1000000 -- ids for parts the server hasn't numbered yet
local listening = false

local function touch()
	if not dirty then
		dirty = true
		version += 1
	end
end

local WATCH = { PartX = true, PartZ = true, PartLevel = true, PartTurn = true, PartNow = true, Shape = true, Style = true, Look = true, Roof = true, Room = true }
local watched = setmetatable({}, { __mode = "k" })
local function watch(m)
	if m:GetAttribute("CastleId") == nil then return end
	touch()
	if watched[m] then return end
	watched[m] = true
	m.AttributeChanged:Connect(function(name) if WATCH[name] then touch() end end)
end

function CastleMirror.Listen()
	if listening then return end
	listening = true
	for _, name in ipairs({ "Placed", "CastleRuins" }) do
		task.spawn(function()
			local f = workspace:WaitForChild(name, 60)
			if not f then return end
			for _, m in ipairs(f:GetChildren()) do watch(m) end
			f.ChildAdded:Connect(watch)
			f.ChildRemoved:Connect(function(m) if m:GetAttribute("CastleId") ~= nil then touch() end end)
			touch()
		end)
	end
	local rs = RS:WaitForChild("RunState")
	for _, name in ipairs({ "CastleShut", "CastleOpen", "CastleSize", "WaveLive" }) do
		rs:GetAttributeChangedSignal(name):Connect(touch)
	end
end

local function keys(text)
	local set = {}
	for k in string.gmatch(text or "", "[^;]+") do set[k] = true end
	return set
end

local function same(m, p)
	return m:GetAttribute("Shape") == p.Shape and m:GetAttribute("PartX") == p.X and m:GetAttribute("PartZ") == p.Z
		and m:GetAttribute("PartLevel") == p.Level and m:GetAttribute("PartTurn") == p.Turn
end

-- the look it was given (Style is what it is drawn in: some looks aren't drawn yet)
local function worn(m) return m:GetAttribute("Look") or m:GetAttribute("Style") end

-- has what was asked for come?
local function come(e)
	if e.To == nil then return models[e.Id] == nil end
	local m = e.Id and models[e.Id]
	if m then -- (what stands: also in what it was asked to become. A new one may come in another look than asked for)
		local to = e.To
		return same(m, to) and (to.Style == nil or worn(m) == to.Style) and (to.Roof == nil or m:GetAttribute("Roof") == to.Roof)
			and (to.Trim == nil or (m:GetAttribute("Trim") or "") == to.Trim) and (to.Room == nil or m:GetAttribute("Room") == to.Room)
	end
	for _, m in pairs(models) do if same(m, e.To) then return true end end
	return false
end

local function put(plan, now, p)
	if plan.Parts[p.Id] then Graph.Take(plan, plan.Parts[p.Id]) end
	if now.Parts[p.Id] then Graph.Take(now, now.Parts[p.Id]) end
	Graph.Put(plan, p)
	Graph.Put(now, p)
end

local function read()
	dirty = false
	models, broken = {}, {}
	local plan, now, top = Graph.Index({}), Graph.Index({}), 0
	for _, name in ipairs({ "Placed", "CastleRuins" }) do
		local f = workspace:FindFirstChild(name)
		for _, m in ipairs(f and f:GetChildren() or {}) do
			local id = m:GetAttribute("CastleId")
			if id and m:GetAttribute("PartX") and B.Shapes[m:GetAttribute("Shape")] then
				local owner = m:GetAttribute("Builder")
				local p = {
					Id = id, Shape = m:GetAttribute("Shape"), X = m:GetAttribute("PartX"), Z = m:GetAttribute("PartZ"), Level = m:GetAttribute("PartLevel"),
					Turn = m:GetAttribute("PartTurn"), Style = worn(m), Roof = m:GetAttribute("Roof"), Trim = m:GetAttribute("Trim"), Room = m:GetAttribute("Room"), Owner = owner, Builder = owner,
				}
				models[id] = m
				top = math.max(top, id)
				Graph.Put(plan, p)
				if name == "Placed" then
					local q = table.clone(p)
					q.Level = m:GetAttribute("PartNow") or p.Level
					Graph.Put(now, q)
				else
					broken[id] = true
				end
			end
		end
	end
	for i = #expects, 1, -1 do
		local e = expects[i]
		if os.clock() > e.Until then table.remove(expects, i) end
	end
	for _, e in ipairs(expects) do
		for _, c in ipairs(e.List) do
			c.Come = c.Come or come(c) -- (once: it may be taken away again right after)
			if not c.Come then
				if c.To then
					local p = table.clone(c.To)
					p.Id = c.Id or c.Fresh
					local was = c.Id and plan.Parts[c.Id]
					if p.Trim == nil and was then p.Trim = was.Trim elseif p.Trim == "" then p.Trim = nil end -- ("": none)
					if was then p.Style, p.Roof, p.Room, p.Owner = p.Style or was.Style, p.Roof or was.Roof, p.Room or was.Room, p.Owner or was.Owner end
					p.Owner = p.Owner or player.UserId
					p.Builder = p.Owner
					put(plan, now, p)
				elseif plan.Parts[c.Id] then
					Graph.Take(plan, plan.Parts[c.Id])
					if now.Parts[c.Id] then Graph.Take(now, now.Parts[c.Id]) end
				end
			end
		end
	end
	local rs = RS:FindFirstChild("RunState")
	local function at(name) return rs and rs:GetAttribute(name) end
	st = {
		Plan = plan, Now = now, Next = fresh + 100000, Size = at("CastleSize") or 0, Fight = at("WaveLive") == true,
		Shut = keys(at("CastleShut")), Open = keys(at("CastleOpen")),
	}
	ways = nil
end

function CastleMirror.State()
	if #expects > 0 and os.clock() > expects[1].Until then touch() end
	if dirty then read() end
	return st
end

function CastleMirror.Version() return version end

function CastleMirror.HasWays() return not dirty and ways ~= nil end
function CastleMirror.Ways(pause)
	local s = CastleMirror.State()
	if ways then return ways end
	local got = CastleWays.Of(s.Plan, { Shut = s.Shut, Open = s.Open, Pause = pause })
	if s == st then ways = got end -- (changed meanwhile: another one asks again)
	return s == st and got or nil
end

function CastleMirror.Model(id) return models[id] end
function CastleMirror.Broken(id) return broken[id] == true end
function CastleMirror.Find(part)
	for _, m in pairs(models) do if m.Parent and same(m, part) then return m end end
	return nil
end

local params
function CastleMirror.Blocked(with, lift)
	return function(part)
		local cf, size = Body.Hitbox(part)
		params = params or OverlapParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		local placed, map = workspace:FindFirstChild("Placed"), workspace:FindFirstChild("Map")
		local list = {}
		for _, f in ipairs({ placed or false, map and map:FindFirstChild("CoopShop") or false, map and map:FindFirstChild("Gates") or false }) do
			if f then table.insert(list, f) end
		end
		params.FilterDescendantsInstances = list
		for _, p in ipairs(workspace:GetPartBoundsInBox(cf, size - Vector3.new(0.3, 0.3, 0.3), params)) do
			local m = p:FindFirstAncestorOfClass("Model")
			if m and m.Parent == placed then
				if m.PrimaryPart == p and not Body.Of(m) then
					local host = tonumber(string.match(m:GetAttribute("ManHost") or "", "^Castle(%d+)$"))
					local item = lift and m:GetAttribute("Owner") == player.UserId and ItemCatalog.Get(m:GetAttribute("ItemId") or "")
					local up = item and item.Category == "Turret"
					if not (up or host and with and with[host]) then return Body.InTheWay(m) end
				end
			else
				return "Something is in the way"
			end
		end
		return nil
	end
end

function CastleMirror.Mine(id)
	local p = st and st.Plan.Parts[id]
	return p ~= nil and (p.Builder == player.UserId or p.Builder == nil or Players:GetPlayerByUserId(p.Builder) == nil)
end

function CastleMirror.Options(with)
	local s = CastleMirror.State()
	return { Blocked = CastleMirror.Blocked(with), Owner = player.UserId, Share = math.ceil(s.Size / math.max(#Players:GetPlayers(), 1)) }
end

function CastleMirror.Expect(list)
	local e = { List = {}, Until = os.clock() + WORK.Wait }
	for _, c in ipairs(list) do
		fresh += 1
		table.insert(e.List, { Id = c.Id, To = c.To, Fresh = fresh })
	end
	table.insert(expects, e)
	touch()
	return e
end

function CastleMirror.Settle(e, ok)
	if ok then
		e.Until = math.min(e.Until, os.clock() + 2)
	else
		local i = table.find(expects, e)
		if i then table.remove(expects, i) end
		touch()
	end
end

return CastleMirror
