--!strict
-- What you see while playing: cash, menu buttons, the load, the drive.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Levels = require(Shared:WaitForChild("Levels"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Menus = require(script.Parent:WaitForChild("Menus"))

local C = Kit.color
local Hud = {}

local cash: TextLabel
local cashRow: Frame
local dailyDot: Frame
local goalName: TextLabel
local goalPrice: TextLabel
local goalFill: Frame
local packing: Frame
local driving: Frame
local levelName: TextLabel
local load: TextLabel
local chips: { { frame: Frame, value: TextLabel } } = {}
local vanIcon: GuiObject
local fill: Frame
local bonus: TextLabel
local driveLoad: TextLabel
local speed: TextLabel
local tools: Frame
local rotate: TextButton
local toast: TextLabel
local shownCash: number? = nil
local toastId = 0

local MONEY = Color3.fromRGB(150, 255, 70)

-- "+$250" drifting up from the cash counter.
local function floatGain(amount: number)
	local label = Kit.text(cashRow, `+${Kit.number(amount)}`, 28, UDim2.fromOffset(190, 34), UDim2.fromOffset(54, -10), C.yellow, { TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5 })
	local info = TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(label, info, { Position = UDim2.fromOffset(54, -64), TextTransparency = 1 }):Play()
	TweenService:Create(label:FindFirstChildOfClass("UIStroke") :: UIStroke, info, { Transparency = 1 }):Play()
	task.delay(1.5, function()
		label:Destroy()
	end)
end

function Hud.setProfile(profile: Menus.Profile)
	if shownCash and profile.cash > shownCash then
		Kit.pop(cash, 1.3)
		floatGain(profile.cash - shownCash)
	end
	shownCash = profile.cash
	cash.Text = `${Kit.number(profile.cash)}`
	dailyDot.Visible = profile.canClaim
	local nextLevel = Levels[profile.level + 1]
	local part = if nextLevel then math.clamp(profile.cash / nextLevel.price, 0, 1) else 1
	goalName.Text = if nextLevel then `Next: {nextLevel.name}` else "Every level open!"
	goalPrice.Text = if not nextLevel then "MAX" elseif part == 1 then "READY!" else `${Kit.number(profile.cash)} / ${Kit.number(nextLevel.price)}`
	goalFill.BackgroundColor3 = if part == 1 then C.green else C.blue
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
	levelName.Text = level.name
	load.Text = if count == 0 then "Drag things into the van, then hop in and drive!" else `In the van: {count} items worth ${Kit.number(value)}`
	-- A chip lights up once the load is worth enough for that many stars.
	for index, chip in chips do
		chip.value.Text = `${Kit.number(level.stars[index])}`
		chip.frame.BackgroundColor3 = if value >= level.stars[index] then C.green else C.grey
	end
	driveLoad.Text = `{count} items  ${Kit.number(value)}`
	bonus.Text = string.format("x%.2f", workspace:GetAttribute("Bonus") or 1)
	local progress = workspace:GetAttribute("Progress") or 0
	TweenService:Create(fill, TweenInfo.new(0.15), { Size = UDim2.fromScale(progress, 1) }):Play()
	TweenService:Create(vanIcon, TweenInfo.new(0.15), { Position = UDim2.fromScale(progress, 0.42) }):Play()
end

function Hud.start(gui: ScreenGui, actions: { rotate: () -> (), restart: () -> () })
	local clear = { BackgroundTransparency = 1 }

	-- Left side: picture buttons with the cash under them. On touch screens the
	-- thumbstick lives bottom left, so there the cash goes on top instead.
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	local side = Kit.box(gui, UDim2.fromOffset(190, 250), UDim2.new(0, 14, if touch then 0.46 else 0.54, 0), C.ink, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5) })
	Kit.fit(gui, side, 960, 600)
	local first = if touch then 60 else 0
	for index, menu in { { "Levels", "map", C.green }, { "Garage", "wrench", C.orange }, { "Daily", "gift", C.blue } } do
		local name = menu[1] :: string
		local tile = Kit.tile(side, name, menu[2] :: string, 90, menu[3] :: Color3, function()
			Menus.open(name)
		end, { Position = UDim2.fromOffset((index - 1) % 2 * 100, first + (index - 1) // 2 * 100) })
		if name == "Daily" then
			dailyDot = Kit.box(tile, UDim2.fromOffset(30, 30), UDim2.new(1, -18, 0, -12), C.red, { ZIndex = 5 })
			Kit.round(dailyDot, 15)
			Kit.outline(dailyDot, 3)
			Kit.text(dailyDot, "!", 24, UDim2.fromScale(1, 1), UDim2.new())
			Kit.pulse(dailyDot, true)
		end
	end
	cashRow = Kit.box(side, UDim2.fromOffset(250, 48), UDim2.fromOffset(0, if touch then 0 else 204), C.ink, clear)
	Kit.icon(cashRow, "cash", 52, UDim2.fromOffset(24, 24))
	cash = Kit.text(cashRow, "$0", 38, UDim2.fromOffset(196, 48), UDim2.fromOffset(56, 0), MONEY, { TextXAlignment = Enum.TextXAlignment.Left })

	-- Top: what to save for next, then the level while packing or the journey while driving.
	local top = Kit.box(gui, UDim2.fromOffset(480, 180), UDim2.new(0.5, 0, 0, 8), C.ink, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0) })
	Kit.fit(gui, top, 1200, 640)
	packing = Kit.box(top, UDim2.fromScale(1, 1), UDim2.new(), C.ink, clear)
	local bar, barFill = Kit.meter(packing, UDim2.new(1, 0, 0, 38), UDim2.new(), C.blue)
	goalFill = barFill
	goalName = Kit.text(bar, "", 21, UDim2.new(0.55, -12, 1, 0), UDim2.fromOffset(12, 0), C.white, { TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3 })
	goalPrice = Kit.text(bar, "", 21, UDim2.new(0.45, -12, 1, 0), UDim2.fromScale(0.55, 0), C.white, { TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 3 })
	levelName = Kit.text(packing, "", 32, UDim2.new(1, 0, 0, 36), UDim2.fromOffset(0, 46), C.yellow)
	load = Kit.text(packing, "", 19, UDim2.new(1, 0, 0, 24), UDim2.fromOffset(0, 82))
	for index = 1, 3 do
		local chip = Kit.box(packing, UDim2.fromOffset(150, 36), UDim2.fromOffset((index - 1) * 165, 114), C.grey)
		Kit.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(C.white, Color3.fromRGB(178, 170, 196)) }, chip)
		Kit.round(chip, 7)
		Kit.outline(chip, 4)
		Kit.text(chip, string.rep("★", index), 19, UDim2.new(0.46, 0, 1, 0), UDim2.fromOffset(4, 0), C.yellow)
		chips[index] = { frame = chip, value = Kit.text(chip, "", 19, UDim2.new(0.54, -10, 1, 0), UDim2.new(0.46, 4, 0, 0)) }
	end

	driving = Kit.box(top, UDim2.fromScale(1, 1), UDim2.new(), C.ink, clear)
	local track
	track, fill = Kit.meter(driving, UDim2.new(1, -60, 0, 26), UDim2.fromOffset(30, 20), C.green)
	vanIcon = Kit.icon(track, "van", 58, UDim2.fromScale(0, 0.42), "🚚", { ZIndex = 3 })
	Kit.icon(track, "flag", 52, UDim2.new(1, 12, 0.2, 0), "🏁", { ZIndex = 2 })
	Kit.icon(driving, "box", 44, UDim2.fromOffset(58, 88), "📦")
	driveLoad = Kit.text(driving, "", 26, UDim2.fromOffset(186, 40), UDim2.fromOffset(86, 68), MONEY, { TextXAlignment = Enum.TextXAlignment.Left })
	Kit.icon(driving, "bolt", 44, UDim2.fromOffset(312, 88), "⚡")
	bonus = Kit.text(driving, "", 26, UDim2.fromOffset(150, 40), UDim2.fromOffset(338, 68), C.yellow, { TextXAlignment = Enum.TextXAlignment.Left })

	-- Bottom: tools, and a speedometer.
	tools = Kit.box(gui, UDim2.fromOffset(350, 60), UDim2.new(0.5, 0, 1, -12), C.ink, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1) })
	Kit.make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 14) }, tools)
	Kit.fit(gui, tools, 1000, 600)
	rotate = Kit.button(tools, "Rotate (R)", 23, UDim2.fromOffset(164, 54), UDim2.new(), C.purple, actions.rotate)
	Kit.button(tools, "Start over", 23, UDim2.fromOffset(164, 54), UDim2.new(), C.red, actions.restart)

	local dial = Kit.box(gui, UDim2.fromOffset(150, 96), UDim2.new(1, -18, 1, -190), C.ink, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1) })
	Kit.fit(gui, dial, 1000, 600)
	speed = Kit.text(dial, "0", 66, UDim2.new(1, 0, 0, 66), UDim2.new(), C.white)
	Kit.text(dial, "SPEED", 22, UDim2.new(1, 0, 0, 26), UDim2.fromOffset(0, 64), C.yellow)

	toast = Kit.text(gui, "", 22, UDim2.fromOffset(0, 46), UDim2.new(0.5, 0, 1, -140), C.white, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		AutomaticSize = Enum.AutomaticSize.X,
		TextWrapped = false,
		TextScaled = false,
		BackgroundTransparency = 0.18,
		BackgroundColor3 = C.panel,
		Visible = false,
		ZIndex = 10,
	})
	Kit.round(toast, 8)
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
