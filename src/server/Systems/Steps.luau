--!strict
-- Counts how far new players get, for the onboarding funnel on the Creator
-- Dashboard. Roblox only records it in the live game, never in Studio.
local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")

local Data = require(script.Parent:WaitForChild("Data"))

-- In order. The dashboard remembers steps by number, so only ever add to the end.
-- `runs` is how many runs a new player has finished by then: anyone with more has
-- played before, and would look like somebody who gave up.
local LIST: { { name: string, runs: number? } } = {
	{ name = "Joined", runs = 0 },
	{ name = "Game loaded", runs = 0 },
	{ name = "First item aboard", runs = 0 },
	{ name = "Three items aboard", runs = 0 },
	{ name = "Got in", runs = 0 },
	{ name = "Set off", runs = 0 },
	{ name = "First payout", runs = 1 },
	{ name = "Set off again", runs = 1 },
	{ name = "Bought level 2" },
}

local Steps = {}

local done: { [Player]: { [string]: boolean } } = {}
local early: { [Player]: boolean } = {} -- their game loaded before their save did

function Steps.mark(player: Player, name: string)
	local marked = done[player]
	if not marked or marked[name] or Data.isTesting(player) then
		return
	end
	local profile = Data.get(player)
	for index, step in LIST do
		if step.name == name and profile and (step.runs == nil or step.runs == profile.runs) then
			marked[name] = true
			-- On its own, so trouble here can't interrupt a run.
			task.spawn(function()
				AnalyticsService:LogOnboardingFunnelStepEvent(player, index, name)
			end)
		end
	end
end

-- Their save has loaded.
function Steps.join(player: Player)
	done[player] = {}
	Steps.mark(player, "Joined")
	if early[player] then
		Steps.mark(player, "Game loaded")
	end
end

-- Their screen is up and running.
function Steps.loaded(player: Player)
	early[player] = true
	Steps.mark(player, "Game loaded")
end

Players.PlayerRemoving:Connect(function(player)
	done[player], early[player] = nil, nil
end)

return Steps
