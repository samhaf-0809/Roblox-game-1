--!strict
-- Numbers worth tuning. Levels are in Levels.luau, items in CargoCatalog.luau.

local Config = {
	LANES = 6, -- one player each, half on either side of the road; set the place's max players to match
	LANE_SPACING = 200,
	LANE_LEFT = -100, -- where a lane's land starts, measured from the middle of its road
	STREET_Z = 26, -- a lane's land ends here, where the sidewalk starts
	SIDEWALK = 20, -- how wide each sidewalk is,
	STREET_ROAD = 40, -- and the shared road between them (see Layout.luau)
	ROAD_SPEED = 48, -- walking speed on that road; anywhere else it is Roblox's usual 16
	END_Z = -1400, -- and the lanes' land can go no further than this
	OVERRUN = 130, -- how much road there is after the finish,
	VERGE = 20, -- and then land, before the wall
	HILLS = 26, -- how far past the outside lanes anyone can walk, before the wall
	START_Z = -29, -- the road runs from the depot (z = 0) towards negative Z
	ROAD_WIDTH = 40,
	FALLEN_Y = -12, -- anything this low has gone over the edge
	DRIVE_AFTER = 2, -- packing ends once the van has moved this far

	RESULT_SECONDS = 25, -- then the next run starts by itself
	TRIP_PAY = 0.7, -- cash banked along the way, as a share of the load; kept even after a crash
	CARGO_COUNT = 24, -- things waiting at the depot, far more than will fit
	SWAP_SECONDS = 20, -- how often they are swapped for new ones, before upgrades
	ASIDE_MAX = 8, -- things set down by the vehicle that a swap leaves alone
	-- Rare finds: the chance of each thing at the depot being one, and what it does to its price.
	RARE = {
		{ kind = "giant", chance = 0.0032, times = 8, scale = 1.7 },
		{ kind = "rainbow", chance = 0.0008, times = 6, scale = 1 },
		{ kind = "golden", chance = 0.0075, times = 3, scale = 1 },
	},
	RARE_STACK = 0.05, -- the chance of a rare find being a second kind too, and then the third
	RARE_SWAPS = 4, -- this many swaps in a row without one and the next has one for certain
	RARE_AFTER = 8, -- this many runs without one and the next is certain
	ORDER_SHARE = 0.6, -- a special order pays this much of the first star's target
	POWER_CHANCE = 0.25, -- how many drives have a power-up on the road
	EVENT_FIRST = 150, -- seconds until a new server's first timed event
	EVENT_SECONDS = 180, -- how long one lasts
	EVENT_GAP = 300, -- and the wait until the next
	SHOW_SLOTS = 6, -- rare finds a showroom has room for
	SHOW_RATE = 0.02, -- what each one earns a minute, as a share of its value
	SHOW_AWAY = 0.5, -- the share of that they earn while their owner is away
	SHOW_HOURS = 8, -- earnings stop building up after this long without collecting
	-- Finishing a page of the collection book raises all pay by this many percent, for good.
	BOOK_BOOST = { normal = 2, golden = 4, giant = 6, rainbow = 8 },
	BOOK_LUCK = 5, -- this many new entries in the book make rare finds 1% likelier
	STREAK_BONUS = 0.1, -- extra pay for each safe delivery in a row
	STREAK_MAX = 10,
	STREAK_ITEMS = 3, -- a safe delivery needs at least this many things aboard

	GRAVITY = 150, -- Roblox's own is 196.2; less gives longer jumps
	GRAVITY_LEAST = 0.6, -- the smallest share of it, when the event comes on a space level
	BALANCE_ROAD = 6, -- how strongly a vehicle keeps itself level on the road,
	BALANCE_AIR = 45, -- and with its front or back wheels off the ground
	MOTOR_TORQUE = 60000,
	REVERSE_SPEED = 25,
	BRAKING = 32,
	ICE_GRIP = { front = 0.8, back = 0.06 }, -- of the tyres on ice; the tail lets go first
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
	CHICKEN_HOP_SPEED = 30,

	DAILY_REWARDS = { 150, 250, 400, 600, 900, 1300, 2500 }, -- on the first level; Daily.reward grows them
	HELP_CAP = 2, -- a friend riding along earns at most this many three-star runs of their own furthest level

	SOUNDS = {
		click = "rbxassetid://15675059323",
		cash = "rbxassetid://9113728049",
		glass = "rbxassetid://9114614830",
		boom = "rbxassetid://9117876706",
		chicken = "rbxassetid://77584650945481",
		squish = "rbxasset://sounds/impact_water.mp3", -- comes with Roblox
		engine = "rbxassetid://80317022777602",
		win = "rbxassetid://9042409054",
		music = "rbxassetid://9040143305",
	},
}

return Config
