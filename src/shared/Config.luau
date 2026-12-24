--!strict
-- Numbers worth tuning. Levels are in Levels.luau, items in CargoCatalog.luau.

local Config = {
	START_Z = -25, -- the road runs from the depot (z = 0) towards negative Z
	ROAD_WIDTH = 40,
	DRIVE_AFTER = 2, -- packing ends once the van has moved this far

	MAX_SPEED_BONUS = 2,
	RESULT_SECONDS = 25, -- then the next run starts by itself
	STARS_TO_UNLOCK = 2, -- stars needed on a level to open the next one
	GOLDEN_MULTIPLIER = 3, -- one random item each run is golden

	WHEEL_RADIUS = 1.75,
	MOTOR_TORQUE = 60000,
	REVERSE_SPEED = 25,
	BRAKING = 32,
	STEER_DEGREES = 26,
	FAST_STEER_DEGREES = 7, -- how far the wheels turn at top speed

	CARGO_DENSITY = 0.15,

	-- Risky cargo. An "impact" is a sudden change of speed, in studs per second.
	GLASS_SAFE_IMPACT = 9,
	GLASS_DAMAGE = 1.2, -- damage out of 100 for each point above the safe impact
	BOMB_SAFE_IMPACT = 7,
	BOMB_HEAT = 4.5,
	BOMB_COOLING = 5, -- per second
	CHICKEN_HOP_SECONDS = { 2.5, 4.5 },
	CHICKEN_HOP_SPEED = 34,

	DAILY_REWARDS = { 150, 250, 400, 600, 900, 1300, 2500 },

	SOUNDS = {
		click = "rbxassetid://15675059323",
		cash = "rbxassetid://9113728049",
		glass = "rbxassetid://9114614830",
		boom = "rbxassetid://9117876706",
		chicken = "rbxassetid://77584650945481",
		engine = "rbxassetid://80317022777602",
		win = "rbxassetid://9042409054",
		music = "rbxassetid://9040143305",
	},
}

return Config
