-- CoinDrops: Coins from kills land on the ground as gold that you walk over to collect (user 2026-12-16: "money
-- shouldn't go directly into ur pocket. u should have to go collect the gold on the ground.").
-- Server: CoinDropService (piles, pickups, life). Client: CoinDropController (the gold, the pull into you).
return {
	Enabled = true,

	-- server
	PickupRadius = 9, -- studs (flat) from your character: every pile this close is yours (the gold flies into you)
	PickupHeight = 14, -- and at most this far above or below you
	MergeRadius = 7, -- a drop this close to one of your piles joins it (the pile grows)
	MaxPiles = 80, -- per player; past it a drop joins your nearest pile
	LifeSeconds = 90, -- a pile vanishes this long after its last drop (gold not picked up is lost)
	CheckRate = 10, -- pickup checks a second
	ClearCollects = true, -- a world clear pays the gold still on the ground; any other run end loses it

	-- client look: a small stack of coins lying flat with one upright coin spinning and bobbing over it
	Coin = { Diameter = 1.5, Thickness = 0.3, Color = Color3.fromRGB(255, 205, 60), Rim = Color3.fromRGB(214, 140, 18) },
	TopCoin = { Diameter = 2.1, Hover = 2.2, Bob = 0.4, BobSeconds = 1.7, SpinSpeed = 3.2 },
	-- coins in the stack: 1 + log2(amount / the average drop), at most StackMax (a merged pile looks bigger)
	StackMax = 9,
	BlinkSeconds = 8, -- the last seconds of a pile's life it blinks
	Sparkle = { Rate = 1.2, Color = Color3.fromRGB(255, 236, 150) }, -- a few sparkles rise from every pile
	Marker = { Beyond = 45, Size = 26 }, -- a coin marker over piles farther than Beyond studs, so you can find them
	-- collecting: the coins hop up and fly into you, then the Coin chip counts up (CoinFlyController)
	-- Far piles fly longer and arc higher (the Magnet reaches 72 studs since 2026-12-17): Seconds + PerStud x the
	-- distance, at most MaxSeconds; Hop + HopPerStud x the distance, at most MaxHop.
	Fly = { Seconds = 0.32, PerStud = 0.0055, MaxSeconds = 0.7, Hop = 3.5, HopPerStud = 0.07, MaxHop = 8,
		-- Collect All (D31): the gold of the whole map streams in, nearest first (each pile waits StaggerPerStud x its
		-- distance, at most Stagger seconds), on longer flights and higher arcs
		All = { Seconds = 0.45, PerStud = 0.004, MaxSeconds = 1.1, Hop = 6, HopPerStud = 0.06, MaxHop = 20,
			StaggerPerStud = 0.003, Stagger = 0.5 } },
	Pop = { Rise = 4, Seconds = 0.9 }, -- the "+N" over the spot
	-- the coins clink as each pile's gold reaches you (Audio.Sfx.GoldPickup; user 2026-12-18, "like a coins clinking sound"):
	-- at most one every Gap s (piles arriving together wait their turn, at most Queue of them); in a quick run each clink
	-- is StepUp higher (at most MaxUp; a run ends after Reset s without one); a bigger pile is louder: Volume + PerDouble
	-- per doubling of its size over the average drop, within MinVolume to MaxVolume. The old Coin chime is held while
	-- gold comes in (AudioController.HoldCoinChime, HoldSeconds).
	Sound = { Gap = 0.07, StepUp = 0.025, MaxUp = 0.2, Reset = 0.6, Volume = 0.85, PerDouble = 0.08, MinVolume = 0.7,
		MaxVolume = 1.15, HoldSeconds = 1, Queue = 6 },
}
