--!strict
-- A banner over Roblox's own Esc menu, so whoever is about to leave knows their
-- showroom goes on earning. It sits above the menu, which covers the middle.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Rules = require(Shared:WaitForChild("ShowroomRules"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local Offline = {}

-- What to say, and the smaller line under it.
local function words(show: Rules.Showroom?): (string, string)
	if not show or #show.items == 0 then
		return "EARN MONEY WHILE YOU'RE OFFLINE!", "Deliver a rare find and press KEEP to start"
	end
	local rate = Rules.rate(show.items)
	local most = rate * Config.SHOW_HOURS * 60
	local waiting = Rules.waiting(show.held, rate, show.since, workspace:GetServerTimeNow())
	if waiting >= most then
		return "COLLECT BEFORE YOU GO!", "Your showroom is full, so it can't earn while you're offline"
	end
	local later = math.min(most, waiting + rate * Config.SHOW_AWAY * Config.SHOW_HOURS * 60)
	return "YOU EARN MONEY WHILE OFFLINE!", `Come back in {Config.SHOW_HOURS} hours to ${Kit.number(later)}`
end

function Offline.start(showroom: () -> Rules.Showroom?)
	local gui = Instance.new("ScreenGui")
	gui.Name = "Offline"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 20
	gui.Enabled = false
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	-- Solid, because the bar for the next level is behind it.
	local card = Kit.card(gui, 700, 124, UDim2.new(0.5, 0, 0, 8), Kit.color.green)
	card.AnchorPoint = Vector2.new(0.5, 0)
	Kit.fit(gui, card, 1150, 760)
	local title = Kit.text(card, "", 46, UDim2.new(1, -24, 0, 58), UDim2.fromOffset(12, 8), Color3.fromRGB(255, 236, 60))
	local detail = Kit.text(card, "", 29, UDim2.new(1, -24, 0, 40), UDim2.fromOffset(12, 70))

	GuiService.MenuOpened:Connect(function()
		title.Text, detail.Text = words(showroom())
		gui.Enabled = true
	end)
	GuiService.MenuClosed:Connect(function()
		gui.Enabled = false
	end)
end

return Offline
