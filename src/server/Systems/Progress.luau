--!strict
-- Cash, stars, vehicles, upgrades and daily rewards. The server owns all of it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Book = require(Shared:WaitForChild("Book"))
local Config = require(Shared:WaitForChild("Config"))
local Daily = require(Shared:WaitForChild("Daily"))
local Jobs = require(Shared:WaitForChild("Jobs"))
local Levels = require(Shared:WaitForChild("Levels"))
local Luck = require(Shared:WaitForChild("Luck"))
local Shop = require(Shared:WaitForChild("Shop"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))
local Vehicles = require(Shared:WaitForChild("Vehicles"))
local Data = require(script.Parent:WaitForChild("Data"))
local Passes = require(script.Parent:WaitForChild("Passes"))
local Steps = require(script.Parent:WaitForChild("Steps"))

local Progress = {}
Progress.joined = nil :: ((Player) -> ())? -- their save has loaded
Progress.vanChanged = nil :: ((Player) -> boolean)? -- says whether their vehicle changed straight away
Progress.levelBought = nil :: ((Player, level: number) -> ())?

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

-- Moves their jobs on to this hour's and today's, paying for any they finished but never collected.
local function settleJobs(player: Player, profile: Data.Profile)
	local owed = 0
	for _, job in Jobs.settle(profile.jobs, os.time()) do
		owed += Jobs.reward(job, profile.level)
	end
	if owed > 0 then
		profile.cash += owed
		Progress.notice(player, `+${owed} from jobs you finished!`)
	end
end

-- Counts what a player did towards their jobs. Whoever calls this sends the profile after.
function Progress.job(player: Player, did: { [string]: number })
	local profile = Data.get(player)
	if not profile then
		return
	end
	settleJobs(player, profile)
	local finished: { Jobs.Job } = {}
	for kind, amount in did do
		if amount > 0 then
			for _, job in Jobs.add(profile.jobs, kind, amount) do
				table.insert(finished, job)
			end
		end
	end
	if #finished > 0 then
		Progress.notice(player, if #finished == 1 then `JOB DONE: {finished[1].text}` else `{#finished} JOBS DONE! Collect them in Jobs`)
	end
end

local function claimJob(player: Player, key: unknown)
	local profile = Data.get(player)
	if not profile or typeof(key) ~= "string" then
		return
	end
	settleJobs(player, profile)
	for _, entry in Jobs.list(profile.jobs) do
		if entry.key == key and Jobs.isReady(profile.jobs, entry) then
			profile.jobs.claimed[key] = true
			profile.cash += Jobs.reward(entry.job, profile.level)
		end
	end
	Progress.send(player)
end

function Progress.send(player: Player)
	local profile = Data.get(player)
	if not profile then
		return
	end
	settleJobs(player, profile)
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
		fleet = profile.fleet,
		ride = profile.ride,
		boat = profile.boat,
		rocket = profile.rocket,
		safeRuns = profile.safeRuns,
		runs = profile.runs,
		stars = profile.stars,
		canClaim = Daily.canClaim(profile.daily, today),
		streak = if Daily.canClaim(profile.daily, today) then Daily.nextStreak(profile.daily, today) else profile.daily.streak,
		saving = Data.saving,
		showroom = profile.showroom,
		book = profile.book,
		jobs = profile.jobs,
		passes = Passes.of(player),
		starter = profile.starter,
	})
end

function Progress.isUnlocked(player: Player, level: number): boolean
	local profile = Data.get(player)
	return level == 1 or (profile ~= nil and level <= profile.level)
end

-- The furthest level this player has opened.
function Progress.level(player: Player): number
	local profile = Data.get(player)
	return if profile then math.min(profile.level, #Levels.list) else 1
end

-- Seconds between swaps at their depot.
function Progress.swapSeconds(player: Player): number
	local profile = Data.get(player)
	return (Upgrades.depot(if profile then profile.upgrades else {}))
end

-- How many times likelier rare finds are for them during `event`.
function Progress.luck(player: Player, event: string?): number
	local profile = Data.get(player)
	return (Luck.of(if profile then profile.upgrades else {}, if profile then profile.book else {}, event))
end

-- What this player drives, with their upgrades.
function Progress.vehicle(player: Player, world: Levels.World): (Vehicles.Vehicle, Vehicles.Stats, boolean)
	local profile = Data.get(player)
	local slot = Vehicles.slots[world]
	local vehicle = Vehicles.find(if profile then (profile :: any)[slot.key] else slot.first)
	-- One that came with a pass goes when the pass does.
	if not vehicle or Vehicles.worldOf(vehicle) ~= world or (vehicle.pass and not Passes.of(player)[vehicle.pass]) then
		vehicle = Vehicles.find(slot.first)
		for _, other in Vehicles.list do
			if profile and vehicle and Vehicles.worldOf(other) == world and not other.pass and Vehicles.owns(profile.fleet, other, {}) then
				vehicle = other -- the best of their own
			end
		end
	end
	assert(vehicle)
	vehicle = Vehicles.grown(vehicle, Progress.level(player))
	return vehicle, Vehicles.stats(vehicle, if profile then profile.upgrades else {}), profile ~= nil and profile.gold
end

-- What the finished pages of their collection book do to their pay.
function Progress.bookPay(player: Player): number
	local profile = Data.get(player)
	return if profile then Book.boost(profile.book) else 1
end

-- Writes what arrived safely in the collection book. Returns how many entries were
-- new, what they paid, and which of the items had one. `recordRun` tells the client.
function Progress.fillBook(player: Player, items: { { name: string, rare: string? } }): (number, number, { [any]: boolean })
	local profile = Data.get(player)
	local count, cash = 0, 0
	local fresh: { [any]: boolean } = {}
	if not profile then
		return count, cash, fresh
	end
	for _, item in items do
		for _, kind in Book.add(profile.book, item.name, item.rare) do
			count += 1
			cash += Book.reward(item.name, kind)
			fresh[item] = true
			local page = Book.page(item.name) :: number
			if Book.isFull(profile.book, page, kind) then
				Progress.notice(player, `{Levels.list[page].name} {kind.name} page finished! +{kind.boost}% pay forever`)
			end
		end
	end
	profile.cash += cash
	return count, cash, fresh
end

export type Run = {
	level: number,
	pay: number,
	reward: number, -- from the special order
	stars: number,
	safe: boolean, -- nothing was lost
	counts: boolean, -- enough aboard to affect the streak
}

-- What 2x Cash and VIP add on top of `amount`. It comes after the stars and the best run
-- are worked out, so those can't be bought.
local function passPay(player: Player, amount: number): number
	return math.floor(amount * (Shop.pay(Passes.of(player)) - 1) + 0.5)
end

-- Returns the streak bonus paid, the streak afterwards, the best run before this one and
-- what their passes added.
function Progress.recordRun(player: Player, run: Run): (number, number, number, number)
	local profile = Data.get(player)
	if not profile then
		return 0, 0, 0, 0
	end
	local extra = 0
	if not run.safe then
		profile.safeRuns = 0
	elseif run.counts then
		profile.safeRuns += 1
		extra = math.floor(run.pay * Config.STREAK_BONUS * math.min(profile.safeRuns - 1, Config.STREAK_MAX) + 0.5)
	end
	local key = tostring(run.level)
	local total = run.pay + run.reward + extra
	local before = profile.best[key] or 0
	profile.best[key] = math.max(before, total)
	local passes = passPay(player, total)
	profile.cash += total + passes
	profile.runs += 1
	profile.stars[key] = math.max(profile.stars[key] or 0, run.stars)
	Steps.mark(player, "First payout")
	Progress.send(player)
	return extra, profile.safeRuns, before, passes
end

-- A friend who rode along gets paid the same, but it isn't their own run. One ride
-- with somebody far ahead would buy the whole early game, so there is a most they
-- can earn. Returns what they got, that limit if it held them back, and what their own
-- passes added.
function Progress.payHelper(player: Player, amount: number): (number, number?, number)
	local profile = Data.get(player)
	if not profile then
		return 0, nil, 0
	end
	local most = Levels.list[Progress.level(player)].stars[3] * Config.HELP_CAP
	local paid = math.min(amount, most)
	local passes = passPay(player, paid)
	profile.cash += paid + passes
	Progress.send(player)
	return paid, if paid < amount then most else nil, passes
end

-- Abandoning a drive is as bad for the streak as losing something.
function Progress.breakStreak(player: Player)
	local profile = Data.get(player)
	if profile and profile.safeRuns > 0 then
		profile.safeRuns = 0
		Progress.send(player)
	end
end

-- Puts on what a player just bought or chose. False if it has to wait.
local function refit(player: Player): boolean
	return Progress.vanChanged == nil or Progress.vanChanged(player)
end

local function chooseVehicle(player: Player, profile: Data.Profile, vehicle: Vehicles.Vehicle)
	(profile :: any)[Vehicles.slots[Vehicles.worldOf(vehicle)].key] = vehicle.id
	Progress.send(player)
	if not refit(player) then
		Progress.notice(player, `{vehicle.name} is ready for your next run`)
	end
end

-- Boats are only any use once the first level at sea is open, and so on.
local function canUse(profile: Data.Profile, vehicle: Vehicles.Vehicle): boolean
	return profile.level >= Levels.first[Vehicles.worldOf(vehicle)]
end

local function buyVehicle(player: Player, id: unknown)
	local profile, vehicle = Data.get(player), Vehicles.find(id)
	if not profile or not vehicle or vehicle.pass or Vehicles.owns(profile.fleet, vehicle, {}) then
		return
	end
	if not canUse(profile, vehicle) then
		Progress.notice(player, if vehicle.world == "space" then "Reach space first" else "Reach the sea first")
		return
	end
	if profile.cash < vehicle.price then
		Progress.notice(player, `You need ${vehicle.price - profile.cash} more for the {vehicle.name}`)
		return
	end
	profile.cash -= vehicle.price
	profile.fleet[vehicle.id] = true
	Progress.notice(player, `The {vehicle.name} is yours!`)
	chooseVehicle(player, profile, vehicle)
end

local function useVehicle(player: Player, id: unknown)
	local profile, vehicle = Data.get(player), Vehicles.find(id)
	if profile and vehicle and Vehicles.owns(profile.fleet, vehicle, Passes.of(player)) and canUse(profile, vehicle) then
		chooseVehicle(player, profile, vehicle)
	end
end

-- Straight into something they just bought. False if they can't go there yet.
function Progress.ride(player: Player, id: string): boolean
	local profile, vehicle = Data.get(player), Vehicles.find(id)
	if not profile or not vehicle or not canUse(profile, vehicle) then
		return false
	end
	Progress.notice(player, `The {vehicle.name} is yours!`)
	chooseVehicle(player, profile, vehicle)
	return true
end

-- What they have was changed from outside: tells their screen, and puts it on if it can.
function Progress.dress(player: Player)
	if Data.get(player) then
		Progress.send(player)
		refit(player)
	end
end

-- Levels are bought one at a time, in order.
local function buyLevel(player: Player, choice: unknown)
	local profile = Data.get(player)
	if not profile or choice ~= profile.level + 1 then
		return
	end
	local nextLevel = Levels.list[profile.level + 1]
	if not nextLevel then
		return
	end
	if profile.cash < nextLevel.price then
		Progress.notice(player, `You need ${nextLevel.price - profile.cash} more for {nextLevel.name}`)
		return
	end
	profile.cash -= nextLevel.price
	profile.level += 1
	if profile.level == 2 then
		Steps.mark(player, "Bought level 2")
	end
	Progress.send(player)
	Progress.notice(player, `{nextLevel.name} is open!`)
	if Progress.levelBought then
		Progress.levelBought(player, profile.level)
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
	-- The depot ones need nothing fitting to the vehicle.
	if not def.depot and not refit(player) then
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
	local reward = Daily.reward(slot, profile.level) * (if Passes.of(player).vip then Shop.VIP_DAILY else 1)
	profile.daily = { day = today, streak = streak }
	profile.cash += reward
	if slot == #Config.DAILY_REWARDS and not profile.gold then
		profile.gold = true
		Progress.notice(player, "You unlocked GOLD PAINT!")
		refit(player)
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
		Steps.join(player)
		Passes.check(player)
		if not Data.get(player) then
			return -- left while Roblox was answering
		end
		Progress.send(player)
		if Progress.joined then
			Progress.joined(player)
		end
	end
end

-- Comes first, so other systems can listen before anybody joins.
function Progress.prepare(folder: Folder)
	remotes = folder
end

function Progress.start()
	Data.start()
	Progress.listen("BuyUpgrade", 0.2, buyUpgrade)
	Progress.listen("BuyLevel", 0.5, buyLevel)
	Progress.listen("BuyVehicle", 0.5, buyVehicle)
	Progress.listen("UseVehicle", 0.5, useVehicle)
	Progress.listen("ClaimDaily", 1, function(player)
		Progress.claimDaily(player, Daily.today(os.time()))
	end)
	Progress.listen("ClaimJob", 0.2, claimJob)
	Progress.listen("Ready", 1, function(player)
		Steps.loaded(player)
		Progress.send(player)
	end)
	Players.PlayerAdded:Connect(addPlayer)
	for _, player in Players:GetPlayers() do
		task.spawn(addPlayer, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		lastUse[player] = nil
	end)
	-- Anyone still playing gets the new jobs on the hour, and the daily reward at midnight.
	task.spawn(function()
		local hour = os.time() // 3600
		while true do
			task.wait(5)
			if os.time() // 3600 ~= hour then
				hour = os.time() // 3600
				for _, player in Players:GetPlayers() do
					Progress.send(player)
				end
			end
		end
	end)
end

return Progress
