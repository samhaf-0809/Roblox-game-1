--!strict
-- How much driving fast multiplies the cargo's value. It starts at x1, and every
-- stretch of road adds to it by the speed it was driven at. Crawling takes some off.
-- Speed is judged against the vehicle's own top speed without upgrades, so any of
-- them can be driven well, but the first few vehicles only get a share of the bonus. Later levels expect a better engine, so upgrades keep it
-- within reach instead of making it easy; the last ones and a speed power-up beat it.
local Pace = {}

local HARDER = 0.05 -- how much more speed each level expects than the one before
local NONE = 0.5 -- at this share of the expected speed a stretch adds nothing,
local EXTRA = 1.5 -- at all of it, it adds the full amount, and this much more for speed beyond that
local MOST = 3 -- no single stretch adds more than this
local CRAWL, LOSS = 0.3, 0.05 -- under this share of the speed, this much goes every second
Pace.GOOD, Pace.GREAT = 0.7, 0.95 -- shares of the expected speed where the badge changes colour

-- `speed` as a share of what this level expects. `level` is its number, or its `pace`.
function Pace.effort(level: number, speed: number, topSpeed: number): number
	return speed / (topSpeed * (1 + HARDER * (level - 1)))
end

-- The bonus so far, after covering `stretch` (a share of the road) in `seconds`. It
-- reaches 1 for driving the whole road at the expected speed.
function Pace.add(earned: number, effort: number, stretch: number, seconds: number): number
	if effort < CRAWL then
		return math.max(0, earned - LOSS * seconds)
	end
	local worth = if effort < 1 then (effort - NONE) / (1 - NONE) else 1 + (effort - 1) * EXTRA
	return earned + math.clamp(worth, 0, MOST) * stretch
end

-- What that bonus does to the cargo on a road this long. Longer roads are worth more, and
-- `share` is the part of it the vehicle gets.
function Pace.times(earned: number, length: number, share: number?): number
	return 1 + earned * (share or 1) * (0.25 + length / 1000)
end

return Pace
