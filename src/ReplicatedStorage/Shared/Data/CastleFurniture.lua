-- CastleFurniture: colours, themes and rules of the furniture in castle rooms (docs/design-review/castle/BUILD.md part D; user,
-- 2026-12-31: "and also add furniture and decorations and stuff inside, voxel"). The pieces are drawn in Shared.Furniture.<Group>,
-- the maths is Util.CastleFurniture (what stands where), the drawing Controllers.CastleCubes.Decor.
-- Sizes in studs unless a line says cubes.
local hex = Color3.fromHex

return {
	Cube = 0.375, -- a furniture cube (a quarter of the first castle cubes, half of the small ones)
	RugStep = 0.12, -- a rug is one flat layer this high
	Groups = { "Bedroom", "Kitchen", "Library", "Armoury", "Treasury", "Alchemy", "Trophies", "Music", "Garden", "Throne", "Bath", "War",
		"Nursery", "Wizard", "Special", "Walls", "Ceilings", "Rugs", "Small" },
	Folder = "CastleFurniture", -- ReplicatedStorage: the baked meshes (tools/castle/bake_furniture.luau)

	-- Tiers look different in three steps (simple and warm, rich, unreal); what stands in the room follows the exact tier.
	Tiers = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Divine", "Celestial", "Cosmic", "Infinite" },
	RankOf = { 1, 1, 1, 2, 2, 2, 3, 3, 3, 3 },

	-- A kit = the furniture colours that go with a style of castle part. More styles later: give each the kit that suits it.
	KitOf = { Timber = "Timber", Stone = "Stone", Sandstone = "Sandstone", Marble = "Marble" },
	DefaultKit = "Stone",
	-- { simple, rich, unreal } or one colour for all three
	Kits = {
		Timber = {
			wood = { hex("#a85f2e"), hex("#74391f"), hex("#1f5a4a") }, cloth = hex("#d6402f"), accent = hex("#efb63c"),
			rock = hex("#a39a8e"), glow = hex("#a4ff5a"),
		},
		Stone = {
			wood = { hex("#7d5436"), hex("#4d3029"), hex("#2b3476") }, cloth = hex("#2f69d0"), accent = hex("#dfe5f0"),
			rock = hex("#8d919c"), glow = hex("#66e8ff"),
		},
		Sandstone = {
			wood = { hex("#b0562f"), hex("#7c2b26"), hex("#5b2c74") }, cloth = hex("#1b9a94"), accent = hex("#f39a35"),
			rock = hex("#cda06c"), glow = hex("#ffd24d"),
		},
		Marble = {
			wood = { hex("#cda77c"), hex("#6b2d4c"), hex("#efe6fb") }, cloth = hex("#e0577a"), accent = hex("#8c74dd"),
			rock = hex("#ddd4c6"), glow = hex("#ff86e4"),
		},
	},
	ByRank = { trim = { hex("#737b8c"), hex("#f2b42c"), hex("#ffdf86") } }, -- iron, gold, star gold
	Colors = {
		linen = hex("#f3e7cb"), paper = hex("#f8edd0"), white = hex("#f8f5ee"), straw = hex("#eac04e"), ink = hex("#2b2533"),
		red = hex("#db4231"), orange = hex("#f28d2e"), yellow = hex("#ffd440"), green = hex("#62b33c"), leaf = hex("#4c9c40"),
		teal = hex("#2ba296"), blue = hex("#3b78dc"), sky = hex("#93d3f6"), purple = hex("#8b52d2"), pink = hex("#f494b5"),
		brown = hex("#8b5b35"), tan = hex("#d5a270"), skin = hex("#f0b98d"), grey = hex("#9b9ca5"), steel = hex("#b9c3d0"),
		iron = hex("#59607a"), copper = hex("#d37c45"), gold = hex("#f6ba2e"), bone = hex("#f0e8d2"), stone = hex("#a9a49b"),
		soot = hex("#3b3539"), water = hex("#52b8ec"), soil = hex("#5b3b2a"), slime = hex("#74cf45"), dragon = hex("#46b98a"),
		void = hex("#241d52"),
		-- these glow (Neon)
		goo = hex("#86ff4e"), fire = hex("#ff7b1f"), flame = hex("#ffcb3d"), star = hex("#fff3b8"), spark = hex("#93f1ff"),
		heart = hex("#ff5b80"), ember = hex("#ff4a26"), violet = hex("#b57bff"),
	},
	Neon = { glow = true, goo = true, fire = true, flame = true, star = true, spark = true, heart = true, ember = true, violet = true },
	Shade = 0.13, Light = hex("#fff6e0"), Dark = hex("#1d1530"), -- one step ("wood-1") goes this far towards Light or Dark

	Keep = {}, Window = {}, Layout = { }, Limits = {}, Count = {}, Shared = {}, Themes = {},
}
