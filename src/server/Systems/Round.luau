--!strict
-- Packing -> Driving -> Delivered -> Packing. The server decides the pay.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Cargo = require(script.Parent:WaitForChild("Cargo"))
local Van = require(script.Parent:WaitForChild("Van"))

local Round = {}

local van: Van.Van? = nil
local phase = "Packing"
local startedAt = 0
local loadedAtStart = 0

-- The HUD reads these attributes from Workspace.
local function show(name: string, value: any)
	workspace:SetAttribute(name, value)
end

local function setPhase(new: string)
	phase = new
	show("Phase", new)
end

local function worth(items: { Cargo.Item }): number
	local total = 0
	for _, entry in items do
		total += entry.value
	end
	return total
end

local function reset()
	if van then
		van.destroy()
	end
	Cargo.clear()
	van = Van.create()
	Cargo.spawn()
	show("Result", "")
	setPhase("Packing")
	-- Whoever was driving needs a moment to leave the old seat, or they get
	-- left behind at the finish line.
	task.delay(0.3, function()
		for index, player in Players:GetPlayers() do
			if player.Character then
				player.Character:PivotTo(CFrame.new(12 + index * 3, 4, 20))
			end
		end
	end)
end

local function multiplier(seconds: number): number
	local left = math.clamp(1 - seconds / Config.BONUS_FADE_SECONDS, 0, 1)
	return 1 + (Config.MAX_SPEED_BONUS - 1) * left
end

local function deliver(current: Van.Van)
	setPhase("Delivered")
	current.stop()
	local survivors = Cargo.inside(current.contains)
	local bonus = multiplier(os.clock() - startedAt)
	local pay = math.floor(worth(survivors) * bonus + 0.5)
	for _, player in Players:GetPlayers() do
		local stats = player:FindFirstChild("leaderstats")
		local cash = stats and stats:FindFirstChild("Cash")
		if cash and cash:IsA("IntValue") then
			cash.Value += pay
		end
	end
	show("Result", string.format("%d of %d items survived\n$%d x %.2f speed bonus = $%d", #survivors, loadedAtStart, worth(survivors), bonus, pay))
	task.delay(Config.RESULT_SECONDS, function()
		if van == current then
			reset()
		end
	end)
end

local function addPlayer(player: Player)
	if player:FindFirstChild("leaderstats") then
		return
	end
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local cash = Instance.new("IntValue")
	cash.Name = "Cash"
	cash.Parent = stats
	stats.Parent = player
end

local function step()
	local current = van
	if not current then
		return
	end
	local z = current.chassis.Position.Z
	local loaded = Cargo.inside(current.contains)
	show("LoadCount", #loaded)
	show("LoadValue", worth(loaded))

	if phase == "Packing" and current.chassis.Position.Magnitude > Config.DRIVE_AFTER + 3 then
		startedAt = os.clock()
		loadedAtStart = #loaded
		Cargo.setDraggable(false)
		local occupant = current.seat.Occupant
		Cargo.giveTo(if occupant then Players:GetPlayerFromCharacter(occupant.Parent) else nil, loaded)
		setPhase("Driving")
	elseif phase == "Driving" then
		show("Bonus", multiplier(os.clock() - startedAt))
		if z < Config.FINISH_Z then
			deliver(current)
		end
	end
end

function Round.start(remotes: Folder)
	Players.PlayerAdded:Connect(addPlayer)
	for _, player in Players:GetPlayers() do
		addPlayer(player)
	end

	-- Neither remote takes arguments, so a cheat can only spam them.
	local lastUse: { [Player]: { [string]: number } } = {}
	local function listen(name: string, cooldown: number, handler: (Player) -> ())
		(remotes:FindFirstChild(name) :: RemoteEvent).OnServerEvent:Connect(function(player)
			local uses = lastUse[player] or {}
			lastUse[player] = uses
			if os.clock() - (uses[name] or -math.huge) < cooldown then
				return
			end
			uses[name] = os.clock()
			handler(player)
		end)
	end
	listen("RotateCargo", 0.1, Cargo.rotateHeld)
	listen("RestartRun", 2, function()
		if phase ~= "Delivered" then
			reset()
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastUse[player] = nil
		Cargo.forget(player)
	end)

	reset()

	local since = 0
	RunService.Heartbeat:Connect(function(dt)
		since += dt
		if since >= 0.1 then
			since = 0
			step()
		end
	end)
end

return Round
