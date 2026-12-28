--!strict
-- What the garage sells, and what it does to the van and the depot. Pure, so both
-- sides use it.
local Config = require(script.Parent:WaitForChild("Config"))

export type Id = "engine" | "suspension" | "walls" | "bed" | "luck" | "swaps"
export type Levels = { [string]: number }
export type Def = { id: Id, name: string, icon: string, blurb: string, max: number, cost: number, growth: number, depot: boolean? }
export type Stats = {
	topSpeed: number,
	acceleration: number,
	springSag: number,
	springDamping: number,
	wallHeight: number,
	bedExtra: number,
}

local Upgrades = {}

-- Levels past this are for the late game: each adds less, and costs `LATE` times the one before.
local EASY = { engine = 5, suspension = 5, walls = 5, bed = 4, luck = 5, swaps = 4 }
local LATE = 5

-- The first levels each add `step`, and the late ones `late`.
local function gain(levels: Levels, id: Id, step: number, late: number): number
	local owned = levels[id] or 0
	return step * math.min(owned, EASY[id]) + late * math.max(0, owned - EASY[id])
end

Upgrades.list = {
	{ id = "engine", name = "Engine", icon = "🏎️", blurb = "Go faster for a bigger speed bonus", max = 10, cost = 200, growth = 3 },
	{ id = "suspension", name = "Suspension", icon = "🔩", blurb = "Soaks up bumps so cargo stays calm", max = 10, cost = 160, growth = 3 },
	{ id = "walls", name = "High walls", icon = "🧱", blurb = "Harder for things to bounce out", max = 10, cost = 170, growth = 3 },
	{ id = "bed", name = "Longer bed", icon = "📏", blurb = "More room to cram things in", max = 8, cost = 320, growth = 3 },
	{ id = "luck", name = "Lucky charm", icon = "🍀", blurb = "More golden, giant and rainbow cargo", max = 10, cost = 400, growth = 3, depot = true },
	{ id = "swaps", name = "Fast swaps", icon = "⏱️", blurb = "New cargo turns up more often", max = 8, cost = 400, growth = 3, depot = true },
} :: { Def }

function Upgrades.find(id: string): Def?
	for _, def in Upgrades.list do
		if def.id == id then
			return def
		end
	end
	return nil
end

-- Price of the next level, or nil once it is maxed out.
function Upgrades.price(def: Def, owned: number): number?
	if owned >= def.max then
		return nil
	end
	local early = math.min(owned, EASY[def.id])
	return math.floor(def.cost * def.growth ^ early * LATE ^ (owned - early) / 10 + 0.5) * 10
end

-- What the depot upgrades do: seconds between swaps, and how many times likelier
-- rare finds are.
function Upgrades.depot(levels: Levels): (number, number)
	return Config.SWAP_SECONDS - gain(levels, "swaps", 2, 0.5), 1 + gain(levels, "luck", 0.2, 0.1)
end

function Upgrades.stats(levels: Levels): Stats
	return {
		topSpeed = 48 + gain(levels, "engine", 6, 2),
		acceleration = 14 + gain(levels, "engine", 2, 0.7),
		springSag = 0.3 + gain(levels, "suspension", 0.07, 0.02),
		springDamping = 0.2 + gain(levels, "suspension", 0.09, 0.02),
		wallHeight = 1.6 + gain(levels, "walls", 0.4, 0.15),
		bedExtra = gain(levels, "bed", 2, 0.5),
	}
end

return Upgrades
