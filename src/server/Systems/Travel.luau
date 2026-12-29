--!strict
-- Validate lane-local positions before they affect distance, pickups or rewards.
-- The chassis remains client-owned for steering. Unused distance expires so
-- waiting at the depot cannot build up a whole route's worth of movement.
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))

local Travel = {}
local SLACK = 18 -- studs for suspension, contacts and small replication corrections
local BURST_SECONDS = 1.5
local SPEED_MARGIN = 1.35

function Travel.new(topSpeed: number, now: number)
	local previous = Vector2.zero
	local budget = SLACK
	local last = now
	return function(position: Vector3, time: number, boost: number): boolean
		local elapsed = math.max(0, time - last)
		last = time
		local rate = math.max(Config.REVERSE_SPEED, topSpeed * boost) * SPEED_MARGIN
		budget = math.min(SLACK + rate * BURST_SECONDS, budget + rate * elapsed)
		local point = Vector2.new(position.X, position.Z)
		local distance = (point - previous).Magnitude
		if not (distance <= budget and math.abs(position.X) <= Config.LANE_SPACING / 2
			and position.Y > -1000 and position.Y < 100 and position.Z <= Config.STREET_Z + 20) then
			return false
		end
		budget -= distance
		previous = point
		return true
	end
end

return Travel
