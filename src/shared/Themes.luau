--!strict
-- The colours, scenery and light of each kind of level.
local Dressing = require(script.Parent:WaitForChild("Dressing"))
local Props = require(script.Parent:WaitForChild("Props"))

export type Theme = {
	ground: Color3,
	groundMaterial: Enum.Material,
	road: Color3,
	roadMaterial: Enum.Material,
	edge: Color3,
	hazard: Color3,
	props: { string },
	time: number, -- where the sun is, see below
	ambient: Color3,
	haze: Color3, -- the colour of the air,
	glow: Color3, -- of the sky low down near the sun,
	misty: number, -- how far up that reaches,
	glare: number, -- and how strongly it shines
	density: number,
	clouds: number, -- how much of the sky they cover
	smoke: Color3?, -- the colour of the clouds, where a volcano makes them; they are thick then
	sunlight: number?, -- how bright the sun is, if not the usual 2.4
	pit: Color3,
	pitMaterial: Enum.Material,
	sea: Color3?, -- water lies over everything but the depot
	soil: Color3?, -- the sides of the pits, if not like the ground
	wall: Wall, -- round the whole map
	slick: Color3?, -- slime instead of ice on the road
	bridge: Color3?, -- metal with lit edges, instead of planks
	lit: boolean?, -- the kerbs glow
	roller: Props.Roller?, -- what crosses the road, on levels with rollers
	shine: Color3?, -- the colour of the light there
	lamps: number?, -- how much glowing things light up, if not the usual 0.4 of daytime
	tint: Color3?, -- over everything, if not the usual slightly yellow one
	planets: { Planet }?, -- in the sky, which is black and full of stars then
	dressing: Dressing.Kind?, -- lies on the roads; at sea, only on the shared one
	weather: ("snow" | "sand" | "embers" | "rain" | "stardust" | "bubbles" | "moondust" | "redsand")?, -- blows about in the air
}
-- A tall wall in the colours of the level, with something along the top of it.
export type Wall = { color: Color3, material: Enum.Material, top: Color3?, topMaterial: Enum.Material? }

-- Straight ahead of a lane: `x` to the side and `y` up, both as a share of how far away it is.
export type Planet = { size: number, x: number, y: number, color: Color3, spots: Color3?, ring: Color3?, hole: boolean? }

local rgb = Color3.fromRGB
local Smooth = Enum.Material.SmoothPlastic

-- The levels go through one day: morning at the first, noon at the canyon and sunset
-- at the last sea. In space it is always night. The clock runs backwards, from 16 to 6, only because that puts the
-- sunset at the end of the road most lanes can see. Smoke hides the afternoon at the lab.
return {
	suburb = {
		wall = { color = rgb(84, 158, 70), material = Enum.Material.LeafyGrass },
		ground = rgb(116, 196, 92), groundMaterial = Enum.Material.Grass, road = rgb(92, 96, 110), roadMaterial = Enum.Material.Asphalt,
		edge = rgb(240, 240, 244), hazard = rgb(255, 196, 50), props = { "house", "tree", "tree", "bush", "lamp" },
		time = 16.2, ambient = rgb(176, 159, 146), haze = rgb(255, 219, 178), glow = rgb(255, 160, 92), misty = 2.15, glare = 0.6, density = 0.33, clouds = 0.45,
		shine = rgb(140, 92, 16), tint = rgb(255, 243, 217),
		pit = rgb(60, 140, 220), pitMaterial = Enum.Material.Glass,
	},
	farm = {
		dressing = "straw", roller = "hay",
		wall = { color = rgb(214, 172, 74), material = Enum.Material.LeafyGrass, top = rgb(244, 208, 110), topMaterial = Enum.Material.LeafyGrass },
		ground = rgb(168, 200, 84), groundMaterial = Enum.Material.Grass, road = rgb(168, 124, 82), roadMaterial = Enum.Material.Ground,
		edge = rgb(150, 100, 60), hazard = rgb(120, 82, 50), props = { "barn", "tree", "hay", "hay", "bush", "windmill" },
		time = 15, ambient = rgb(166, 162, 142), haze = rgb(255, 240, 200), glow = rgb(255, 222, 150), misty = 1.7, glare = 0.3, density = 0.28, clouds = 0.55,
		pit = rgb(60, 140, 220), pitMaterial = Enum.Material.Glass,
	},
	snow = {
		dressing = "snow", weather = "snow", roller = "snowball",
		wall = { color = rgb(66, 118, 92), material = Enum.Material.LeafyGrass, top = rgb(244, 249, 255), topMaterial = Enum.Material.Snow },
		ground = rgb(240, 246, 255), groundMaterial = Enum.Material.Snow, road = rgb(122, 134, 156), roadMaterial = Enum.Material.Slate,
		edge = rgb(200, 222, 244), hazard = rgb(255, 120, 90), props = { "pine", "pine", "pine", "snowman", "rock", "cabin" },
		time = 13.6, ambient = rgb(160, 176, 206), haze = rgb(220, 236, 255), glow = rgb(200, 224, 255), misty = 1.3, glare = 0.2, density = 0.34, clouds = 0.65,
		pit = rgb(120, 200, 240), pitMaterial = Enum.Material.Ice,
	},
	canyon = {
		dressing = "sand", weather = "sand", roller = "boulder",
		wall = { color = rgb(206, 112, 62), material = Enum.Material.Sandstone, top = rgb(236, 164, 104), topMaterial = Enum.Material.Sand },
		ground = rgb(222, 146, 88), groundMaterial = Enum.Material.Sand, road = rgb(168, 104, 72), roadMaterial = Enum.Material.Sandstone,
		edge = rgb(130, 74, 50), hazard = rgb(255, 214, 90), props = { "mesa", "cactus", "cactus", "rock", "rock" },
		time = 12.2, ambient = rgb(180, 162, 142), haze = rgb(255, 222, 180), glow = rgb(255, 190, 120), misty = 1.7, glare = 0.2, density = 0.29, clouds = 0.2,
		pit = rgb(120, 60, 40), pitMaterial = Enum.Material.Rock,
	},
	magma = {
		dressing = "cracks", weather = "embers", roller = "lavaball",
		wall = { color = rgb(132, 92, 104), material = Enum.Material.Rock, top = rgb(255, 126, 48), topMaterial = Smooth },
		ground = rgb(178, 144, 150), groundMaterial = Enum.Material.Slate, road = rgb(92, 88, 104), roadMaterial = Enum.Material.Asphalt,
		edge = rgb(255, 132, 60), hazard = rgb(255, 206, 60), props = { "volcano", "lab", "tank", "burnt", "burnt", "rock" }, soil = rgb(132, 92, 104),
		time = 9.4, ambient = rgb(72, 50, 64), haze = rgb(120, 76, 74), glow = rgb(255, 104, 48), misty = 2.2, glare = 0.4, density = 0.36, clouds = 0.86,
		smoke = rgb(112, 54, 52), sunlight = 0.85, lamps = 1.5, tint = rgb(255, 255, 255),
		pit = rgb(255, 104, 30), pitMaterial = Enum.Material.Neon,
	},
	harbour = {
		dressing = "beach", roller = "beachball",
		wall = { color = rgb(236, 208, 156), material = Enum.Material.Sandstone, top = rgb(112, 194, 92), topMaterial = Enum.Material.Grass },
		ground = rgb(36, 150, 200), groundMaterial = Smooth, road = rgb(60, 184, 222), roadMaterial = Smooth, sea = rgb(120, 224, 246),
		edge = rgb(255, 92, 70), hazard = rgb(206, 148, 90), props = { "island", "sailboat", "searock", "lighthouse", "buoy", "buoy" },
		time = 8.2, ambient = rgb(174, 162, 148), haze = rgb(255, 226, 176), glow = rgb(255, 196, 110), misty = 1.8, glare = 0.5, density = 0.27, clouds = 0.5,
		pit = rgb(20, 90, 150), pitMaterial = Smooth,
	},
	shark = {
		dressing = "beach", roller = "shark",
		wall = { color = rgb(232, 128, 112), material = Enum.Material.Rock, top = rgb(255, 214, 150), topMaterial = Enum.Material.Sand },
		ground = rgb(22, 92, 168), groundMaterial = Smooth, road = rgb(34, 118, 196), roadMaterial = Smooth, sea = rgb(80, 176, 236),
		edge = rgb(255, 204, 50), hazard = rgb(120, 130, 150), props = { "shark", "shark", "searock", "wreck", "island", "buoy" },
		lamps = 0.8, time = 7, ambient = rgb(176, 140, 140), haze = rgb(255, 180, 130), glow = rgb(255, 120, 80), misty = 2.2, glare = 0.6, density = 0.33, clouds = 0.5,
		pit = rgb(20, 60, 120), pitMaterial = Smooth,
	},
	pirate = {
		dressing = "beach", roller = "barrel",
		wall = { color = rgb(118, 84, 92), material = Enum.Material.Rock, top = rgb(74, 138, 92), topMaterial = Enum.Material.LeafyGrass },
		ground = rgb(28, 78, 118), groundMaterial = Smooth, road = rgb(38, 98, 138), roadMaterial = Smooth, sea = rgb(112, 150, 196),
		edge = rgb(52, 44, 60), hazard = rgb(150, 98, 62), props = { "pirateship", "skullrock", "loot", "loot", "wreck", "searock", "island" },
		lamps = 1.1, time = 6.7, ambient = rgb(156, 128, 146), haze = rgb(232, 140, 146), glow = rgb(224, 84, 112), misty = 2, glare = 0.45, density = 0.37, clouds = 0.45,
		pit = rgb(20, 50, 90), pitMaterial = Smooth,
	},
	storm = {
		dressing = "puddles", weather = "rain", roller = "mine",
		wall = { color = rgb(74, 72, 112), material = Enum.Material.Slate, top = rgb(120, 112, 176), topMaterial = Enum.Material.Slate },
		ground = rgb(36, 54, 98), groundMaterial = Smooth, road = rgb(48, 74, 126), roadMaterial = Smooth, sea = rgb(92, 126, 184),
		edge = rgb(190, 90, 255), hazard = rgb(150, 110, 80), props = { "searock", "searock", "wreck", "iceberg", "shark", "lighthouse" },
		lamps = 1.4, time = 6.4, ambient = rgb(120, 124, 160), haze = rgb(120, 130, 170), glow = rgb(120, 130, 170), misty = 1.4, glare = 0.2, density = 0.46, clouds = 0,
		pit = rgb(20, 30, 60), pitMaterial = Smooth,
	},
	moon = {
		dressing = "moondust", weather = "moondust", roller = "asteroid", bridge = rgb(196, 204, 224), lit = true,
		planets = { { size = 420, x = -0.34, y = 0.42, color = rgb(54, 132, 236), spots = rgb(88, 190, 98) }, { size = 90, x = 0.5, y = 0.62, color = rgb(255, 214, 150), ring = rgb(255, 236, 200) } },
		wall = { color = rgb(150, 154, 172), material = Enum.Material.Slate, top = rgb(196, 200, 216), topMaterial = Enum.Material.Sand },
		ground = rgb(186, 190, 206), groundMaterial = Enum.Material.Sand, road = rgb(104, 112, 136), roadMaterial = Enum.Material.Concrete,
		edge = rgb(70, 214, 255), hazard = rgb(255, 176, 46), props = { "dome", "rocket", "crater", "crater", "moonrock", "moonrock", "dish" },
		lamps = 1.2, time = 0, ambient = rgb(118, 124, 152), haze = rgb(74, 86, 124), glow = rgb(74, 86, 124), misty = 1, glare = 0, density = 0.22, clouds = 0, sunlight = 5.5, shine = rgb(130, 160, 210),
		pit = rgb(70, 74, 98), pitMaterial = Enum.Material.Slate, soil = rgb(140, 144, 162),
	},
	mars = {
		dressing = "reddust", weather = "redsand", roller = "redrock", bridge = rgb(226, 196, 176), lit = true,
		planets = { { size = 230, x = 0.4, y = 0.5, color = rgb(232, 208, 180), spots = rgb(196, 164, 140) }, { size = 520, x = -0.5, y = 0.36, color = rgb(240, 170, 96), ring = rgb(255, 222, 170) } },
		wall = { color = rgb(186, 78, 52), material = Enum.Material.Sandstone, top = rgb(226, 118, 76), topMaterial = Enum.Material.Sand },
		ground = rgb(212, 100, 62), groundMaterial = Enum.Material.Sand, road = rgb(126, 74, 72), roadMaterial = Enum.Material.Concrete,
		edge = rgb(120, 255, 150), hazard = rgb(255, 214, 90), props = { "spire", "spire", "redrock", "dome", "alienplant", "alienplant", "rocket" },
		lamps = 1.2, time = 0, ambient = rgb(138, 104, 104), haze = rgb(150, 62, 46), glow = rgb(150, 62, 46), misty = 1.7, glare = 0, density = 0.31, clouds = 0, sunlight = 5.5, shine = rgb(220, 150, 110),
		pit = rgb(120, 255, 150), pitMaterial = Smooth, soil = rgb(150, 62, 44),
	},
	slime = {
		dressing = "slime", weather = "bubbles", roller = "slimeball", bridge = rgb(196, 170, 236), lit = true, slick = rgb(120, 236, 70),
		planets = { { size = 260, x = 0.38, y = 0.46, color = rgb(255, 214, 92), ring = rgb(255, 244, 190) }, { size = 380, x = -0.46, y = 0.4, color = rgb(196, 104, 226), spots = rgb(150, 70, 186) }, { size = 80, x = 0.02, y = 0.66, color = rgb(150, 250, 190) } },
		wall = { color = rgb(52, 112, 74), material = Enum.Material.Slate, top = rgb(132, 240, 80), topMaterial = Smooth },
		ground = rgb(74, 146, 88), groundMaterial = Enum.Material.Ground, road = rgb(70, 78, 98), roadMaterial = Enum.Material.Concrete,
		edge = rgb(255, 226, 70), hazard = rgb(190, 112, 255), props = { "toadstool", "toadstool", "blob", "blob", "geyser", "alienplant", "dome" },
		lamps = 0.9, time = 0, ambient = rgb(108, 136, 112), haze = rgb(48, 112, 62), glow = rgb(48, 112, 62), misty = 1.6, glare = 0, density = 0.29, clouds = 0, sunlight = 5.5, shine = rgb(170, 210, 130),
		pit = rgb(150, 255, 70), pitMaterial = Smooth, soil = rgb(44, 96, 62),
	},
	void = {
		dressing = "stardust", weather = "stardust", roller = "ufo", bridge = rgb(120, 90, 220), lit = true,
		planets = { { size = 300, x = 0, y = 0.5, color = rgb(0, 0, 0), ring = rgb(255, 140, 50), hole = true }, { size = 130, x = -0.6, y = 0.34, color = rgb(80, 220, 210), ring = rgb(180, 255, 250) }, { size = 90, x = 0.62, y = 0.3, color = rgb(255, 110, 180), spots = rgb(220, 70, 150) } },
		wall = { color = rgb(72, 48, 132), material = Enum.Material.Slate, top = rgb(176, 96, 255), topMaterial = Enum.Material.Neon },
		ground = rgb(96, 74, 168), groundMaterial = Enum.Material.Slate, road = rgb(56, 48, 98), roadMaterial = Enum.Material.Concrete,
		edge = rgb(255, 84, 214), hazard = rgb(80, 226, 255), props = { "crystals", "crystals", "asteroid", "asteroid", "crystals", "ringed" },
		lamps = 1.2, time = 0, ambient = rgb(120, 100, 158), haze = rgb(80, 40, 138), glow = rgb(80, 40, 138), misty = 1.5, glare = 0, density = 0.27, clouds = 0, sunlight = 7, shine = rgb(255, 170, 90),
		pit = rgb(24, 10, 52), pitMaterial = Smooth, soil = rgb(66, 48, 128),
	},
} :: { [string]: Theme }
