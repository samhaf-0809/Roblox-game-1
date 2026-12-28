--!strict
-- How strongly things fall. The space levels have less, and so does the low gravity event.
-- Players simulate their own vehicle and cargo, so each player's computer uses the gravity
-- of the level they are on, whatever everybody else is playing.
local Shared = script.Parent
local Config = require(Shared:WaitForChild("Config"))
local EventKinds = require(Shared:WaitForChild("EventKinds"))
local Levels = require(Shared:WaitForChild("Levels"))

local Gravity = {}

function Gravity.on(level: number?, event: string?): number
	local place = level and Levels.list[level]
	local kind = EventKinds.find(event)
	local share = (if place then place.gravity or 1 else 1) * (if kind then kind.gravity else 1)
	return Config.GRAVITY * math.max(share, Config.GRAVITY_LEAST)
end

return Gravity
