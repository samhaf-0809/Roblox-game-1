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
	divider: ((base: CFrame, long: number, random: Random) -> ())?, -- one stretch of the wall between lanes
	street: { string }?, -- what stands along the street behind the lanes
	wild: { string }?, -- what stands on lanes nobody has yet
	look: Look?,
}
-- The sky and light, where a level has its own. Anything left out stays as it is for the rest.
export type Look = {
	brightness: number?,
	latitude: number?, -- moves the sun round
	exposure: number?,
	diffuse: number?,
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

local Props = require(script.Parent:WaitForChild("Props"))

local rgb = Color3.fromRGB
local Smooth = Enum.Material.SmoothPlastic

-- Broken columns of black rock with lava showing between them.
local function basalt(base: CFrame, long: number, random: Random)
	local high = random:NextNumber(4, 11)
	local color = rgb(66, 48, 82):Lerp(rgb(104, 80, 122), random:NextNumber())
	Props.prop(Vector3.new(random:NextNumber(4, 6), high, long * 0.86), base * CFrame.new(0, high / 2 - 0.6, 0) * CFrame.Angles(0, random:NextNumber(-0.09, 0.09), random:NextNumber(-0.1, 0.1)), color, Enum.Material.Basalt)
	Props.prop(Vector3.new(3, 1.2, long), base * CFrame.new(0, 0.2, 0), rgb(255, 104, 24), Enum.Material.Neon)
end

return {
	suburb = {
		ground = rgb(116, 196, 92), groundMaterial = Enum.Material.Grass, road = rgb(92, 96, 110), roadMaterial = Enum.Material.Asphalt,
		edge = rgb(240, 240, 244), hazard = rgb(255, 196, 50), props = { "house", "tree", "tree", "bush", "lamp" },
		time = 14, ambient = rgb(150, 160, 180), haze = rgb(200, 226, 255), density = 0.28, pit = rgb(60, 140, 220), pitMaterial = Enum.Material.Glass,
	},
	farm = {
		ground = rgb(168, 200, 84), groundMaterial = Enum.Material.Grass, road = rgb(168, 124, 82), roadMaterial = Enum.Material.Ground,
		edge = rgb(150, 100, 60), hazard = rgb(120, 82, 50), props = { "barn", "tree", "hay", "hay", "bush", "windmill" },
		time = 16.6, ambient = rgb(176, 154, 130), haze = rgb(255, 224, 170), density = 0.32, pit = rgb(60, 140, 220), pitMaterial = Enum.Material.Glass,
	},
	snow = {
		ground = rgb(240, 246, 255), groundMaterial = Enum.Material.Snow, road = rgb(122, 134, 156), roadMaterial = Enum.Material.Slate,
		edge = rgb(200, 222, 244), hazard = rgb(255, 120, 90), props = { "pine", "pine", "pine", "snowman", "rock", "cabin" },
		time = 9, ambient = rgb(160, 176, 206), haze = rgb(220, 236, 255), density = 0.38, pit = rgb(120, 200, 240), pitMaterial = Enum.Material.Ice,
	},
	canyon = {
		ground = rgb(222, 146, 88), groundMaterial = Enum.Material.Sand, road = rgb(168, 104, 72), roadMaterial = Enum.Material.Sandstone,
		edge = rgb(130, 74, 50), hazard = rgb(255, 214, 90), props = { "mesa", "cactus", "cactus", "rock", "rock" },
		time = 17.3, ambient = rgb(184, 140, 120), haze = rgb(255, 196, 140), density = 0.34, pit = rgb(120, 60, 40), pitMaterial = Enum.Material.Rock,
	},
	lava = {
		ground = rgb(122, 98, 136), groundMaterial = Enum.Material.Basalt, road = rgb(150, 140, 176), roadMaterial = Enum.Material.DiamondPlate,
		edge = rgb(255, 120, 40), hazard = rgb(190, 90, 255), props = { "shard", "shard", "shard", "pool", "vent", "crystal", "tank" },
		time = 17.1, ambient = rgb(206, 150, 184), haze = rgb(214, 66, 32), density = 0.27, pit = rgb(255, 96, 20), pitMaterial = Enum.Material.Neon,
		divider = basalt, street = { "lamp", "shard", "crystal", "shard" }, wild = { "shard", "shard", "shard", "pool", "vent" },
		look = {
			brightness = 4, latitude = -50, exposure = -0.25, diffuse = 0.6, outdoor = rgb(160, 104, 146), decay = rgb(58, 18, 70), hazy = 2.5, glare = 0,
			offset = 0.35, clearFor = 260, bloom = 0.5, rays = 0.22, saturation = 0.18, contrast = 0.14, tint = rgb(255, 228, 214), stars = 4000, sun = 16,
			clouds = { color = rgb(82, 40, 74), cover = 0.6, density = 0.5 },
		},
	},
	harbour = {
		ground = rgb(36, 150, 200), groundMaterial = Smooth, road = rgb(60, 184, 222), roadMaterial = Smooth, sea = rgb(120, 224, 246), street = { "lamp", "buoy", "searock" },
		edge = rgb(255, 92, 70), hazard = rgb(206, 148, 90), props = { "island", "sailboat", "searock", "lighthouse", "buoy", "buoy" },
		time = 14.5, ambient = rgb(160, 176, 190), haze = rgb(206, 240, 255), density = 0.26, pit = rgb(20, 90, 150), pitMaterial = Smooth,
	},
	shark = {
		ground = rgb(22, 92, 168), groundMaterial = Smooth, road = rgb(34, 118, 196), roadMaterial = Smooth, sea = rgb(80, 176, 236), street = { "lamp", "buoy", "searock" },
		edge = rgb(255, 204, 50), hazard = rgb(120, 130, 150), props = { "shark", "shark", "searock", "wreck", "island", "buoy" },
		time = 17, ambient = rgb(160, 150, 170), haze = rgb(255, 206, 170), density = 0.32, pit = rgb(20, 60, 120), pitMaterial = Smooth,
	},
	storm = {
		ground = rgb(36, 54, 98), groundMaterial = Smooth, road = rgb(48, 74, 126), roadMaterial = Smooth, sea = rgb(92, 126, 184), street = { "lamp", "searock", "buoy" },
		edge = rgb(190, 90, 255), hazard = rgb(150, 110, 80), props = { "searock", "searock", "wreck", "iceberg", "shark", "lighthouse" },
		time = 6.4, ambient = rgb(120, 124, 160), haze = rgb(120, 130, 170), density = 0.46, pit = rgb(20, 30, 60), pitMaterial = Smooth,
	},
} :: { [string]: Theme }
