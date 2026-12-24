--!strict
-- Each level has its own road, look and cargo. Star numbers are pay targets.
-- Prices start small and climb fast: quick to begin with, slower later on.

export type Obstacle = {
	kind: "bump" | "ramp" | "leftBump" | "rightBump" | "ice" | "bridge",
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
	color: Color3,
	length: number,
	bonusSeconds: number,
	itemCount: number,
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

local Levels: { Level } = {
	{
		name = "Maple Street",
		icon = "🏡",
		blurb = "Moving day. Mind the fish tank.",
		price = 0,
		theme = "suburb",
		color = Color3.fromRGB(96, 190, 92),
		length = 650,
		bonusSeconds = 45,
		itemCount = 8,
		stars = { 250, 550, 1100 },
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
		price = 1500,
		theme = "farm",
		color = Color3.fromRGB(238, 178, 62),
		length = 750,
		bonusSeconds = 50,
		itemCount = 8,
		stars = { 450, 1000, 1900 },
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
		price = 6000,
		theme = "snow",
		color = Color3.fromRGB(110, 190, 240),
		length = 850,
		bonusSeconds = 55,
		itemCount = 9,
		stars = { 700, 1500, 2900 },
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
		price = 20000,
		theme = "canyon",
		color = Color3.fromRGB(226, 110, 62),
		length = 950,
		bonusSeconds = 60,
		itemCount = 9,
		stars = { 1000, 2300, 4400 },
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
		price = 60000,
		theme = "lava",
		color = Color3.fromRGB(176, 74, 214),
		length = 1050,
		bonusSeconds = 65,
		itemCount = 10,
		stars = { 2000, 5000, 9500 },
		always = { "Mini nuke", "Robo chicken" },
		cargo = { "Disco ball", "Golden statue", "Arcade machine", "Lava lamp", "Piano", "Crystal", "Safe", "Dino egg", "Gold crate" },
		obstacles = {
			ramp(-90, 5), bridge(-140, 80, 22), left(-250, 2.6), right(-275, 2.6), left(-300, 2.6), bump(-360, 2),
			bridge(-400, 100, 20), ramp(-540, 6.5), bump(-610, 1.8), bump(-622, 1.8), bump(-634, 1.8), ramp(-700, 6.5),
			bridge(-760, 100, 18), right(-900, 3), left(-925, 3), bump(-980, 2.2), bump(-1000, 2.2),
		},
	},
}

return Levels
