--!nocheck
-- start_dice_tests.luau: the dice a new player starts with (user, 2027-01-01: "i thinik u just gotta decrease their starting
-- luck buddy"): a new profile, a rebirth and every kind of older save, with the game's own ProgressionService, LuckService
-- and Wallet (tools/waves/run_world.luau). From the repo root:  lune run tools/waves/start_dice_tests.luau
local R = require("./run_world")
local passed, bad = 0, 0
local function check(name, ok, why)
	if ok then passed += 1 else bad += 1 print("FAIL " .. name .. (why ~= nil and "  (" .. tostring(why) .. ")" or "")) end
end
local function is(name, got, want) check(name, got == want, "got " .. tostring(got) .. ", want " .. tostring(want)) end

local function copy(t)
	if type(t) ~= "table" then return t end
	local out = {}
	for k, v in pairs(t) do out[k] = copy(v) end
	return out
end
local function world(save)
	local W = R.Run({ NoStart = true, Save = save })
	W.Dice = W.req("ReplicatedStorage/Shared/Data/Dice")
	W.Tree = W.req("ReplicatedStorage/Shared/Data/UpgradeTree")
	W.Template = W.req("ServerScriptService/Services/ProfileTemplate")
	return W
end
local function owned(W, d)
	local out = {}
	for _, die in ipairs(W.Dice.List) do if d.OwnedDice[die.Id] then table.insert(out, die.Id) end end
	return table.concat(out, " ")
end

---------------------------------------------------------------- a new profile
do
	local W = world()
	local T = W.Template
	is("starts on", T.EquippedDie, "Wooden")
	is("owns", owned(W, T), "Wooden")
	is("at x1 Luck", W.Dice.ById[T.EquippedDie].Luck, 1)
	check("its Coins buy no die", T.Coins < W.Dice.ById.Stone.Price, T.Coins)
	check("its Coins buy no Luck", T.Coins < W.Tree.CostFor("Luck", 1), W.Tree.CostFor("Luck", 1))
	local some = false
	for _, b in ipairs(W.Tree.List) do some = some or (not b.From and W.Tree.CostFor(b.Id, 1) <= T.Coins) end
	check("but something", some)
	for i = 2, #W.Dice.List do
		local a, b = W.Dice.List[i - 1], W.Dice.List[i]
		check(b.Id .. " costs more than " .. a.Id, b.Price > a.Price)
		check(b.Id .. ": a step of about x8 at most", a.Price == 0 or b.Price / a.Price <= 8.5, b.Price / math.max(a.Price, 1))
	end
	check("two calls, two tables", W.Dice.StartOwned() ~= W.Dice.StartOwned())
end

---------------------------------------------------------------- a load never takes anything
for _, c in ipairs({
	{ "a save from the Iron start", { Wooden = true, Stone = true, Iron = true }, "Iron", "Iron", "Wooden Stone Iron" },
	{ "one that equipped Wooden itself", { Wooden = true, Stone = true, Iron = true }, "Wooden", "Wooden", "Wooden Stone Iron" },
	{ "one with better dice", { Wooden = true, Stone = true, Iron = true, Gold = true, Ruby = true }, "Ruby", "Ruby", "Wooden Stone Iron Gold Ruby" },
	{ "one from before the Iron start", { Wooden = true }, "Wooden", "Wooden", "Wooden" },
	{ "no die equipped", { Wooden = true, Stone = true, Iron = true, Gold = true }, false, "Gold", "Wooden Stone Iron Gold", true },
	{ "an unknown die equipped", { Wooden = true, Iron = true }, "Banana", "Iron", "Wooden Iron", true },
	{ "no dice at all", {}, false, "Wooden", "Wooden", true },
}) do
	local W = world({ OwnedDice = copy(c[2]), EquippedDie = c[3] or nil })
	if not c[3] then W.Save.EquippedDie = nil end
	local changed = W.Progress:EnsureStartDice(W.Player)
	is(c[1] .. ": equipped", W.Save.EquippedDie, c[4])
	is(c[1] .. ": owned", owned(W, W.Save), c[5])
	is(c[1] .. ": changed", changed, c[6] == true)
	is(c[1] .. ": the second load changes nothing", W.Progress:EnsureStartDice(W.Player), false)
end

---------------------------------------------------------------- the first dice in the shop, and a rebirth
do
	local W = world()
	local T, d = W.Template, W.Save
	for k, v in pairs(T) do d[k] = copy(v) end
	W.RunState:SetAttribute("State", "Idle")
	is("Luck at the start", W.Luck:GetLuck(W.Player), 1)
	local ok, why = W.Progress:Shop(W.Player, "BuyDie", "Stone")
	check("the starting Coins don't buy Stone", not ok, why)
	d.Coins = W.Dice.ById.Stone.Price
	check("Stone for its price", (W.Progress:Shop(W.Player, "BuyDie", "Stone")))
	is("it is equipped", d.EquippedDie, "Stone")
	is("and paid", d.Coins, 0)
	is("Luck on Stone", W.Luck:GetLuck(W.Player), 2)
	d.Coins = W.Dice.ById.Iron.Price
	check("Iron for its price", (W.Progress:Shop(W.Player, "BuyDie", "Iron")))
	is("Luck on Iron", W.Luck:GetLuck(W.Player), 5)
	d.Stats.HighestSoloWave, d.Upgrades.Luck = 50, 2
	check("the first rebirth", (W.Progress:Shop(W.Player, "Rebirth")))
	is("a rebirth leaves", owned(W, d), "Wooden")
	is("equipped after it", d.EquippedDie, "Wooden")
	is("Coins after it", d.Coins, 0)
	is("Luck after it: the rebirth's own", W.Luck:GetLuck(W.Player), 1 + W.GC.Rebirth.LuckPerRebirth)
end

---------------------------------------------------------------- the debug action for it
do
	local W = world({ OwnedDice = { Wooden = true, Gold = true }, EquippedDie = "Wooden" })
	W.Debug("OldSaveDice")
	is("OldSaveDice: Iron stays equipped", W.Save.EquippedDie, "Iron")
	is("OldSaveDice: all kept", owned(W, W.Save), "Wooden Stone Iron Gold")
	local p = W.Problems()
	check("no errors", #p == 0, table.concat(p, " | "))
end

print(("start_dice_tests: %d passed, %d failed"):format(passed, bad))
if bad > 0 then error("failed", 0) end
