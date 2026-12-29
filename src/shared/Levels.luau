--!strict
-- Each level has its own road, look and cargo. Star numbers are pay targets.
-- They come in worlds, each with its own vehicles: land, then sea, then space.
-- Prices start small and climb fast: quick to begin with, slower later on.

export type Obstacle = {
	kind: "bump" | "ramp" | "leftBump" | "rightBump" | "ice" | "bridge" | "wave" | "leftBarrier" | "rightBarrier" | "roller",
	z: number, -- its middle, but the near end of ice and bridges
	height: number?,
	length: number?,
	width: number?, -- of a bridge, or how far a barrier reaches in from the kerb
	x: number?, -- how far off the middle of the road a bridge is
	seconds: number?, -- for a roller to go across and back
}
export type World = "land" | "water" | "space"
export type Level = {
	name: string,
	icon: string,
	blurb: string,
	price: number, -- cash to open it
	theme: string,
	world: World?, -- on land unless given
	gravity: number?, -- as a share of the usual
	pace: number?, -- how good an engine the speed bonus expects, if not the same as its number
	color: Color3,
	length: number,
	stars: { number },
	cargo: { string },
	always: { string }, -- the level's signature item turns up every run
	big: string, -- what two people can lift together
	obstacles: { Obstacle },
}

local function bump(z: number, height: number): Obstacle
	return { kind = "bump", z = z, height = height }
end
local function left(z: number, height: number): Obstacle
	return { kind = "leftBump", z = z, height = height }
end
local function right(z: number, height: number): Obstacle
	return { kind = "rightBump", z = z, height = height }
end
local function ramp(z: number, height: number): Obstacle
	return { kind = "ramp", z = z, height = height }
end
local function ice(z: number, length: number): Obstacle
	return { kind = "ice", z = z, length = length }
end
local function bridge(z: number, length: number, width: number, x: number?): Obstacle
	return { kind = "bridge", z = z, length = length, width = width, x = x }
end
local function wave(z: number, height: number): Obstacle
	return { kind = "wave", z = z, height = height }
end
-- A slanted wall closing one side of the road, so there is only a gap on the other.
-- About 54 past a ramp, a fast vehicle can fly over it instead.
local function shutLeft(z: number, reach: number): Obstacle
	return { kind = "leftBarrier", z = z, width = reach }
end
local function shutRight(z: number, reach: number): Obstacle
	return { kind = "rightBarrier", z = z, width = reach }
end
-- Something big that goes from kerb to kerb and back.
local function roller(z: number, seconds: number): Obstacle
	return { kind = "roller", z = z, seconds = seconds }
end

local list: { Level } = {
	{
		name = "Maple Street",
		icon = "🏡",
		blurb = "Moving day. Mind the fish tank.",
		price = 0,
		theme = "suburb",
		color = Color3.fromRGB(96, 190, 92),
		length = 650,
		stars = { 300, 800, 1600 },
		always = { "Fish tank" },
		big = "Hot tub",
		cargo = { "Sofa", "Fridge", "Telly", "Beach ball", "Bowling ball", "Washing machine", "Rolled rug", "Moving box", "Tall lamp" },
		obstacles = {
			bump(-80, 1), bump(-120, 1.4), left(-165, 1.8), right(-190, 1.8), ramp(-250, 4.5),
			bump(-320, 1.4), bump(-332, 1.4), bump(-344, 1.4), shutRight(-400, 13), left(-455, 2.2),
			ramp(-510, 5.5), bump(-585, 1.8), bump(-610, 1.8),
		},
	},
	{
		name = "Farm Lane",
		icon = "🐔",
		blurb = "The chicken did not agree to this.",
		price = 900,
		theme = "farm",
		color = Color3.fromRGB(238, 178, 62),
		length = 750,
		stars = { 500, 1300, 2400 },
		always = { "Chicken" },
		big = "Prize cow",
		cargo = { "Hay bale", "Milk churn", "Pumpkin", "Egg crate", "Apple crate", "Scarecrow", "Barrel", "Beehive", "Rolled rug" },
		obstacles = {
			left(-80, 1.6), right(-100, 1.6), left(-120, 1.6), right(-140, 1.6), bump(-185, 1.8), ramp(-240, 5.5),
			shutLeft(-310, 15), bump(-360, 1.2), bump(-370, 1.2), bump(-380, 1.2), bump(-390, 1.2), bump(-400, 1.2), roller(-445, 6),
			left(-485, 2.6), right(-512, 2.6), ramp(-565, 5.5), shutRight(-618, 15), bump(-682, 2), left(-705, 2.2), right(-722, 2.2),
		},
	},
	{
		name = "Frosty Pass",
		icon = "❄️",
		blurb = "Ice, snow and no brakes.",
		price = 4500,
		theme = "snow",
		color = Color3.fromRGB(110, 190, 240),
		length = 850,
		stars = { 900, 2200, 4200 },
		always = { "Snow globe" },
		big = "Ice castle",
		cargo = { "Red present", "Blue present", "Ice swan", "Christmas tree", "Penguin", "Sled", "Barrel", "Giant snowball", "Fridge" },
		obstacles = {
			ice(-90, 60), bump(-180, 1.7), shutRight(-228, 16), ice(-270, 70), ramp(-370, 6), roller(-430, 5.5), bump(-465, 1.9), bump(-480, 1.9),
			ice(-505, 80), right(-615, 2.7), left(-638, 2.7), ramp(-685, 6.5), shutLeft(-738, 16), ice(-778, 30), bump(-822, 2.2), bump(-836, 2.2),
		},
	},
	{
		name = "Dynamite Canyon",
		icon = "🧨",
		blurb = "Bumps make the bomb angry.",
		price = 15000,
		theme = "canyon",
		color = Color3.fromRGB(226, 110, 62),
		length = 950,
		stars = { 2800, 6500, 11500 },
		always = { "Dynamite" },
		big = "Stagecoach",
		cargo = { "Gold crate", "Cactus", "Dino egg", "Wagon wheel", "Safe", "Chicken", "Barrel", "Dino skull", "Water jug" },
		obstacles = {
			bump(-80, 1.7), bridge(-125, 75, 22), shutLeft(-245, 17), right(-292, 2.6), ramp(-345, 6.5), roller(-410, 5),
			bridge(-450, 50, 19, -6), bridge(-545, 55, 19, 6), bump(-640, 1.6), bump(-652, 1.6), bump(-664, 1.6), ramp(-715, 6.5),
			shutRight(-780, 17), bridge(-815, 75, 18), bump(-918, 2.3),
		},
	},
	{
		name = "Lava Lab",
		icon = "🌋",
		blurb = "Everything here is worth a fortune.",
		price = 55000,
		theme = "magma",
		color = Color3.fromRGB(176, 74, 214),
		length = 1050,
		stars = { 8000, 20000, 40000 },
		always = { "Mini nuke", "Robo chicken" },
		big = "Doomsday machine",
		cargo = { "Disco ball", "Golden statue", "Arcade machine", "Lava lamp", "Piano", "Crystal", "Safe", "Dino egg", "Gold crate" },
		obstacles = {
			ramp(-80, 5.5), bridge(-130, 85, 20), shutRight(-250, 18), left(-295, 2.6), right(-320, 2.6), roller(-360, 4.6),
			bridge(-400, 55, 18, -6), bridge(-505, 55, 18, 6), ramp(-605, 7), bump(-670, 1.7), bump(-682, 1.7), bump(-694, 1.7),
			shutLeft(-740, 18), roller(-785, 4.6), bridge(-820, 90, 17), left(-945, 2.8), right(-970, 2.8), bump(-1010, 2.2), bump(-1028, 2.2),
		},
	},
	{
		name = "Sunny Harbour",
		icon = "⚓",
		blurb = "The road ran out. Take the raft!",
		price = 210000,
		theme = "harbour",
		world = "water",
		color = Color3.fromRGB(40, 190, 226),
		length = 900,
		stars = { 15000, 38000, 78000 },
		always = { "Rubber duck" },
		big = "Submarine",
		cargo = { "Treasure chest", "Anchor", "Fish crate", "Ship's wheel", "Shark tank", "Pearl", "Deckchair", "Cannon", "Barrel" },
		obstacles = {
			wave(-85, 1.8), wave(-125, 2), wave(-165, 2.2), shutLeft(-222, 16), right(-268, 2.4), ramp(-325, 5.5), wave(-405, 2.4), wave(-440, 2.4),
			wave(-475, 2.4), roller(-525, 5), wave(-575, 2.8), ramp(-645, 6.5), shutRight(-698, 16), wave(-775, 2.4), wave(-805, 2.7), wave(-835, 3), left(-870, 2.2),
		},
	},
	{
		name = "Shark Bay",
		icon = "🦈",
		blurb = "Do not feed them your cargo.",
		price = 950000,
		theme = "shark",
		world = "water",
		color = Color3.fromRGB(60, 120, 220),
		length = 1050,
		stars = { 28000, 70000, 140000 },
		always = { "Shark tank", "Octopus" },
		big = "Baby whale",
		cargo = { "Treasure chest", "Mermaid statue", "Diving helmet", "Giant clam", "Pearl", "Cannon", "Anchor", "Ship's wheel", "Rubber duck" },
		obstacles = {
			wave(-80, 1.9), left(-120, 2.7), right(-145, 2.7), roller(-185, 4.5), wave(-230, 2.6), wave(-268, 2.6), ramp(-335, 6.5), shutRight(-389, 18), wave(-460, 2.7),
			wave(-495, 2.7), wave(-530, 2.7), roller(-575, 4.3), ramp(-625, 6.5), right(-695, 2.9), left(-722, 2.9), shutLeft(-775, 18), wave(-825, 3), wave(-863, 3), ramp(-920, 7), roller(-985, 4.1), wave(-1025, 2.7),
		},
	},
	{
		name = "Pirate Cove",
		icon = "🏴‍☠️",
		blurb = "Finders keepers. Mind the barrels.",
		price = 3400000,
		theme = "pirate",
		world = "water",
		pace = 7.5,
		color = Color3.fromRGB(196, 78, 110),
		length = 1120,
		stars = { 55000, 150000, 300000 },
		always = { "Parrot", "Powder keg" },
		big = "Kraken statue",
		cargo = { "Pirate hat", "Treasure map", "Crystal skull", "Ship in a bottle", "Pile of gold", "Pirate flag", "Cannon", "Treasure chest", "Mermaid statue" },
		obstacles = {
			wave(-80, 2.2), wave(-116, 2.5), wave(-152, 2.7), shutRight(-210, 19), roller(-258, 4.3), ramp(-308, 6.5), shutLeft(-362, 19), left(-425, 3), right(-452, 3),
			wave(-500, 3), wave(-540, 3), wave(-580, 3.3), roller(-625, 4.1), ramp(-680, 7), shutRight(-734, 19), wave(-800, 3.3), wave(-842, 3.4), right(-888, 3.1), left(-915, 3.1),
			roller(-958, 3.9), shutLeft(-1010, 19), wave(-1060, 3.2), wave(-1094, 3.2),
		},
	},
	{
		name = "Storm Sea",
		icon = "🌩️",
		blurb = "Waves as big as your boat.",
		price = 5200000,
		theme = "storm",
		world = "water",
		pace = 8,
		color = Color3.fromRGB(112, 92, 200),
		length = 1200,
		stars = { 80000, 210000, 420000 },
		always = { "Lightning jar", "Sea mine" },
		big = "Storm machine",
		cargo = { "Mermaid statue", "Giant clam", "Golden trident", "Treasure chest", "Diving helmet", "Shark tank", "Octopus", "Pearl", "Cannon" },
		obstacles = {
			wave(-80, 2.5), wave(-118, 2.9), wave(-156, 3.3), shutLeft(-215, 20), wave(-268, 3.3), wave(-312, 3.7), roller(-355, 4), ramp(-405, 7), wave(-485, 3.3), wave(-523, 3.3),
			wave(-561, 3.7), right(-608, 3.3), left(-636, 3.3), shutRight(-695, 20), wave(-750, 3.9), wave(-796, 3.9), roller(-840, 3.8), ramp(-890, 7.5), wave(-972, 3.5), wave(-1012, 3.9), wave(-1052, 4.1), shutLeft(-1108, 20), wave(-1160, 3.7),
		},
	},
	{
		name = "Moon Base",
		icon = "🌙",
		blurb = "Off the planet. Mind the craters.",
		price = 14000000,
		theme = "moon",
		world = "space",
		pace = 9,
		gravity = 0.6,
		color = Color3.fromRGB(120, 140, 190),
		length = 1050,
		stars = { 130000, 340000, 700000 },
		always = { "Little alien" },
		big = "Space capsule",
		cargo = { "Moon rock", "Moon cheese", "Space helmet", "Telescope", "Satellite", "Oxygen tank", "Moon flag", "Robot", "Jar of stars" },
		obstacles = {
			bump(-76, 1.3), bump(-90, 1.3), bridge(-130, 70, 20), shutRight(-255, 17), ramp(-310, 7), roller(-385, 4.5),
			bridge(-425, 55, 19, -6), bridge(-525, 55, 19, 6), bump(-620, 1.4), bump(-632, 1.4), bump(-644, 1.4), ramp(-700, 7.5),
			shutLeft(-780, 18), left(-828, 3), right(-852, 3), bridge(-890, 70, 18), roller(-1005, 4.2),
		},
	},
	{
		name = "Red Planet",
		icon = "🪐",
		blurb = "The locals want their egg back.",
		price = 17000000,
		theme = "mars",
		world = "space",
		pace = 10,
		gravity = 0.75,
		color = Color3.fromRGB(232, 96, 60),
		length = 1150,
		stars = { 220000, 570000, 1150000 },
		always = { "Martian egg", "Ray gun" },
		big = "Crashed saucer",
		cargo = { "Mars rover", "Red crystal", "Plasma ball", "Alien plant", "Satellite", "Robot", "Little alien", "Oxygen tank" },
		obstacles = {
			ramp(-85, 6), shutLeft(-139, 18), bridge(-195, 60, 18, 6), bridge(-302, 60, 18, -6), roller(-400, 4), bump(-440, 1.5), bump(-452, 1.5), bump(-464, 1.5),
			ramp(-520, 7.5), shutRight(-600, 19), left(-650, 3.2), right(-676, 3.2), bridge(-715, 105, 17), roller(-858, 3.9),
			ramp(-905, 7.5), bridge(-975, 50, 17, -5), bridge(-1068, 45, 17, 5),
		},
	},
	{
		name = "Slime Planet",
		icon = "🟢",
		blurb = "Slippery, sticky and very green.",
		price = 100000000,
		theme = "slime",
		world = "space",
		gravity = 0.7,
		pace = 10.5,
		color = Color3.fromRGB(96, 214, 84),
		length = 1200,
		stars = { 400000, 1100000, 2300000 },
		always = { "Baby slime", "Slime bomb" },
		big = "King slime",
		cargo = { "Slime jar", "Goo blaster", "Glowshroom", "Slime crown", "Alien frog", "Goo beaker", "Jelly fossil", "Alien plant", "Plasma ball" },
		obstacles = {
			ramp(-85, 6.5), shutRight(-139, 19), ice(-180, 60), left(-275, 3.3), right(-301, 3.3), bridge(-340, 60, 17, -6), roller(-440, 3.9), ice(-470, 70),
			shutLeft(-592, 19), bump(-638, 1.8), bump(-651, 1.8), bump(-664, 1.8), bridge(-700, 100, 16.5), ramp(-850, 7.5), shutRight(-904, 20), roller(-952, 3.8),
			bump(-998, 2), bump(-1012, 2), bridge(-1070, 55, 16.5, 4), ice(-1145, 55),
		},
	},
	{
		name = "Galaxy's Edge",
		icon = "🌌",
		blurb = "Nothing past here. Drive carefully.",
		price = 165000000,
		theme = "void",
		world = "space",
		pace = 11,
		gravity = 0.75,
		color = Color3.fromRGB(150, 70, 240),
		length = 1250,
		stars = { 600000, 1700000, 3600000 },
		always = { "Tiny black hole", "Unstable core" },
		big = "Star engine",
		cargo = { "Fallen star", "Cosmic crown", "Time machine", "Pocket planet", "Martian egg", "Mars rover", "Plasma ball", "Red crystal" },
		obstacles = {
			bridge(-80, 80, 18), roller(-198, 3.8), shutRight(-250, 20), ramp(-296, 5), bridge(-390, 45, 17, 6), bridge(-480, 45, 17, -6), bridge(-570, 45, 17, 6),
			left(-655, 3.4), right(-682, 3.4), roller(-725, 3.8), shutLeft(-770, 18), bridge(-832, 108, 16), bump(-975, 1.7), bump(-988, 1.7), bump(-1001, 1.7),
			roller(-1045, 3.6), ramp(-1090, 8), bridge(-1168, 55, 16),
		},
	},
}

-- The worlds in order, and the first level of each.
local worlds: { { id: World, name: string } } = { { id = "land", name = "LAND" }, { id = "water", name = "SEA" }, { id = "space", name = "SPACE" } }
local first: { [string]: number } = {}

local function worldOf(index: number): World
	return list[index].world or "land"
end
for index in list do
	local world = worldOf(index)
	first[world] = first[world] or index
end

-- Saves keep levels by number. This is where each one went when two were put in the
-- middle, from when there were eleven.
local function moved(old: number): number
	return if old >= 11 then old + 2 elseif old >= 8 then old + 1 else old
end

return { list = list, worlds = worlds, first = first, worldOf = worldOf, moved = moved }
