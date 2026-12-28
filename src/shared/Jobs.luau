--!strict
-- Daily and weekly jobs: three of each, the same for everyone. Days are whole UTC
-- days since 1970, like the daily rewards, and weeks start on a Monday.

local Levels = require(script.Parent:WaitForChild("Levels"))

export type Job = {
	kind: string,
	need: number,
	text: string,
	times: number, -- the reward, in first-star targets of their furthest level
}
export type State = {
	day: number,
	week: number,
	today: { [string]: number }, -- how much of each kind they have done,
	thisWeek: { [string]: number },
	claimed: { [string]: boolean }, -- and which were paid, by key
}
export type Entry = { key: string, job: Job, done: number, weekly: boolean }

local Jobs = {}

-- One comes from each row, moving along by one a day. The rows are different lengths, so
-- the same three rarely come together.
local DAILY: { { Job } } = {
	{
		{ kind = "runs", need = 3, text = "Finish 3 runs with cargo", times = 1 },
		{ kind = "things", need = 12, text = "Deliver 12 things", times = 1 },
		{ kind = "far", need = 3000, text = "Drive 3,000 studs", times = 1 },
	},
	{
		{ kind = "orders", need = 2, text = "Complete 2 special orders", times = 2 },
		{ kind = "stars", need = 2, text = "Get 2 stars or more on 2 runs", times = 2 },
		{ kind = "safe", need = 2, text = "Deliver 3 or more things without losing any, twice", times = 2 },
		{ kind = "power", need = 1, text = "Drive through a power-up", times = 2 },
	},
	{
		{ kind = "rare", need = 1, text = "Deliver a rare find", times = 3 },
		{ kind = "safe", need = 4, text = "Deliver 3 or more things without losing any, 4 times", times = 3 },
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
		{ kind = "safe", need = 12, text = "Deliver 3 or more things without losing any, 12 times", times = 8 },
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

function Jobs.secondsLeft(now: number): (number, number)
	local day = now // 86400
	return (day + 1) * 86400 - now, ((Jobs.weekOf(day) + 1) * 7 - 3) * 86400 - now
end

function Jobs.fresh(): State
	return { day = 0, week = 0, today = {}, thisWeek = {}, claimed = {} }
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

-- The six jobs on now, daily ones first.
function Jobs.list(state: State): { Entry }
	local list = {}
	for index, job in choose(DAILY, state.day) do
		table.insert(list, { key = `day{index}`, job = job, done = math.min(state.today[job.kind] or 0, job.need), weekly = false })
	end
	for index, job in choose(WEEKLY, state.week) do
		table.insert(list, { key = `week{index}`, job = job, done = math.min(state.thisWeek[job.kind] or 0, job.need), weekly = true })
	end
	return list
end

function Jobs.isReady(state: State, entry: Entry): boolean
	return entry.done >= entry.job.need and not state.claimed[entry.key]
end

function Jobs.reward(job: Job, level: number): number
	return job.times * Levels.list[math.clamp(level, 1, #Levels.list)].stars[1]
end

-- Starts a new day or week if it is time. Returns the jobs that were finished but
-- never collected, so they can still be paid.
function Jobs.settle(state: State, today: number): { Job }
	local owed = {}
	local newDay, newWeek = today > state.day, Jobs.weekOf(today) > state.week
	if not newDay and not newWeek then
		return owed
	end
	for _, entry in Jobs.list(state) do
		if if entry.weekly then newWeek else newDay then
			if Jobs.isReady(state, entry) then
				table.insert(owed, entry.job)
			end
			state.claimed[entry.key] = nil
		end
	end
	if newDay then
		state.day, state.today = today, {}
	end
	if newWeek then
		state.week, state.thisWeek = Jobs.weekOf(today), {}
	end
	return owed
end

-- Counts something they did. Returns the jobs that finished.
function Jobs.add(state: State, kind: string, amount: number): { Job }
	local before = Jobs.list(state)
	state.today[kind] = (state.today[kind] or 0) + amount
	state.thisWeek[kind] = (state.thisWeek[kind] or 0) + amount
	local finished = {}
	local daily = 0
	for index, entry in Jobs.list(state) do
		if entry.done >= entry.job.need and before[index].done < entry.job.need then
			table.insert(finished, entry.job)
			if not entry.weekly then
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
