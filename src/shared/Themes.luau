--!strict
-- The colours, scenery and light of each kind of level.

export type Theme = {
	ground: Color3,
	groundMaterial: Enum.Material,
	road: Color3,
	roadMaterial: Enum.Material,
	edge: Color3,
	hazard: Color3,
	props: { string },
	time: number,
	ambient: Color3,
	haze: Color3,
	density: number,
	pit: Color3,
	pitMaterial: Enum.Material,
	sea: Color3?, -- water lies over everything but the depot
	soil: Color3?, -- the sides of the pits, if not like the ground
	wall: Wall?, -- round the whole map, unless it has mountains (see Land.luau)
	works: boolean?, -- an industrial road, from Works.luau
	wild: { string }?, -- what stands on lanes nobody has yet
	look: Look?,
}
-- A tall wall in the colours of the level, with something along the top of it.
export type Wall = { color: Color3, material: Enum.Material, top: Color3?, topMaterial: Enum.Material? }

-- The sky and light, where a level has its own. Anything left out stays as it is for the rest.
export type Look = {
	brightness: number?,
	latitude: number?, -- moves the sun round
	exposure: number?,
	diffuse: number?,
	shine: number?, -- how much shiny things mirror the sky
	outdoor: Color3?,
	decay: Color3?,
	hazy: number?,
	glare: number?,
	offset: number?,
	clearFor: number?, -- studs before the haze starts
	bloom: number?,
	rays: number?,
	saturation: number?,
	contrast: number?,
	tint: Color3?,
	stars: number?,
	sun: number?, -- how big it is
	clouds: { color: Color3, cover: number, density: number }?,
}

local rgb = Color3.fromRGB
local Smooth = Enum.Material.SmoothPlastic

return {
	suburb = {
		wall = { color = rgb(84, 158, 70), material = Enum.Material.LeafyGrass },
		ground = rgb(116, 196, 92), groundMaterial = Enum.Material.Grass, road = rgb(92, 96, 110), roadMaterial = Enum.Material.Asphalt,
		edge = rgb(240, 240, 244), hazard = rgb(255, 196, 50), props = { "house", "tree", "tree", "bush", "lamp" },
		time = 14, ambient = rgb(150, 160, 180), haze = rgb(200, 226, 255), density = 0.28, pit = rgb(60, 140, 220), pitMaterial = Enum.Material.Glass,
	},
	farm = {
		wall = { color = rgb(214, 172, 74), material = Enum.Material.LeafyGrass, top = rgb(244, 208, 110), topMaterial = Enum.Material.LeafyGrass },
		ground = rgb(168, 200, 84), groundMaterial = Enum.Material.Grass, road = rgb(168, 124, 82), roadMaterial = Enum.Material.Ground,
		edge = rgb(150, 100, 60), hazard = rgb(120, 82, 50), props = { "barn", "tree", "hay", "hay", "bush", "windmill" },
		time = 16.6, ambient = rgb(176, 154, 130), haze = rgb(255, 224, 170), density = 0.32, pit = rgb(60, 140, 220), pitMaterial = Enum.Material.Glass,
	},
	snow = {
		wall = { color = rgb(66, 118, 92), material = Enum.Material.LeafyGrass, top = rgb(244, 249, 255), topMaterial = Enum.Material.Snow },
		ground = rgb(240, 246, 255), groundMaterial = Enum.Material.Snow, road = rgb(122, 134, 156), roadMaterial = Enum.Material.Slate,
		edge = rgb(200, 222, 244), hazard = rgb(255, 120, 90), props = { "pine", "pine", "pine", "snowman", "rock", "cabin" },
		time = 9, ambient = rgb(160, 176, 206), haze = rgb(220, 236, 255), density = 0.38, pit = rgb(120, 200, 240), pitMaterial = Enum.Material.Ice,
	},
	canyon = {
		wall = { color = rgb(206, 112, 62), material = Enum.Material.Sandstone, top = rgb(236, 164, 104), topMaterial = Enum.Material.Sand },
		ground = rgb(222, 146, 88), groundMaterial = Enum.Material.Sand, road = rgb(168, 104, 72), roadMaterial = Enum.Material.Sandstone,
		edge = rgb(130, 74, 50), hazard = rgb(255, 214, 90), props = { "mesa", "cactus", "cactus", "rock", "rock" },
		time = 17.3, ambient = rgb(184, 140, 120), haze = rgb(255, 196, 140), density = 0.34, pit = rgb(120, 60, 40), pitMaterial = Enum.Material.Rock,
	},
	-- Lava Lab. The older, realistic look is "lava" below.
	magma = {
		wall = { color = rgb(74, 42, 46), material = Enum.Material.Slate, top = rgb(168, 48, 40), topMaterial = Enum.Material.Slate },
		ground = rgb(96, 62, 64), groundMaterial = Enum.Material.Slate, road = rgb(66, 60, 72), roadMaterial = Enum.Material.Asphalt,
		edge = rgb(214, 84, 56), hazard = rgb(255, 176, 50), props = { "vent", "pool", "shard", "shard", "rock" }, soil = rgb(70, 40, 42),
		time = 16.6, ambient = rgb(170, 134, 142), haze = rgb(255, 168, 132), density = 0.3, pit = rgb(255, 92, 20), pitMaterial = Enum.Material.Neon,
	},
	lava = {
		works = true, ground = rgb(124, 110, 106), groundMaterial = Enum.Material.Basalt, road = rgb(58, 56, 60), roadMaterial = Enum.Material.Asphalt,
		edge = rgb(134, 128, 122), hazard = rgb(72, 70, 74), props = {},
		time = 16.9, ambient = rgb(104, 88, 90), haze = rgb(176, 92, 60), density = 0.3, pit = rgb(255, 112, 36), pitMaterial = Enum.Material.CrackedLava,
		look = {
			brightness = 3.4, latitude = -50, exposure = 0.25, diffuse = 1, shine = 1, outdoor = rgb(176, 148, 142), decay = rgb(70, 48, 50), hazy = 2.3, glare = 0.1,
			offset = 0.35, clearFor = 260, bloom = 0.4, rays = 0.2, saturation = 0, contrast = 0.12, tint = rgb(255, 240, 228), stars = 4000, sun = 16,
			clouds = { color = rgb(84, 68, 66), cover = 0.6, density = 0.5 },
		},
	},
	harbour = {
		wall = { color = rgb(236, 208, 156), material = Enum.Material.Sandstone, top = rgb(112, 194, 92), topMaterial = Enum.Material.Grass },
		ground = rgb(36, 150, 200), groundMaterial = Smooth, road = rgb(60, 184, 222), roadMaterial = Smooth, sea = rgb(120, 224, 246),
		edge = rgb(255, 92, 70), hazard = rgb(206, 148, 90), props = { "island", "sailboat", "searock", "lighthouse", "buoy", "buoy" },
		time = 14.5, ambient = rgb(160, 176, 190), haze = rgb(206, 240, 255), density = 0.26, pit = rgb(20, 90, 150), pitMaterial = Smooth,
	},
	shark = {
		wall = { color = rgb(232, 128, 112), material = Enum.Material.Rock, top = rgb(255, 214, 150), topMaterial = Enum.Material.Sand },
		ground = rgb(22, 92, 168), groundMaterial = Smooth, road = rgb(34, 118, 196), roadMaterial = Smooth, sea = rgb(80, 176, 236),
		edge = rgb(255, 204, 50), hazard = rgb(120, 130, 150), props = { "shark", "shark", "searock", "wreck", "island", "buoy" },
		time = 17, ambient = rgb(160, 150, 170), haze = rgb(255, 206, 170), density = 0.32, pit = rgb(20, 60, 120), pitMaterial = Smooth,
	},
	storm = {
		wall = { color = rgb(74, 72, 112), material = Enum.Material.Slate, top = rgb(120, 112, 176), topMaterial = Enum.Material.Slate },
		ground = rgb(36, 54, 98), groundMaterial = Smooth, road = rgb(48, 74, 126), roadMaterial = Smooth, sea = rgb(92, 126, 184),
		edge = rgb(190, 90, 255), hazard = rgb(150, 110, 80), props = { "searock", "searock", "wreck", "iceberg", "shark", "lighthouse" },
		time = 6.4, ambient = rgb(120, 124, 160), haze = rgb(120, 130, 170), density = 0.46, pit = rgb(20, 30, 60), pitMaterial = Smooth,
	},
} :: { [string]: Theme }
