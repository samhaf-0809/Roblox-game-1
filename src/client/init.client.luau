--!strict
-- The only client entry point. It draws what the server says and asks for
-- things; it never decides anything that matters.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Effects = require(script:WaitForChild("Effects"))
local Hud = require(script:WaitForChild("Hud"))
local Menus = require(script:WaitForChild("Menus"))
local Results = require(script:WaitForChild("Results"))

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local function remote(name: string): RemoteEvent
	return remotes:WaitForChild(name) :: RemoteEvent
end

local gui = Instance.new("ScreenGui")
gui.Name = "HUD"
gui.ResetOnSpawn = false
gui.DisplayOrder = 5 -- open menus cover the touch jump button
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local rotateCargo, restartRun, pickLevel = remote("RotateCargo"), remote("RestartRun"), remote("PickLevel")
local buyUpgrade, buyLevelRemote = remote("BuyUpgrade"), remote("BuyLevel")
local buyVehicle, useVehicle = remote("BuyVehicle"), remote("UseVehicle")
local claimDaily, ready = remote("ClaimDaily"), remote("Ready")

local function pick(level: number)
	if workspace:GetAttribute("Phase") == "Driving" then
		Hud.notice("Finish this drive first, or start over")
		return
	end
	Menus.close()
	Results.hide()
	pickLevel:FireServer(level)
end
local function buyLevel(level: number)
	Menus.close()
	buyLevelRemote:FireServer(level)
end
local function restart()
	Results.hide()
	restartRun:FireServer()
end
local function rotate()
	rotateCargo:FireServer()
end

Hud.start(gui, { rotate = rotate, restart = restart })
Results.start(gui, {
	again = restart,
	buyLevel = buyLevel,
	buy = function(id: string)
		buyUpgrade:FireServer(id)
	end,
	open = Menus.open,
})
Menus.start(gui, {
	pick = pick,
	buyLevel = buyLevel,
	buy = function(id: string)
		buyUpgrade:FireServer(id)
	end,
	buyVehicle = function(id: string)
		Menus.close()
		buyVehicle:FireServer(id)
	end,
	useVehicle = function(id: string)
		Menus.close()
		useVehicle:FireServer(id)
	end,
	claim = function()
		claimDaily:FireServer()
	end,
})
Effects.start(Hud.setSpeed)

local greeted = false
local latest: Menus.Profile? = nil
remote("Profile").OnClientEvent:Connect(function(profile: Menus.Profile)
	latest = profile
	Hud.setProfile(profile)
	Menus.refresh(profile)
	if not greeted then
		greeted = true
		if profile.canClaim then
			Menus.open("Daily")
		end
		if not profile.saving then
			Hud.notice("Test copy: progress isn't being saved")
		end
	end
end)
remote("Result").OnClientEvent:Connect(function(result: Results.Result)
	Menus.close()
	Results.show(result, latest)
end)
remote("Effect").OnClientEvent:Connect(Effects.play)
remote("Notice").OnClientEvent:Connect(Hud.notice)
workspace:GetAttributeChangedSignal("Phase"):Connect(function()
	if workspace:GetAttribute("Phase") ~= "Results" then
		Results.hide()
	end
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.R then
		rotate()
	end
end)

ready:FireServer()
