-- AdminController (D32, user request 2026-12-17): the ADMIN button and the admin panel. "for the sake of testing,
-- give me a button to press for admina ccess that lets me have finitite gold, use any turret i want/only use turrets i
-- roll at a certain upgrade level, play whatever level i desire, etc. also let me set my gold to whatever amount fo
-- gold i wouldve earned by that level. like if im on wave 82, i should be able to set my gold to the amount i wouldve
-- earned at that level"
-- The button shows only while the server-set player attribute IsAdmin is true (Services.AdminAuth: everyone in a Studio
-- playtest; live, the game's owner and Data.Admin.UserIds). It sits just under the left tile rail and follows it.
-- Every action goes to Remotes.AdminRequest (Services.AdminService checks who asks); its answer refreshes the panel.
--   COINS     Infinite Coins, set / add Coins, the Coins a run pays by wave N (Util.CoinsByWave, your Coin multipliers)
--   ITEMS     every turret and structure (search, kind, tier) into your bag during a run, with a mutation and a trait
--   PROGRESS  upgrade tree levels, any die, rebirths, every world, a new player's progress, restore your own
--   PLAY      a solo run in any world at any wave, jump the wave, back to the lobby, god mode, heal
--   MONSTERS  sliders for monster health and damage (x0.1 .. x20), live for the whole server, never saved
--   TOOLS     the Studio debug buttons (Data.Admin.Tools), touching only you
-- Look and tuning: Data.Admin (UIKit tokens, PanelKit header and tabs).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = Shared:WaitForChild("Data")
local Util = Shared:WaitForChild("Util")
local Admin = require(Data:WaitForChild("Admin"))
local Worlds = require(Data:WaitForChild("Worlds"))
local Dice = require(Data:WaitForChild("Dice"))
local UpgradeTree = require(Data:WaitForChild("UpgradeTree"))
local Mutations = require(Data:WaitForChild("Mutations"))
local Traits = require(Data:WaitForChild("Traits"))
local Rarities = require(Data:WaitForChild("Rarities"))
local GameConfig = require(Data:WaitForChild("GameConfig"))
local Lobby = require(Data:WaitForChild("Lobby"))
local UIData = require(Data:WaitForChild("UI"))
local Audio = require(Data:WaitForChild("Audio"))
local ItemCatalog = require(Util:WaitForChild("ItemCatalog"))
local CoinsByWave = require(Util:WaitForChild("CoinsByWave"))
local NumberFormat = require(Util:WaitForChild("NumberFormat"))
local UIKit = require(script.Parent.UIKit)
local PanelKit = require(script.Parent.PanelKit)
local ProfileController = require(script.Parent.ProfileController)

local player = Players.LocalPlayer
local runState = ReplicatedStorage:WaitForChild("RunState")

local AdminController = {}

local T = UIKit.T
local C = T.Color
local RW = UIData.Theme.Row
local WIN = UIData.Theme.Window
local H = T.Touch -- every control is a whole touch target
local GAP = T.Space.S
local SLACK = 12 -- spare px in a row that fills the line: a button grows 3% on hover (8% when a gamepad selects it), and a
                 -- row filled to the pixel then wraps its last button onto a new row
local WAVES = GameConfig.Run.WavesToClear
local CLEARED = WAVES + 1 -- "the world cleared" in the wave pickers
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local AUTO_Y = Enum.AutomaticSize.Y

local state = {} -- the server's last answer (AdminService snapshot)
local remote
local gui, win, status, pill, rail
local pillHit -- a clear touch area round the pill, so it is a whole touch target on phones (the pill shrinks to 24 px)
local pages, tabButtons = {}, {}
local current = Admin.Tabs[1].Id
local flashUntil = 0
local show, update -- forward

local function short(n) return NumberFormat.Short(tonumber(n) or 0) end
local START_DIE = (Dice.ById[Dice.Start] or {}).Name or tostring(Dice.Start) -- new players' die (Wooden since 2027-01-01)
local function profile() return ProfileController.Get() or {} end

local function inRun()
	local st = runState:GetAttribute("State")
	return runState:GetAttribute("Mode") == "Run" and (st == "Intermission" or st == "Wave")
end
local function runWorld()
	return Worlds.List[tonumber(runState:GetAttribute("WorldOrder")) or 1] or Worlds.List[1]
end
local function runWave()
	return math.max(1, math.floor(tonumber(runState:GetAttribute("Wave")) or 1))
end
-- the wave you are on: in a wave its number; in the break before a wave the one about to start (RunState Wave is still
-- the wave just played then, so on START WAVE 82 the Coins by wave picker said 81 and left out wave 81's pay)
local function upcomingWave()
	local w = math.floor(tonumber(runState:GetAttribute("Wave")) or 0)
	if runState:GetAttribute("State") == "Intermission" then w += 1 end
	return math.clamp(w, 1, GameConfig.Run.WavesToClear)
end
local function homeWorld() -- the run's world, or in the lobby the furthest one you have unlocked
	if inRun() then return runWorld() end
	return Worlds.List[math.clamp(tonumber(profile().HighestUnlockedWorld) or 1, 1, #Worlds.List)]
end
local function waveText(w)
	return w >= CLEARED and "Cleared" or tostring(w)
end
local function hexOf(c)
	return string.format("#%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end

---------------------------------------------------------------- building blocks
-- A card: a dark row (Theme.Row) that grows with what is in it. Returns its content frame (a vertical list).
local function card(parent, order, title, desc)
	local r = UIKit.new("Frame", {
		Name = "Card", BackgroundColor3 = RW.Color, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y,
		LayoutOrder = order, ZIndex = 2,
	}, parent)
	UIKit.corner(r, RW.Radius)
	UIKit.new("UIStroke", { Thickness = 2, Color = RW.Outline, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, r)
	UIKit.checker(r, { Cell = 10, Color = Color3.new(1, 1, 1), Transparency = RW.Checker, Radius = RW.Radius, ZIndex = 2 })
	local content = UIKit.new("Frame", {
		Name = "Content", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y, ZIndex = 3,
	}, r)
	UIKit.new("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14), PaddingTop = UDim.new(0, 10),
		PaddingBottom = UDim.new(0, 14) }, content)
	UIKit.new("UIListLayout", { Padding = UDim.new(0, GAP), SortOrder = Enum.SortOrder.LayoutOrder }, content)
	local titleL, descL
	if title then
		titleL = UIKit.label(content, { Name = "Title", Text = title, Size = UDim2.new(1, 0, 0, 24), TextXAlignment = LEFT,
			Max = 20, LayoutOrder = 1, ZIndex = 3 })
	end
	if desc then
		descL = UIKit.label(content, { Name = "Desc", Text = desc, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y,
			TextScaled = false, TextSize = 14, TextWrapped = true, TextXAlignment = LEFT, TextColor3 = C.TextDim,
			Body = true, NoStroke = true, LayoutOrder = 2, ZIndex = 3 })
	end
	return content, titleL, descL
end

-- A line of controls that wraps onto a new line when the window is narrow.
local function line(parent, order)
	local f = UIKit.new("Frame", {
		Name = "Line", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y, LayoutOrder = order or 3,
		ZIndex = 3,
	}, parent)
	UIKit.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, Wraps = true, Padding = UDim.new(0, GAP),
		SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center,
	}, f)
	return f
end

local function button(parent, text, color, width, order, onClick, max)
	local b = UIKit.button(parent, {
		Name = "Btn", Text = text, BackgroundColor3 = color or UIKit.Grey,
		Size = typeof(width) == "UDim2" and width or UDim2.fromOffset(width or 120, H),
		Max = max or 17, LayoutOrder = order or 0, ZIndex = 4,
	})
	if onClick then b.Activated:Connect(onClick) end
	return b
end

local function text(parent, str, order, width, color)
	return UIKit.label(parent, {
		Name = "Text", Text = str or "", Size = typeof(width) == "UDim2" and width or UDim2.fromOffset(width or 200, H),
		TextXAlignment = LEFT, TextColor3 = color or C.TextDim, Max = 16, Body = true, NoStroke = true,
		LayoutOrder = order or 0, ZIndex = 4,
	})
end

-- A text box in the well style; returns the TextBox.
local function input(parent, order, size, placeholder)
	local f = UIKit.new("Frame", { Name = "Input", BackgroundColor3 = C.Well, BorderSizePixel = 0, Size = size,
		LayoutOrder = order or 0, ZIndex = 4 }, parent)
	UIKit.corner(f, T.Radius.M)
	local st = UIKit.stroke(f, 2.5, C.Ink)
	local box = UIKit.new("TextBox", {
		Name = "Box", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 1, 0),
		FontFace = UIKit.Fonts.Bold, TextSize = 18, TextColor3 = C.Text, PlaceholderText = placeholder or "",
		PlaceholderColor3 = C.TextFaint, Text = "", ClearTextOnFocus = false, TextXAlignment = LEFT, ZIndex = 5,
	}, f)
	box.Focused:Connect(function() st.Color = Admin.Color end)
	box.FocusLost:Connect(function() st.Color = C.Ink end)
	return box, f
end

-- [<] value [>]: steps through `values`; get() -> index, set(index).
local function cycler(parent, order, width, values, get, set, textOf)
	local f = UIKit.new("Frame", { Name = "Cycler", BackgroundColor3 = C.Well, BorderSizePixel = 0,
		Size = UDim2.fromOffset(width, H), LayoutOrder = order or 0, ZIndex = 4 }, parent)
	UIKit.corner(f, T.Radius.M)
	UIKit.stroke(f, 2.5, C.Ink)
	local aw = H - 8
	local prev = UIKit.button(f, { Name = "Prev", Text = "<", BackgroundColor3 = UIKit.Grey, Position = UDim2.fromOffset(4, 4),
		Size = UDim2.fromOffset(aw, aw), Max = 18, ZIndex = 5 })
	local nxt = UIKit.button(f, { Name = "Next", Text = ">", BackgroundColor3 = UIKit.Grey, AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(aw, aw), Max = 18, ZIndex = 5 })
	local label = UIKit.label(f, { Name = "Value", Position = UDim2.fromOffset(aw + 8, 4), Size = UDim2.new(1, -(aw + 8) * 2, 1, -8),
		Max = 16, ZIndex = 5 })
	local function refresh() label.Text = textOf(values[get()]) end
	prev.Activated:Connect(function() set((get() - 2) % #values + 1) refresh() end)
	nxt.Activated:Connect(function() set(get() % #values + 1) refresh() end)
	refresh()
	return refresh, label
end

-- [-10][-1] box [+1][+10] for a wave number (1 .. CLEARED when allowClear, else 1 .. WAVES).
local function waveStepper(parent, order, get, set, allowClear)
	local top = allowClear and CLEARED or WAVES
	local box
	local function put(v) set(math.clamp(math.floor(v), 1, top)) end
	button(parent, "-10", UIKit.Grey, 56, order, function() put(get() - 10) end)
	button(parent, "-1", UIKit.Grey, 52, order + 1, function() put(get() - 1) end)
	box = input(parent, order + 2, UDim2.fromOffset(96, H), "Wave")
	box.TextXAlignment = Enum.TextXAlignment.Center
	box.FocusLost:Connect(function()
		local v = string.lower(box.Text) == "cleared" and CLEARED or NumberFormat.Parse(box.Text)
		if v then put(v) else box.Text = waveText(get()) end
	end)
	button(parent, "+1", UIKit.Grey, 52, order + 3, function() put(get() + 1) end)
	button(parent, "+10", UIKit.Grey, 56, order + 4, function() put(get() + 10) end)
	return function()
		if not box:IsFocused() then box.Text = waveText(get()) end
	end
end

local function chips(parent, values, onPick, labelOf, color)
	for i, v in ipairs(values) do
		button(parent, labelOf and labelOf(v) or tostring(v), color or UIKit.Grey, 60, i, function() onPick(v) end, 15)
	end
end

-- A button that asks once more before it acts ("Tap again to confirm" for 4 s).
local function confirmButton(parent, label, color, width, order, act)
	local armedAt = 0
	local b
	b = button(parent, label, color, width, order, function()
		if os.clock() - armedAt < 4 then
			armedAt = 0
			b.Text, b.BackgroundColor3 = label, color
			act()
		else
			armedAt = os.clock()
			b.Text, b.BackgroundColor3 = "TAP AGAIN", C.Gold
			task.delay(4, function()
				if armedAt ~= 0 and os.clock() - armedAt >= 3.9 then
					armedAt = 0
					b.Text, b.BackgroundColor3 = label, color
				end
			end)
		end
	end)
	return b
end

local function setToggle(b, on)
	b.Text = on and "ON" or "OFF"
	b.BackgroundColor3 = on and C.Green or UIKit.Grey
end

---------------------------------------------------------------- talking to the server
local STATUS = {}

local function restoreStatus()
	if not status or os.clock() < flashUntil then return end
	status.TextColor3 = C.TextDim
	local f = STATUS[current]
	status.Text = f and f() or ""
end

local function flash(msg, ok)
	if not status then return end
	flashUntil = os.clock() + 2.2
	PanelKit.flash(status, msg, ok, function()
		flashUntil = 0
		restoreStatus()
	end)
end

local function send(action, arg)
	if not remote then flash("The admin tools aren't ready yet", false) return end
	task.spawn(function()
		local okCall, res = pcall(remote.InvokeServer, remote, action, arg)
		if not okCall or type(res) ~= "table" then
			flash("The server didn't answer", false)
			return
		end
		if type(res.State) == "table" then state = res.State end
		if type(res.Msg) == "string" and res.Msg ~= "" then flash(res.Msg, res.Ok == true) end
		update()
	end)
end

---------------------------------------------------------------- COINS
STATUS.Coins = function()
	local coins = tonumber(player:GetAttribute("Coins")) or 0
	local s = "Coins " .. short(coins)
	if player:GetAttribute("AdminInfiniteCoins") == true then s ..= "  (real " .. short(state.RealCoins) .. ")" end
	return s .. "  \u{2022}  Coin multiplier x" .. short(state.CoinMult or 1)
end

local function buildCoins(page)
	-- Infinite Coins
	local c1 = card(page, 1, "Infinite Coins", "Buying dice, upgrades and anything else never lowers your Coins. Your "
		.. "real balance stays saved underneath and shows again when you switch it off.")
	local l1 = line(c1)
	local infBtn = button(l1, "OFF", UIKit.Grey, 120, 1, function()
		send("Infinite", player:GetAttribute("AdminInfiniteCoins") ~= true)
	end)
	local realL = text(l1, "", 2, 360)

	-- Set / add
	local c2 = card(page, 2, "Set Coins", "Type an amount: 2500, 1.5M, 3e12, 2.5Qa.")
	local l2 = line(c2)
	local box = input(l2, 1, UDim2.new(1, -(116 * 2 + GAP * 2 + SLACK), 0, H), "Amount")
	local function amount()
		local n = NumberFormat.Parse(box.Text)
		if not n or n < 0 then flash("Type an amount first", false) return nil end
		return n
	end
	button(l2, "SET", C.Green, 116, 2, function() local n = amount() if n then send("SetCoins", n) end end)
	button(l2, "ADD", C.Blue, 116, 3, function() local n = amount() if n then send("AddCoins", n) end end)
	local l3 = line(c2, 4)
	text(l3, "Quick add", 0, 96)
	for i, v in ipairs(Admin.QuickAdd) do
		button(l3, "+" .. short(v), UIKit.Grey, 84, i, function() send("AddCoins", v) end, 16)
	end

	-- Coins earned by a wave
	local pickWorld, pickWave, earlier = nil, nil, false
	local function world() return pickWorld or homeWorld() end
	local function wave()
		if pickWave then return pickWave end
		if inRun() then return upcomingWave() end
		return math.clamp(tonumber((profile().Stats or {}).HighestWave) or 1, 1, WAVES)
	end
	local c3 = card(page, 3, "Coins earned by a wave", "What a run of this world pays from wave 1 up to the start of the "
		.. "wave you pick: every monster's kill Coins (all its gold picked up) and every wave-clear bonus, with your own "
		.. "Coin multipliers. It starts at the wave you are on (in a break, the one about to start).")
	local lw = line(c3)
	local refreshWorld = cycler(lw, 1, 230, Worlds.List, function() return world().Order end, function(i)
		pickWorld = Worlds.List[i]
		update()
	end, function(w) return w.Name end)
	local refreshWave = waveStepper(lw, 2, wave, function(v) pickWave = v update() end, true)
	local lc = line(c3, 4)
	local chipList = table.clone(Admin.WaveChips)
	table.insert(chipList, CLEARED)
	chips(lc, chipList, function(v) pickWave = v update() end, waveText)
	local lr = line(c3, 5)
	local amountL = UIKit.label(lr, { Name = "Amount", Text = "", Size = UDim2.fromOffset(190, H), TextXAlignment = LEFT,
		TextColor3 = C.Gold, Max = 30, LayoutOrder = 1, ZIndex = 4 })
	local partsL = UIKit.label(lr, { Name = "Parts", Text = "", Size = UDim2.new(1, -190 - GAP, 0, 0), AutomaticSize = AUTO_Y,
		TextScaled = false, TextSize = 14, TextWrapped = true, TextXAlignment = LEFT, TextColor3 = C.TextDim, Body = true,
		NoStroke = true, LayoutOrder = 2, ZIndex = 4 })
	local le = line(c3, 6)
	local earlierBtn = button(le, "", UIKit.Grey, 300, 1, function() earlier = not earlier update() end, 15)
	local setBtn = button(le, "SET COINS", C.Gold, 300, 2, function()
		send("CoinsToWave", { World = world().Id, Wave = wave(), Earlier = earlier })
	end)
	UIKit.studs(setBtn)

	return function()
		local inf = player:GetAttribute("AdminInfiniteCoins") == true
		setToggle(infBtn, inf)
		realL.Text = inf and ("Real balance underneath: " .. short(state.RealCoins)) or "Off: buying costs Coins as usual"
		refreshWorld()
		refreshWave()
		local w, n = world(), wave()
		local mult, wb = tonumber(state.CoinMult) or 1, tonumber(state.WaveBonus) or 1
		local total, kills, clears, bonus
		if n >= CLEARED then
			total, kills, clears, bonus = CoinsByWave.Clear(w, mult, wb)
		else
			total, kills, clears = CoinsByWave.Upto(w, n, mult, wb)
			bonus = 0
		end
		local before = (earlier and w.Order > 1) and CoinsByWave.Earlier(Worlds.List, w, mult, wb) or 0
		amountL.Text = short(total + before) .. " Coins"
		local parts
		if n >= CLEARED then
			parts = ("%s cleared: kills %s + wave clears %s + clear bonus %s"):format(w.Name, short(kills), short(clears), short(bonus))
		elseif n <= 1 then
			parts = ("%s wave 1: nothing earned yet"):format(w.Name)
		else
			parts = ("%s waves 1-%d: kills %s + wave clears %s"):format(w.Name, n - 1, short(kills), short(clears))
		end
		if before > 0 then parts ..= " + earlier worlds cleared " .. short(before) end
		partsL.Text = parts .. ("  (Coin multiplier x%s)"):format(short(mult))
		earlierBtn.Text = w.Order > 1 and ((earlier and "WITH" or "WITHOUT") .. " EARLIER WORLDS") or "NO EARLIER WORLDS"
		earlierBtn.BackgroundColor3 = (earlier and w.Order > 1) and C.Teal or UIKit.Grey
		setBtn.Text = "SET COINS TO " .. short(total + before)
	end
end

---------------------------------------------------------------- ITEMS
STATUS.Items = function()
	-- the bag count sits beside CLEAR BAG; up here what you can still place (it said "Bag n/m" twice before)
	if not inRun() then return "Items go to your bag during a run: start one in PLAY" end
	local function n(a) return tonumber(player:GetAttribute(a)) or 0 end
	return ("Placed: turrets %d/%d  \u{2022}  structures %d/%d"):format(n("TurretsPlaced"), n("TurretLimit"),
		n("StructuresPlaced"), n("StructureLimit"))
end

local KINDS = { { "All", "ALL" }, { "Turret", "TURRETS" }, { "Structure", "STRUCTURES" } }
local COUNTS = { 1, 5, 10 }

local function buildItems(page)
	local kind, tierIdx, mutIdx, traitIdx, countIdx, query = "All", 1, 1, 1, 1, ""
	local tiers = { false }
	for _, r in ipairs(Rarities.List) do table.insert(tiers, r) end
	local muts = { false }
	for i = #Mutations.List, 1, -1 do table.insert(muts, Mutations.List[i]) end -- commonest first
	local traits = { false }
	for _, t in ipairs(Traits.List) do table.insert(traits, t) end

	local c1 = card(page, 1, nil, nil)
	local l1 = line(c1, 1)
	local kindW = 128
	local search = input(l1, 1, UDim2.new(1, -(kindW * 3 + GAP * 3 + SLACK), 0, H), "Search " .. #ItemCatalog.Everything .. " items")
	local kindBtns = {}
	local rebuild
	for i, k in ipairs(KINDS) do
		kindBtns[k[1]] = button(l1, k[2], UIKit.Grey, kindW, i + 1, function() kind = k[1] rebuild() end, 15)
	end
	local l2 = line(c1, 2)
	cycler(l2, 1, 210, tiers, function() return tierIdx end, function(i) tierIdx = i rebuild() end, function(r)
		return r and r.Id or "Any tier"
	end)
	cycler(l2, 2, 210, muts, function() return mutIdx end, function(i) mutIdx = i end, function(m)
		return m and (m.Name .. " x" .. m.Multiplier) or "No mutation"
	end)
	cycler(l2, 3, 210, traits, function() return traitIdx end, function(i) traitIdx = i end, function(t)
		return t and t.Name or "Random trait"
	end)
	cycler(l2, 4, 120, COUNTS, function() return countIdx end, function(i) countIdx = i end, function(n) return "x" .. n end)
	local l3 = line(c1, 3)
	local bagL = text(l3, "", 1, 150, C.Text)
	confirmButton(l3, "CLEAR BAG", C.Red, 150, 2, function() send("ClearBag") end)
	local hintL = text(l3, "", 3, UDim2.new(1, -(150 * 2 + GAP * 2 + SLACK), 0, H))

	local list = UIKit.new("Frame", { Name = "List", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = AUTO_Y, LayoutOrder = 2, ZIndex = 2 }, page)
	UIKit.new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, list)

	local function give(item)
		local m, t = muts[mutIdx], traits[traitIdx]
		send("Give", { ItemId = item.Id, Mutation = m and m.Id or "None", Trait = t and t.Id or "Random", Count = COUNTS[countIdx] })
	end

	local function row(item, order)
		local r = UIKit.new("Frame", { Name = item.Id, BackgroundColor3 = RW.Color, BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, H + 12), LayoutOrder = order, ZIndex = 3 }, list)
		UIKit.corner(r, RW.Radius)
		UIKit.new("UIStroke", { Thickness = 2, Color = RW.Outline, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, r)
		local col = UIKit.tierColor(item.Rarity)
		local bar = UIKit.new("Frame", { Name = "Tier", BackgroundColor3 = col, BorderSizePixel = 0,
			Position = UDim2.fromOffset(8, 8), Size = UDim2.new(0, 6, 1, -16), ZIndex = 4 }, r)
		UIKit.corner(bar, 3)
		UIKit.icon(r, item.Category == "Turret" and "Turret" or "Structure", { Name = "Kind", AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 22, 0.5, 0), Size = UDim2.fromOffset(34, 34), ZIndex = 4 })
		UIKit.label(r, { Name = "ItemName", Text = item.Name, Position = UDim2.fromOffset(66, 7), Size = UDim2.new(1, -66 - 260, 0, 24),
			TextXAlignment = LEFT, Max = 18, ZIndex = 4 })
		-- the name the game's cards use ("Axe Arch", "Launch Pad"), not the code name of the kind ("AxeArch")
		local what = require(game:GetService("ReplicatedStorage").Shared.Util.RoomRules).Label(item) or item.RoleLabel or (item.Category == "Turret" and (item.Role or "Turret") or (item.Kind or "Structure"))
		local sub = ('<font color="%s">%s</font>  \u{2022}  %s'):format(hexOf(col), item.Rarity, what)
		local wo = item.World and Worlds.List[item.World]
		if wo then sub ..= "  \u{2022}  " .. wo.Name .. " only" end
		UIKit.label(r, { Name = "Sub", Text = sub, RichText = true, Position = UDim2.fromOffset(66, 32), Size = UDim2.new(1, -66 - 260, 0, 18),
			TextXAlignment = LEFT, TextColor3 = C.TextDim, Max = 14, Body = true, NoStroke = true, ZIndex = 4 })
		UIKit.label(r, { Name = "Odds", Text = "1 in " .. short(item.Chance), AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -124, 0.5, 0), Size = UDim2.fromOffset(124, 20), TextXAlignment = RIGHT,
			TextColor3 = C.TextFaint, Max = 14, Body = true, NoStroke = true, ZIndex = 4 })
		local g = UIKit.button(r, { Name = "Give", Text = "GIVE", BackgroundColor3 = C.Green, AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(104, H), Max = 17, ZIndex = 5 })
		g.Activated:Connect(function() give(item) end)
	end

	function rebuild()
		for k, b in pairs(kindBtns) do b.BackgroundColor3 = k == kind and Admin.Color or UIKit.Grey end
		for _, ch in ipairs(list:GetChildren()) do
			if ch:IsA("GuiObject") then ch:Destroy() end
		end
		local tier = tiers[tierIdx]
		local shown, total = 0, 0
		for _, item in ipairs(ItemCatalog.Everything) do
			local okKind = (kind == "All" and (item.Category == "Turret" or item.Category == "Structure")) or item.Category == kind
			if okKind and (not tier or item.Rarity == tier.Id)
				and (query == "" or string.find(string.lower(item.Name), query, 1, true)) then
				total += 1
				if shown < Admin.ItemRows then
					shown += 1
					row(item, shown)
				end
			end
		end
		if total == 0 or total > shown then
			local note = total == 0 and "Nothing matches. Clear the search or pick another tier."
				or ("Showing %d of %d: search or pick a tier to see the rest."):format(shown, total)
			UIKit.label(list, { Name = "More", Text = note, Size = UDim2.new(1, 0, 0, 32), TextColor3 = C.TextFaint, Max = 14,
				Body = true, NoStroke = true, LayoutOrder = shown + 1, ZIndex = 3 })
		end
	end

	local typed = 0
	search:GetPropertyChangedSignal("Text"):Connect(function()
		typed += 1
		local mine = typed
		task.delay(0.2, function()
			if mine ~= typed then return end
			query = string.lower((string.gsub(search.Text, "^%s+", "")))
			rebuild()
		end)
	end)
	rebuild()

	return function()
		bagL.Text = ("Bag %d/%d"):format(tonumber(player:GetAttribute("InventoryCount")) or 0,
			tonumber(player:GetAttribute("InventoryMax")) or GameConfig.Run.BaseInventorySlots)
		hintL.Text = inRun() and "GIVE puts it in your bag: place it from TURRETS or STRUCTURES"
			or "Start a run first (PLAY tab): the bag only exists during a run"
	end
end

---------------------------------------------------------------- PROGRESS
STATUS.Progress = function()
	local p = profile()
	local die = Dice.ById[p.EquippedDie or Dice.Start]
	return ("Luck x%s  \u{2022}  Rebirths %d  \u{2022}  Die: %s"):format(short(tonumber(player:GetAttribute("Luck")) or 1),
		tonumber(p.Rebirths) or 0, die and die.Name or START_DIE)
end

local function buildProgress(page)
	-- upgrade tree
	local c1 = card(page, 1, "Upgrade tree", "Every branch to a level (each branch stops at its last hex), or one branch "
		.. "at a time. Play with only what you roll at that level.")
	local l1 = line(c1)
	text(l1, "Every branch", 0, 120, C.Text)
	chips(l1, Admin.LevelChips, function(v) send("SetUpgrades", { Branch = "All", Level = v }) end)
	button(l1, "MAX", C.Gold, 72, #Admin.LevelChips + 1, function() send("SetUpgrades", { Branch = "All", Level = 99 }) end, 15)
	local rows = {}
	for i, b in ipairs(UpgradeTree.List) do
		local lr = line(c1, 10 + i)
		UIKit.icon(lr, b.Icon or "Upgrades", { Name = "BranchIcon", Size = UDim2.fromOffset(30, 30), LayoutOrder = 1, ZIndex = 4 })
		local nameL = text(lr, b.Name, 2, 150, C.Text)
		local lvlL = text(lr, "", 3, 92)
		local function set(n) send("SetUpgrades", { Branch = b.Id, Level = n }) end
		local function lvl() return tonumber((profile().Upgrades or {})[b.Id]) or 0 end
		button(lr, "0", UIKit.Grey, 52, 4, function() set(0) end, 16)
		button(lr, "-", UIKit.Grey, 52, 5, function() set(math.max(0, lvl() - 1)) end, 18)
		button(lr, "+", C.Green, 52, 6, function() set(math.min(#b.Hexes, lvl() + 1)) end, 18)
		button(lr, "MAX", C.Gold, 72, 7, function() set(#b.Hexes) end, 15)
		rows[b.Id] = { Level = lvlL, Name = nameL, Branch = b }
	end

	-- dice
	local c2, _, dieDesc = card(page, 2, "Die", "")
	local strip = UIKit.new("ScrollingFrame", { Name = "Dice", BackgroundTransparency = 1, BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, H + 14), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X,
		ScrollingDirection = Enum.ScrollingDirection.X, ScrollBarThickness = 4, ScrollBarImageColor3 = C.Line,
		LayoutOrder = 3, ZIndex = 4 }, c2)
	UIKit.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, GAP),
		SortOrder = Enum.SortOrder.LayoutOrder }, strip)
	UIKit.new("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 2) }, strip)
	local dieBtns = {}
	for i, d in ipairs(Dice.List) do
		local b = button(strip, d.Name .. "  x" .. short(d.Luck), UIKit.tierColor(d.Rarity or "Common"), 150, i, function()
			send("SetDie", d.Id)
		end, 15)
		dieBtns[d.Id] = b
	end
	local l2 = line(c2, 4)
	-- back to a new player's dice: the start die equipped, the cheaper ones owned (ResetDice)
	button(l2, "BACK TO " .. string.upper(START_DIE), UIKit.Grey, 170, 1, function() send("ResetDice") end, 15)

	-- rebirths
	local c3, _, rebDesc = card(page, 3, "Rebirths", "")
	local l3 = line(c3)
	local rebL = text(l3, "", 1, 130, C.Text)
	local function reb() return tonumber(profile().Rebirths) or 0 end
	button(l3, "-1", UIKit.Grey, 52, 2, function() send("SetRebirths", math.max(0, reb() - 1)) end, 16)
	button(l3, "+1", C.Green, 52, 3, function() send("SetRebirths", reb() + 1) end, 16)
	local l3b = line(c3, 4)
	chips(l3b, { 0, 1, 2, 3, 4, 5, 10 }, function(v) send("SetRebirths", v) end)

	-- worlds
	local c4 = card(page, 4, "Worlds", nil)
	local l4 = line(c4)
	local worldL = text(l4, "", 1, 300, C.Text)
	button(l4, "UNLOCK EVERY WORLD", C.Blue, 230, 2, function() send("UnlockWorlds") end, 15)

	-- a new player's progress / your own back
	local c5 = card(page, 5, "New player", "Your Coins, upgrades, die and rebirths as a brand new player's: "
		.. NumberFormat.Short(300) .. " Coins, no upgrades, the " .. START_DIE .. " die, no rebirths. The Index, worlds "
		.. "and stats stay.")
	confirmButton(line(c5), "SET AS NEW PLAYER", C.Red, 230, 1, function() send("NewPlayer") end)
	local c6, _, restoreDesc = card(page, 6, "Restore my progress", "")
	local restoreBtn = button(line(c6), "RESTORE", C.Blue, 180, 1, function() send("Restore") end)

	return function()
		local p = profile()
		local ups = p.Upgrades or {}
		for id, r in pairs(rows) do
			local n = tonumber(ups[id]) or 0
			r.Level.Text = ("Level %d/%d"):format(n, #r.Branch.Hexes)
			r.Level.TextColor3 = n >= #r.Branch.Hexes and C.Gold or C.TextDim
		end
		local eq = p.EquippedDie or Dice.Start
		for id, b in pairs(dieBtns) do
			local st = b:FindFirstChildOfClass("UIStroke")
			if st then
				st.Color = id == eq and C.Text or C.Ink
				st.Thickness = id == eq and 3 or 2.5
			end
		end
		local d = Dice.ById[eq]
		dieDesc.Text = ("Any die, given and equipped. Equipped: %s (x%s Luck)."):format(d and d.Name or eq, short(d and d.Luck or 1))
		rebL.Text = "Rebirths: " .. reb()
		rebDesc.Text = ("Each rebirth adds +%d%% Luck and +%d%% Coins and unlocks more dice and turret slots. Your Luck now: x%s.")
			:format(math.floor(GameConfig.Rebirth.LuckPerRebirth * 100 + 0.5), math.floor(GameConfig.Rebirth.CoinsPerRebirth * 100 + 0.5),
				short(tonumber(player:GetAttribute("Luck")) or 1))
		local hu = math.clamp(tonumber(p.HighestUnlockedWorld) or 1, 1, #Worlds.List)
		worldL.Text = ("Unlocked up to %s (%d of %d)"):format(Worlds.List[hu].Name, hu, #Worlds.List)
		if state.HasBackup then
			local when = DateTime.fromUnixTimestamp(tonumber(state.BackupAt) or 0):FormatLocalTime("MMM D, LT", "en-us")
			restoreDesc.Text = "Puts back your Coins, dice, upgrades, rebirths and unlocked worlds as they were before your "
				.. "first change from this panel (" .. when .. ")."
			restoreBtn.BackgroundColor3 = C.Blue
			restoreBtn.AutoButtonColor = false
		else
			restoreDesc.Text = "Nothing to restore: your progress hasn't been changed from this panel. Before the first "
				.. "change, the panel keeps a copy of it."
			restoreBtn.BackgroundColor3 = UIKit.Grey
		end
	end
end

---------------------------------------------------------------- PLAY
STATUS.Play = function()
	if inRun() then
		return ("In %s, wave %d"):format(runWorld().Name, runWave())
	end
	return "In the lobby"
end

local function buildPlay(page)
	local pickWorld, pickWave = nil, nil
	local function world() return pickWorld or homeWorld() end
	local function wave() return pickWave or (inRun() and upcomingWave()) or 1 end

	local c1, _, worldDesc = card(page, 1, "World", "")
	local grid = UIKit.new("Frame", { Name = "Worlds", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = AUTO_Y, LayoutOrder = 3, ZIndex = 3 }, c1)
	UIKit.new("UIGridLayout", { CellSize = UDim2.new(0.25, -GAP, 0, H), CellPadding = UDim2.fromOffset(GAP, GAP),
		SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	local worldBtns = {}
	for i, w in ipairs(Worlds.List) do
		local b = button(grid, w.Name, UIKit.Grey, 100, i, function() pickWorld = w update() end, 15)
		local lock = UIKit.icon(b, "Lock", { Name = "Lock", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -2, 0, 2),
			Size = UDim2.fromOffset(18, 18), ZIndex = 6, Visible = false })
		worldBtns[w.Id] = { Button = b, Lock = lock, World = w }
	end

	local c2 = card(page, 2, "Wave", "The run starts in the break before this wave: press START WAVE (or turn on "
		.. "AUTO WAVE) to begin it.")
	local l2 = line(c2)
	local refreshWave = waveStepper(l2, 1, wave, function(v) pickWave = v update() end, false)
	local l2b = line(c2, 4)
	chips(l2b, Admin.WaveChips, function(v) pickWave = math.min(v, WAVES) update() end)

	local c3 = card(page, 3, nil, nil)
	local l3 = line(c3)
	local startBtn = button(l3, "START", C.Green, UDim2.new(1, 0, 0, H + 8), 1, function()
		local w = world()
		if state.Maps and not state.Maps[w.Id] then flash(w.Name .. " has no map yet", false) return end
		send("StartRun", { World = w.Id, Wave = wave() })
	end, 20)
	UIKit.studs(startBtn)
	local l3b = line(c3, 4)
	local jumpBtn = button(l3b, "JUMP TO WAVE", C.Blue, 240, 1, function() send("SetWave", wave()) end, 16)
	local lobbyBtn = confirmButton(l3b, "BACK TO LOBBY", UIKit.Grey, 200, 2, function() send("ToLobby") end)

	local c4 = card(page, 4, "You", "God mode: nothing hurts you, your health stays full. It stays on until you switch it off.")
	local l4 = line(c4)
	text(l4, "God mode", 1, 110, C.Text)
	local godBtn = button(l4, "OFF", UIKit.Grey, 100, 2, function() send("God", player:GetAttribute("AdminGod") ~= true) end)
	button(l4, "HEAL", C.Green, 110, 3, function() send("Heal") end)
	button(l4, "KILL ALL", C.Red, 130, 4, function() send("Tool", "Kill all") end)
	button(l4, "NEXT BOSS", Admin.Color, 140, 5, function() send("Tool", "Next boss") end)

	return function()
		local w, n = world(), wave()
		local hu = tonumber(profile().HighestUnlockedWorld) or 1
		for _, e in pairs(worldBtns) do
			local picked = e.World == w
			local hasMap = not state.Maps or state.Maps[e.World.Id] == true
			e.Button.BackgroundColor3 = picked and Admin.Color or UIKit.Grey
			e.Button.TextTransparency = hasMap and 0 or 0.45
			e.Lock.Visible = e.World.Order > hu
		end
		local notes = {}
		if w.Order > hu then table.insert(notes, "locked for you: admins can play it anyway") end
		if state.Maps and not state.Maps[w.Id] then
			table.insert(notes, "no map in this place yet" .. ((Lobby.ComingSoon or {})[w.Id] and " (coming soon)" or ""))
		end
		worldDesc.Text = w.Name .. (#notes > 0 and (": " .. table.concat(notes, "; ")) or ": ready") .. "."
		refreshWave()
		local running = inRun()
		startBtn.Text = (running and "RESTART IN " or "START ") .. string.upper(w.Name) .. " AT WAVE " .. n
		jumpBtn.Visible, lobbyBtn.Visible = running, runState:GetAttribute("Mode") == "Run"
		jumpBtn.Text = "JUMP TO WAVE " .. n
		setToggle(godBtn, player:GetAttribute("AdminGod") == true)
	end
end

---------------------------------------------------------------- MONSTERS
-- user request 2026-12-18: "i should get a slider for monster damage and health, whatever i set it to should be the new
-- strenght for that round in admin. i'll prompt the terminal when i want it to be applied and saved."
local MS = Admin.MonsterStrength or {}
local STEPS = MS.Steps or { 0.25, 0.5, 1, 2, 4 }

local function monsterMults()
	return tonumber(runState:GetAttribute("AdminMonsterHealth")) or 1, tonumber(runState:GetAttribute("AdminMonsterDamage")) or 1
end
local function round2(v) -- as the server keeps them (AdminService MonsterStrength)
	return math.floor(v * 100 + 0.5) / 100
end
local function multText(v)
	return "x" .. string.format("%g", round2(v))
end

STATUS.Monsters = function()
	local h, d = monsterMults()
	local where = inRun() and (" in " .. runWorld().Name .. ", wave " .. upcomingWave()) or ""
	return ("Monsters: health %s \u{2022} damage %s%s"):format(multText(h), multText(d), where)
end

-- nearest slider stop to v (in log terms)
local function stepIndex(v)
	local best, bestD = 1, math.huge
	for i, x in ipairs(STEPS) do
		local dd = math.abs(math.log(x) - math.log(math.max(v, 1e-3)))
		if dd < bestD then best, bestD = i, dd end
	end
	return best
end

-- [NAME] [====o-------] [x5]: a slider over Data.Admin.MonsterStrength.Steps (x1 marked) and a box to type any value.
-- The value goes to the server when you let go (a tap, a typed value or a chip at once). Returns refresh().
local function multSlider(parent, order, title, get, send1)
	local l = line(parent, order)
	text(l, title, 1, 92, C.Text)
	local w = MS.SliderWidth or 330
	local hit = UIKit.new("TextButton", { Name = "Slider", Text = "", AutoButtonColor = false, BackgroundTransparency = 1,
		Size = UDim2.fromOffset(w, H), LayoutOrder = 2, ZIndex = 4, Selectable = true }, l)
	local track = UIKit.new("Frame", { Name = "Track", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 11, 0.5, 0),
		Size = UDim2.new(1, -22, 0, 10), BackgroundColor3 = C.Well, BorderSizePixel = 0, ZIndex = 4 }, hit)
	UIKit.corner(track, 5)
	UIKit.stroke(track, 2, C.Ink)
	local fill = UIKit.new("Frame", { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.Gold,
		BorderSizePixel = 0, ZIndex = 5 }, track)
	UIKit.corner(fill, 5)
	local oneAt = (table.find(STEPS, 1) or 1) - 1
	local notch = UIKit.new("Frame", { Name = "One", AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(oneAt / math.max(1, #STEPS - 1), 0.5), Size = UDim2.fromOffset(4, 20),
		BackgroundColor3 = C.TextDim, BorderSizePixel = 0, ZIndex = 5 }, track)
	UIKit.corner(notch, 2)
	local knob = UIKit.new("Frame", { Name = "Knob", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(24, 24), BackgroundColor3 = C.Text, BorderSizePixel = 0, ZIndex = 6 }, track)
	UIKit.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, knob)
	UIKit.stroke(knob, 2.5, C.Ink)
	local box = input(l, 3, UDim2.fromOffset(92, H), "x1")
	box.TextXAlignment = Enum.TextXAlignment.Center

	local shown -- the value on the slider while you drag (nil: the server's)
	local function draw(v)
		local i = stepIndex(v)
		local f = (i - 1) / math.max(1, #STEPS - 1)
		knob.Position = UDim2.fromScale(f, 0.5)
		-- the fill runs from x1 to the knob: gold for tougher, teal for weaker
		local a, b = math.min(f, oneAt / math.max(1, #STEPS - 1)), math.max(f, oneAt / math.max(1, #STEPS - 1))
		fill.Position = UDim2.fromScale(a, 0)
		fill.Size = UDim2.fromScale(b - a, 1)
		fill.BackgroundColor3 = v >= 1 and C.Gold or C.Teal
		fill.Visible = b - a > 1e-3
		if not box:IsFocused() then
			box.Text = multText(v)
			box.TextColor3 = math.abs(v - 1) < 1e-6 and C.Text or (v > 1 and C.Gold or C.Teal)
		end
	end
	local function refresh() draw(shown or get()) end

	local dragging = nil
	local function valueAt(x)
		local f = math.clamp((x - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)
		return STEPS[math.floor(f * (#STEPS - 1) + 0.5) + 1]
	end
	hit.InputBegan:Connect(function(inp)
		local t = inp.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			dragging = inp
			shown = valueAt(inp.Position.X)
			draw(shown)
		end
	end)
	UserInputService.InputChanged:Connect(function(inp)
		if not dragging then return end
		local t = inp.UserInputType
		if (t == Enum.UserInputType.MouseMovement and dragging.UserInputType == Enum.UserInputType.MouseButton1)
			or (t == Enum.UserInputType.Touch and inp == dragging) then
			local v = valueAt(inp.Position.X)
			if v ~= shown then
				shown = v
				draw(v)
			end
		end
	end)
	UserInputService.InputEnded:Connect(function(inp)
		if dragging and (inp == dragging or inp.UserInputType == Enum.UserInputType.MouseButton1) then
			dragging = nil
			local v = shown
			shown = nil
			if v and math.abs(v - get()) > 1e-6 then send1(v) end
		end
	end)
	-- gamepad / keyboard: each press goes one stop up, from the top back to the bottom
	hit.Activated:Connect(function()
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			local i = stepIndex(get()) % #STEPS + 1
			send1(STEPS[i])
		end
	end)
	box.FocusLost:Connect(function()
		local v = tonumber((string.gsub(string.lower(box.Text), "[x%s]", "")))
		if v and v > 0 then
			v = round2(math.clamp(v, MS.Min or 0.05, MS.Max or 50))
			-- only a new value is sent: clicking in and out of the box changes nothing (each send rescales every
			-- monster and marks the play log)
			if math.abs(v - round2(get())) > 1e-9 then send1(v) end
		end
		draw(get())
	end)
	return refresh
end

local function buildMonsters(page)
	-- two lines, not a wall of text (2026-12-18 Studio review round 1)
	local c1 = card(page, 1, "Monster strength", "Every monster's health and hits, bosses and elites too, from the ones alive "
		.. "now on. Whole server, until you change it; not saved. Each change goes to the Output and the play log.")
	local refreshH = multSlider(c1, 3, "HEALTH", function() return (monsterMults()) end, function(v)
		send("MonsterStrength", { Health = v })
	end)
	-- the chip of the value in force lights up (gold above x1, teal below, as the slider's fill), so the preset you
	-- are on reads at a glance (2026-12-18 Studio review round 1)
	local function chipRow(row, onPick)
		local set = {}
		for i, v in ipairs(MS.Chips or { 1 }) do
			set[v] = button(row, multText(v), UIKit.Grey, 60, i, function() onPick(v) end, 15)
		end
		return set
	end
	local function paintChips(set, cur)
		for v, b in pairs(set) do
			local on = math.abs(round2(cur) - v) < 1e-6
			b.BackgroundColor3 = not on and UIKit.Grey or (v > 1 and C.Gold or (v < 1 and C.Teal or C.Blue))
		end
	end
	local lh = line(c1, 4)
	text(lh, "", 1, 92)
	local chipsH = chipRow(lh, function(v) send("MonsterStrength", { Health = v }) end)
	local refreshD = multSlider(c1, 5, "DAMAGE", function() return select(2, monsterMults()) end, function(v)
		send("MonsterStrength", { Damage = v })
	end)
	local ld = line(c1, 6)
	text(ld, "", 1, 92)
	local chipsD = chipRow(ld, function(v) send("MonsterStrength", { Damage = v }) end)
	local lr = line(c1, 7)
	local resetBtn = button(lr, "RESET TO x1", UIKit.Grey, 200, 1, function()
		send("MonsterStrength", { Health = 1, Damage = 1 })
	end, 16)

	local c2 = card(page, 2, "Try it", "Start a run in PLAY (any world, any wave), set the sliders, and watch a few "
		.. "waves and a boss. NEXT BOSS and KILL ALL are in PLAY too.")
	local l2 = line(c2)
	button(l2, "NEXT BOSS", Admin.Color, 150, 1, function() send("Tool", "Next boss") end)
	button(l2, "KILL ALL", C.Red, 130, 2, function() send("Tool", "Kill all") end)
	button(l2, "+1 WAVE", C.Blue, 130, 3, function() send("Tool", "+1 wave") end)

	return function()
		refreshH()
		refreshD()
		local h, d = monsterMults()
		paintChips(chipsH, h)
		paintChips(chipsD, d)
		resetBtn.BackgroundColor3 = (h ~= 1 or d ~= 1) and Admin.Color or UIKit.Grey
	end
end

---------------------------------------------------------------- TOOLS
STATUS.Tools = function()
	return "Test tools: anything that touches players touches only you. Printouts go to the Output."
end

local GROUP_COLORS = { Run = C.Blue, You = C.Green, ["Rare pulls"] = C.Violet, Potions = C.Teal, Structures = UIKit.Orange }

-- "Gold sound": try the coin clinks for gold you pick up (Data.Audio.GoldPickupCandidates) while you play. Client only,
-- until you leave; the one you like goes into Data.Audio.Sfx.GoldPickup (user 2026-12-18, "like a coins clinking sound").
local goldPick
local function buildGoldSound(page, order)
	local list = Audio.GoldPickupCandidates
	if type(list) ~= "table" or #list == 0 then return end
	-- start on the one in use, so the card names what you hear
	if not goldPick then
		goldPick = 1
		local cur = Audio.Sfx.GoldPickup and Audio.Sfx.GoldPickup.Id
		for i, e in ipairs(list) do
			if e.Id == cur then goldPick = i end
		end
	end
	local content = card(page, order, "Gold sound",
		"Try the coin clinks for gold you pick up: pick one, press PLAY or walk over gold. Only you hear it, until you leave.")
	local row = line(content, 3)
	local AudioController = require(script.Parent.AudioController)
	local function apply()
		local e = list[goldPick]
		-- each candidate has its own Volume (level-matched), so a loud one doesn't play at a quiet one's gain
		AudioController.Override("GoldPickup", { Id = e.Id, Variants = e.Variants or {}, Volume = e.Volume or 0.8 })
	end
	cycler(row, 1, 320, list, function() return goldPick end, function(i)
		goldPick = i
		apply()
		AudioController.Play("GoldPickup")
	end, function(e) return ("%d. %s"):format(table.find(list, e) or 0, e.Name) end)
	button(row, "PLAY", C.Green, 110, 2, function() AudioController.Play("GoldPickup") end, 16)
end

local function buildTools(page)
	buildGoldSound(page, 0)
	for gi, group in ipairs(Admin.Tools) do
		local c = card(page, gi, group.Title, nil)
		local grid = UIKit.new("Frame", { Name = "Grid", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = AUTO_Y, LayoutOrder = 3, ZIndex = 3 }, c)
		UIKit.new("UIGridLayout", { CellSize = UDim2.fromOffset(176, H), CellPadding = UDim2.fromOffset(GAP, GAP),
			SortOrder = Enum.SortOrder.LayoutOrder }, grid)
		for i, t in ipairs(group.List) do
			button(grid, t[1], GROUP_COLORS[group.Title] or UIKit.Grey, 176, i, function() send("Tool", t[1]) end, 15)
		end
	end
	return function() end
end

local BUILD = { Coins = buildCoins, Items = buildItems, Progress = buildProgress, Play = buildPlay, Monsters = buildMonsters,
	Tools = buildTools }

---------------------------------------------------------------- window
function update()
	if not win or not win.Visible then return end
	local p = pages[current]
	if p and p.Update then p.Update() end
	restoreStatus()
end

function show(id)
	current = id
	local p = pages[id]
	if not p then
		local scroll = UIKit.new("ScrollingFrame", {
			Name = "Page_" .. id, BackgroundTransparency = 1, BorderSizePixel = 0,
			Position = UDim2.new(0, T.Space.M, 0, PanelKit.BodyBelowTabs + 22),
			Size = UDim2.new(1, -T.Space.M * 2 + 8, 1, -PanelKit.BodyBelowTabs - 22 - T.Space.M),
			CanvasSize = UDim2.new(), AutomaticCanvasSize = AUTO_Y, ScrollBarThickness = 4, ScrollBarImageColor3 = C.Line,
			ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 2,
		}, win)
		PanelKit.list(scroll)
		p = { Scroll = scroll }
		pages[id] = p
		p.Update = BUILD[id](scroll)
	end
	for k, q in pairs(pages) do q.Scroll.Visible = k == id end
	for k, b in pairs(tabButtons) do PanelKit.tabStyle(b, k == id) end
	flashUntil = 0
	update()
end

local function setOpen(open)
	if not win then return end
	if open then
		win.Visible = true
		show(current)
		send("State")
	else
		PanelKit.close(win)
	end
end

local function buildWindow()
	local W = Admin.Window
	win = UIKit.panel(gui, {
		Name = "AdminPanel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(W.PhoneWidth, W.PhoneHeight), Visible = false, ZIndex = 2, Active = true,
	})
	UIKit.new("UISizeConstraint", { MaxSize = Vector2.new(W.Width, W.Height) }, win)
	win:SetAttribute("ThemeColor", Admin.Color)
	PanelKit.header(win, { Title = "ADMIN", Icon = "Crown", Color = Admin.Color, Height = PanelKit.TitleH,
		OnClose = function() setOpen(false) end })

	local tabsBar = UIKit.new("Frame", { Name = "Tabs", BackgroundTransparency = 1,
		Position = UDim2.new(0, T.Space.M, 0, PanelKit.TabsY), Size = UDim2.new(1, -T.Space.M * 2, 0, PanelKit.TabsH), ZIndex = 2 }, win)
	UIKit.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0.012, 0),
		SortOrder = Enum.SortOrder.LayoutOrder }, tabsBar)
	local n = #Admin.Tabs
	for i, t in ipairs(Admin.Tabs) do
		local b = UIKit.button(tabsBar, { Name = "Tab_" .. t.Id, Text = string.upper(t.Text),
			Size = UDim2.fromScale((1 - 0.012 * (n - 1)) / n, 1), LayoutOrder = i, Max = 16, Icon = t.Icon, ZIndex = 3 })
		tabButtons[t.Id] = b
		b.Activated:Connect(function() show(t.Id) end)
	end

	status = UIKit.label(win, { Name = "Status", Position = UDim2.new(0, T.Space.M, 0, PanelKit.BodyBelowTabs - 4),
		Size = UDim2.new(1, -T.Space.M * 2, 0, 22), TextXAlignment = LEFT, TextColor3 = C.TextDim, Max = 16, Body = true,
		NoStroke = true, ZIndex = 2 })

	UIKit.shadow(win, WIN.ShadowOffset, WIN.Radius + 2)
	UIKit.autoPop(win)
	UIKit.trackMenu(win, gui)
end

---------------------------------------------------------------- the ADMIN button
local function placePill()
	if not pill then return end
	local B = Admin.Button
	local s = UIKit.hudScale()
	local w, h = math.floor(B.Width * s + 0.5), math.floor(B.Height * s + 0.5)
	pill.Size = UDim2.fromOffset(w, h)
	local origin = gui.AbsolutePosition
	-- The pill stays anchored at its centre (made so, below) and only its centre is written here. UIKit's press fx
	-- grow buttons from the centre (UIKit.centerPivot): on a button that isn't centred it moves the AnchorPoint to the
	-- centre and shifts every later Position write by half the size. Writing a corner Position and AnchorPoint 0,0 here
	-- made the two fight through this function's own AbsolutePosition hook: the pill jumped between two spots 52 px
	-- apart about 900 times a second (seen in Studio 2026-12-17).
	if rail and rail.Parent and rail.Visible and rail.AbsoluteSize.Y > 0 then
		local p = rail.AbsolutePosition
		local y = p.Y + rail.AbsoluteSize.Y - origin.Y + B.Gap * s
		y = math.min(y, gui.AbsoluteSize.Y - h - 8)
		pill.Position = UDim2.fromOffset(math.floor(math.max(8, p.X - origin.X) + w / 2 + 0.5), math.floor(y + h / 2 + 0.5))
	else
		pill.Position = UDim2.new(0, 8 + math.floor(w / 2 + 0.5), B.FallbackY, 0)
	end
	if pillHit then
		-- behind the pill: a tap on the pill presses the pill, a tap just round it opens the panel too
		local hw, hh = math.max(w, T.Touch), math.max(h, T.Touch)
		local corner = pill.AbsolutePosition - origin
		pillHit.Size = UDim2.fromOffset(hw, hh)
		pillHit.Position = UDim2.fromOffset(math.max(0, corner.X - (hw - w) / 2), math.max(0, corner.Y - (hh - h) / 2))
		pillHit.Visible = pill.Visible
	end
end

local function refreshPill()
	if not pill then return end
	pill.Visible = player:GetAttribute("IsAdmin") == true and player:GetAttribute("MenuOpen") ~= true
		and player:GetAttribute("HudHidden") ~= true
	placePill()
end

local function findRail()
	task.spawn(function()
		local pg = player:WaitForChild("PlayerGui")
		for _ = 1, 60 do
			local ui = pg:FindFirstChild("ProgressUI")
			local r = ui and ui:FindFirstChild("LeftRail", true)
			if r then
				rail = r
				r:GetPropertyChangedSignal("AbsolutePosition"):Connect(placePill)
				r:GetPropertyChangedSignal("AbsoluteSize"):Connect(placePill)
				r:GetPropertyChangedSignal("Visible"):Connect(placePill)
				placePill()
				return
			end
			task.wait(1)
		end
	end)
end

local built = false
local function build()
	if built then return end
	built = true
	gui = UIKit.new("ScreenGui", { Name = "AdminUI", ResetOnSpawn = false, DisplayOrder = 25,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
	pill = UIKit.button(gui, { Name = "AdminButton", Text = "ADMIN", BackgroundColor3 = Admin.Color, Max = 16, Icon = "Crown",
		Size = UDim2.fromOffset(Admin.Button.Width, Admin.Button.Height), ZIndex = 2, Visible = false,
		AnchorPoint = Vector2.new(0.5, 0.5), -- centred from the start: see placePill
		Tooltip = "Admin panel: Coins, items, progress, any world and wave, test tools" })
	pill.Activated:Connect(function() setOpen(not win.Visible) end)
	pillHit = UIKit.new("TextButton", { Name = "AdminButtonHit", Text = "", BackgroundTransparency = 1, AutoButtonColor = false,
		Selectable = false, ZIndex = 1, Visible = false, Size = UDim2.fromOffset(T.Touch, T.Touch) }, gui)
	pillHit.Activated:Connect(function() setOpen(not win.Visible) end)
	pill:GetPropertyChangedSignal("AbsolutePosition"):Connect(placePill)
	buildWindow()
	findRail()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(placePill)

	for _, a in ipairs({ "MenuOpen", "HudHidden" }) do
		player:GetAttributeChangedSignal(a):Connect(refreshPill)
	end
	for _, a in ipairs({ "Coins", "AdminInfiniteCoins", "AdminGod", "InventoryCount", "InventoryMax", "Luck",
		"TurretsPlaced", "TurretLimit", "StructuresPlaced", "StructureLimit" }) do
		player:GetAttributeChangedSignal(a):Connect(update)
	end
	for _, a in ipairs({ "State", "Mode", "Wave", "WorldOrder", "AdminMonsterHealth", "AdminMonsterDamage" }) do
		runState:GetAttributeChangedSignal(a):Connect(update)
	end
	-- the MONSTERS sliders away from x1 (or the wave clock switched off in TOOLS, 2026-12-19): a gold tag on the pill,
	-- so a test setting is never forgotten
	local tag = UIKit.new("Frame", { Name = "MonsterTag", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 3),
		Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = C.Gold, Visible = false,
		ZIndex = 5 }, pill)
	UIKit.corner(tag, 9)
	UIKit.stroke(tag, 2, C.Ink)
	UIKit.new("UIPadding", { PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) }, tag)
	local tagText = UIKit.new("TextLabel", { Name = "Text", BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 18),
		AutomaticSize = Enum.AutomaticSize.X, FontFace = UIKit.Fonts.Display, TextSize = 12, TextColor3 = C.Ink, Text = "",
		ZIndex = 6 }, tag)
	-- centred under the pill: its crown icon pads the pill's left side (UIKit.setIcon "IconPad"), which would push a
	-- child centred on it to the right
	local function placeTag()
		local pad = pill:FindFirstChild("IconPad")
		local off = pad and (pad.PaddingLeft.Offset - pad.PaddingRight.Offset) / 2 or 0
		tag.Position = UDim2.new(0.5, -off, 1, 3)
	end
	local function refreshTag()
		local h, d = monsterMults()
		local parts = {}
		if h ~= 1 then table.insert(parts, "HP " .. multText(h)) end
		if d ~= 1 then table.insert(parts, "DMG " .. multText(d)) end
		if runState:GetAttribute("WaveClockOn") == false then table.insert(parts, "NO CLOCK") end
		tag.Visible = #parts > 0
		tagText.Text = table.concat(parts, "  ")
		placeTag()
	end
	for _, a in ipairs({ "AdminMonsterHealth", "AdminMonsterDamage", "WaveClockOn" }) do
		runState:GetAttributeChangedSignal(a):Connect(refreshTag)
	end
	pill:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() task.defer(placeTag) end) -- (the pad follows the size)
	refreshTag()
	ProfileController.Changed:Connect(update)
	refreshPill()
end

function AdminController:Start()
	local function check()
		if player:GetAttribute("IsAdmin") ~= true then
			refreshPill()
			if win and win.Visible then setOpen(false) end
			return
		end
		build()
		refreshPill()
		if not remote then
			task.spawn(function()
				remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("AdminRequest", 30)
			end)
		end
	end
	player:GetAttributeChangedSignal("IsAdmin"):Connect(check)
	check()
end

return AdminController
