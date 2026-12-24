--!strict
-- Packing -> Driving -> Results -> Packing. The server decides the pay.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Levels = require(Shared:WaitForChild("Levels"))
local Cargo = require(script.Parent:WaitForChild("Cargo"))
local Progress = require(script.Parent:WaitForChild("Progress"))
local Van = require(script.Parent:WaitForChild("Van"))
local World = require(script.Parent:WaitForChild("World"))

local Round = {}

local van: Van.Van? = nil
local madeAt = 0
local phase = "Packing"
local level, builtLevel = 1, 0
local startedAt = 0
local run = 0 -- counts resets, so a late timer can tell its run is over
local remotes: Folder

-- The HUD reads these attributes from Workspace.
local function show(name: string, value: any)
	if workspace:GetAttribute(name) ~= value then
		workspace:SetAttribute(name, value)
	end
end

local function setPhase(new: string)
	phase = new
	show("Phase", new)
end

local function worth(items: { Cargo.Item }): number
	local total = 0
	for _, item in items do
		total += item.value
	end
	return total
end

local function newVan()
	if van then
		van.destroy()
	end
	local stats, gold = Progress.vanStats()
	local made = Van.create(stats, gold)
	van = made
	madeAt = os.clock()
	Cargo.setCarryHeight(made.carryHeight)
	show("TopSpeed", stats.topSpeed)
end

local function reset()
	run += 1
	Cargo.clear()
	newVan()
	if builtLevel ~= level then
		World.build(level)
		builtLevel = level
	end
	Cargo.spawn(Levels[level])
	show("Level", level)
	show("Progress", 0)
	setPhase("Packing")
	-- Whoever was driving needs a moment to leave the old seat, or they get
	-- left behind at the finish line.
	task.delay(0.3, function()
		for index, player in Players:GetPlayers() do
			if player.Character then
				player.Character:PivotTo(CFrame.new(12 + index * 3, 4, 24))
			end
		end
	end)
end

local function multiplier(seconds: number): number
	local left = math.clamp(1 - seconds / Levels[level].bonusSeconds, 0, 1)
	return 1 + (Config.MAX_SPEED_BONUS - 1) * left
end

local function finish(current: Van.Van, crashed: boolean)
	setPhase("Results")
	current.stop()
	local bonus = if crashed then 1 else multiplier(os.clock() - startedAt)
	local survivors = if crashed then {} else Cargo.inside(current.contains)
	local survived: { [Cargo.Item]: boolean } = {}
	for _, item in survivors do
		survived[item] = true
	end
	local value = worth(survivors)
	local pay = math.floor(value * bonus + 0.5)
	local stars = 0
	for index, target in Levels[level].stars do
		if pay >= target then
			stars = index
		end
	end
	local list = {}
	for _, item in Cargo.loadedItems() do
		table.insert(list, {
			name = item.name,
			value = item.value,
			golden = item.golden,
			fate = if survived[item] then "safe" elseif item.broken then "broken" else "lost",
		})
	end
	for _, player in Players:GetPlayers() do
		Progress.recordRun(player, level, pay, stars);
		(remotes:FindFirstChild("Result") :: RemoteEvent):FireClient(player, {
			level = level,
			crashed = crashed,
			items = list,
			value = value,
			bonus = bonus,
			pay = pay,
			stars = stars,
		})
	end
	local thisRun = run
	task.delay(Config.RESULT_SECONDS, function()
		if run == thisRun then
			reset()
		end
	end)
end

local function step()
	local current = van
	if not current then
		return
	end
	local position = current.chassis.Position
	-- Cargo being dragged could shove the van about, so it is fixed in place
	-- while packing. It gets a second to settle on its springs first.
	if phase == "Packing" and os.clock() - madeAt > 1 then
		current.park()
	end
	if phase ~= "Results" then
		local loaded = Cargo.inside(current.contains)
		show("LoadCount", #loaded)
		show("LoadValue", worth(loaded))
		if phase == "Packing" and position.Magnitude > Config.DRIVE_AFTER + 3 then
			startedAt = os.clock()
			local occupant = current.seat.Occupant
			Cargo.depart(if occupant then Players:GetPlayerFromCharacter(occupant.Parent) else nil, loaded)
			setPhase("Driving")
		elseif phase == "Driving" then
			show("Bonus", math.floor(multiplier(os.clock() - startedAt) * 100) / 100)
			show("Progress", math.clamp(math.floor(-position.Z / Levels[level].length * 100) / 100, 0, 1))
			if position.Y < -12 then
				finish(current, true)
			elseif position.Z < -Levels[level].length then
				finish(current, false)
			end
		end
	end
end

function Round.start(folder: Folder)
	remotes = folder
	Cargo.effect = function(kind, position)
		(remotes:FindFirstChild("Effect") :: RemoteEvent):FireAllClients(kind, position)
	end
	Progress.vanChanged = function(): boolean
		-- Swapping the van would drop whatever is already packed in it.
		if phase == "Packing" and van and not van.seat.Occupant and #Cargo.inside(van.contains) == 0 then
			newVan()
			return true
		end
		return false
	end
	Progress.levelBought = function(bought)
		if phase ~= "Driving" then
			level = bought
			reset()
		end
	end
	Progress.listen("RotateCargo", 0.1, Cargo.rotateHeld)
	Progress.listen("RestartRun", 1, function()
		reset()
	end)
	Progress.listen("PickLevel", 1, function(player, choice)
		if typeof(choice) ~= "number" or not Levels[choice] or phase == "Driving" then
			return
		end
		if not Progress.isUnlocked(player, choice) then
			Progress.notice(player, "That level is still locked")
			return
		end
		level = choice
		reset()
	end)
	Players.PlayerRemoving:Connect(Cargo.forget)

	reset()

	local since = 0
	RunService.Heartbeat:Connect(function(dt)
		local current = van
		if phase == "Driving" and current then
			Cargo.risks(dt, current.contains)
		end
		since += dt
		if since >= 0.1 then
			since = 0
			step()
		end
	end)
end

return Round
