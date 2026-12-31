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
