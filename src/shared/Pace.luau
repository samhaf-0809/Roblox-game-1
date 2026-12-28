--!strict
-- How much a quick run multiplies the cargo's value. Times are judged against what
-- that vehicle could do flat out on an empty road, so a bicycle can do as well as a
-- truck. Later levels expect a better engine, so upgrades keep it within reach
-- instead of making it easy; only the last engines and a speed power-up beat it.
local Pace = {}

-- { share of that top pace, share of the level's bonus }
local CURVE = { { 0.5, 0 }, { 1, 1 }, { 1.4, 1.6 } }
local HARDER = 0.05 -- how much more speed each level expects than the one before
Pace.GOOD, Pace.GREAT = 0.6, 0.95 -- shares of the bonus where the badge changes colour

-- Seconds to cover `studs` from a standstill, flat out.
local function best(studs: number, topSpeed: number, acceleration: number): number
	local start = topSpeed ^ 2 / (2 * acceleration) -- how far it takes to get to top speed
	if studs < start then
		return math.sqrt(2 * studs / acceleration)
	end
	return topSpeed / acceleration + (studs - start) / topSpeed
end

-- The share of the bonus earned by getting `studs` far in `seconds`: 0 for crawling,
-- 1 for a drive as quick as the level expects and 1.6 at most.
function Pace.share(level: number, studs: number, seconds: number, topSpeed: number, acceleration: number): number
	local expected = 1 + HARDER * (level - 1)
	local pace = best(math.max(studs, 0), topSpeed * expected, acceleration * expected) / math.max(seconds, 0.1)
	for index = 2, #CURVE do
		local a, b = CURVE[index - 1], CURVE[index]
		if pace < b[1] then
			return a[2] + (b[2] - a[2]) * math.max(0, (pace - a[1]) / (b[1] - a[1]))
		end
	end
	return CURVE[#CURVE][2]
end

-- What that share does to the cargo on a road this long. Longer roads are worth more.
function Pace.times(share: number, length: number): number
	return 1 + share * (0.25 + length / 1000)
end

return Pace
