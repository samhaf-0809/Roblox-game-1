--!strict
-- Cash, stars, upgrades and daily rewards. The server owns all of it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Daily = require(Shared:WaitForChild("Daily"))
local Levels = require(Shared:WaitForChild("Levels"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))
local Data = require(script.Parent:WaitForChild("Data"))

local Progress = {}
Progress.vanChanged = nil :: (() -> boolean)? -- says whether the van changed straight away
Progress.levelBought = nil :: ((level: number) -> ())?

local remotes: Folder
local lastUse: { [Player]: { [string]: number } } = {}

-- Connects a client request, ignoring a player who fires it too often.
function Progress.listen(name: string, cooldown: number, handler: (Player, unknown) -> ())
	local remote = remotes:FindFirstChild(name) :: RemoteEvent
	remote.OnServerEvent:Connect(function(player: Player, argument: unknown)
		local uses = lastUse[player] or {}
		lastUse[player] = uses
		if os.clock() - (uses[name] or -math.huge) < cooldown then
			return
		end
		uses[name] = os.clock()
		handler(player, argument)
	end)
end

function Progress.notice(player: Player, text: string)
	(remotes:FindFirstChild("Notice") :: RemoteEvent):FireClient(player, text)
end

local function totalStars(profile: Data.Profile): number
	local total = 0
	for _, stars in profile.stars do
		total += stars
	end
	return total
end

function Progress.send(player: Player)
	local profile = Data.get(player)
	if not profile then
		return
	end
	local stats = player:FindFirstChild("leaderstats")
	if stats then
		(stats:FindFirstChild("Cash") :: IntValue).Value = profile.cash;
		(stats:FindFirstChild("Stars") :: IntValue).Value = totalStars(profile)
	end
	local today = Daily.today(os.time());
	(remotes:FindFirstChild("Profile") :: RemoteEvent):FireClient(player, {
		cash = profile.cash,
		gold = profile.gold,
		level = profile.level,
		upgrades = profile.upgrades,
		stars = profile.stars,
		canClaim = Daily.canClaim(profile.daily, today),
		streak = if Daily.canClaim(profile.daily, today) then Daily.nextStreak(profile.daily, today) else profile.daily.streak,
		saving = Data.saving,
	})
end

function Progress.isUnlocked(player: Player, level: number): boolean
	local profile = Data.get(player)
	return level == 1 or (profile ~= nil and level <= profile.level)
end

-- Everyone shares one van, so it gets the best of what the players own.
function Progress.vanStats(): (Upgrades.Stats, boolean)
	local best: Upgrades.Levels = {}
	local gold = false
	for _, player in Players:GetPlayers() do
		local profile = Data.get(player)
		if profile then
			gold = gold or profile.gold
			for id, level in profile.upgrades do
				best[id] = math.max(best[id] or 0, level)
			end
		end
	end
	return Upgrades.stats(best), gold
end

function Progress.recordRun(player: Player, level: number, pay: number, stars: number)
	local profile = Data.get(player)
	if not profile then
		return
	end
	local key = tostring(level)
	profile.cash += pay
	profile.runs += 1
	profile.stars[key] = math.max(profile.stars[key] or 0, stars)
	Progress.send(player)
end

-- Levels are bought one at a time, in order.
local function buyLevel(player: Player, choice: unknown)
	local profile = Data.get(player)
	if not profile or choice ~= profile.level + 1 then
		return
	end
	local nextLevel = Levels[profile.level + 1]
	if not nextLevel then
		return
	end
	if profile.cash < nextLevel.price then
		Progress.notice(player, `You need ${nextLevel.price - profile.cash} more for {nextLevel.name}`)
		return
	end
	profile.cash -= nextLevel.price
	profile.level += 1
	Progress.send(player)
	Progress.notice(player, `{nextLevel.name} is open!`)
	if Progress.levelBought then
		Progress.levelBought(profile.level)
	end
end

local function buyUpgrade(player: Player, id: unknown)
	local profile = Data.get(player)
	if typeof(id) ~= "string" or not profile then
		return
	end
	local def = Upgrades.find(id)
	if not def then
		return
	end
	local owned = profile.upgrades[id] or 0
	local price = Upgrades.price(def, owned)
	if not price then
		return
	end
	if profile.cash < price then
		Progress.notice(player, `You need ${price - profile.cash} more for that`)
		return
	end
	profile.cash -= price
	profile.upgrades[id] = owned + 1
	Progress.send(player)
	if Progress.vanChanged and not Progress.vanChanged() then
		Progress.notice(player, "Bought! It goes on for your next run")
	end
end

-- `today` is a parameter so tests can move the calendar.
function Progress.claimDaily(player: Player, today: number): number?
	local profile = Data.get(player)
	if not profile or not Daily.canClaim(profile.daily, today) then
		return nil
	end
	local streak = Daily.nextStreak(profile.daily, today)
	local slot = Daily.slot(streak, #Config.DAILY_REWARDS)
	local reward = Config.DAILY_REWARDS[slot]
	profile.daily = { day = today, streak = streak }
	profile.cash += reward
	if slot == #Config.DAILY_REWARDS and not profile.gold then
		profile.gold = true
		Progress.notice(player, "You unlocked the GOLD VAN!")
		if Progress.vanChanged then
			Progress.vanChanged()
		end
	end
	Progress.send(player)
	return reward
end

local function addPlayer(player: Player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	for _, name in { "Cash", "Stars" } do
		local value = Instance.new("IntValue")
		value.Name = name
		value.Parent = stats
	end
	stats.Parent = player
	if Data.load(player) then
		Progress.send(player)
		if Progress.vanChanged then
			Progress.vanChanged()
		end
	end
end

function Progress.start(folder: Folder)
	remotes = folder
	Data.start()
	Progress.listen("BuyUpgrade", 0.2, buyUpgrade)
	Progress.listen("BuyLevel", 0.5, buyLevel)
	Progress.listen("ClaimDaily", 1, function(player)
		Progress.claimDaily(player, Daily.today(os.time()))
	end)
	Progress.listen("Ready", 1, Progress.send)
	Players.PlayerAdded:Connect(addPlayer)
	for _, player in Players:GetPlayers() do
		task.spawn(addPlayer, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		lastUse[player] = nil
	end)
end

return Progress
