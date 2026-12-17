--!nocheck
-- check_coins_by_wave.luau: prints, as JSON, what Util.CoinsByWave (the admin panel's COINS tab, D32) says each wave
-- of each world pays with a Coin multiplier of 1: { [world Id] = { {kills, clear}, ... waves 1-100 } }.
-- tools/balance/check_coins_by_wave.py compares it with the balance model (model.py Threat.wave).
-- Run from the repo root:  lune run tools/balance/check_coins_by_wave.luau > tools/balance/out/coins_by_wave.json
local L = require("./loader")
local shared, req = L.shared, L.require
local CoinsByWave = req(shared.Util.CoinsByWave)
local Worlds = req(shared.Data.Worlds)
local serde = require("@lune/serde")

local out = {}
for _, w in ipairs(Worlds.List) do
	local rows = {}
	for wave = 1, 100 do
		local k, c = CoinsByWave.Wave(w, wave, 1, 1)
		table.insert(rows, { k, c })
	end
	out[w.Id] = rows
end
print(serde.encode("json", out))
