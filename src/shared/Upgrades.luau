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

Upgrades.list = {
	{ id = "engine", name = "Engine", icon = "🏎️", blurb = "Go faster for a bigger speed bonus", max = 5, cost = 200, growth = 3 },
	{ id = "suspension", name = "Suspension", icon = "🔩", blurb = "Soaks up bumps so cargo stays calm", max = 5, cost = 160, growth = 3 },
	{ id = "walls", name = "High walls", icon = "🧱", blurb = "Harder for things to bounce out", max = 5, cost = 170, growth = 3 },
	{ id = "bed", name = "Longer bed", icon = "📏", blurb = "More room to cram things in", max = 4, cost = 320, growth = 3 },
	{ id = "luck", name = "Lucky charm", icon = "🍀", blurb = "More golden, giant and rainbow cargo", max = 5, cost = 400, growth = 3, depot = true },
	{ id = "swaps", name = "Fast swaps", icon = "⏱️", blurb = "New cargo turns up more often", max = 4, cost = 400, growth = 3, depot = true },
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
	return math.floor(def.cost * def.growth ^ owned / 10 + 0.5) * 10
end

-- What the depot upgrades do: seconds between swaps, and how many times likelier
-- rare finds are.
function Upgrades.depot(levels: Levels): (number, number)
	return Config.SWAP_SECONDS - 2 * (levels.swaps or 0), 1 + 0.2 * (levels.luck or 0)
end

function Upgrades.stats(levels: Levels): Stats
	local engine, suspension = levels.engine or 0, levels.suspension or 0
	return {
		topSpeed = 48 + 6 * engine,
		acceleration = 14 + 2 * engine,
		springSag = 0.3 + 0.07 * suspension,
		springDamping = 0.2 + 0.09 * suspension,
		wallHeight = 1.6 + 0.4 * (levels.walls or 0),
		bedExtra = 2 * (levels.bed or 0),
	}
end

return Upgrades
