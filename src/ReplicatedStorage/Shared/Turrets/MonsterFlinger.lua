-- The Monster Flinger: a circus elephant that grabs a monster with its trunk, whirls it round over its head and bowls it through the
-- others. The bigger the monster, the wider the hole it leaves. Act: Services.Acts.MonsterFlinger.
return {
	Id = "MonsterFlinger", Name = "The Monster Flinger", Category = "Turret", Chance = 300e3, World = nil,
	Description = "Why bring your own cannonballs? The elephant uses the monsters. The bigger, the better they roll.",
	Color = Color3.fromRGB(224, 73, 60),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Monster bowling", Blurb = "Grabs a monster, whirls it round and bowls it through the others",
		Every = 2.7, Range = 58, Full = 8, Bank = 6, Lob = true,
		Tags = {
			{ Key = "Move", Label = "FLINGS ONE", Color = "Blue", Detail = "Throws a monster back into its own crowd. A boss is too heavy: it gets slapped with the trunk" },
			{ Key = "Blast", Label = "BOWLING", Color = "Orange", Detail = "Hits all it lands on and all it skids through. A bigger monster hits more of them, harder" },
		},
		-- its own numbers
		Grab = 0.22,          -- seconds the trunk takes to get there
		Whirl = 1,            -- seconds it goes round over the elephant's head
		Fly = 0.45,           -- seconds in the air
		Slide = 0.4,          -- seconds it skids on
		High = 10,            -- studs the throw may go up over what is in the way
		Skid = 12,            -- studs it skids
		Blast = 6.5,          -- studs round where it comes down; half of that to each side along the skid
		Normal = 1.5,         -- the radius of a monster that counts as 1x big; others from Small to Big times that
		Small = 0.85, Big = 1.6,
		Own = 0.9,            -- seconds of DPS for the one that is thrown
		Land = 0.55,          -- of the rest: this share where it comes down, the others along the skid
		Again = 8,            -- seconds until the same one is thrown again
		AtBoss = 2,           -- with a boss in reach every second throw goes at it
		Slaps = 3, SlapFor = 1.5, -- slaps for one that is too heavy, in so many seconds
		-- piloted (Data.Piloting): hold to grab one and whirl it round, let go when it points at the others
		Pilot = {
			Pointer = "Point", Keys = { Move = "LOOK", Button = "FLING", Hold = true },
			Crowd = 1.13,            -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = 3.6, Y = 0, Z = 1.6 }, -- beside its tub
			Word = { X = 0.27, Y = 0.56 }, -- where the words come up: on the free side
			Grab = 0.18,          -- seconds from the press till the trunk is there
			Snap = 8,             -- it takes the biggest one within so many studs of where you look; nobody there: the nearest
			Again = 3,            -- seconds until the same one is grabbed again
			Once = 0.72, Twice = 1.26, -- seconds it takes to go round once and twice: faster and faster
			Most = 1.36,          -- seconds it can go round; then the elephant is dizzy and lets go wherever that is
			Slack = 0.12,         -- seconds the server waits longer than that for your word (lag)
			Least = 0.12,         -- seconds it is whirled at least
			Fly = 0.34, Slide = 0.28, -- seconds in the air and on its back
			Aim = 24,             -- degrees to each side of where it points at that it still finds the crowd
			Wide = { 0.75, 1.1 }, -- so much of Blast: let go at once and after two times round
			Skid = { 6, 13 },     -- studs it skids on, the same way
			Own = 0.35,           -- the thrown one's share of what is left after the landing (at most Own above)
			World = 0.3,          -- let go with nobody there: seconds it falls out of the sky at the end (round the world it went)
			Drop = 4.5,           -- ...and studs round where it comes down
			Slap = 0.42,          -- seconds the trunk takes to slap somebody it can't lift
			Good = 7,             -- it goes through so many, or as many as there are in the thickest place: as good as it gets
			Score = { Fling = 0.42, Wrong = 0.25, Slap = 0.3 }, -- how much each counts
			Camera = { Back = 10.5, Up = 10, Side = -5, Fov = 62, Low = -70, High = 8, Lift = 3, Rise = 12 },
		},
	},
}
