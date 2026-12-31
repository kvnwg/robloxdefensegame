--!nocheck
-- gamble_tests.luau: the wave gamble (user, 2026-12-31: "u jump ahead 5 levels, and if u lose then u go back 10"): every
-- way a jump can start, be won, be lost and be left, with the game's own RunManager (tools/waves/run_world.luau). From the
-- repo root:  lune run tools/waves/gamble_tests.luau
local R = require("./run_world")
local passed, bad = 0, 0
local function check(name, ok, why)
	if ok then passed += 1 else bad += 1 print("FAIL " .. name .. (why ~= nil and "  (" .. tostring(why) .. ")" or "")) end
end
local function is(name, got, want) check(name, got == want, "got " .. tostring(got) .. ", want " .. tostring(want)) end
local function clean(W, name)
	local p = W.Problems()
	check(name .. ": no errors", #p == 0, table.concat(p, " | "))
end
local function left(W) return math.floor((W.Player:GetAttribute("GambleReadyAt") or 0) - (W.Clock() + 1e6) + 0.5) end

---------------------------------------------------------------- the rules alone
do
	local W = R.Run({ NoStart = true })
	local Ru = W.Rules
	local function ctx(t)
		local c = { Mode = "Run", State = "Intermission", Wave = 20, Players = 1, Now = 100 }
		for k, v in pairs(t) do c[k] = v end
		return Ru.Why(c)
	end
	is("offered after wave 20", ctx({}), nil)
	is("not after wave 10", ctx({ Wave = 10 }), "Early")
	is("after wave 11", ctx({ Wave = 11 }), nil)
	is("after wave 97", ctx({ Wave = 97 }), nil)
	is("not after wave 98", ctx({ Wave = 98 }), "Last")
	is("not after wave 99", ctx({ Wave = 99 }), "Last")
	is("not in the lobby", ctx({ Mode = "Lobby" }), "NoRun")
	is("not in co-op", ctx({ Coop = true }), "Coop")
	is("not with 2 players", ctx({ Players = 2 }), "Coop")
	is("not in a wave", ctx({ State = "Wave" }), "NotBreak")
	is("not after a game over", ctx({ State = "GameOver" }), "NotBreak")
	is("not twice", ctx({ GambleWave = 25 }), "On")
	is("not while a loss plays out", ctx({ GambleHold = true }), "On")
	is("not during the augment pick", ctx({ AugmentPick = true }), "Augment")
	is("not while free rolls hold the wave", ctx({ BuffHold = 3 }), "Hold")
	is("not in the last second of a countdown", ctx({ NextWaveAt = 100.5 }), "Late")
	is("earlier in a countdown", ctx({ NextWaveAt = 104 }), nil)
	for _, t in ipairs({ { 11, 16, 1 }, { 20, 25, 10 }, { 45, 50, 35 }, { 94, 99, 84 }, { 95, 99, 85 }, { 97, 99, 87 } }) do
		local to, back = Ru.Stakes(t[1])
		check(("stakes after wave %d: %d or %d"):format(table.unpack(t)), to == t[2] and back == t[3], to .. ", " .. back)
	end
	check("no odds anywhere", Ru.Odds == nil and Ru.Config().WinChance == nil)
	is("clock", Ru.Clock(299.2), "5:00")
	clean(W, "rules")
end

---------------------------------------------------------------- pressed at wave 20: wave 25 is next; won
do
	local W = R.Run({ Wave = 20 })
	is("break after wave 20", W.A("Wave"), 20)
	is("START names wave 21", W.Rules.NextWave(W.RunState), 21)
	local slots = W.Luck:WaveSlots()
	local r = W.Jump()
	check("taken", r and r.Ok, r and r.Reason)
	is("to 25", W.A("GambleWave"), 25)
	is("back to 10", W.A("GambleBack"), 10)
	is("the run hasn't moved yet", W.A("Wave"), 20)
	is("START names wave 25", W.Rules.NextWave(W.RunState), 25)
	is("the card shows wave 25", W.Rules.ShownWave(W.RunState), 25)
	is("no slot for the press", W.Luck:WaveSlots(), slots)
	is("5 minutes from the press", left(W), 300)
	is("no second jump", (W.Jump() or {}).Reason, "Slow")
	W.Wait(1)
	is("no second jump, later", (W.Jump() or {}).Reason, "On")
	check("the wave starts", W.StartWave())
	is("it is wave 25", W.A("Wave"), 25)
	is("wave 25's own cap", W.Luck:WaveSlots(), slots)
	W.Wait(3)
	check("fought", W.Beat())
	is("beaten", W.A("GambleStep"), "Beat")
	is("the jump is over", W.A("GambleWave"), 0)
	check("the next break", W.Break())
	is("wave 26 is next", W.Rules.NextWave(W.RunState), 26)
	is("the card shows wave 25 still", W.Rules.ShownWave(W.RunState), 25)
	is("records follow the beaten wave", W.Save.Stats.HighestSoloWave, 25)
	is("the slot of wave 25", W.Luck:WaveSlots(), slots + 1)
	is("checkpoint at 25", W.Cp() and W.Cp().Wave, 25)
	check("wave Coins once, for wave 25", table.concat(W.Logged("WaveCleared"), ",") == "25", table.concat(W.Logged("WaveCleared"), ","))
	check("5 minutes from the end", left(W) >= 295 and left(W) <= 300, left(W))
	is("the chip waits", (W.Jump() or {}).Reason, "Cooldown")
	check("wave 26 starts", W.StartWave())
	is("it is wave 26", W.A("Wave"), 26)
	clean(W, "won")
end

---------------------------------------------------------------- lost: down
do
	local W = R.Run({ Wave = 20 })
	W.SecondWind, W.Revives = true, 1
	W.Structures = { "wall", "tower" }
	check("taken", W.Jump().Ok)
	W.StartWave()
	W.Wait(3)
	table.remove(W.Structures) -- the tower falls in the wave
	local lives = W.Lives
	check("monsters are there", W.Enemy:Count() > 0)
	W.Die()
	W.Wait(0.6)
	is("lost", W.A("GambleStep"), "Lost")
	check("it plays out first", W.A("GambleHold") == true and W.A("State") == "Intermission" and not W.Alive())
	is("the card counts to wave 10", W.Rules.ShownWave(W.RunState), 10)
	W.Remotes.RunRequest.OnServerEvent:Fire(W.Player, "NextWave")
	W.Wait(0.3)
	check("no START meanwhile", W.Player:GetAttribute("WaveReady") ~= true)
	check("then the break", W.Break(5))
	check("alive again at the spawn, shielded", W.Alive() and W.Lives == lives + 1 and W.Body:FindFirstChild("ForceField") ~= nil
		and (W.Root.Position - R.rbx.Vector3.new(0, 4, 12)).Magnitude < 0.01)
	is("no monster left", W.Enemy:Count(), 0)
	is("wave 10 is next", W.Rules.NextWave(W.RunState), 10)
	is("no game over", W.Announced("GameOver"), 0)
	is("no revive offer", W.Announced("ReviveOffer"), 0)
	is("the banked revive is kept", W.Revives, 1)
	check("Second Wind is kept", W.SecondWind == true and W.Announced("SecondWind") == 0)
	is("what fell stays fallen, the rest stands", table.concat(W.Structures, ","), "wall")
	is("no record", W.Save.Stats.HighestSoloWave, nil)
	is("no checkpoint", W.Cp(), nil)
	is("no wave Coins", #W.Logged("WaveCleared"), 0)
	check("5 minutes from the loss", left(W) >= 296 and left(W) <= 300, left(W))
	W.Wait(1)
	is("no jump right after", (W.Jump() or {}).Reason, "Early")
	check("wave 10 starts", W.StartWave())
	is("it is wave 10", W.A("Wave"), 10)
	is("the card shows wave 10", W.Rules.ShownWave(W.RunState), 10)
	check("a boss comes", W.Until(function() return W.Announced("BossSpawn") > 0 end, 2))
	W.Beat()
	check("its break", W.Break())
	is("the boss's augment pick is offered (this run never had it)", table.concat(W.Logged("Augment"), ","), "10")
	is("wave 11 is next", W.Rules.NextWave(W.RunState), 11)
	is("the card shows wave 10 then", W.Rules.ShownWave(W.RunState), 10)
	-- a normal wave lost ends the run as before: Second Wind, then the banked revive, then the offer
	W.StartWave() W.Wait(1) W.Die() W.Wait(1)
	is("a normal wave: Second Wind", W.Announced("SecondWind"), 1)
	W.Wait(5) W.Die() W.Wait(1)
	is("then the banked revive", W.Announced("Revived"), 1)
	W.Wait(5) W.Die() W.Wait(1)
	is("then the run is lost", W.A("State"), "GameOver")
	clean(W, "down")
end

---------------------------------------------------------------- lost: the wave clock, alive
do
	local W = R.Run({ Wave = 20 })
	W.Jump()
	W.StartWave()
	W.Wait(2)
	W.Hum.Health = 40
	-- (the bench's monsters can't reach 0:00 by standing still: they hit the wall of time while walking)
	W.Clock_:SetLeft(0.3)
	W.Enemy.ClearStuck = function() return 0 end
	W.Wait(1)
	is("lost by the clock", W.A("GambleStep"), "Lost")
	check("the break", W.Break(5))
	check("moved to the spawn, full health, shield", W.Alive() and math.abs(W.Root.Position.Z - 12) < 0.01 and W.Hum.Health == W.Hum.MaxHealth
		and W.Body:FindFirstChild("ForceField") ~= nil, tostring(W.Root.Position) .. " " .. W.Hum.Health .. "/" .. W.Hum.MaxHealth)
	is("off a manned turret", table.concat(W.Logged("Dismount"), ","), "moved")
	is("no game over", W.Announced("GameOver"), 0)
	is("no EndReason", W.A("EndReason"), "")
	is("wave 10 is next", W.Rules.NextWave(W.RunState), 10)
	is("no clock left running", W.A("WaveClockTotal"), 0)
	W.Wait(4.2)
	check("the shield ends", W.Body:FindFirstChild("ForceField") == nil and W.Body:FindFirstChild("PullShield") == nil)
	-- the same in a normal wave ends the run
	W.StartWave() W.Wait(1) W.Clock_:SetLeft(0.3) W.Wait(1)
	is("a normal wave: the run is lost", W.A("State"), "GameOver")
	is("for the time", W.A("EndReason"), "TimeUp")
	clean(W, "clock")
end

---------------------------------------------------------------- lost in the break after the press; won while dead
do
	local W = R.Run({ Wave = 30 })
	W.Jump()
	W.Wait(1)
	W.Die()
	W.Wait(0.5)
	is("down before the wave starts is lost too", W.A("GambleStep"), "Lost")
	check("the break", W.Break(5))
	is("wave 20 is next", W.Rules.NextWave(W.RunState), 20)
	W.Gamble:ClearCooldown(W.Player)
	check("the next jump", W.Jump().Ok)
	is("from 19 to 24", W.A("GambleWave"), 24)
	W.StartWave()
	W.Until(function() return W.Enemy:Count() >= 4 end, 10)
	W.Wait(1.5)
	W.Enemy:KillAll()
	W.Die() -- the last monster went first
	W.Wait(1)
	is("won: the last monster died first", W.A("GambleStep"), "Beat")
	W.Break()
	is("wave 25 is next", W.Rules.NextWave(W.RunState), 25)
	check("and they come back", W.Until(W.Alive, 7))
	clean(W, "break")
end

---------------------------------------------------------------- dead or refused at the press
do
	local W = R.Run({ Wave = 20 })
	W.Hum.Health = 0
	is("not while down", (W.Jump() or {}).Reason, "Down")
	W.Hum.Health = 10
	W.Wait(1)
	is("another word is refused", W.Remotes.WaveGamble.OnServerInvoke(W.Player, "Flip").Reason, "Unknown")
	W.StartWave()
	is("not in a wave", (W.Jump() or {}).Reason, "NotBreak")
	clean(W, "refused")
end

---------------------------------------------------------------- AUTO WAVE: a jump starts the countdown again
do
	local W = R.Run({ Wave = 20 })
	W.Player:SetAttribute("AutoWaveOn", true)
	W.Wait(3)
	local before = W.A("NextWaveAt")
	check("it counts down", before > 0)
	W.Jump()
	W.Wait(0.5)
	check("a whole break again", W.A("NextWaveAt") - (W.Clock() + 1e6) > 14, W.A("NextWaveAt") - (W.Clock() + 1e6))
	check("the wave starts by itself", W.Until(function() return W.A("WaveLive") == true end, 17))
	is("wave 25", W.A("Wave"), 25)
	W.Die()
	W.Wait(0.5)
	check("lost", W.A("GambleStep") == "Lost")
	check("and goes on by itself", W.Until(function() return W.A("WaveLive") == true end, 12))
	is("at wave 10", W.A("Wave"), 10)
	clean(W, "auto")
end

---------------------------------------------------------------- checkpoints: leaving is losing
local function copy(t)
	if type(t) ~= "table" then return t end
	local out = {}
	for k, v in pairs(t) do out[k] = copy(v) end
	return out
end
local function shape(cp) return cp and (cp.Wave .. "/" .. cp.Peak .. "/" .. table.concat(cp.Placed, "+")) or "none" end
do
	-- this run's own checkpoint (25), pressed after 27: the checkpoint waits where a loss lands
	local W = R.Run({ Wave = 24 })
	W.Structures = { "a", "b" }
	W.StartWave() W.Wait(1) W.Beat() W.Break()
	is("checkpoint 25", shape(W.Cp()), "25/0/a+b")
	W.StartWave() W.Wait(1) W.Beat() W.Break()
	W.StartWave() W.Wait(1) W.Beat() W.Break()
	W.Structures = { "a", "b", "c" }
	W.Jump()
	W.Wait(0.3)
	is("moved at the press: CONTINUE would start wave 17", shape(W.Cp()), "16/27/a+b+c")
	W.StartWave()
	is("and in the wave", shape(W.Cp()), "16/27/a+b+c")
	local gone = copy(W.Save) -- (a player who leaves here: below)
	-- lost: saved again as things stand
	W.Structures = { "a" }
	W.Die() W.Break(6)
	is("lost: the same wave, what is left", shape(W.Cp()), "16/27/a")
	is("wave 17 is next", W.Rules.NextWave(W.RunState), 17)
	is("the slot stays", W.Luck:WaveSlots(), 1)
	-- won from here: nothing passed a checkpoint wave, so the one from before the press comes back
	W.Structures = { "a", "z" }
	W.StartWave() W.Wait(1) W.Beat() W.Break()
	W.Gamble:ClearCooldown(W.Player)
	check("17 to 22", W.Jump().Ok and W.A("GambleWave") == 22)
	W.Wait(0.3)
	is("moved to 6", shape(W.Cp()), "6/27/a+z")
	W.StartWave() W.Wait(1) W.Beat() W.Break()
	is("won: the checkpoint of before is back", shape(W.Cp()), "16/27/a")
	-- and over a checkpoint wave (23 to 28): saved where the run is
	W.StartWave() W.Wait(1) W.Beat() W.Break()
	W.Gamble:ClearCooldown(W.Player)
	check("23 to 28", W.Jump().Ok and W.A("GambleWave") == 28)
	W.StartWave() W.Wait(1) W.Beat() W.Break() W.Wait(0.2)
	is("won over wave 25: saved at 28", shape(W.Cp()), "28/27/a+z")
	clean(W, "checkpoint")
	-- the player who left in that wave: another server, the save of then
	local V = R.Run({ Save = gone, Continue = true })
	is("CONTINUE after leaving: the break before wave 17", V.Rules.NextWave(V.RunState), 17)
	is("what stood", table.concat(V.Structures, ","), "a,b,c")
	is("the slot of wave 25 is kept", V.Luck:WaveSlots(), 1)
	check("the cooldown is kept", left(V) > 200, left(V))
	V.Wait(1)
	is("so no new jump", (V.Jump() or {}).Reason, "Cooldown")
	clean(V, "continue")
end
do
	-- an older run's checkpoint is not this run's
	local older = { Wave = 75, Inventory = {}, Placed = { "old" }, Augments = {}, Peak = 75, AugmentsUpTo = 70 }
	local W = R.Run({ Wave = 20, Save = { Checkpoints = { ["1"] = older } } })
	W.Jump() W.Wait(0.3)
	check("an older run's checkpoint stays at the press", W.Cp() == older)
	W.StartWave() W.Wait(1) W.Die() W.Break(6)
	check("and after the loss", W.Cp() == older)
	-- continued from it, it is
	local V = R.Run({ Save = { Checkpoints = { ["1"] = older } }, Continue = true })
	is("continued after 75", V.Rules.NextWave(V.RunState), 76)
	V.Jump() V.Wait(0.3)
	is("continued, it is moved", V.Cp().Wave, 64)
	V.StartWave() V.Wait(1) V.Die() V.Break(6)
	is("wave 65 is next", V.Rules.NextWave(V.RunState), 65)
	is("all 3 slots stay", V.Luck:WaveSlots(), 3)
	V.StartWave() V.Wait(1) V.Beat() V.Break()
	for w = 66, 70 do V.StartWave() V.Wait(1) V.Beat() V.Break() end
	is("the pick of wave 70 was taken before: not again", #V.Logged("Augment"), 0)
	clean(W, "older") clean(V, "older, continued")
end

---------------------------------------------------------------- admin tools, a stopped run, a new run
do
	local W = R.Run({ Wave = 20 })
	local ok, text = W.Debug("GambleLose")
	check("lose needs a jump", ok == false and text ~= nil)
	W.Jump()
	ok, text = W.Debug("GambleBeat")
	check("beat needs the wave", ok == false and text ~= nil)
	W.StartWave() W.Wait(1)
	check("beat", (W.Debug("GambleBeat")))
	W.Break()
	is("beaten: wave 26 next", W.Rules.NextWave(W.RunState), 26)
	is("the chip waits", (W.Jump() or {}).Reason, "Cooldown")
	W.Wait(1)
	check("ready now", (W.Debug("GambleReady")))
	check("jumps again", W.Jump().Ok)
	is("to 30, a boss", W.A("GambleWave"), 30)
	W.StartWave() W.Wait(1)
	check("lose", (W.Debug("GambleLose")))
	W.Break(6)
	is("wave 15 is next", W.Rules.NextWave(W.RunState), 15)
	-- an admin jump away: neither
	W.Debug("GambleReady") W.Wait(1) W.Jump()
	W.StartWave() W.Wait(1)
	local best = W.Save.Stats.HighestSoloWave
	W.Debug("SetWave", 40)
	W.Until(function() return W.A("Wave") == 40 end, 5)
	is("an admin jump ends it", W.A("GambleStep"), "Void")
	is("nothing counted", W.Save.Stats.HighestSoloWave, best)
	W.Beat() W.Break()
	W.Debug("GambleReady") W.Wait(1) W.Jump()
	is("a jump is on", W.A("GambleWave"), 45)
	W.Run:StopToIdle()
	is("back to the lobby: none", W.A("GambleWave"), 0)
	W.Wait(2)
	R.rbx.task.spawn(function() W.Run:StartRun({}) end)
	W.Break(10)
	is("a new run starts at wave 1", W.Rules.NextWave(W.RunState), 1)
	is("the card shows 0 as before", W.Rules.ShownWave(W.RunState), 0)
	clean(W, "admin")
end

---------------------------------------------------------------- the last waves
do
	local W = R.Run({ Wave = 97 })
	check("97 to 99", W.Jump().Ok and W.A("GambleWave") == 99)
	W.StartWave() W.Wait(1) W.Beat() W.Break()
	is("the final wave is played", W.Rules.NextWave(W.RunState), 100)
	W.Debug("GambleReady") W.Wait(1)
	is("no jump over it", (W.Jump() or {}).Reason, "Last")
	clean(W, "last")
end

print(("gamble_tests: %d passed, %d failed"):format(passed, bad))
if bad > 0 then error("failed", 0) end
