--!strict
-- Test controls for whoever owns the game. The first one used freezes their real
-- save, so nothing done here is ever kept: it comes back on leaving, or when asked.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Book = require(Shared:WaitForChild("Book"))
local Daily = require(Shared:WaitForChild("Daily"))
local EventKinds = require(Shared:WaitForChild("EventKinds"))
local Jobs = require(Shared:WaitForChild("Jobs"))
local Levels = require(Shared:WaitForChild("Levels"))
local Powerups = require(Shared:WaitForChild("Powerups"))
local Shop = require(Shared:WaitForChild("Shop"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))
local Vehicles = require(Shared:WaitForChild("Vehicles"))
local Cargo = require(script.Parent:WaitForChild("Cargo"))
local Data = require(script.Parent:WaitForChild("Data"))
local Events = require(script.Parent:WaitForChild("Events"))
local Lanes = require(script.Parent:WaitForChild("Lanes"))
local Passes = require(script.Parent:WaitForChild("Passes"))
local Progress = require(script.Parent:WaitForChild("Progress"))
local Showroom = require(script.Parent:WaitForChild("Showroom"))

local Admin = {}

local MOST_CASH = 1e12

-- The client only hides the button. This is what keeps everyone else out.
function Admin.allowed(userId: number): boolean
	-- Local place files have no creator ID.
	if RunService:IsStudio() and game.PlaceId == 0 and game.CreatorId == 0 then
		return userId == 46829248
	end
	return game.CreatorType == Enum.CreatorType.User and userId == game.CreatorId
end

type Act = (player: Player, profile: Data.Profile, value: string) -> ()

local function goTo(player: Player, level: number)
	local round = Lanes.roundOf(player)
	if round then
		round.restart() -- even in the middle of a drive
		round.pick(level)
	end
end

local acts: { [string]: Act } = {
	cash = function(player, profile, value)
		local amount = tonumber(value)
		if amount and amount == amount then
			profile.cash = if amount == 0 then 0 else math.clamp(profile.cash + math.floor(amount), 0, MOST_CASH)
		end
	end,
	level = function(player, profile, value)
		local level = tonumber(value)
		if level and Levels.list[level] then
			profile.level = math.max(profile.level, level)
			goTo(player, level)
		end
	end,
	vehicle = function(player, profile, value)
		local vehicle = Vehicles.find(value)
		if not vehicle then
			return
		end
		if vehicle.pass and not Passes.of(player)[vehicle.pass] then
			Passes.try(player, vehicle.pass)
		elseif not vehicle.pass then
			profile.fleet[vehicle.id] = true
		end
		local world = Vehicles.worldOf(vehicle);
		(profile :: any)[Vehicles.slots[world].key] = vehicle.id
		profile.level = math.max(profile.level, Levels.first[world])
		local round = Lanes.roundOf(player)
		local at = if round then round.level() else 1
		if Levels.worldOf(at) ~= world then
			at = Levels.first[world]
		end
		goTo(player, at)
	end,
	-- One more level of it, then back to none. "all" and "none" do every one.
	upgrade = function(player, profile, value)
		for _, def in Upgrades.list do
			local owned = profile.upgrades[def.id] or 0
			if value == "all" then
				profile.upgrades[def.id] = def.max
			elseif value == "none" then
				profile.upgrades[def.id] = 0
			elseif value == def.id then
				profile.upgrades[def.id] = if owned >= def.max then 0 else owned + 1
			end
		end
		if Progress.vanChanged and not Progress.vanChanged(player) then
			Progress.notice(player, "Vehicle upgrades go on for your next run")
		end
	end,
	-- Swaps the depot now, with one find of these kinds in it ("giant golden").
	depot = function(player, _, value)
		if value == "big" then
			local round = Lanes.roundOf(player)
			if round and not round.bigAlone() then
				Progress.notice(player, "Big deliveries only turn up while you're packing")
			end
			return
		end
		local kinds: { [string]: boolean } = {}
		for _, kind in string.split(value, " ") do
			kinds[kind] = true
		end
		local find = Cargo.combine(kinds)
		local round = Lanes.roundOf(player)
		if round and not round.restock(if find.label ~= "" then find else nil) then
			Progress.notice(player, "Cargo can only be swapped while you're packing")
		end
	end,
	event = function(_, _, value)
		Events.force(EventKinds.find(value))
	end,
	power = function(player, _, value)
		local kind, round = Powerups.find(value), Lanes.roundOf(player)
		if kind and round then
			round.power(kind)
			Progress.notice(player, `{kind.name} will be on the road next time you set off`)
		end
	end,
	daily = function(_, profile)
		profile.daily.day = Daily.today(os.time()) - 1
	end,
	-- "done" finishes them all, and "new" swaps them all for the ones after.
	jobs = function(_, profile, value)
		if value == "new" then
			profile.jobs.hour, profile.jobs.day, profile.jobs.week = profile.jobs.hour - 1, profile.jobs.day - 1, profile.jobs.week - 1
		else
			for _, entry in Jobs.list(profile.jobs) do
				Jobs.add(profile.jobs, entry.job.kind, entry.job.need)
			end
		end
	end,
	-- All but the last thing on this level's page, so finishing one can be tried.
	book = function(player, profile, value)
		local round = Lanes.roundOf(player)
		local page = Book.pages[if round then round.level() else 1]
		for index, name in page do
			if index < #page or value == "all" then
				Book.add(profile.book, name, "giant rainbow golden")
			end
		end
	end,
	-- The starter pack, without paying. It goes in the save, so only while testing.
	shop = function(player, profile, value)
		if value == "starter" then
			Shop.giveStarter(profile)
			profile.starter = true
			Progress.dress(player)
		end
	end,
	fresh = function(player)
		Passes.try(player, nil)
		Data.reset(player)
		Showroom.refresh(player)
		goTo(player, 1)
	end,
}

local function restore(player: Player)
	if not Data.isTesting(player) then
		return
	end
	local round = Lanes.roundOf(player)
	if round then
		round.restart() -- first, so a test run can't pay into the real save
	end
	Data.restore(player)
	Passes.try(player, nil)
	player:SetAttribute("Testing", nil)
	Showroom.refresh(player)
	Progress.send(player)
	if round then
		round.pick(Progress.level(player))
	end
	Progress.notice(player, "Your real save is back")
end

-- Requests look like "cash:1000". False if it wasn't allowed or made no sense.
function Admin.run(player: Player, userId: number, request: unknown): boolean
	if not Admin.allowed(userId) or typeof(request) ~= "string" or #request > 60 then
		return false
	end
	local name, value = string.match(request, "^(%a+):?(.*)$")
	if name == "restore" then
		restore(player)
		return true
	elseif name == "passes" and Data.get(player) then
		-- Before the save is put aside: this is for playing the real game at a normal speed.
		Passes.ignore(player)
		Progress.notice(player, if next(Passes.of(player)) then "Your passes are back ON" else "Your passes are OFF until you leave")
		return true
	end
	-- Nor do these: nothing about them is saved.
	local item = if name == "shop" then Shop.find(value) else nil
	if item and item.kind == "pass" and Data.get(player) then
		Passes.try(player, item.key)
		return true
	end
	local act = if name then acts[name] else nil
	if not act or not Data.get(player) then
		return false
	end
	Data.test(player)
	player:SetAttribute("Testing", true)
	act(player, Data.get(player) :: Data.Profile, value or "")
	Progress.send(player)
	return true
end

function Admin.start()
	local function mark(player: Player)
		if Admin.allowed(player.UserId) then
			player:SetAttribute("Admin", true) -- shows them the button
		end
	end
	for _, player in Players:GetPlayers() do
		mark(player)
	end
	Players.PlayerAdded:Connect(mark)
	Progress.listen("Admin", 0.15, function(player, request)
		Admin.run(player, player.UserId, request)
	end)
end

return Admin
