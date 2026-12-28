--!strict
-- Where everything stands. One road runs along X with a sidewalk on each side, and
-- half the lanes lead away from it on either side, each facing another across the
-- road. The two sides are the same thing turned round, so what is built for one
-- side can be built again from the other `side`.
local Config = require(script.Parent:WaitForChild("Config"))

local Layout = {}

local WIDE = Config.LANE_SPACING
local COLUMNS = math.ceil(Config.LANES / 2)

-- The land of the lanes, from end to end of the road, and the middle of that road.
Layout.LEFT = Config.LANE_LEFT
Layout.RIGHT = Config.LANE_LEFT + COLUMNS * WIDE
Layout.MIDDLE = Config.STREET_Z + Config.SIDEWALK + Config.STREET_ROAD / 2
Layout.COLUMNS = COLUMNS

Layout.sides = {
	CFrame.identity,
	CFrame.new(Layout.LEFT + Layout.RIGHT, 0, Layout.MIDDLE * 2) * CFrame.Angles(0, math.pi, 0),
} :: { CFrame }

-- The middle of a lane's own road, which runs towards its negative Z. Lanes 1 and 2
-- face each other, then 3 and 4, so the first players in are neighbours.
function Layout.base(index: number): CFrame
	local column = (index - 1) // 2
	if index % 2 == 1 then
		return CFrame.new(column * WIDE, 0, 0)
	end
	return Layout.sides[2] * CFrame.new((COLUMNS - 1 - column) * WIDE, 0, 0)
end

-- Where the road stops on a level this long, and where the land behind it does.
function Layout.ends(length: number): (number, number)
	local road = -(length + Config.OVERRUN)
	return road, math.max(Config.END_Z, road - Config.VERGE)
end

-- The lane in a column, counted from 0, on one side. It can be more than there are.
function Layout.laneIn(side: number, column: number): number
	return if side == 1 then column * 2 + 1 else (COLUMNS - 1 - column) * 2 + 2
end

-- Which lane's land this is on, or nil on the street and outside.
function Layout.laneAt(position: Vector3): number?
	for side, frame in Layout.sides do
		local at = frame:PointToObjectSpace(position)
		local column = (at.X - Layout.LEFT) // WIDE
		if at.Z < Config.STREET_Z and column >= 0 and column < COLUMNS then
			local index = Layout.laneIn(side, column)
			return if index <= Config.LANES then index else nil
		end
	end
	return nil
end

-- Whether this is on the shared road, rather than a sidewalk.
function Layout.onRoad(position: Vector3): boolean
	return math.abs(position.Z - Layout.MIDDLE) < Config.STREET_ROAD / 2
end

return Layout
