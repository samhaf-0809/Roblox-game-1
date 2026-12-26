--!strict
-- Each level has its own road, look and cargo. Star numbers are pay targets.
-- Water levels come last and need a boat. Prices start small and climb fast: quick to begin with, slower later on.

export type Obstacle = {
	kind: "bump" | "ramp" | "leftBump" | "rightBump" | "ice" | "bridge" | "wave",
	z: number,
	height: number?,
	length: number?,
	width: number?,
}
export type Level = {
	name: string,
	icon: string,
	blurb: string,
	price: number, -- cash to open it
	theme: string,
	water: boolean?, -- needs a boat
	color: Color3,
	length: number,
	bonusSeconds: number,
	stars: { number },
	cargo: { string },
	always: { string }, -- the level's signature item turns up every run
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
local function bridge(z: number, length: number, width: number): Obstacle
	return { kind = "bridge", z = z, length = length, width = width }
end

local function wave(z: number, height: number): Obstacle
	return { kind = "wave", z = z, height = height }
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
		bonusSeconds = 45,
		stars = { 300, 800, 1600 },
		always = { "Fish tank" },
		cargo = { "Sofa", "Fridge", "Telly", "Beach ball", "Bowling ball", "Washing machine", "Rolled rug", "Moving box", "Tall lamp" },
		obstacles = {
			bump(-80, 0.9), bump(-120, 1.2), left(-165, 1.6), right(-190, 1.6), ramp(-250, 4),
			bump(-320, 1.2), bump(-332, 1.2), bump(-344, 1.2), right(-400, 2), left(-430, 2),
			ramp(-500, 5), bump(-580, 1.6), bump(-605, 1.6),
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
		bonusSeconds = 50,
		stars = { 500, 1300, 2400 },
		always = { "Chicken" },
		cargo = { "Hay bale", "Milk churn", "Pumpkin", "Egg crate", "Apple crate", "Scarecrow", "Barrel", "Beehive", "Rolled rug" },
		obstacles = {
			left(-80, 1.4), right(-100, 1.4), left(-120, 1.4), right(-140, 1.4), bump(-200, 1.6), ramp(-260, 5),
			bump(-330, 1), bump(-340, 1), bump(-350, 1), bump(-360, 1), bump(-370, 1), left(-430, 2.4), right(-460, 2.4),
			ramp(-530, 5), ramp(-580, 5), bump(-650, 1.8), left(-690, 2), right(-705, 2),
		},
	},
	{
		name = "Frosty Pass",
		icon = "❄️",
		blurb = "Ice, snow and no brakes.",
		price = 4000,
		theme = "snow",
		color = Color3.fromRGB(110, 190, 240),
		length = 850,
		bonusSeconds = 55,
		stars = { 900, 2200, 4200 },
		always = { "Snow globe" },
		cargo = { "Red present", "Blue present", "Ice swan", "Christmas tree", "Penguin", "Sled", "Barrel", "Giant snowball", "Fridge" },
		obstacles = {
			ice(-100, 60), bump(-180, 1.4), left(-215, 2), ice(-260, 70), ramp(-350, 5.5), bump(-410, 1.6), bump(-425, 1.6),
			ice(-480, 80), right(-580, 2.4), left(-600, 2.4), ramp(-660, 6), ice(-700, 60), bump(-790, 2), bump(-810, 2),
		},
	},
	{
		name = "Dynamite Canyon",
		icon = "🧨",
		blurb = "Bumps make the bomb angry.",
		price = 14000,
		theme = "canyon",
		color = Color3.fromRGB(226, 110, 62),
		length = 950,
		bonusSeconds = 60,
		stars = { 2800, 6500, 11500 },
		always = { "Dynamite" },
		cargo = { "Gold crate", "Cactus", "Dino egg", "Wagon wheel", "Safe", "Chicken", "Barrel", "Dino skull", "Water jug" },
		obstacles = {
			bump(-80, 1.4), bridge(-130, 70, 24), left(-240, 2.2), right(-265, 2.2), ramp(-330, 6), bump(-400, 1.8),
			bridge(-440, 90, 20), bump(-570, 1.6), bump(-582, 1.6), bump(-594, 1.6), ramp(-670, 6), left(-740, 2.6),
			bridge(-780, 80, 20), bump(-900, 2),
		},
	},
	{
		name = "Lava Lab",
		icon = "🌋",
		blurb = "Everything here is worth a fortune.",
		price = 42000,
		theme = "meadow",
		color = Color3.fromRGB(176, 74, 214),
		length = 1050,
		bonusSeconds = 65,
		stars = { 5000, 12500, 22500 },
		always = { "Mini nuke", "Robo chicken" },
		cargo = { "Disco ball", "Golden statue", "Arcade machine", "Lava lamp", "Piano", "Crystal", "Safe", "Dino egg", "Gold crate" },
		obstacles = {
			ramp(-90, 5), bridge(-140, 80, 22), left(-250, 2.6), right(-275, 2.6), left(-300, 2.6), bump(-360, 2),
			bridge(-400, 100, 20), ramp(-540, 6.5), bump(-610, 1.8), bump(-622, 1.8), bump(-634, 1.8), ramp(-700, 6.5),
			bridge(-760, 100, 18), right(-900, 3), left(-925, 3), bump(-980, 2.2), bump(-1000, 2.2),
		},
	},
	{
		name = "Sunny Harbour",
		icon = "⚓",
		blurb = "The road ran out. Take the raft!",
		price = 150000,
		theme = "harbour",
		water = true,
		color = Color3.fromRGB(40, 190, 226),
		length = 900,
		bonusSeconds = 60,
		stars = { 10000, 24000, 45000 },
		always = { "Rubber duck" },
		cargo = { "Treasure chest", "Anchor", "Fish crate", "Ship's wheel", "Shark tank", "Pearl", "Deckchair", "Cannon", "Barrel" },
		obstacles = {
			wave(-90, 1.6), wave(-130, 1.8), wave(-170, 2), left(-220, 2), right(-250, 2), ramp(-320, 5), wave(-400, 2.2), wave(-435, 2.2),
			wave(-470, 2.2), left(-530, 2.2), wave(-590, 2.6), ramp(-660, 6), wave(-740, 2), wave(-770, 2.4), wave(-800, 2.8), right(-850, 2),
		},
	},
	{
		name = "Shark Bay",
		icon = "🦈",
		blurb = "Do not feed them your cargo.",
		price = 480000,
		theme = "shark",
		water = true,
		color = Color3.fromRGB(60, 120, 220),
		length = 1050,
		bonusSeconds = 65,
		stars = { 18000, 45000, 90000 },
		always = { "Shark tank", "Octopus" },
		cargo = { "Treasure chest", "Mermaid statue", "Diving helmet", "Giant clam", "Pearl", "Cannon", "Anchor", "Ship's wheel", "Rubber duck" },
		obstacles = {
			wave(-80, 2), left(-120, 2.4), right(-145, 2.4), wave(-200, 2.6), wave(-240, 2.6), ramp(-310, 6), left(-390, 2.6), wave(-430, 2.8),
			wave(-465, 2.8), wave(-500, 2.8), ramp(-580, 6), right(-660, 2.6), left(-690, 2.6), wave(-750, 3), wave(-790, 3), ramp(-860, 6.5), wave(-950, 3), wave(-990, 3),
		},
	},
	{
		name = "Storm Sea",
		icon = "🌩️",
		blurb = "Waves as big as your boat.",
		price = 1600000,
		theme = "storm",
		water = true,
		color = Color3.fromRGB(112, 92, 200),
		length = 1200,
		bonusSeconds = 72,
		stars = { 30000, 80000, 165000 },
		always = { "Lightning jar", "Sea mine" },
		cargo = { "Mermaid statue", "Giant clam", "Golden trident", "Treasure chest", "Diving helmet", "Shark tank", "Octopus", "Pearl", "Cannon" },
		obstacles = {
			wave(-80, 2.6), wave(-120, 3), wave(-160, 3.4), left(-215, 2.8), wave(-260, 3.4), wave(-305, 3.8), ramp(-380, 6.5), wave(-470, 3.4), wave(-510, 3.4),
			wave(-550, 3.8), right(-610, 3), left(-640, 3), wave(-700, 4), wave(-750, 4), ramp(-830, 7), wave(-920, 3.6), wave(-960, 4), wave(-1000, 4.2), left(-1060, 3), wave(-1110, 3.8), wave(-1150, 3.8),
		},
	},
}

local firstWater = #list + 1
for index, level in list do
	if level.water then
		firstWater = math.min(firstWater, index)
	end
end

return { list = list, firstWater = firstWater }
