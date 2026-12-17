-- Icons: every UI icon image in one place so they can be swapped without touching UI code.
-- Source: free Creator Store model "[Premium] Game UI Icon Pack - 400+ Icons" (asset 109088114704442,
-- creator srperxxit). Values are image ids (rbxassetid). Keys without an image fall back to Emoji[key].
-- UIKit.icon(parent, key) / UIKit.button{ Icon = key } read this table.
local function img(id)
	return "rbxassetid://" .. id
end

local Icons = {
	-- currencies / stats
	Coin = img(137646297325867), -- gold crown coin (Coins, per run)
	Cash = img(95130729662436), -- green bills (unused since Coins became the one currency, D17)
	Luck = img(96567712927916), -- clover bag
	Chain = img(113856927759108), -- flame (Luck chain multiplier)
	ChainHot = img(83515257798338), -- rainbow flame (big chains)
	Wave = img(78388020726346), -- sword
	Boss = img(90794513937909), -- skull crown
	Core = img(73602844101757), -- heart shield
	Heart = img(104809202697928), -- red heart (health)
	Enemies = img(84930470927538), -- purple skull
	Sun = img(102825976771515),
	Moon = img(109936921929301),
	Timer = img(140225791016280), -- sparkle

	-- roll bar
	Roll = img(139543386523174), -- rainbow gem
	Bag = img(109137267982455), -- backpack
	Build = img(74791436740003), -- stone wall shield
	Odds = img(82684873953318), -- scroll
	Auto = img(122539273874610), -- infinity bolt
	Free = img(91413833529688), -- gift

	-- menu
	Dice = img(115128146233557), -- rainbow star
	Upgrades = img(84677047010769), -- star with up arrow
	Index = img(127843612842332), -- scroll with a star (the old 84646638134740 was a teddy bear)
	Spin = img(90201185853372), -- rainbow orb
	Shop = img(118219727069170), -- VIP gift
	Rebirth = img(97233257644457), -- winged halo orb
	Settings = img(95172685851129), -- glossy 3D gear (free Creator Store decal 109355848827921, picked 2026-12-14 to match the pack)
	Augment = img(140225791016280), -- sparkle
	Potion = img(119626681941092), -- clover potion (Luck potion)
	Boosts = img(119626681941092), -- the Boosts menu button
	PotionLuck = img(119626681941092), -- green clover potion
	PotionSuperLuck = img(118538407357626), -- rainbow star potion
	PotionCash = img(139761351536323), -- gold coin potion
	PotionSpeed = img(89259174786882), -- blue lightning potion
	PotionMutation = img(98683775634164), -- rainbow gem potion
	SpinTicket = img(90201185853372), -- the Lucky Spin orb (an extra spin)
	FreeRebirth = img(97233257644457), -- the Rebirth orb
	Daily = img(91413833529688), -- red gift (Daily Rewards)
	Revive = img(96550423654932), -- winged heart
	Pass = img(110023012332971), -- VIP crown
	Crown = img(132699131148891), -- party leader
	Trophy = img(80743552647520),
	-- cartoon steel sword (free Creator Store decal 72415864157265, "Cartoon Steel Sword Icon (512px)", original art,
	-- free for commercial use; picked 2026-12-15 over the pack's fire sword, which looked AI-made: docs/design-review/sword-icon)
	Play = img(113064025143055),
	Lock = img(118256402078728), -- locked chest
	Lobby = img(132699131148891),

	-- items / actions
	Sell = img(88692586873960), -- coin bag
	CollectAll = img(88692586873960), -- the same coin bag: the Collect All pass and its HUD icon (D31)
	Place = img(74791436740003),
	Equip = img(78388020726346),
	Trait = img(96828877743652), -- bolt scroll
	Reroll = img(93182917198996), -- tornado
	Rotate = img(93182917198996),
	-- the pack has no magnet: the tornado pulling leaves in reads as a pull (the Magnet upgrade: gold pickup range)
	Magnet = img(93182917198996),
	Speed = img(110607300446835), -- lightning (the Walkspeed upgrade; was a shoe emoji)
	Mutation = img(137396896528609), -- void gem
	Turret = img(84102231281632), -- star shield
	Structure = img(74791436740003),
	Damage = img(113064025143055), -- the same cartoon sword as Play
	FireRate = img(110607300446835), -- lightning
	Range = img(140225791016280),
	Kills = img(84930470927538),
	Warning = img(137256859694938),

	-- weather hazards
	Heat = img(102825976771515),
	Frost = img(128499653645976), -- snowflake
	Poison = img(84930470927538),
	Wind = img(80953420331404),
}

-- Fallbacks (used when an image id above is empty)
Icons.Emoji = {
	Settings = "\u{2699}\u{FE0F}",
	Close = "X", -- the display font has no ✕ glyph (it drew an empty box)
	Music = "\u{1F3B5}",
	Sfx = "\u{1F50A}",
}

-- aliases used by panels/toasts
Icons.Gift = Icons.Gift or Icons.Shop
Icons.Star = Icons.Star or Icons.Trophy

return Icons
