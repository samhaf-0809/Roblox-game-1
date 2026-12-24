--!strict
-- The HUD and the rotate key. Everything that matters is decided by the server.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local rotate = remotes:WaitForChild("RotateCargo") :: RemoteEvent
local restart = remotes:WaitForChild("RestartRun") :: RemoteEvent

local gui = Instance.new("ScreenGui")
gui.Name = "HUD"
gui.ResetOnSpawn = false

local function style(object: TextLabel | TextButton, size: UDim2, position: UDim2, textSize: number)
	object.AnchorPoint = Vector2.new(0.5, 0)
	object.Size = size
	object.Position = position
	object.BackgroundColor3 = Color3.fromRGB(28, 30, 38)
	object.BackgroundTransparency = 0.2
	object.Font = Enum.Font.FredokaOne
	object.TextColor3 = Color3.new(1, 1, 1)
	object.TextSize = textSize
	object.TextWrapped = true
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = object
	object.Parent = gui
end

local status = Instance.new("TextLabel")
style(status, UDim2.new(0.9, 0, 0, 60), UDim2.new(0.5, 0, 0, 8), 17)
local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(430, 60)
limit.Parent = status

local result = Instance.new("TextLabel")
style(result, UDim2.new(0.9, 0, 0, 120), UDim2.fromScale(0.5, 0.35), 28)
local resultLimit = Instance.new("UISizeConstraint")
resultLimit.MaxSize = Vector2.new(560, 120)
resultLimit.Parent = result

local rotateButton = Instance.new("TextButton")
style(rotateButton, UDim2.fromOffset(110, 44), UDim2.new(0.5, -62, 1, -110), 18)
rotateButton.Text = "Rotate (R)"

local restartButton = Instance.new("TextButton")
style(restartButton, UDim2.fromOffset(110, 44), UDim2.new(0.5, 62, 1, -110), 18)
restartButton.Text = "Start over"

rotateButton.Activated:Connect(function()
	rotate:FireServer()
end)
restartButton.Activated:Connect(function()
	restart:FireServer()
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.R then
		rotate:FireServer()
	end
end)

local function refresh()
	local phase = workspace:GetAttribute("Phase")
	local load = `{workspace:GetAttribute("LoadCount") or 0} items, ${workspace:GetAttribute("LoadValue") or 0}`
	if phase == "Driving" then
		status.Text = string.format("In the van: %s   Speed bonus x%.1f", load, workspace:GetAttribute("Bonus") or 1)
	else
		status.Text = `Drag stuff into the van, then hop in and drive.\nIn the van: {load}`
	end
	local text = workspace:GetAttribute("Result") or ""
	result.Text = text
	result.Visible = text ~= ""
	rotateButton.Visible = phase == "Packing"
end

workspace.AttributeChanged:Connect(refresh)
refresh()
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
