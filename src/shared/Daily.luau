--!strict
-- Daily reward streak rules. Days are whole UTC days since 1970.

local Config = require(script.Parent:WaitForChild("Config"))
local Levels = require(script.Parent:WaitForChild("Levels"))

export type State = { day: number, streak: number }

local Daily = {}

function Daily.today(now: number): number
	return now // 86400
end

function Daily.canClaim(state: State, today: number): boolean
	return today > state.day
end

-- The streak after claiming today. Missing a day starts it again.
function Daily.nextStreak(state: State, today: number): number
	return if today == state.day + 1 then state.streak + 1 else 1
end

-- Which of the `count` rewards a streak lands on.
function Daily.slot(streak: number, count: number): number
	return (streak - 1) % count + 1
end

-- A reward for someone whose furthest level is `level`. It grows with what that
-- level pays, so a claim is always worth about the same number of runs.
function Daily.reward(slot: number, level: number): number
	local first, now = Levels.list[1].stars[1], Levels.list[math.clamp(level, 1, #Levels.list)].stars[1]
	local amount = Config.DAILY_REWARDS[slot] * now / first
	local step = 10 ^ (math.floor(math.log10(amount)) - 1) -- two figures, so it reads nicely
	return math.floor(amount / step + 0.5) * step
end

return Daily
