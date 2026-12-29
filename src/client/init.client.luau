--!strict
-- The only client entry point. It draws what the server says and asks for
-- things; it never decides anything that matters.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SocialService = game:GetService("SocialService")
local UserInputService = game:GetService("UserInputService")

local StarterPlayer = game:GetService("StarterPlayer")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Gravity = require(Shared:WaitForChild("Gravity"))
local Layout = require(Shared:WaitForChild("Layout"))
local Backdrop = require(script:WaitForChild("Backdrop"))
local Carry = require(script:WaitForChild("Carry"))
local Effects = require(script:WaitForChild("Effects"))
local Guide = require(script:WaitForChild("Guide"))
local Hud = require(script:WaitForChild("Hud"))
local JobGiver = require(script:WaitForChild("JobGiver"))
local Kit = require(script:WaitForChild("Kit"))
local Lane = require(script:WaitForChild("Lane"))
local Menus = require(script:WaitForChild("Menus"))
local Offline = require(script:WaitForChild("Offline"))
local NewTags = require(script:WaitForChild("NewTags"))
local Results = require(script:WaitForChild("Results"))
local Glow = require(script:WaitForChild("Glow"))
local Rollers = require(script:WaitForChild("Rollers"))
local Showroom = require(script:WaitForChild("Showroom"))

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

local restartRun, pickLevel = remote("RestartRun"), remote("PickLevel")
local buyUpgrade, buyLevelRemote = remote("BuyUpgrade"), remote("BuyLevel")
local buyVehicle, useVehicle = remote("BuyVehicle"), remote("UseVehicle")
local keepFind, sellFind, collectShowroom = remote("KeepFind"), remote("SellFind"), remote("CollectShowroom")
local admin = remote("Admin")
local claimDaily, claimJob, ready = remote("ClaimDaily"), remote("ClaimJob"), remote("Ready")

local function pick(level: number)
	if Lane.own("Phase") == "Driving" then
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

-- Opens Roblox's own list of friends to invite. Some accounts aren't allowed to.
local inviting = false
local function invite()
	if inviting then
		return
	end
	inviting = true
	local worked, allowed = pcall(function()
		return SocialService:CanSendGameInviteAsync(Players.LocalPlayer)
	end)
	if worked and allowed then
		worked = pcall(function()
			SocialService:PromptGameInvite(Players.LocalPlayer)
		end)
	end
	if not worked then
		Hud.notice("Couldn't open invites, try again in a moment")
	elseif not allowed then
		Hud.notice("Your account can't send invites")
	end
	inviting = false
end

local latest: Menus.Profile? = nil

Lane.start()
Carry.start()
Backdrop.start()
Hud.start(gui, { rotate = Carry.rotate, restart = restart, invite = invite })
Results.start(gui, {
	again = restart,
	buyLevel = buyLevel,
	buy = function(id: string)
		buyUpgrade:FireServer(id)
	end,
	open = Menus.open,
	keep = function(offer: Menus.Offer)
		keepFind:FireServer(offer)
	end,
	full = function(): boolean
		return latest ~= nil and #latest.showroom.items >= Config.SHOW_SLOTS
	end,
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
	claimJob = function(key: string)
		claimJob:FireServer(key)
	end,
	sell = function(index: number)
		sellFind:FireServer(index)
	end,
	replace = function(offer: Menus.Offer)
		keepFind:FireServer(offer)
	end,
	collect = function()
		collectShowroom:FireServer()
	end,
	admin = function(request: string)
		admin:FireServer(request)
	end,
})
Effects.start(Hud.setSpeed)
Showroom.start()
Rollers.start()
JobGiver.start(function()
	if Menus.openName ~= "Jobs" then
		Menus.open("Jobs")
	end
end, Hud.notice)
local function fall()
	workspace.Gravity = Gravity.on(Lane.get("Level"), workspace:GetAttribute("Event"))
end
Lane.changed:Connect(fall)
workspace:GetAttributeChangedSignal("Event"):Connect(fall)
workspace:GetPropertyChangedSignal("Gravity"):Connect(fall) -- the server sets its own for an event
fall()
NewTags.start()
Glow.start()
Guide.start(gui)
Offline.start(function()
	return if latest then latest.showroom else nil
end)

local greeted = false
local owed = false -- the daily rewards wait until a new player has been shown how to play
remote("Profile").OnClientEvent:Connect(function(profile: Menus.Profile)
	latest = profile
	Menus.refresh(profile) -- the book first, so the HUD knows if it has anything new
	Hud.setProfile(profile)
	JobGiver.setProfile(profile)
	NewTags.setBook(profile.book)
	Guide.setProfile(profile)
	if not greeted then
		greeted = true
		if Guide.needed(profile) then
			owed = true
		elseif profile.canClaim then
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
remote("Notice").OnClientEvent:Connect(function(text: string)
	Hud.notice(text)
	if string.find(text, "RARE FIND", 1, true) then
		Kit.play("win")
	end
end)
local phase = nil
Lane.changed:Connect(function()
	if Lane.get("Phase") ~= phase then
		phase = Lane.get("Phase")
		if phase ~= "Results" then
			Results.hide()
		end
		if owed and phase == "Packing" and latest and not Guide.needed(latest) then
			owed = false
			if latest.canClaim then
				Menus.open("Daily")
			end
		end
	end
end)
Lane.moved = function(helping)
	if helping then
		Hud.notice(`Helping {helping}: load things up and ride along to get paid`)
	end
end

-- The lane of the vehicle you're in, if it is out on the road or rolling towards
-- it: getting out then would send it off empty.
local function ride(humanoid: Humanoid?): Instance?
	local vehicle = humanoid and humanoid.SeatPart and humanoid.SeatPart.Parent
	local lane = vehicle and vehicle.Parent
	local phase = lane and lane:GetAttribute("Phase")
	local chassis = vehicle and vehicle:FindFirstChild("Chassis") :: BasePart?
	local rolling = phase == "Packing" and chassis ~= nil and chassis.AssemblyLinearVelocity.Magnitude > 2
	return if phase == "Driving" or rolling then lane else nil
end

local toldAt = 0
UserInputService.JumpRequest:Connect(function()
	local character = Players.LocalPlayer.Character
	local lane = ride(character and character:FindFirstChildOfClass("Humanoid"))
	if lane and os.clock() - toldAt > 4 then
		toldAt = os.clock()
		Hud.notice(if lane:GetAttribute("Owner") == Players.LocalPlayer.UserId then "Press Start over if you want to get out" else "You can get out at the end of the drive")
	end
end)

-- Jumping would throw you out mid-drive. Turning the state off holds a driver,
-- but a passenger's seat still lets go unless the press itself is dropped, right
-- after Roblox's own controls have read it.
RunService:BindToRenderStep("StayAboard", Enum.RenderPriority.Input.Value + 1, function()
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and ride(humanoid) then
		humanoid.Jump = false
	end
end)

-- "Get in" is no use once you're in, and the shared road is quicker to walk on.
RunService.Heartbeat:Connect(function(dt)
	Lane.steady(dt)
	local humanoid = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
	ProximityPromptService.Enabled = humanoid == nil or humanoid.SeatPart == nil
	if humanoid then
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, ride(humanoid) == nil)
		local root = humanoid.RootPart
		local speed = if root and Layout.onRoad(root.Position) then Config.ROAD_SPEED else StarterPlayer.CharacterWalkSpeed
		if humanoid.WalkSpeed ~= speed then
			humanoid.WalkSpeed = speed
		end
	end
end)

-- Dragging marks every key as used, so ask about typing instead.
UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.R and not UserInputService:GetFocusedTextBox() then
		Carry.rotate()
	end
end)

ready:FireServer()
