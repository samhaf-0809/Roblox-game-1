--!strict
-- Every number worth tuning lives here.

export type CargoDef = {
	name: string,
	value: number,
	size: Vector3,
	shape: Enum.PartType,
	color: Color3,
}

export type Obstacle = { kind: "bump" | "ramp" | "leftBump" | "rightBump", z: number, height: number }

local function item(name: string, value: number, size: Vector3, shape: Enum.PartType, color: Color3): CargoDef
	return { name = name, value = value, size = size, shape = shape, color = color }
end

local Block, Ball, Cylinder = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder

local Config = {
	-- The road runs from the depot (z = 0) towards negative Z.
	START_Z = -25,
	DRIVE_AFTER = 2, -- packing ends once the van has moved this far
	FINISH_Z = -650,
	ROAD_WIDTH = 40,

	-- Finishing quickly multiplies the pay, so crawling is safe but poor.
	MAX_SPEED_BONUS = 2,
	BONUS_FADE_SECONDS = 45,
	RESULT_SECONDS = 7,

	VAN = {
		topSpeed = 65, -- studs per second
		reverseSpeed = 25,
		acceleration = 16, -- studs per second, per second
		braking = 32,
		motorTorque = 60000,
		maxSteerDegrees = 26,
		fastSteerDegrees = 7, -- how far the wheels turn at top speed
		wheelRadius = 1.75,
		springSag = 0.35, -- studs the van sinks at rest; higher is softer
		springDamping = 0.25, -- 1 is no bounce at all
		bedWallHeight = 1.8,
	},

	CARRY_HEIGHT = 6, -- just above the van's walls
	CARGO_DENSITY = 0.15,
	CARGO = {
		item("Sofa", 120, Vector3.new(7, 2.5, 3), Block, Color3.fromRGB(196, 72, 60)),
		item("Fridge", 150, Vector3.new(3, 6, 3), Block, Color3.fromRGB(225, 232, 236)),
		item("Telly", 90, Vector3.new(4.5, 3, 0.8), Block, Color3.fromRGB(40, 42, 50)),
		item("Beach ball", 60, Vector3.new(3.5, 3.5, 3.5), Ball, Color3.fromRGB(255, 196, 61)),
		item("Bowling ball", 80, Vector3.new(2, 2, 2), Ball, Color3.fromRGB(70, 48, 140)),
		item("Barrel", 70, Vector3.new(4, 3, 3), Cylinder, Color3.fromRGB(150, 98, 54)),
		item("Rolled rug", 65, Vector3.new(8, 1.5, 1.5), Cylinder, Color3.fromRGB(80, 160, 130)),
		item("Moving box", 30, Vector3.new(3, 3, 3), Block, Color3.fromRGB(205, 165, 115)),
		item("Small box", 20, Vector3.new(2, 2, 2), Block, Color3.fromRGB(215, 178, 130)),
		item("Tall lamp", 100, Vector3.new(1.2, 7, 1.2), Block, Color3.fromRGB(240, 220, 150)),
	} :: { CargoDef },

	OBSTACLES = {
		{ kind = "bump", z = -80, height = 0.9 },
		{ kind = "bump", z = -120, height = 1.3 },
		{ kind = "leftBump", z = -165, height = 1.8 },
		{ kind = "rightBump", z = -190, height = 1.8 },
		{ kind = "ramp", z = -250, height = 4.5 },
		{ kind = "bump", z = -320, height = 1.3 },
		{ kind = "bump", z = -332, height = 1.3 },
		{ kind = "bump", z = -344, height = 1.3 },
		{ kind = "rightBump", z = -400, height = 2.3 },
		{ kind = "leftBump", z = -430, height = 2.3 },
		{ kind = "ramp", z = -500, height = 6 },
		{ kind = "bump", z = -580, height = 1.8 },
		{ kind = "bump", z = -605, height = 1.8 },
	} :: { Obstacle },
}

return Config
