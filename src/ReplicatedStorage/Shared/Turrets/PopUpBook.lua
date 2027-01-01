-- Pop-Up Book: a bookworm reads aloud, and what he reads folds up out of a book as big as the field: every wave another page. By the
-- number of the wave, so everybody knows what comes next. Act: Services.Acts.PopUpBook.
return {
	Id = "PopUpBook", Name = "Pop-Up Book", Category = "Turret", Chance = 7e17, World = nil,
	Description = "A bookworm opens a storybook as big as the field. Every wave a new page pops up: a shark, a pirate ship, a knight, a volcano, a dinosaur, the big bad wolf.",
	Color = Color3.fromRGB(255, 143, 174),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Pop-Up Book", Blurb = "A new page every wave: a shark leaps, a pirate ship fires, a knight charges, a volcano erupts, a dinosaur stomps, the wolf huffs and puffs",
		Every = 1.1, Range = 90, Full = 14, Bank = 12, Lob = true,
		Tags = {
			{ Key = "Area", Label = "NEW PAGE EVERY WAVE", Color = "Gold", Detail = "Shark, pirate ship, knight, volcano, dinosaur, wolf, then from the start again" },
			{ Key = "Pierce", Label = "COVERS THE FIELD", Color = "Orange", Detail = "The book lies open over 52 by 44 studs, and is laid again when the crowd is somewhere else" },
		},
		-- Piloted (Data.Piloting): you are the finger that reads. The page's word stands on it in letters as tall as houses; push one and it falls on the next
		Pilot = {
			Pointer = "Point", Keys = { Move = "KNOCK THE WORD OVER" },
			Crowd = 1.25,         -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = 3.2, Y = 0, Z = 1.4 },
			Word = { X = 0.3, Y = 0.34 },
			Fly = 130, Soft = 3,  -- the finger: studs a second, softly over the last few studs
			Letters = {
				Gap = 8, Tight = 6.2, From = 6, To = 37, Side = 13,  -- studs from one to the next, at most and where they stand close together; the nearest and the farthest one from the near edge; studs off the spine
				Least = 2.2, Step = 5, Corner = 6.4,    -- studs each stands to one side of the last: at least, at most, and where there is a corner
				Touch = 3.6,      -- studs round a letter that the finger pushes it
				Tall = 13, Broad = 10, Bend = 48, -- studs it reaches when it falls, and across; one no more than so many degrees off is knocked over as well
				Next = 0.17, Fall = 0.4, -- seconds until it hits the next one, and until it lies
			},
			Stay = 7,             -- seconds a word stands that nobody touches; with nobody near it any more: no longer
			Beat = 0.12, Again = 0.75, -- seconds from the last letter to whoever is called so, and from there to the next word
			Near = 13,            -- studs round your finger: that one jumps there when somebody is that close, or else where most of them are
			Save = 0.45, SaveMost = 5, -- so much of what the letters earn waits for that one; seconds of its DPS at most
			Share = 0.3, Most = 18, Strict = 1.2, -- as good as a letter gets: so much of everybody on the page under it, or so many; to that power
			Crush = 0.5,          -- (the one who jumps out: so much of everybody)
			Quick = 2, Slow = 6,  -- a whole word in so many seconds; so many: worth nothing more
			Score = { Letter = 0.05, Word = 0.2, Star = 0.16 },
			Glide = { 46, 60 },   -- studs the finger goes for a radian of your hand: across, and away from you
			-- (studs: high over the book, through a long lens, so that no letter hides another; Near = it looks so much before the book's middle, Off = and so much to
			-- the left of it: the word stands to the right of the gauge and the buttons)
			Camera = { Back = 16, Up = 62, Near = 1, Off = 14, Low = -89, High = 89, Fov = 41, Turn = 1.4, Loose = 40, Small = { Off = 25, Fov = 42 } },
		},
		-- its own numbers
		Pages = { "Shark", "Ship", "Knight", "Volcano", "Dino", "Wolf" }, -- the page of wave 1, 2, ...
		Wide = 52, Deep = 44,  -- studs of the open book
		Open = 0.8, Turn = 1,  -- seconds to open it, and to turn a page
		Stay = 10,             -- seconds without anybody until it is shut
		Again = 4, Soon = 1.5, -- it isn't laid somewhere else sooner; with nobody on it at all: sooner
		-- where each of them starts from: studs to the right of the spine, studs from the near edge
		Home = { Shark = { 0, 24 }, Ship = { -15, 31 }, Knight = { 17, 8 }, Volcano = { 16, 32 }, Dino = { 13, 32 }, Wolf = { 15, 38 } },
		Shark = { Radius = 9, Pack = 9, Speed = 40, Least = 0.5, Most = 0.8 },    -- leaps on the thickest crowd
		Dino = { Radius = 11, Pack = 10, Speed = 34, Least = 0.55, Most = 0.9 },  -- walks there and stomps
		Ship = { Count = 5, Radius = 6, Fall = 0.6, Gap = 0.09 },                 -- cannonballs
		Volcano = { Count = 6, Radius = 5.5, Fall = 0.75, Gap = 0.06 },           -- burning rocks
		Knight = { Width = 9, Speed = 60, Least = 22 },                           -- charges from edge to edge
		Wolf = { Long = 46, Angle = 32, Puffs = 3, Seconds = 0.7 },               -- blows: a cone, so many degrees to each side
	},
}
