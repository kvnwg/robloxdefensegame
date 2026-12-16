-- StructureKits: Creator Store models that give our structures their look (user 2026-12-16: "also use roblox assets
-- for really nice structures that we can use"). The shortlist and why: docs/design-review/structure-assets/SHORTLIST.md.
-- How to store, judge and switch them on: docs/design-review/structure-assets/BRIEF.md.
--
-- OFF until the PC session has stored the kits in ReplicatedStorage.StructureKits and they beat our code-built look in
-- the in-context screenshots. Off, or with no kit for an item, or with the kit missing, every structure stays exactly as
-- ItemModels builds it today. Used by Util.StructureKits (ItemModels calls StructureKits.Dress).
return {
	Enabled = false,
	Folder = "StructureKits", -- ReplicatedStorage.<Folder>.<KitName>: one cleaned Model per kit piece

	-- The kit pieces, by the name of their Model in ReplicatedStorage.StructureKits. Fields (all optional):
	--   Asset     the Creator Store id it came from (credits, and to find it again)
	--   Piece     its name in that pack
	--   Yaw       degrees about Y that turn its front (door, open side) to -Z, the front of our structures
	--   Fit       "Footprint" (default: as big as fits the box's X and Z), "Width" (X only, for walls: the
	--             thickness may stick out), "Depth" (Z only) or "Height" (the box's height)
	--   Fill      share of the box it fills (default 1)
	--   MaxHeight the most of the box's height it may reach (default MaxHeight below); roofs and towers may rise
	--             above the box, but turrets on roof slots sit at the box's top
	--   MinScale, MaxScale  limits on the uniform scale
	--   Lift      studs up from the box's floor; Offset = Vector3 nudge in the box's frame
	--   Paint     { [name of a part or of a folder/model in the kit] = palette key or Color3 }. Palette keys come from
	--             ItemModels look(): "Main", "Frame", "Trim", "Accent", "Item" (the item's own colour)
	--   PaintMaterial  true: also take the palette's material ("MainMat", ...)
	--   Hide      "Visual" (default: hide the code-built look; its parts keep colliding) or "None" (add on top)
	--   Keep      names of code-built parts that stay visible ("Banner*" = every name starting with Banner);
	--             default Keep below. Neon parts stay too (KeepNeon)
	Kits = {
		-- Example, once the piece is stored under this name (free sampler 103418393425079, "Castle Keep"):
		-- RTS_CastleKeep = { Asset = 103418393425079, Piece = "Castle Keep", Yaw = 0, Fit = "Footprint", MaxHeight = 1.3 },
	},

	-- Which kit dresses which structure:
	Items = {}, -- [item Id] = KitName, or false to keep that item code-built (wins over ByKind)
	ByKind = {}, -- [Kind] = { [rarity Order 1-10] = KitName }: the entry at the item's tier, else the nearest below
	-- Fortress rooms (Epic and rarer walls, barricades and rooms, GameConfig.Placement.Fortress), per room role:
	Fortress = {
		Keep = {}, -- [rarity Order] = KitName
		Tower = {},
		Room = {},
	},

	Paint = { TeamColor = "Main" }, -- default Paint: the pack's recolourable parts take the style colour
	Keep = { "Floor" }, -- default Keep: a fortress room's floor slab stays (its rubble copies it when the room falls)
	KeepNeon = true, -- tier accents and glows (Neon parts) stay visible
	MaxHeight = 1.5,
	ShadowMinVolume = 4, -- kit parts smaller than this (studs^3) cast no shadow, as ItemModels part()
}
