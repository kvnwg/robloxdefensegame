-- CastleBuild: the numbers of the castle's build screen (castle step 2, docs/design-review/castle/BUILD.md part G). Colours, corners,
-- strokes and type come from UIKit.T; what is here is only this screen's. Used by Util.CastlePreview and the controllers
-- CastleBuildController (what you do), CastleBuildUI (the buttons), CastleGhost (what is drawn at the castle), CastleMirror.
-- Pixels are at UIKit.hudScale 1; studs and seconds as they are.
return {
	-- what is worked out before a part is placed (Util.CastlePreview)
	Preview = {
		RowFrom = 12, -- studs one has to pull before a wall becomes a row
		RowKeep = 0.06, -- how much nearer another direction has to be before a row swings over to it
		RowRound = 0.35, -- a part of the row appears when the pointer is this far (of a part) before its end
		RowMost = 24, -- parts in one row
		PegFoot = 4, PegEvery = 9, PegHigh = 6, -- the marks where a turret can hang: for a turret this wide, so far apart, so high
		TurnReach = 3, -- steps a part may shift when it is turned where it stands
	},
	-- how the screen is worked (CastleBuildController)
	Work = {
		Quiet = 0.45, -- seconds after one is placed until the next ghost shows where the pointer still is (at once when it moves)
		Budget = 0.0025, -- seconds a frame for working out the ways
		Rest = 0.05, -- the ghost stood this long: now its ways are worked out
		Move = 0.3, -- studs the pointer has to move before the spot is looked for again
		Pull = 8, -- pixels: less is a click, not a drag
		Reach = 600, -- studs the pointer reaches
		Wait = 4, -- seconds until a part the server never sent is given up
		Gap = 0.1, -- seconds between two requests (a little more than GameConfig.Castle.RequestGap)
		Confirm = 3, -- seconds TAKE DOWN waits for the second press when more than one part comes down
		Twice = 0.6, -- seconds after BUILD IT in which a second press isn't STOP
		Pointer = 0.44, -- gamepad: the middle of the screen, this far down
	},
	Ghost = {
		Slide = 0.08, -- seconds the ghost takes to where it clicks on (it is all but there)
		Grow = 0.14, From = 0.7, -- a part of a row, a frame, a mark comes out of its middle: seconds, from this size on
		-- where it can go it looks like the real thing in a green line, where it can't it is red all over
		Good = { See = 0.22, Tint = 0.1, Fill = 0.93 }, -- how see-through it is, how much green is in its colours, Highlight.FillTransparency
		Bad = { See = 0.3, Tint = 0.6, Fill = 0.75 },
		Later = { See = 0.66, Tint = 0.45, Fill = 1 }, -- of a saved castle: there is no room for it yet (white, a thin line)
		Other = { See = 0.78, Tint = 0.6, Fill = 0.94, Pale = 0.2, Line = 0.1, Slide = 0.16 }, -- what another player has in their hand, in that player's colour (Line: how see-through the line round it is; Slide: seconds, it comes in steps)
		Door = 0.42, Reveal = 0.3, Open = 0.62, -- studs: how thick the frame of a doorway is, how far it stands out of the wall; how see-through the light in it is
		Peg = 1.1, PegOut = 0.35, PegSee = 0.15, -- a mark for a turret (a small one, white): studs wide, studs thick its plate
		Cross = 3, CrossThick = 0.55, -- the mark where there is no way
	},
	-- a saved castle over the place where it goes: its parts come up one after the other, and all of it swings round when it is turned
	Design = { Each = 0.014, Swing = 0.26 }, -- seconds between two parts, of a turn
	Hands = { Every = 0.12, Name = 19, TouchName = 15 }, -- what is in your hand goes to the others at most so often (seconds); how big a name is
	Land = {
		Drop = 5, Seconds = 0.16, Each = 0.035, -- studs a part drops, seconds it takes, seconds between two of a row
		Squash = 0.07, Down = 0.05, Up = 0.12, -- how much it gives, seconds down and up again
		Ways = 1.15, WaysIn = 0.12, -- seconds the ways it opened shine, seconds a frame takes to come
		No = 0.35, -- seconds a refused part takes to go
		Shake = 0.12, -- how much of a shake: CameraShakeController.Shake
	},
	-- the camera over the castle (Util.CastleView, Controllers.CastleCamera); V or the button beside the floors: on foot and back
	View = {
		Zoom = { First = 58, Min = 14, Max = 150 }, Steps = { 30, 60, 110 }, -- studs from the point it flies round; Steps: gamepad, the right stick pressed
		Pitch = { First = -34, Low = -4, High = -86 }, -- degrees
		Fit = { Wide = 0.7, Up = 0.62, Down = 0.42, Saved = 0.46 }, -- a castle that stands fits in this share of the screen when it opens (the shelf is below); Saved: Up for a saved one (under the pin where the monsters come from)
		Over = 4, -- studs the point lies over the ground, or over the floor one builds on
		Reach = 115, -- studs from the map centre that point may go
		Speed = 0.9, Slowest = 24, Fast = 2, -- how much of its distance it flies a second, studs a second at least, times with Shift
		Soft = 12, Follow = 14, Rise = 9, -- how fast it starts and stops, zooms, goes up a floor (share a second, exponential)
		Mouse = 0.32, Touch = 0.4, Pad = 130, Wheel = 1.16, PadZoom = 2.2, -- degrees a pixel; degrees a second; times a notch; times a second
		In = 0.45, Out = 0.35, -- seconds it takes to go up and to come back
		Before = 6, -- phone: the first ghost hangs so many studs before the castle
		Clear = 3, -- studs it stays before a hill
		Again = 4, -- opened again it is where one left it, unless the castle has so many parts more or fewer by now
		Through = 4, -- a part the camera is this close to (studs) or inside of turns see-through and isn't pointed at
	},
	Fade = { Above = 0.88, Carry = 0.72, Seconds = 0.15 }, -- how see-through: what is over the floor one builds on; what is being carried away
	-- where the monsters come from: arrows of flat red blocks on the ground, one behind the other, running in from the edge of the build area
	Sides = {
		At = 104, Rows = 3, Apart = 11, Block = 1.9, High = 0.3, -- studs from the map centre of the first; how many; between two; one block
		Every = 1.5, Dim = 0.72, Bright = 0.12, -- seconds a wave of light takes to run in; how see-through in the dark and in the light
		Shape = { "##.....##", ".##...##.", "..##.##..", "...###...", "....#...." }, -- (the last row points in)
	},
	-- the buttons (CastleBuildUI)
	Shelf = {
		Order = { "Wall", "Gate", "Room", "TowerRound", "TowerSquare", "Bridge", "Stairs" },
		Card = 74, Gap = 6, Pad = 7, Bottom = 12, Up = 16, -- Up: how far the one in your hand stands out of the shelf
		TouchCard = 52, -- (as wide as there is room for, never under UIKit.T.Touch)
		-- the last card turns the shelf over to what was rolled and is placed as it is: so many of it at once, the rest on the next page
		Page = 7, Apart = 10, Stage = 4, -- pixels between that card and the others; the frame round an item's picture
		-- each picture: which way it stands (degrees), from how high, how near
		View = { Yaw = 205, Pitch = 24, Fov = 26, Fit = 0.8 },
		Views = { Room = { Fit = 0.98 }, Bridge = { Pitch = 14 }, Stairs = { Yaw = 235 } },
	},
	-- LOOK (CastleLookUI): tabs where the buttons of the chosen part were, over them a strip of cards
	Looks = {
		Most = 7, Wide = 11, Card = 0.86, Gap = 8, Apart = 5, -- pictures at once (the rest on the next page), other cards; a card, of one of the shelf; pixels over the tabs; between cards and brush
		Fit = 0.94, -- how much of a card its picture fills
		Clear = { Low = 0.55, Side = 0.12, Up = 0.2 }, -- lower on the screen than that (or nearer a side) the camera goes to the part; how far over the middle it then is (of the distance)
		Light = { 0.52, 0.36 }, -- battlements drawn in small squares: teeth and wall are at least so light (0 to 1), whatever the stone
		Tint = 0.42, -- how much of its tier's colour the stage of a rolled one has
	},
	-- the third side of the shelf: the saved castles, three wide cards, each with a picture of its own parts
	Saved = {
		High = 124, Gap = 8, -- pixels: a card (a phone: as high as SAVE and the two small cards need); between two
		View = { Yaw = 205, Pitch = 32, Fov = 24, Fit = 0.93 }, -- the picture: from where (degrees), how much of the card it may fill
	},
	Side = { Button = 52, TouchButton = 46, Tick = 78, TickTurn = 56, Size = 118 },
	-- the castle's toughness (CastleToughUI): top right the best roll and its number, small on the STRUCTURES button
	Tough = {
		Tile = 84, TouchTile = 58, Text = 250, TouchText = 190, Number = 44, -- pixels: the picture, how long the text beside it may be, the number
		Wait = 0.4, Climb = 1, Tick = 0.075, -- seconds until it climbs once one looks, seconds it climbs, seconds between two ticks
		Turn = 0.12, -- seconds the picture takes to go and to come
		Tag = 22, -- pixels: the one on STRUCTURES
	},
	Words = { Size = 22, TouchSize = 17, Each = 0.045, Grow = 0.16, Gap = 0.36, Up = 26 }, -- a line at the part: its words come one after the other
	Mark = { Size = 44, Apart = 52 }, -- a way that can be tapped; so far apart on the screen, whatever the camera does
	Handle = { Size = 58, Gap = 6, Finger = 78 }, -- phone: the grip, this far under the ghost; the ghost stands this far over the finger
	-- pictures of small squares, white with an ink edge (the icon pack has none of these)
	Glyphs = {
		Undo = { "..#.......", ".##.......", "########..", ".##....##.", "..#.....##", "........##", "........##", ".......##.", "..######.." },
		Turn = { "...####.##", "..##..####", ".##....###", "##....####", "##........", "##......##", ".##....##.", "..##..##..", "...####..." },
		Up = { "....##....", "...####...", "..######..", ".########.", "...####...", "...####...", "...####..." },
		Tick = { "........##", ".......###", "......###.", "##...###..", "###.###...", ".#####....", "..###.....", "...#......" },
		Above = { "..######..", ".########.", "###....###", "##..##..##", "##..##..##", "###....###", ".########.", "..######.." },
		Walk = { "...##...", "...##...", "..####..", ".######.", "#.####.#", "..####..", "..#..#..", ".##..##.", ".#....#." },
		Close = { "##....##", "###..###", ".######.", "..####..", "..####..", ".######.", "###..###", "##....##" },
		Door = { ".######.", "##....##", "#......#", "#......#", "#......#", "#....#.#", "#......#", "#......#", "#......#" },
		Move = { "....##....", "...####...", "....##....", ".#..##..#.", "##########", "##########", ".#..##..#.", "....##....", "...####...", "....##...." },
		Pull = { "......#...", "......##..", "#########.", "##########", "#########.", "......##..", "......#..." },
		Hammer = { "..#####...", ".########.", ".########.", "..#####.#.", "....##....", "....##....", "....##....", "....##....", "....##...." },
		Look = { ".########..", ".##########", ".########.#", "..........#", ".....######", ".....##....", "....####...", "....####...", "....####..." },
		Wall = { "##.######.##", "##.######.##", "............", "#####.######", "#####.######", "............", "##.######.##", "##.######.##" },
		Top = { ".....#.....", "....###....", "...#####...", "..#######..", ".#########.", "###########", "..#######..", "..#######.." },
		Flag = { "##########.", "#########..", "########...", "########...", "#########..", "##########.", "##.........", "##.........", "##........." },
		Back = { "....##....", "..####....", ".####.....", "##########", "##########", ".####.....", "..####....", "....##...." },
		-- how far a look reaches: this one, its row, all of its kind, everything
		One = { "......", ".####.", ".####.", ".####.", ".####.", "......" },
		Row = { "..............", "####.####.####", "####.####.####", "####.####.####", "####.####.####", ".............." },
		Kind = { "###.###.###", "###.###.###", "###.###.###", "...........", "###.....###", "###.....###", "###.....###" },
		All = { "###.###.###", "###.###.###", "###.###.###", "...........", "###.###.###", "###.###.###", "###.###.###" },
		-- what can be on top (Data.CastleTrims Tops; o = the wall under a roof)
		TopSquare = { "###.###.###", "###.###.###", "###.###.###", "ooooooooooo", "ooooooooooo", "ooooooooooo", "ooooooooooo" },
		TopStakes = { ".#...#...#.", "###.###.###", "###.###.###", "###.###.###", "ooooooooooo", "ooooooooooo", "ooooooooooo", "ooooooooooo" },
		TopSteps = { "..#.....#..", ".###...###.", "#####.#####", "#####.#####", "ooooooooooo", "ooooooooooo", "ooooooooooo", "ooooooooooo" },
		TopBalls = { ".#...#...#.", "###.###.###", ".#...#...#.", "###########", ".#.#.#.#.#.", ".#.#.#.#.#.", "ooooooooooo", "ooooooooooo", "ooooooooooo" },
		TopHorns = { "#..#...#..#", "####...####", "####...####", "####...####", "ooooooooooo", "ooooooooooo", "ooooooooooo", "ooooooooooo" },
		TopFangs = { "....#......", "...##......", "..##.....#.", ".###....##.", "####...###.", "ooooooooooo", "ooooooooooo", "ooooooooooo" },
		TopRocks = { "..#.....#..", ".##.#...##.", "###.##.###.", "###########", "ooooooooooo", "ooooooooooo", "ooooooooooo", "ooooooooooo" },
		TopCogs = { ".##..##..##", ".##..##..##", "###########", "###########", "ooooooooooo", "ooooooooooo", "ooooooooooo" },
		TopCone = { ".....#.....", "....###....", "...#####...", "..#######..", ".#########.", "###########", "..ooooooo..", "..ooooooo..", "..ooooooo.." },
		TopDome = { ".....#.....", "...#####...", "..#######..", ".#########.", ".#########.", "..#######..", "..ooooooo..", "..ooooooo..", "..ooooooo.." },
		TopSpire = { ".....#.....", "....###....", "....###....", "...#####...", "...#####...", "..#######..", "..#######..", ".#########.", "..ooooooo..", "..ooooooo.." },
		Shield = { "##########", "##########", "####..####", "###....###", "###....###", ".###..###.", ".########.", "..######..", "....##...." },
		Bag = { "...####...", "..##..##..", "..##..##..", ".########.", "##########", "##########", "##########", "##########", ".########." },
		Save = { "....##....", "....##....", "....##....", ".########.", "..######..", "...####...", "....##....", "##......##", "##......##", "##########" },
		Plus = { "...##...", "...##...", "...##...", "########", "########", "...##...", "...##...", "...##..." },
		-- what works together (Controllers.ComboSigns): a castle's rooms, and what lies on a monster
		Kitchen = { "..####..", "########", "########", "########", ".######.", "........", ".######.", ".######." },
		Forge = { "..######", "########", ".#######", "...###..", "...###..", "..#####.", ".#######" },
		Windmill = { ".###....", "..###..#", "...##.##", "...#####", "#####...", "##.##...", "#..###..", "....###." },
		StormSpire = { "...####.", "..####..", ".####...", ".######.", "...###..", "..###...", "..##....", ".##....." },
		Observatory = { "...##...", "...##...", "########", ".######.", "..####..", ".######.", "###..###", "#......#" },
		Burning = { "....#...", "...##...", "..###.#.", ".######.", "########", "###..###", ".##..##.", "..####.." },
		Wet = { "...##...", "...##...", "..####..", "..####..", ".######.", ".######.", ".######.", "..####.." },
		Frosted = { "#..##..#", ".#.##.#.", "..####..", "########", "########", "..####..", ".#.##.#.", "#..##..#" },
		Tarred = { "########", "########", "########", "##.###.#", "##.##..#", ".#.##...", "....#..." },
		Castle = { "##.##.##", "##.##.##", "########", ".######.", ".######.", ".##..##.", ".##..##.", ".##..##." },
	},
	-- what is said (short; at the part it is about)
	Say = {
		Full = "Castle full: clear waves for more", -- (the long line of the server is for whoever has no number on the screen)
		Fight = "Only between waves", Yours = "Someone else built that", Slow = "Try again",
		Slots = "No slot left: take one back first", Swap = "No slot left: point at the one it takes the place of",
		SlotsLeft = "SLOTS LEFT", PartsLeft = "PARTS LEFT", BagFull = "Your bag is full", -- (slots: the structure cap, GameConfig.Placement.Limits)
		-- saved castles
		Parts = "%d PARTS", Some = "%d OF %d", Save = "SAVE", Empty = "EMPTY", SaveOver = "SAVE OVER?", Build = "BUILD IT", Stop = "STOP", Stands = "BUILT", Sure = "SURE?",
		NoSave = "Build something first", More = "%d more as the castle grows", InWay = "%d in the way come down", Pick = "Pick the one to save over", SomeNo = "%d find no room here", NoRoom = "No room for it here",
		NoRolls = "ROLL RINGS, BELLS, ARCHES, FENCES AND BARRACKS", First = "ROLL STRUCTURES FOR MORE", Later = "%s AFTER THIS WAVE", Best = "BEST ROLL: %s",
	},
}
