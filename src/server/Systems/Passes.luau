--!strict
-- Which passes from the Robux shop each player has. Roblox is asked again all the time,
-- as they can be refunded or only on trial, and the answer is never saved.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shop = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Shop"))

local Passes = {}
Passes.changed = nil :: ((Player) -> ())? -- what they have is different now

local AGAIN = 60 -- seconds between asking
local SURE = 300 -- Roblox can take a while to agree that something was just bought

local has: { [Player]: { [string]: boolean } } = {}
local bought: { [Player]: { [string]: number } } = {}
local trying: { [Player]: { [string]: boolean } } = {} -- switched on by the owner's test controls
local ignoring: { [Player]: boolean } = {} -- the owner is playing as if they had bought none

-- By key, with only the ones they have in it.
function Passes.of(player: Player): { [string]: boolean }
	local all = if ignoring[player] then {} else table.clone(has[player] or {})
	for key in trying[player] or {} do
		all[key] = true
	end
	return all
end

local function set(player: Player, key: string, owned: boolean): boolean
	local mine = has[player]
	if not mine or (mine[key] == true) == owned then
		return false
	end
	mine[key] = if owned then true else nil :: any
	return true
end

-- Asks Roblox about all of them, at the same time. Keeps the last answer when it can't say.
function Passes.check(player: Player)
	has[player] = has[player] or {}
	local waiting, different = 0, false
	for _, item in Shop.list do
		if item.kind == "pass" and item.id ~= 0 then
			waiting += 1
			task.spawn(function()
				local ok, owned = pcall(function()
					return MarketplaceService:UserOwnsGamePassAsync(player.UserId, item.id)
				end)
				local when = bought[player] and bought[player][item.key]
				if ok and (owned or not when or os.clock() - when > SURE) then
					different = set(player, item.key, owned) or different
				end
				waiting -= 1
			end)
		end
	end
	local started = os.clock()
	while waiting > 0 and os.clock() - started < 8 do
		task.wait()
	end
	if different and Passes.changed then
		Passes.changed(player)
	end
end

-- For testing only: switches one on or off without buying it. No key switches them all off.
function Passes.try(player: Player, key: string?)
	if key then
		local mine = trying[player] or {}
		mine[key] = if mine[key] then nil else true
		trying[player] = mine
	else
		trying[player] = nil
	end
	if Passes.changed then
		Passes.changed(player)
	end
end

-- For testing only: plays on without the passes they really have, until asked again or
-- they leave. What they own isn't touched, so nothing here can lose or save anything.
function Passes.ignore(player: Player)
	ignoring[player] = if ignoring[player] then nil else true
	player:SetAttribute("PassesOff", ignoring[player]) -- the button says so
	if Passes.changed then
		Passes.changed(player)
	end
end

function Passes.start(thanks: (Player, Shop.Item) -> ())
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: any, id: number, paid: boolean)
		local item = Shop.byId("pass", id)
		if paid and item and has[player] then
			bought[player] = bought[player] or {}
			bought[player][item.key] = os.clock()
			set(player, item.key, true)
			thanks(player, item)
			if Passes.changed then
				Passes.changed(player)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		has[player], bought[player], trying[player], ignoring[player] = nil, nil, nil, nil
	end)
	task.spawn(function()
		while true do
			task.wait(AGAIN)
			for _, player in Players:GetPlayers() do
				if has[player] then
					task.spawn(Passes.check, player)
				end
			end
		end
	end)
end

return Passes
