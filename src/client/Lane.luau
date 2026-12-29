--!strict
-- Which lane the screen is about: a friend's while you're over there helping,
-- otherwise your own. The server keeps each lane's state in its attributes.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Config = require(Shared:WaitForChild("Config"))
local Layout = require(Shared:WaitForChild("Layout"))

local Lane = {}
Lane.moved = nil :: ((helping: string?) -> ())? -- told whose lane you've walked into, or nil for your own

local me = Players.LocalPlayer
local folders: { Instance } = {}
local current: Instance? = nil
local changed = Instance.new("BindableEvent")
Lane.changed = changed.Event

local function mine(): Instance?
	for _, lane in folders do
		if lane:GetAttribute("Owner") == me.UserId then
			return lane
		end
	end
	return nil
end

function Lane.get(name: string): any
	return current and current:GetAttribute(name)
end

function Lane.own(name: string): any
	local lane = mine()
	return lane and lane:GetAttribute(name)
end

-- Your vehicle moves on your own computer while you drive, so keep it level here.
function Lane.steady(dt: number)
	local lane = mine()
	local van = lane and lane:FindFirstChild("Van")
	if lane and van and lane:GetAttribute("Phase") == "Driving" then
		Balance.step(van, lane:FindFirstChild("Cargo"), dt)
	end
end

-- Whether the lane on screen is your own.
function Lane.isMine(): boolean
	return Lane.get("Owner") == me.UserId
end

function Lane.chassis(): BasePart?
	local van = current and current:FindFirstChild("Van")
	local chassis = van and van:FindFirstChild("Chassis")
	return if chassis and chassis:IsA("BasePart") then chassis else nil
end

local function focus(): Instance?
	local root = me.Character and me.Character.PrimaryPart
	local index = root and Layout.laneAt(root.Position)
	if index then
		local lane = folders[index]
		if lane and (lane:GetAttribute("Owner") == me.UserId or lane:GetAttribute(`Friend{me.UserId}`) or lane:GetAttribute("Mate") == me.UserId) then
			return lane
		end
	end
	return mine()
end

-- Whether it is on the far side of the shared road, where the roads run the other way.
function Lane.isFar(): boolean
	local index = current and table.find(folders, current)
	return index ~= nil and Layout.base(index).LookVector.Z > 0
end

function Lane.folder(): Instance?
	return current
end

function Lane.start()
	local holder = workspace:WaitForChild("Lanes")
	for index = 1, Config.LANES do
		folders[index] = holder:WaitForChild(`Lane{index}`)
		folders[index].AttributeChanged:Connect(function()
			if folders[index] == current then
				changed:Fire()
			end
		end)
	end
	task.spawn(function()
		while true do
			local now = focus()
			if now ~= current then
				current = now
				changed:Fire()
				if Lane.moved then
					Lane.moved(if now and not Lane.isMine() then Lane.get("OwnerName") else nil)
				end
			end
			task.wait(0.25)
		end
	end)
end

return Lane
