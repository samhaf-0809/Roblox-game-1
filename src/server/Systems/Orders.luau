--!strict
-- One special order per run: a small extra goal with its own cash reward.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Levels = require(Shared:WaitForChild("Levels"))
local Vehicles = require(Shared:WaitForChild("Vehicles"))
local Cargo = require(script.Parent:WaitForChild("Cargo"))

export type Outcome = {
	loaded: number, -- how many things set off
	safe: { [string]: number }, -- what arrived, by name
	safeCount: number,
	rare: boolean, -- a rare find arrived
	value: number,
	seconds: number,
}
-- `item` is the thing it asks for, which has to stay until somebody takes it.
export type Order = { kind: string, text: string, reward: number, item: Cargo.Item?, done: (Outcome) -> boolean }

local Orders = {}

local KINDS = { "rare", "item", "count", "fast", "worth" }

-- `items` is what is waiting at the depot this run, and `last` the kind of order before.
function Orders.pick(random: Random, last: string, level: Levels.Level, vehicle: Vehicles.Vehicle, topSpeed: number, items: { Cargo.Item }): Order
	local rare: Cargo.Item? = nil
	for _, item in items do
		if item.rare then
			rare = item
		end
	end
	local kind
	repeat
		kind = KINDS[random:NextInteger(1, #KINDS)]
	until kind ~= last and (kind ~= "rare" or rare)
	local reward = math.floor(level.stars[1] * Config.ORDER_SHARE / 10 + 0.5) * 10
	if kind == "rare" and rare then
		return { kind = kind, text = `Deliver the {rare.rare} {rare.name}`, reward = reward, item = rare, done = function(o)
			return o.rare
		end }
	elseif kind == "item" then
		local item = items[random:NextInteger(1, #items)]
		local name = item.name
		return { kind = kind, text = `Deliver the {name}`, reward = reward, item = item, done = function(o)
			return (o.safe[name] or 0) > 0
		end }
	elseif kind == "count" then
		local need = math.max(2, math.ceil(vehicle.items * 0.6))
		return { kind = kind, text = `Deliver {need} things or more`, reward = reward, done = function(o)
			return o.safeCount >= need
		end }
	elseif kind == "fast" then
		-- Flat out takes length / topSpeed, plus the time to get going.
		local limit = math.ceil(level.length / topSpeed * 1.12 + 5)
		return { kind = kind, text = `Arrive within {limit} seconds with 2 things`, reward = reward, done = function(o)
			return o.safeCount >= 2 and o.seconds <= limit
		end }
	end
	local need = math.floor(level.stars[1] * 0.07 + 0.5) * 10
	return { kind = kind, text = `Deliver cargo worth ${need}`, reward = reward, done = function(o)
		return o.value >= need
	end }
end

return Orders
