--!strict
-- Gives each player a lane of their own, and lets their friends lend a hand.
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Layout = require(Shared:WaitForChild("Layout"))
local Levels = require(Shared:WaitForChild("Levels"))
local Events = require(script.Parent:WaitForChild("Events"))
local Models = require(script.Parent:WaitForChild("Models"))
local Progress = require(script.Parent:WaitForChild("Progress"))
local Round = require(script.Parent:WaitForChild("Round"))
local Showroom = require(script.Parent:WaitForChild("Showroom"))
local World = require(script.Parent:WaitForChild("World"))

type Lane = {
	folder: Folder,
	base: CFrame,
	pad: SpawnLocation,
	owner: Player?,
	round: Round.Round?,
}

local Lanes = {}

local lanes: { Lane } = {}
local carrying: { [Player]: Lane } = {}
local remotes: Folder
local ready: { Player } = {} -- everyone whose save has loaded, in order of arrival
local friends: { [Player]: { [Player]: boolean } } = {}

local function laneOf(player: Player): Lane?
	for _, lane in lanes do
		if lane.owner == player then
			return lane
		end
	end
	return nil
end

function Lanes.roundOf(player: Player): Round.Round?
	local lane = laneOf(player)
	return if lane then lane.round else nil
end

-- Checking takes a moment, so it's done once for each pair as they arrive.
local function areFriends(a: Player, b: Player): boolean
	if RunService:IsStudio() and (a.UserId < 0 or b.UserId < 0) then
		return true -- Studio's pretend players
	end
	for attempt = 1, 3 do
		local ok, result = pcall(function()
			return a:IsFriendsWithAsync(b.UserId)
		end)
		if ok then
			return result
		end
		task.wait(attempt * 2)
	end
	return false
end

local function mayHelp(owner: Player, player: Player): boolean
	return player == owner or (friends[owner] ~= nil and friends[owner][player] == true)
end

-- The client reads who it may help from the lane.
local function markHelpers(lane: Lane)
	for _, player in Players:GetPlayers() do
		lane.folder:SetAttribute(`Friend{player.UserId}`, if lane.owner and player ~= lane.owner and mayHelp(lane.owner, player) then true else nil)
	end
end

local function open(lane: Lane, player: Player)
	lane.owner = player
	lane.folder:SetAttribute("OwnerName", player.DisplayName)
	lane.round = Round.new(lane.folder, lane.base, player, remotes, function(other)
		return mayHelp(player, other)
	end)
	lane.folder:SetAttribute("Owner", player.UserId)
	markHelpers(lane)
	Showroom.open(player, lane.folder, lane.base)
	player.RespawnLocation = lane.pad
	if player.Character then
		player.Character:PivotTo(lane.pad.CFrame * CFrame.new(0, 4, 0))
	end
end

-- Whoever has waited longest gets the first free lane.
local function assign()
	for _, player in ready do
		if not laneOf(player) then
			for _, lane in lanes do
				if not lane.owner then
					open(lane, player)
					break
				end
			end
		end
	end
end

local function leave(player: Player)
	carrying[player] = nil
	local index = table.find(ready, player)
	if index then
		table.remove(ready, index)
	end
	friends[player] = nil
	for _, theirs in friends do
		theirs[player] = nil
	end
	for _, lane in lanes do
		lane.folder:SetAttribute(`Friend{player.UserId}`, nil)
		if lane.round then
			lane.round.forget(player)
		end
		if lane.owner == player and lane.round then
			lane.round.close()
			Showroom.close(player)
			lane.owner, lane.round = nil, nil
			for name in lane.folder:GetAttributes() do
				lane.folder:SetAttribute(name, nil)
			end
			World.vacant(lane.base, lane.folder)
		end
	end
	assign()
end

local function join(player: Player)
	if not player.Parent or table.find(ready, player) then
		return
	end
	friends[player] = {}
	table.insert(ready, player)
	assign()
	if not laneOf(player) then
		Progress.notice(player, "Every lane is taken. Help a friend until one is free!")
	end
	for _, other in ready do
		if other ~= player then
			task.spawn(function()
				if areFriends(player, other) and friends[player] and friends[other] then
					friends[player][other], friends[other][player] = true, true
					for _, lane in lanes do
						if lane.owner == player or lane.owner == other then
							markHelpers(lane)
						end
					end
				end
			end)
		end
	end
end

-- Characters walk through anything on the move, so nobody can block or shove it.
local function ghost(character: Model)
	local function set(part: Instance)
		if part:IsA("BasePart") then
			part.CollisionGroup = "Players"
		end
	end
	character.DescendantAdded:Connect(set)
	for _, part in character:GetDescendants() do
		set(part)
	end
end

local function greet(player: Player)
	player.CharacterAdded:Connect(ghost)
	if player.Character then
		ghost(player.Character)
	end
end

-- Anyone who falls off goes back to the depot of the lane they fell from, well
-- before the drop would kill them.
local function catch()
	for index, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character.PrimaryPart
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if character and root and humanoid and humanoid.Health > 0 and root.Position.Y < Config.FALLEN_Y then
			if humanoid.SeatPart then
				humanoid.Sit = false -- moving them now would bring the vehicle too
			else
				root.AssemblyLinearVelocity = Vector3.zero
				character:PivotTo(Layout.base(Layout.laneAt(root.Position) or 1) * CFrame.new(4 + index * 4, 4, Config.STREET_Z - 4))
			end
		end
	end
end

function Lanes.start(folder: Folder)
	remotes = folder
	for _, name in { "Players", "Moving", "Loose", "Wheels", "Held", "Barrier" } do
		PhysicsService:RegisterCollisionGroup(name)
	end
	for _, name in { "Default", "Players", "Moving", "Loose", "Wheels", "Held", "Barrier" } do
		PhysicsService:CollisionGroupSetCollidable("Held", name, false)
	end
	PhysicsService:CollisionGroupSetCollidable("Players", "Moving", false)
	PhysicsService:CollisionGroupSetCollidable("Players", "Loose", false)
	PhysicsService:CollisionGroupSetCollidable("Players", "Wheels", false)
	PhysicsService:CollisionGroupSetCollidable("Loose", "Wheels", false)
	-- Fat tyres grip a barrier and stop dead. Only the body meets it, and slides along.
	PhysicsService:CollisionGroupSetCollidable("Barrier", "Wheels", false)
	local holder = Instance.new("Folder")
	holder.Name = "Lanes"
	for index, pad in World.street(workspace) do
		local laneFolder = Instance.new("Folder")
		laneFolder.Name = `Lane{index}`
		laneFolder.Parent = holder
		local lane: Lane = { folder = laneFolder, base = Layout.base(index), pad = pad, owner = nil, round = nil }
		World.vacant(lane.base, laneFolder)
		table.insert(lanes, lane)
	end
	holder.Parent = workspace
	Models.load() -- slow, so the street is already there to stand on

	for _, player in Players:GetPlayers() do
		greet(player)
	end
	Players.PlayerAdded:Connect(greet)
	Players.PlayerRemoving:Connect(leave)
	task.spawn(function()
		while true do
			task.wait(0.1)
			catch()
		end
	end)

	Events.began = function(kind)
		if kind.lucky > 1 then
			for _, lane in lanes do
				if lane.round then
					lane.round.restock()
				end
			end
		end
	end
	Progress.joined = join
	Progress.vanChanged = function(player)
		local lane = laneOf(player)
		return lane == nil or lane.round == nil or lane.round.refit()
	end
	Progress.levelBought = function(player, bought)
		local lane = laneOf(player)
		if lane and lane.round then
			lane.round.pick(bought)
		end
	end
	-- Route a drag to its actual lane. Never throttle the matching release.
	Progress.listen("GrabCargo", 0.05, function(player, model)
		if typeof(model) ~= "Instance" or not model:IsA("Model") or not model.Parent then
			return
		end
		local previous = carrying[player]
		if previous and previous.round and previous.round.holding(player) then
			return
		end
		for _, lane in lanes do
			if lane.round and model.Parent.Parent == lane.folder then
				lane.round.grab(player, model)
				if lane.round.holding(player) then
					carrying[player] = lane
				end
				return
			end
		end
	end)
	Progress.listen("AimCargo", 0.03, function(player, at)
		local lane = carrying[player]
		if lane and lane.round then
			lane.round.aim(player, at)
		end
	end)
	Progress.listen("DropCargo", 0, function(player, at)
		local lane = carrying[player]
		carrying[player] = nil
		if lane and lane.round then
			lane.round.drop(player, at)
		end
	end)
	Progress.listen("RestartRun", 1, function(player)
		local lane = laneOf(player)
		if lane and lane.round then
			lane.round.restart()
		end
	end)
	Progress.listen("PickLevel", 1, function(player, choice)
		local lane = laneOf(player)
		if typeof(choice) ~= "number" or not Levels.list[choice] or not lane or not lane.round then
			return
		end
		if not Progress.isUnlocked(player, choice) then
			Progress.notice(player, "That level is still locked")
			return
		end
		lane.round.pick(choice)
	end)
end

return Lanes
