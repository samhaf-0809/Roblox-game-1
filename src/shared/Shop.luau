--!strict
-- What the Robux shop sells. A pass is bought once and works for as long as Roblox says
-- they have it, so it is never written in a save. A product is given once and kept.
--
-- `id` is the number Roblox gives each one on the Creator Dashboard. Until it has one it
-- can't be bought, and while none have one only the game's owner sees the shop. Roblox
-- decides the price: `robux` is only the one to set there.
local Shop = {}

export type Item = {
	key: string,
	kind: "pass" | "product",
	id: number,
	robux: number,
	name: string,
	blurb: string,
	vehicle: string?, -- the one it comes with
}

Shop.list = {
	{ key = "double", kind = "pass", id = 2134742897, robux = 199, name = "2x Cash", blurb = "Double pay from every delivery, forever" },
	{ key = "vip", kind = "pass", id = 2134629083, robux = 149, name = "VIP", blurb = "+20% delivery pay, double daily rewards and a VIP crown" },
	{ key = "starter", kind = "product", id = 3754875952, robux = 49, name = "Starter Pack", blurb = "Pickup, plus 2 levels of Engine, Suspension and Longer bed" },
	{ key = "trolley", kind = "pass", id = 2134912669, robux = 149, name = "Mega Trolley", blurb = "Grows with every land level you open", vehicle = "trolley" },
	{ key = "pirate", kind = "pass", id = 2134635205, robux = 249, name = "Pirate Ship", blurb = "The second best ride at sea", vehicle = "pirate" },
	{ key = "hover", kind = "pass", id = 2134852727, robux = 349, name = "Hover Rocket", blurb = "The second best ride in space", vehicle = "hover" },
} :: { Item }

Shop.VIP_PAY = 1.2
Shop.VIP_DAILY = 2
Shop.STARTER_LEVEL = 3 -- the pack is only offered up to this level, while it is still worth having
Shop.STARTER = { vehicle = "pickup", upgrades = { "engine", "suspension", "bed" }, levels = 2, most = 4 }

function Shop.find(key: unknown): Item?
	for _, item in Shop.list do
		if item.key == key then
			return item
		end
	end
	return nil
end

function Shop.byId(kind: string, id: number): Item?
	for _, item in Shop.list do
		if id ~= 0 and item.kind == kind and item.id == id then
			return item
		end
	end
	return nil
end

-- True once anything can be bought.
function Shop.isOpen(): boolean
	for _, item in Shop.list do
		if item.id ~= 0 then
			return true
		end
	end
	return false
end

-- What their passes multiply delivery pay by.
function Shop.pay(passes: { [string]: boolean }): number
	return (if passes.double then 2 else 1) * (if passes.vip then Shop.VIP_PAY else 1)
end

-- The pack is for people starting out who haven't got what is in it.
function Shop.starterFits(profile: { level: number, fleet: { [string]: boolean } }): boolean
	return profile.level <= Shop.STARTER_LEVEL and not profile.fleet[Shop.STARTER.vehicle]
end

-- Puts the starter pack into a save. No cash in it, so Robux never buys lucky finds.
function Shop.giveStarter(profile: { fleet: { [string]: boolean }, upgrades: { [string]: number } })
	profile.fleet[Shop.STARTER.vehicle] = true
	for _, id in Shop.STARTER.upgrades do
		local owned = profile.upgrades[id] or 0
		profile.upgrades[id] = math.max(owned, math.min(owned + Shop.STARTER.levels, Shop.STARTER.most))
	end
end

return Shop
