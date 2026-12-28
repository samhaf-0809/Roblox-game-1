--!strict
-- Hourly, daily and weekly jobs: three of each, the same for everyone. Hours and days are
-- whole UTC ones since 1970, like the daily rewards, and weeks start on a Monday.

local Levels = require(script.Parent:WaitForChild("Levels"))

export type Job = {
	kind: string,
	need: number,
	text: string,
	times: number, -- the reward, in first-star targets of their furthest level
}
export type Period = "hour" | "day" | "week"
export type State = {
	hour: number,
	day: number,
	week: number,
	thisHour: { [string]: number }, -- how much of each kind they have done,
	today: { [string]: number },
	thisWeek: { [string]: number },
	claimed: { [string]: boolean }, -- and which were paid, by key
}
export type Entry = { key: string, job: Job, done: number, period: Period }

local Jobs = {}

-- One comes from each row, moving along by one each time. The rows are different lengths, so
-- the same three rarely come together.
local HOURLY: { { Job } } = {
	{
		{ kind = "runs", need = 2, text = "Finish 2 runs with cargo", times = 0.5 },
		{ kind = "things", need = 6, text = "Deliver 6 things", times = 0.5 },
		{ kind = "far", need = 2000, text = "Drive 2,000 studs", times = 0.5 },
	},
	{
		{ kind = "orders", need = 1, text = "Complete a special order", times = 0.75 },
		{ kind = "stars", need = 1, text = "Get 2 stars or more on a run", times = 0.75 },
		{ kind = "safe", need = 1, text = "Lose nothing on a run with 3+ things", times = 0.75 },
	},
	{
		{ kind = "things", need = 15, text = "Deliver 15 things", times = 1 },
		{ kind = "orders", need = 2, text = "Complete 2 special orders", times = 1 },
		{ kind = "far", need = 5000, text = "Drive 5,000 studs", times = 1 },
		{ kind = "stars", need = 3, text = "Get 2 stars or more on 3 runs", times = 1 },
	},
}
local DAILY: { { Job } } = {
	{
		{ kind = "runs", need = 3, text = "Finish 3 runs with cargo", times = 1 },
		{ kind = "things", need = 12, text = "Deliver 12 things", times = 1 },
		{ kind = "far", need = 3000, text = "Drive 3,000 studs", times = 1 },
	},
	{
		{ kind = "orders", need = 2, text = "Complete 2 special orders", times = 2 },
		{ kind = "stars", need = 2, text = "Get 2 stars or more on 2 runs", times = 2 },
		{ kind = "safe", need = 2, text = "Lose nothing on 2 runs with 3+ things", times = 2 },
		{ kind = "power", need = 1, text = "Drive through a power-up", times = 2 },
	},
	{
		{ kind = "rare", need = 1, text = "Deliver a rare find", times = 3 },
		{ kind = "safe", need = 4, text = "Lose nothing on 4 runs with 3+ things", times = 3 },
		{ kind = "orders", need = 4, text = "Complete 4 special orders", times = 3 },
		{ kind = "things", need = 40, text = "Deliver 40 things", times = 3 },
		{ kind = "stars", need = 5, text = "Get 2 stars or more on 5 runs", times = 3 },
	},
}
local WEEKLY: { { Job } } = {
	{
		{ kind = "runs", need = 25, text = "Finish 25 runs with cargo", times = 6 },
		{ kind = "things", need = 150, text = "Deliver 150 things", times = 6 },
	},
	{
		{ kind = "orders", need = 12, text = "Complete 12 special orders", times = 8 },
		{ kind = "safe", need = 12, text = "Lose nothing on 12 runs with 3+ things", times = 8 },
		{ kind = "stars", need = 15, text = "Get 2 stars or more on 15 runs", times = 8 },
	},
	{
		{ kind = "jobs", need = 12, text = "Finish 12 daily jobs", times = 12 },
		{ kind = "rare", need = 6, text = "Deliver 6 rare finds", times = 12 },
	},
}

function Jobs.weekOf(day: number): number
	return (day + 3) // 7 -- 1 January 1970 was a Thursday
end

-- Until the next hour, day and week.
function Jobs.secondsLeft(now: number): { [Period]: number }
	local day = now // 86400
	return { hour = 3600 - now % 3600, day = 86400 - now % 86400, week = ((Jobs.weekOf(day) + 1) * 7 - 3) * 86400 - now }
end

function Jobs.fresh(): State
	return { hour = 0, day = 0, week = 0, thisHour = {}, today = {}, thisWeek = {}, claimed = {} }
end

local function choose(rows: { { Job } }, turn: number): { Job }
	local chosen, used = {}, {}
	for index, row in rows do
		local at = turn
		while used[row[at % #row + 1].kind] do
			at += 1 -- never two of a kind at once
		end
		local job = row[at % #row + 1]
		used[job.kind] = true
		chosen[index] = job
	end
	return chosen
end

-- The nine jobs on now: hourly, then daily, then weekly.
function Jobs.list(state: State): { Entry }
	local list = {}
	local function put(period: Period, rows: { { Job } }, turn: number, counts: { [string]: number })
		for index, job in choose(rows, turn) do
			table.insert(list, { key = `{period}{index}`, job = job, done = math.min(counts[job.kind] or 0, job.need), period = period })
		end
	end
	put("hour", HOURLY, state.hour, state.thisHour)
	put("day", DAILY, state.day, state.today)
	put("week", WEEKLY, state.week, state.thisWeek)
	return list
end

function Jobs.isReady(state: State, entry: Entry): boolean
	return entry.done >= entry.job.need and not state.claimed[entry.key]
end

function Jobs.reward(job: Job, level: number): number
	return job.times * Levels.list[math.clamp(level, 1, #Levels.list)].stars[1]
end

-- Starts a new hour, day or week if it is time; `now` is in seconds since 1970. Returns
-- the jobs that were finished but never collected, so they can still be paid.
function Jobs.settle(state: State, now: number): { Job }
	local owed = {}
	local hour, day = now // 3600, now // 86400
	local week = Jobs.weekOf(day)
	local over: { [Period]: boolean } = { hour = hour > state.hour, day = day > state.day, week = week > state.week }
	if not over.hour and not over.day and not over.week then
		return owed
	end
	for _, entry in Jobs.list(state) do
		if over[entry.period] then
			if Jobs.isReady(state, entry) then
				table.insert(owed, entry.job)
			end
			state.claimed[entry.key] = nil
		end
	end
	if over.hour then
		state.hour, state.thisHour = hour, {}
	end
	if over.day then
		state.day, state.today = day, {}
	end
	if over.week then
		state.week, state.thisWeek = week, {}
	end
	return owed
end

-- Counts something they did. Returns the jobs that finished.
function Jobs.add(state: State, kind: string, amount: number): { Job }
	local before = Jobs.list(state)
	state.thisHour[kind] = (state.thisHour[kind] or 0) + amount
	state.today[kind] = (state.today[kind] or 0) + amount
	state.thisWeek[kind] = (state.thisWeek[kind] or 0) + amount
	local finished = {}
	local daily = 0
	for index, entry in Jobs.list(state) do
		if entry.done >= entry.job.need and before[index].done < entry.job.need then
			table.insert(finished, entry.job)
			if entry.period == "day" then
				daily += 1
			end
		end
	end
	if daily > 0 then
		for _, job in Jobs.add(state, "jobs", daily) do
			table.insert(finished, job)
		end
	end
	return finished
end

return Jobs
