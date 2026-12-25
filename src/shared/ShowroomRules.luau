--!strict
-- How much a showroom earns. The server pays by this and the client counts along.
local Config = require(script.Parent:WaitForChild("Config"))

export type Piece = { name: string, rare: string, value: number }
export type Showroom = {
	items: { Piece },
	held: number, -- cash waiting at the time of `since`
	since: number, -- in seconds, by os.time
}

local Rules = {}

-- Cash a minute.
function Rules.rate(items: { Piece }): number
	local total = 0
	for _, piece in items do
		total += piece.value * Config.SHOW_RATE
	end
	return total
end

-- Cash waiting to be collected while its owner is in the game. It stops growing after SHOW_HOURS.
function Rules.waiting(held: number, rate: number, since: number, now: number): number
	local grown = held + rate * math.max(0, now - since) / 60
	return math.max(held, math.min(grown, rate * Config.SHOW_HOURS * 60))
end

-- Banks everything earned since the last time, before anything about it changes.
-- Time away pays SHOW_AWAY as much, for up to SHOW_HOURS.
function Rules.settle(show: Showroom, now: number, away: boolean)
	if show.since > 0 then
		local rate = Rules.rate(show.items)
		if away then
			local minutes = math.clamp(now - show.since, 0, Config.SHOW_HOURS * 3600) / 60
			local grown = show.held + rate * Config.SHOW_AWAY * minutes
			show.held = math.max(show.held, math.min(grown, rate * Config.SHOW_HOURS * 60))
		else
			show.held = Rules.waiting(show.held, rate, show.since, now)
		end
	end
	show.since = now
end

return Rules
