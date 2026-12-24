--!strict
-- What the garage sells and what it does to the van. Pure, so both sides use it.

export type Id = "engine" | "suspension" | "walls" | "bed"
export type Levels = { [string]: number }
export type Def = { id: Id, name: string, icon: string, blurb: string, max: number, cost: number, growth: number }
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
	{ id = "engine", name = "Engine", icon = "🏎️", blurb = "Go faster for a bigger speed bonus", max = 5, cost = 250, growth = 2.1 },
	{ id = "suspension", name = "Suspension", icon = "🔩", blurb = "Soaks up bumps so cargo stays calm", max = 5, cost = 200, growth = 2.1 },
	{ id = "walls", name = "High walls", icon = "🧱", blurb = "Harder for things to bounce out", max = 5, cost = 220, growth = 2.1 },
	{ id = "bed", name = "Longer bed", icon = "📏", blurb = "More room to cram things in", max = 4, cost = 400, growth = 2.1 },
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
