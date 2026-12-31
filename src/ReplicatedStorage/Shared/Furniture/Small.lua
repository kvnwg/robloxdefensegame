-- Small things that stand on tables, counters and cabinets (a piece's Tops): what lies there differs from room to room.
-- How a piece is written: Furniture.Canvas. Size = cubes (wide, high, deep): at most 4 x 4 across.
return {
	HalfCake = {
		Mount = "Floor", Size = { 4, 5, 4 },
		Draw = function(v)
			v.box(0, 0, 0, 4, 1, 4, "white") v.box(0, 1, 1, 3, 2, 3, "pink") v.box(0, 2, 1, 3, 1, 3, "white") v.box(0, 1, 1, 3, 1, 1, "tan") v.dot(1, 3, 2, "red") v.dot(2, 1, 1, "pink") v.dot(3, 1, 1, "tan+1")
		end,
	},
	MugWithFace = {
		Mount = "Floor", Size = { 4, 5, 3 },
		Draw = function(v)
			v.box(0, 0, 0, 3, 3, 3, "accent") v.box(1, 2, 1, 1, 1, 1, "brown") v.dot(0, 2, 0, "ink") v.dot(2, 2, 0, "ink") v.dot(1, 0, 0, "red") v.box(3, 1, 1, 1, 1, 1, "accent-1") v.dot(1, 4, 1, "white")
		end,
	},
	SleepyCat = {
		Mount = "Floor", Size = { 4, 5, 3 },
		Draw = function(v)
			v.box(0, 0, 0, 4, 2, 3, "grey") v.box(0, 1, 0, 2, 2, 2, "grey+1") v.dot(0, 3, 1, "grey") v.dot(1, 3, 1, "grey") v.dot(0, 2, 0, "ink") v.dot(1, 1, 0, "pink") v.box(3, 0, 0, 1, 1, 1, "white") v.box(2, 2, 1, 2, 1, 2, "grey-1")
		end,
	},
	SkullCandle = {
		Mount = "Floor", Size = { 3, 6, 3 },
		Draw = function(v)
			v.box(0, 0, 0, 3, 3, 3, "bone") v.dot(0, 1, 0, "ink") v.dot(2, 1, 0, "ink") v.dot(1, 0, 0, "bone-2") v.box(1, 3, 1, 1, 2, 1, "white") v.dot(0, 3, 1, "white") v.dot(1, 5, 1, "flame")
		end,
	},
	FruitBowl = {
		Mount = "Floor", Size = { 4, 4, 4 },
		Draw = function(v)
			v.box(0, 0, 0, 4, 2, 4, "wood+1") v.box(0, 2, 0, 2, 1, 2, "red") v.box(2, 2, 1, 2, 1, 2, "orange") v.box(0, 2, 2, 2, 2, 2, "green") v.box(2, 3, 1, 1, 1, 2, "yellow") v.cut(3, 2, 0, 1, 1, 1)
		end,
	},
	Teapot = {
		Mount = "Floor", Size = { 4, 5, 3 },
		Draw = function(v)
			v.box(1, 0, 0, 3, 3, 3, "cloth") v.box(1, 1, 0, 3, 1, 3, "white") v.dot(0, 2, 1, "cloth") v.dot(0, 1, 1, "cloth") v.box(1, 3, 0, 3, 1, 3, "cloth-1") v.dot(2, 4, 1, "trim")
		end,
	},
	JarOfFireflies = {
		Mount = "Floor", Size = { 3, 5, 3 },
		Draw = function(v)
			v.box(0, 0, 0, 3, 3, 3, "leaf+1") v.box(0, 3, 0, 3, 1, 3, "wood-1") v.dot(0, 2, 0, "flame") v.dot(2, 1, 0, "flame") v.dot(1, 0, 0, "star") v.dot(0, 1, 2, "flame") v.dot(2, 2, 1, "star") v.dot(1, 4, 1, "wood-1")
		end,
	},
	OpenTome = {
		Mount = "Floor", Size = { 4, 2, 3 },
		Draw = function(v)
			v.box(0, 0, 0, 4, 1, 3, "purple") v.box(0, 1, 0, 4, 1, 3, "paper") v.dot(1, 1, 0, "red") v.dot(1, 1, 2, "paper-1") v.dot(2, 1, 1, "paper-2")
		end,
	},
	TinyTree = {
		Mount = "Floor", Size = { 4, 6, 3 },
		Draw = function(v)
			v.box(0, 0, 0, 3, 1, 3, "cloth-1") v.box(1, 1, 1, 1, 2, 1, "brown") v.dot(2, 2, 1, "brown") v.box(0, 3, 0, 3, 1, 3, "leaf") v.box(2, 3, 0, 2, 2, 2, "leaf+1") v.box(0, 4, 1, 2, 2, 2, "leaf") v.dot(3, 3, 0, "red")
		end,
	},
	SnowGlobe = {
		Mount = "Floor", Size = { 4, 5, 4 },
		Draw = function(v)
			v.box(0, 0, 0, 4, 1, 4, "wood-1") v.box(0, 1, 0, 4, 3, 4, "sky+1") v.box(0, 1, 0, 4, 1, 4, "white") v.box(1, 2, 0, 1, 1, 1, "red") v.dot(1, 3, 0, "brown") v.dot(3, 3, 0, "white") v.dot(2, 2, 0, "white") v.box(1, 4, 1, 2, 1, 2, "sky+2")
		end,
	},
}
