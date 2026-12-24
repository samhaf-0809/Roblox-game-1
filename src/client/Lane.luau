--!strict
-- Which lane the screen is about: a friend's while you're over there helping,
-- otherwise your own. The server keeps each lane's state in its attributes.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Config = require(Shared:WaitForChild("Config"))
local Levels = require(Shared:WaitForChild("Levels"))
local Themes = require(Shared:WaitForChild("Themes"))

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
function Lane.steady()
	local lane = mine()
	local van = lane and lane:FindFirstChild("Van")
	if lane and van and lane:GetAttribute("Phase") == "Driving" then
		Balance.step(van, lane:FindFirstChild("Cargo"))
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
	if root and root.Position.Z < Config.STREET_Z then
		local index = (root.Position.X - Config.LANE_LEFT) // Config.LANE_SPACING + 1
		local lane = folders[index]
		if lane and (lane:GetAttribute("Owner") == me.UserId or lane:GetAttribute(`Friend{me.UserId}`)) then
			return lane
		end
	end
	return mine()
end

-- Each player sees the sky of the level in front of them.
local function sky()
	local level = Levels.list[Lane.get("Level") or 1]
	local theme = Themes[level.theme]
	Lighting.ClockTime = theme.time
	Lighting.Brightness = 2.4
	Lighting.Ambient = theme.ambient
	Lighting.OutdoorAmbient = theme.ambient
	Lighting.EnvironmentDiffuseScale = 0.5
	Lighting.EnvironmentSpecularScale = 0.4
	Lighting.GlobalShadows = true
	local function effect(class: string): any
		local old = Lighting:FindFirstChildOfClass(class)
		if old then
			return old
		end
		local new = Instance.new(class :: any)
		new.Parent = Lighting
		return new
	end
	local air = effect("Atmosphere")
	air.Density, air.Color, air.Decay, air.Haze, air.Glare, air.Offset = theme.density, theme.haze, theme.haze, 1.4, 0.2, 0.1
	local bloom = effect("BloomEffect")
	bloom.Intensity, bloom.Size, bloom.Threshold = 0.5, 24, 1.6
	local grade = effect("ColorCorrectionEffect")
	grade.Saturation, grade.Contrast = 0.16, 0.06
	effect("SunRaysEffect").Intensity = 0.06
end

function Lane.start()
	local holder = workspace:WaitForChild("Lanes")
	for index = 1, Config.LANES do
		folders[index] = holder:WaitForChild(`Lane{index}`)
		folders[index].AttributeChanged:Connect(function(name)
			if folders[index] == current then
				changed:Fire()
				if name == "Level" then
					sky()
				end
			end
		end)
	end
	sky()
	task.spawn(function()
		while true do
			local now = focus()
			if now ~= current then
				current = now
				sky()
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
