local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DebugController = {}

function DebugController:Start()
	local runState = ReplicatedStorage:WaitForChild("RunState")
	local request = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("DebugRequest")
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("DebugPanel")
	local toggle = gui:WaitForChild("ToggleButton")
	local list = gui:WaitForChild("Buttons")

	local actions = {
		["Kill all"] = { "KillAll" },
		["+1 wave"] = { "SkipWaves", 1 },
		["+5 waves"] = { "SkipWaves", 5 },
		["Next boss"] = { "SkipToBoss" },
		["Hurt me 25%"] = { "HurtPlayers", 0.25 },
		["Kill me"] = { "HurtPlayers", 1 },
		["Toggle night"] = { "ToggleNight" },
		["Man nearest turret"] = { "ManNearest" }, -- manning: get on your nearest turret
		["Man log"] = { "ManLog", 30 }, -- manning: shots/s and damage/shot, on its own vs manned (press again to print now)
		["Break structure"] = { "BreakStructure" },
		["Hit structure 30%"] = { "HitStructure", 0.3 },
		["Stack kit"] = { "StackKit" },
		["Stack report"] = { "StackReport" },
		["+1K coins"] = { "AddCoins", 1000 },
		["Run stats"] = { "RunStats" }, -- prints every player's Run Stats to the Output
		["Luck x1M"] = { "LuckBoost", 1e6 },
		["Potion drops 100%"] = { "PotionChance" },
		["Drop Luck potion"] = { "DropPotion", "Luck" },
		["Drop Speed potion"] = { "DropPotion", "RollSpeed" },
		["Pull 1K"] = { "ForcePull", 1e3 },
		["Pull 10K"] = { "ForcePull", 1e4 },
		["Pull 1M"] = { "ForcePull", 1e6 },
		["Pull 1B"] = { "ForcePull", 1e9 },
		["Give meta"] = { "GiveMeta" },
		["Unlock worlds"] = { "UnlockWorlds" },
		["+5 rebirth pts"] = { "GiveRebirthPoints", 5 },
		["Daily day 7"] = { "DailyDay", 7 },
		["Hit stop log"] = { "WatchHitReact", "3" }, -- logs the nearest monster's speed while your turrets hit it
		["Hit stop poke"] = { "WatchHitReact", "3 poke" }, -- the same, poking it every 0.1 s (steady fire)
		["Hit stop boss"] = { "WatchHitReact", "4 poke boss" }, -- the same for the nearest boss
		-- rolling only during waves (2026-12-16): Nonstop Rolling on / off, one Output line per roll, buff at 3 rolls
		["Nonstop pass"] = { "TogglePass", "NonstopRolling" },
		["Roll log"] = { "RollLog" },
		["Buff 3"] = { "FirstRoundBuff", 3 },
		-- Upgrades screen and the Magnet branch (2026-12-16)
		["+1M coins"] = { "AddCoins", 1e6 },
		["Reset upgrades"] = { "SetUpgrade", "All 0" },
		["Magnet 0"] = { "SetUpgrade", "Magnet 0" },
		["Magnet 3"] = { "SetUpgrade", "Magnet 3" },
		["Magnet 6"] = { "SetUpgrade", "Magnet 6" },
		["Gold ring"] = { "GoldRing" },
		-- Barracks (2026-12-16): every barracks into your bag, the squads to the Output, squads x3 (frame times; press
		-- again to stop), every soldier removed
		["Barracks kit"] = { "BarracksKit" },
		["Soldier report"] = { "SoldierReport" },
		["Soldier stress"] = { "SoldierStress", 3 },
		["Clear soldiers"] = { "ClearSoldiers" },
	}
	for label, args in pairs(actions) do
		task.spawn(function() -- one missing button must not hold up the others
			local b = list:WaitForChild("Btn_" .. label, 10)
			if not b then
				warn("[DebugController] no button Btn_" .. label .. " in StarterGui.DebugPanel")
				return
			end
			b.Activated:Connect(function()
				request:FireServer(table.unpack(args))
			end)
		end)
	end

	toggle.Activated:Connect(function()
		list.Visible = not list.Visible
	end)

	local function refresh()
		gui.Enabled = runState:GetAttribute("IsStudio") == true
	end
	runState:GetAttributeChangedSignal("IsStudio"):Connect(refresh)
	refresh()
end

return DebugController
