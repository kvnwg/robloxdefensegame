-- The Junk Cannon: a brass-mouthed cannon with an overfull bag tied on its back. It fires what your own full bag deletes
-- (RollService:DiscardOverflow, t:Junk), and boots, pans and alarm clocks when there is nothing of yours. What it fires is only how it
-- looks and how it bounces: every shot does the same damage. Act: Services.Acts.JunkCannon.
return {
	Id = "JunkCannon", Name = "Junk Cannon", Category = "Turret", Chance = 15e3, World = nil,
	Description = "Bag full? Nothing goes to waste. What you didn't want, the monsters get. At speed.",
	Color = Color3.fromRGB(214, 160, 64),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Your junk, at speed", Blurb = "Fires the items your full bag deletes, or boots and pans",
		Every = 0.95, Range = 58, Full = 8, Bank = 5, Lob = true,
		Tags = {
			{ Key = "Junk", Label = "FIRES JUNK", Color = "Orange", Detail = "What your full bag deletes comes out of this cannon. Nothing left: boots, pans and clocks. All of it hits as hard" },
			{ Key = "Blast", Label = "BOUNCES", Color = "Yellow", Detail = "Every piece bounces on in its own way and hits the monsters round every bounce" },
		},
		-- its own numbers
		Load = 0.2,           -- seconds a piece takes from the bag into the barrel
		Fly = 0.7,            -- seconds in the air
		High = 7,             -- studs the way goes up over a straight line
		Around = 7.5,         -- studs round where it first comes down: how many stand there makes the shot stronger, the same for every sort
		Bomb = 4,             -- from this rarity on (1 = Common, 4 = Epic) a deleted item is a bomb; a Common one is a pebble
		-- what it fires: Bounces = the times it comes down, Radius = studs hit round each, Step = studs from one to the next, Gap = seconds
		-- between them. A shot is worth the same whatever it is.
		Sorts = {
			Boot = { Bounces = 3, Radius = 5.5, Step = 5, Gap = 0.34 },    -- hops on, kicking
			Pan = { Bounces = 2, Radius = 7, Step = 4, Gap = 0.42 },       -- clang, clang
			Clock = { Bounces = 2, Radius = 7, Step = 5, Gap = 0.4 },      -- rings when it hits
			Pebble = { Bounces = 4, Radius = 5, Step = 4.5, Gap = 0.24 },  -- skips
			Block = { Bounces = 2, Radius = 7.5, Step = 3.5, Gap = 0.36 }, -- a piece of wall, heavy
			Cog = { Bounces = 3, Radius = 6, Step = 4.5, Gap = 0.32 },     -- what is left of a turret
			Bomb = { Bounces = 1, Radius = 10, Step = 0, Gap = 0.3 },
		},
		Trash = { "Boot", "Pan", "Boot", "Clock" }, -- in turn, when no item of yours is waiting
		-- piloted (Data.Piloting): its junk lies on the lane; hold to suck it up, let go to fire all of it at once, and there it lies again
		Pilot = {
			Pointer = "Point", Keys = { Move = "SWEEP", Button = "VACUUM", Hold = true },
			Crowd = 1.19,         -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = 3.2, Y = 0, Z = 1.2 },
			Word = { X = 0.3, Y = 0.58 }, -- where the words come up
			Pieces = 12,          -- so many lie about (at most 12: a message carries no more)
			Spill = { 0.28, 0.7 }, -- the first lot comes down between these shares of its range, in front of it
			Out = 0.6,            -- seconds it takes to spill them
			Nozzle = 6,           -- studs round the pointer it draws up what lies there
			Gulp = 0.065,         -- seconds from one piece to the next
			Draw = 0.24,          -- seconds a piece flies into the trumpet
			Fly = 0.46,           -- seconds in the air, fired
			Ripple = 0.16,        -- seconds from the first of them down to the last
			High = 6,             -- studs the way goes up over a straight line
			Wide = { 4, 9 },      -- studs round where you point that are hit: with one piece and with all of them
			On = { 2, 6 },        -- studs a piece hops on to where it lies then
			Lie = 0.34,           -- seconds that takes
			Choke = 2.8,          -- seconds from the first piece on; then it has to sneeze
			Itch = 2,             -- ...and so long before it shakes already
			Sneeze = 1.7,         -- times as wide, then
			Sorry = 0.5,          -- seconds after a sneeze until it draws on, with the button still down
			Next = 0.2,           -- seconds after a shot before it draws again
			Good = 10, Enough = 11, -- so many hit, by so many pieces: as good as it gets
			Score = { Fire = 0.4, Sneeze = 0.25, Puff = 0.12 }, -- how much each counts
			Glide = { 26, 40 },   -- studs the pointer goes for a radian of your hand: across, and away from you
			Camera = { Back = 12, Up = 15, Side = -7, Low = -89, High = 89, Fov = 60, Turn = 1.4, Loose = 12, See = 0.8 },
		},
	},
}
