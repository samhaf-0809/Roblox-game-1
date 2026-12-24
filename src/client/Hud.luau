--!strict
-- What you see while playing: cash, menu buttons, the load, the drive.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Levels = require(Shared:WaitForChild("Levels"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Menus = require(script.Parent:WaitForChild("Menus"))

local C = Kit.color
local Hud = {}

local cash: TextLabel
local cashBox: Frame
local dailyDot: Frame
local goal: TextLabel
local goalFill: Frame
local packing: Frame
local driving: Frame
local levelName: TextLabel
local load: TextLabel
local target: TextLabel
local vanIcon: TextLabel
local fill: Frame
local bonus: TextLabel
local driveLoad: TextLabel
local speed: TextLabel
local tools: Frame
local rotate: TextButton
local toast: TextLabel
local shownCash = 0
local toastId = 0

function Hud.setProfile(profile: Menus.Profile)
	if profile.cash > shownCash then
		Kit.pop(cashBox, 1.2)
	end
	shownCash = profile.cash
	cash.Text = `$ {Kit.number(profile.cash)}`
	dailyDot.Visible = profile.canClaim
	local nextLevel = Levels[profile.level + 1]
	local part = if nextLevel then math.clamp(profile.cash / nextLevel.price, 0, 1) else 1
	goal.Text = if not nextLevel then "Every level open!" elseif part == 1 then `{nextLevel.name} ready!` else `{nextLevel.name} ${Kit.number(nextLevel.price)}`
	TweenService:Create(goalFill, TweenInfo.new(0.5), { Size = UDim2.fromScale(part, 1) }):Play()
end

function Hud.notice(text: string)
	toastId += 1
	local mine = toastId
	toast.Text = text
	toast.Visible = true
	Kit.pop(toast, 0.6)
	task.delay(3, function()
		if toastId == mine then
			toast.Visible = false
		end
	end)
end

function Hud.setSpeed(value: number)
	speed.Text = tostring(math.floor(value + 0.5))
end

local function refresh()
	local phase = workspace:GetAttribute("Phase")
	local index = workspace:GetAttribute("Level") or 1
	local level = Levels[index]
	local count, value = workspace:GetAttribute("LoadCount") or 0, workspace:GetAttribute("LoadValue") or 0
	packing.Visible = phase == "Packing"
	driving.Visible = phase == "Driving"
	tools.Visible = phase ~= "Results"
	rotate.Visible = phase == "Packing"
	levelName.Text = `{level.icon} {level.name}`
	load.Text = if count == 0 then "Drag things into the van, then hop in and drive!" else `In the van: {count} items worth ${Kit.number(value)}`
	target.Text = `★ ${Kit.number(level.stars[1])}   ★★ ${Kit.number(level.stars[2])}   ★★★ ${Kit.number(level.stars[3])}`
	driveLoad.Text = `📦 {count}   ${Kit.number(value)}`
	bonus.Text = string.format("x%.2f", workspace:GetAttribute("Bonus") or 1)
	local progress = workspace:GetAttribute("Progress") or 0
	TweenService:Create(fill, TweenInfo.new(0.15), { Size = UDim2.fromScale(progress, 1) }):Play()
	TweenService:Create(vanIcon, TweenInfo.new(0.15), { Position = UDim2.fromScale(progress, 0.42) }):Play()
end

function Hud.start(gui: ScreenGui, actions: { rotate: () -> (), restart: () -> () })
	local clear = { BackgroundTransparency = 1 }

	-- Right side, clear of the chat, the player list and the touch controls.
	local side = Kit.box(gui, UDim2.fromOffset(182, 312), UDim2.new(1, -16, 0.5, 0), C.ink, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5) })
	Kit.fit(gui, side, 1000, 640)
	cashBox = Kit.box(side, UDim2.fromOffset(182, 50), UDim2.new(), C.ink)
	Kit.round(cashBox, 16)
	Kit.outline(cashBox, 3, C.yellow)
	cash = Kit.text(cashBox, "$ 0", 27, UDim2.new(1, -16, 1, 0), UDim2.fromOffset(8, 0), C.yellow)
	-- What to save for next, always in view.
	local bar = Kit.box(side, UDim2.fromOffset(182, 30), UDim2.fromOffset(0, 62), C.white, { ClipsDescendants = true })
	Kit.round(bar, 10)
	Kit.outline(bar, 3)
	goalFill = Kit.box(bar, UDim2.fromScale(0, 1), UDim2.new(), C.yellow)
	Kit.round(goalFill, 10)
	goal = Kit.text(bar, "", 14, UDim2.fromScale(1, 1), UDim2.new(), C.ink, { ZIndex = 3 })
	for index, menu in { { "🗺️ Levels", "Levels", C.green }, { "🔧 Garage", "Garage", C.blue }, { "🎁 Daily", "Daily", C.purple } } do
		local button = Kit.button(side, menu[1] :: string, 23, UDim2.fromOffset(182, 60), UDim2.fromOffset(0, 106 + (index - 1) * 72), menu[3] :: Color3, function()
			Menus.open(menu[2] :: string)
		end)
		if menu[2] == "Daily" then
			dailyDot = Kit.box(button, UDim2.fromOffset(24, 24), UDim2.new(1, -14, 0, -10), C.red, { ZIndex = 3 })
			Kit.round(dailyDot, 12)
			Kit.outline(dailyDot, 3)
			Kit.text(dailyDot, "!", 18, UDim2.fromScale(1, 1), UDim2.new(), C.white, { ZIndex = 4 })
		end
	end

	-- Top: the level while packing, the journey while driving.
	local top = Kit.box(gui, UDim2.fromOffset(460, 110), UDim2.new(0.5, 0, 0, 6), C.ink, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0) })
	Kit.fit(gui, top, 1330, 640)
	packing = Kit.box(top, UDim2.new(1, 0, 0, 104), UDim2.new(), C.cream)
	Kit.round(packing, 20)
	Kit.outline(packing, 4)
	levelName = Kit.text(packing, "", 27, UDim2.new(1, -20, 0, 36), UDim2.fromOffset(10, 6))
	load = Kit.text(packing, "", 19, UDim2.new(1, -20, 0, 26), UDim2.fromOffset(10, 41), Color3.fromRGB(104, 84, 116))
	target = Kit.text(packing, "", 19, UDim2.new(1, -20, 0, 26), UDim2.fromOffset(10, 70), Color3.fromRGB(214, 124, 10))

	driving = Kit.box(top, UDim2.new(1, 0, 0, 104), UDim2.new(), C.ink, clear)
	local track = Kit.box(driving, UDim2.new(1, -60, 0, 20), UDim2.fromOffset(30, 18), C.white)
	Kit.round(track, 10)
	Kit.outline(track, 4)
	fill = Kit.box(track, UDim2.fromScale(0, 1), UDim2.new(), C.green)
	Kit.round(fill, 10)
	vanIcon = Kit.text(track, "🚚", 38, UDim2.fromOffset(46, 46), UDim2.fromScale(0, 0.42), nil, { AnchorPoint = Vector2.new(0.5, 0.5), Rotation = 0, ZIndex = 3 })
	Kit.text(track, "🏁", 32, UDim2.fromOffset(40, 40), UDim2.new(1, 8, 0.42, 0), nil, { AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 2 })
	for index, x in { 0.27, 0.73 } do
		local chip = Kit.box(driving, UDim2.fromOffset(204, 44), UDim2.new(x, 0, 0, 56), C.ink, { AnchorPoint = Vector2.new(0.5, 0) })
		Kit.round(chip, 14)
		local text = Kit.text(chip, "", 23, UDim2.new(1, -12, 1, 0), UDim2.fromOffset(6, 0), C.white)
		if index == 1 then
			driveLoad = text
		else
			text.Size = UDim2.new(0.42, 0, 1, 0)
			text.Position = UDim2.fromScale(0.56, 0)
			text.TextColor3 = C.yellow
			bonus = text
			Kit.text(chip, "Speed bonus", 17, UDim2.fromScale(0.56, 1), UDim2.fromOffset(6, 0), C.white)
		end
	end

	-- Bottom: tools, and a speedometer.
	tools = Kit.box(gui, UDim2.fromOffset(330, 60), UDim2.new(0.5, 0, 1, -12), C.ink, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1) })
	Kit.make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 14) }, tools)
	Kit.fit(gui, tools, 1000, 600)
	rotate = Kit.button(tools, "Rotate (R)", 21, UDim2.fromOffset(150, 54), UDim2.new(), C.orange, actions.rotate)
	Kit.button(tools, "Start over", 21, UDim2.fromOffset(150, 54), UDim2.new(), C.red, actions.restart)

	local dial = Kit.box(gui, UDim2.fromOffset(110, 110), UDim2.new(1, -18, 1, -190), C.ink, { AnchorPoint = Vector2.new(1, 1) })
	Kit.fit(gui, dial, 1000, 600)
	Kit.round(dial, 55)
	Kit.outline(dial, 5, C.orange)
	speed = Kit.text(dial, "0", 42, UDim2.new(1, 0, 0, 50), UDim2.fromOffset(0, 24), C.white)
	Kit.text(dial, "SPEED", 15, UDim2.new(1, 0, 0, 20), UDim2.fromOffset(0, 70), C.yellow)

	toast = Kit.text(gui, "", 21, UDim2.fromOffset(0, 46), UDim2.new(0.5, 0, 1, -140), C.white, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		AutomaticSize = Enum.AutomaticSize.X,
		TextWrapped = false,
		BackgroundTransparency = 0,
		BackgroundColor3 = C.ink,
		Visible = false,
		ZIndex = 10,
	})
	Kit.round(toast, 16)
	Kit.make("UIPadding", { PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 20) }, toast)

	local function showDial()
		side.Visible = workspace:GetAttribute("Phase") ~= "Driving"
		dial.Visible = workspace:GetAttribute("Phase") == "Driving"
	end
	workspace.AttributeChanged:Connect(function()
		refresh()
		showDial()
	end)
	refresh()
	showDial()
end

return Hud
