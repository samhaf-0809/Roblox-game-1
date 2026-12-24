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

-- Cash waiting to be collected. It stops growing after SHOW_HOURS.
function Rules.waiting(held: number, rate: number, since: number, now: number): number
	local grown = held + rate * math.max(0, now - since) / 60
	return math.max(held, math.min(grown, rate * Config.SHOW_HOURS * 60))
end

return Rules
