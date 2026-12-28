--!strict
-- The colours, scenery and light of each kind of level.
local Dressing = require(script.Parent:WaitForChild("Dressing"))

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
	dressing: Dressing.Kind?, -- lies on the roads; at sea, only on the shared one
	weather: ("snow" | "sand" | "embers" | "rain")?, -- blows about in the air
}
-- A tall wall in the colours of the level, with something along the top of it.
export type Wall = { color: Color3, material: Enum.Material, top: Color3?, topMaterial: Enum.Material? }

local rgb = Color3.fromRGB
local Smooth = Enum.Material.SmoothPlastic

-- The levels go through one day: morning at the first, noon at the canyon and sunset
-- at the last. The clock runs backwards, from 16 to 6, only because that puts the
-- sunset at the end of the road most lanes can see. Smoke hides the afternoon at the lab.
return {
	suburb = {
		wall = { color = rgb(84, 158, 70), material = Enum.Material.LeafyGrass },
		ground = rgb(116, 196, 92), groundMaterial = Enum.Material.Grass, road = rgb(92, 96, 110), roadMaterial = Enum.Material.Asphalt,
		edge = rgb(240, 240, 244), hazard = rgb(255, 196, 50), props = { "house", "tree", "tree", "bush", "lamp" },
		time = 16.2, ambient = rgb(172, 158, 160), haze = rgb(255, 220, 206), glow = rgb(255, 164, 140), misty = 1.75, glare = 0.5, density = 0.3, clouds = 0.45,
		pit = rgb(60, 140, 220), pitMaterial = Enum.Material.Glass,
	},
	farm = {
		dressing = "straw",
		wall = { color = rgb(214, 172, 74), material = Enum.Material.LeafyGrass, top = rgb(244, 208, 110), topMaterial = Enum.Material.LeafyGrass },
		ground = rgb(168, 200, 84), groundMaterial = Enum.Material.Grass, road = rgb(168, 124, 82), roadMaterial = Enum.Material.Ground,
		edge = rgb(150, 100, 60), hazard = rgb(120, 82, 50), props = { "barn", "tree", "hay", "hay", "bush", "windmill" },
		time = 15, ambient = rgb(166, 162, 142), haze = rgb(255, 240, 200), glow = rgb(255, 222, 150), misty = 1.7, glare = 0.3, density = 0.28, clouds = 0.55,
		pit = rgb(60, 140, 220), pitMaterial = Enum.Material.Glass,
	},
	snow = {
		dressing = "snow", weather = "snow",
		wall = { color = rgb(66, 118, 92), material = Enum.Material.LeafyGrass, top = rgb(244, 249, 255), topMaterial = Enum.Material.Snow },
		ground = rgb(240, 246, 255), groundMaterial = Enum.Material.Snow, road = rgb(122, 134, 156), roadMaterial = Enum.Material.Slate,
		edge = rgb(200, 222, 244), hazard = rgb(255, 120, 90), props = { "pine", "pine", "pine", "snowman", "rock", "cabin" },
		time = 13.6, ambient = rgb(160, 176, 206), haze = rgb(220, 236, 255), glow = rgb(200, 224, 255), misty = 1.3, glare = 0.2, density = 0.34, clouds = 0.65,
		pit = rgb(120, 200, 240), pitMaterial = Enum.Material.Ice,
	},
	canyon = {
		dressing = "sand", weather = "sand",
		wall = { color = rgb(206, 112, 62), material = Enum.Material.Sandstone, top = rgb(236, 164, 104), topMaterial = Enum.Material.Sand },
		ground = rgb(222, 146, 88), groundMaterial = Enum.Material.Sand, road = rgb(168, 104, 72), roadMaterial = Enum.Material.Sandstone,
		edge = rgb(130, 74, 50), hazard = rgb(255, 214, 90), props = { "mesa", "cactus", "cactus", "rock", "rock" },
		time = 12.2, ambient = rgb(180, 162, 142), haze = rgb(255, 222, 180), glow = rgb(255, 190, 120), misty = 1.7, glare = 0.2, density = 0.29, clouds = 0.2,
		pit = rgb(120, 60, 40), pitMaterial = Enum.Material.Rock,
	},
	magma = {
		dressing = "cracks", weather = "embers",
		wall = { color = rgb(132, 92, 104), material = Enum.Material.Rock, top = rgb(255, 126, 48), topMaterial = Smooth },
		ground = rgb(178, 144, 150), groundMaterial = Enum.Material.Slate, road = rgb(92, 88, 104), roadMaterial = Enum.Material.Asphalt,
		edge = rgb(255, 132, 60), hazard = rgb(255, 206, 60), props = { "volcano", "lab", "tank", "burnt", "burnt", "rock" }, soil = rgb(132, 92, 104),
		time = 9.4, ambient = rgb(132, 104, 116), haze = rgb(120, 76, 74), glow = rgb(255, 104, 48), misty = 2.2, glare = 0.4, density = 0.36, clouds = 0.86,
		smoke = rgb(74, 58, 66), sunlight = 1.3,
		pit = rgb(255, 112, 36), pitMaterial = Smooth,
	},
	harbour = {
		dressing = "beach",
		wall = { color = rgb(236, 208, 156), material = Enum.Material.Sandstone, top = rgb(112, 194, 92), topMaterial = Enum.Material.Grass },
		ground = rgb(36, 150, 200), groundMaterial = Smooth, road = rgb(60, 184, 222), roadMaterial = Smooth, sea = rgb(120, 224, 246),
		edge = rgb(255, 92, 70), hazard = rgb(206, 148, 90), props = { "island", "sailboat", "searock", "lighthouse", "buoy", "buoy" },
		time = 8.2, ambient = rgb(174, 162, 148), haze = rgb(255, 226, 176), glow = rgb(255, 196, 110), misty = 1.8, glare = 0.5, density = 0.27, clouds = 0.5,
		pit = rgb(20, 90, 150), pitMaterial = Smooth,
	},
	shark = {
		dressing = "beach",
		wall = { color = rgb(232, 128, 112), material = Enum.Material.Rock, top = rgb(255, 214, 150), topMaterial = Enum.Material.Sand },
		ground = rgb(22, 92, 168), groundMaterial = Smooth, road = rgb(34, 118, 196), roadMaterial = Smooth, sea = rgb(80, 176, 236),
		edge = rgb(255, 204, 50), hazard = rgb(120, 130, 150), props = { "shark", "shark", "searock", "wreck", "island", "buoy" },
		time = 7, ambient = rgb(176, 140, 140), haze = rgb(255, 180, 130), glow = rgb(255, 120, 80), misty = 2.2, glare = 0.6, density = 0.33, clouds = 0.5,
		pit = rgb(20, 60, 120), pitMaterial = Smooth,
	},
	storm = {
		dressing = "puddles", weather = "rain",
		wall = { color = rgb(74, 72, 112), material = Enum.Material.Slate, top = rgb(120, 112, 176), topMaterial = Enum.Material.Slate },
		ground = rgb(36, 54, 98), groundMaterial = Smooth, road = rgb(48, 74, 126), roadMaterial = Smooth, sea = rgb(92, 126, 184),
		edge = rgb(190, 90, 255), hazard = rgb(150, 110, 80), props = { "searock", "searock", "wreck", "iceberg", "shark", "lighthouse" },
		time = 6.4, ambient = rgb(120, 124, 160), haze = rgb(120, 130, 170), glow = rgb(120, 130, 170), misty = 1.4, glare = 0.2, density = 0.46, clouds = 0,
		pit = rgb(20, 30, 60), pitMaterial = Smooth,
	},
} :: { [string]: Theme }
