--!strict
-- Daily reward streak rules. Days are whole UTC days since 1970.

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

return Daily
