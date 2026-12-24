--!strict
-- The end of run screen: what survived, the pay counting up, and the stars.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Levels = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Levels"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Menus = require(script.Parent:WaitForChild("Menus"))

export type Result = {
	level: number,
	crashed: boolean,
	items: { { name: string, value: number, golden: boolean, fate: string } },
	value: number,
	bonus: number,
	pay: number,
	stars: number,
}

local C = Kit.color
local Results = {}

local panel: Frame
local content: Frame
local actions: { again: () -> (), buyLevel: (number) -> (), garage: () -> () }
local shown = 0

-- Coloured paper raining over the panel for a couple of seconds.
local function confetti()
	local colors = { C.red, C.yellow, C.green, C.blue, C.purple, C.pink }
	for i = 1, 44 do
		local x = math.random()
		local bit = Kit.box(panel, UDim2.fromOffset(12, 20), UDim2.new(x, 0, 0, -60), colors[i % #colors + 1], { Rotation = math.random(0, 360), ZIndex = 9 })
		local info = TweenInfo.new(1.4 + math.random() * 1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
		TweenService:Create(bit, info, { Position = UDim2.new(x + (math.random() - 0.5) * 0.3, 0, 1, 90), Rotation = math.random(-720, 720), BackgroundTransparency = 0.3 }):Play()
		task.delay(info.Time, function()
			bit:Destroy()
		end)
	end
end

function Results.hide()
	shown += 1
	panel.Visible = false
end

function Results.show(result: Result, profile: Menus.Profile?)
	shown += 1
	local mine = shown
	content:ClearAllChildren()
	local title = panel:FindFirstChild("Title", true) :: TextLabel
	title.Text = if result.crashed then "VAN LOST!" elseif result.stars == 3 then "PERFECT RUN!" elseif result.stars > 0 then "DELIVERED!" else "NOT ENOUGH..."

	-- Left: what happened to each item.
	local list = Kit.make("ScrollingFrame", {
		Size = UDim2.fromOffset(340, 348), Position = UDim2.fromOffset(0, 0), BackgroundColor3 = C.ink, BackgroundTransparency = 0.45, BorderSizePixel = 0,
		AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollBarThickness = 6, ScrollBarImageColor3 = C.white,
	}, content)
	Kit.round(list, 8)
	Kit.make("UIStroke", { Color = C.ink, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, list)
	Kit.make("UIListLayout", { Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center }, list)
	Kit.make("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10) }, list)
	if #result.items == 0 then
		Kit.text(list, "You drove off with an empty van!", 20, UDim2.new(1, -24, 0, 70), UDim2.new())
	end
	for _, item in result.items do
		local safe = item.fate == "safe"
		local row = Kit.box(list, UDim2.new(1, -26, 0, 34), UDim2.new(), if safe then Color3.fromRGB(64, 176, 40) else Color3.fromRGB(206, 40, 72))
		Kit.round(row, 6)
		Kit.outline(row, 3)
		Kit.text(row, `{if safe then "✓" elseif item.fate == "broken" then "💥" else "×"}  {if item.golden then "⭐ " else ""}{item.name}`, 18, UDim2.new(1, -100, 1, -6), UDim2.fromOffset(10, 3), if item.golden then C.yellow else C.white, { TextXAlignment = Enum.TextXAlignment.Left })
		Kit.text(row, if safe then `${Kit.number(item.value)}` else item.fate, 18, UDim2.new(0, 76, 1, -6), UDim2.new(1, -86, 0, 3), C.white, { TextXAlignment = Enum.TextXAlignment.Right })
	end

	-- Right: stars, pay and what to do next.
	local row = Kit.stars(content, 0, 84, UDim2.fromOffset(566, -4))
	local pay = Kit.text(content, "$0", 62, UDim2.fromOffset(400, 66), UDim2.fromOffset(362, 88), Color3.fromRGB(150, 255, 70))
	Kit.text(content, string.format("$%s cargo  x  %.2f speed bonus", Kit.number(result.value), result.bonus), 19, UDim2.fromOffset(400, 26), UDim2.fromOffset(362, 156))
	local targets = Levels[result.level].stars
	local goal = if result.stars < 3 then `Next star at ${Kit.number(targets[result.stars + 1])}` else "All three stars!"
	-- The next level is the thing to save for, so it takes over the line.
	local nextIndex = if profile then profile.level + 1 else 0
	local nextLevel = Levels[nextIndex]
	local affordable = profile ~= nil and nextLevel ~= nil and profile.cash >= nextLevel.price
	if profile and nextLevel then
		goal = if affordable then `You can afford {nextLevel.name}!` else `${Kit.number(nextLevel.price - profile.cash)} to go for {nextLevel.name}`
	end
	Kit.text(content, goal, 23, UDim2.fromOffset(400, 30), UDim2.fromOffset(362, 186), C.yellow)
	Kit.button(content, "GO AGAIN", 28, UDim2.fromOffset(192, 58), UDim2.fromOffset(364, 226), C.green, actions.again)
	Kit.button(content, "GARAGE", 28, UDim2.fromOffset(192, 58), UDim2.fromOffset(570, 226), C.purple, actions.garage)
	if affordable then
		local open = Kit.button(content, `OPEN {string.upper(nextLevel.name)}  ${Kit.number(nextLevel.price)}`, 24, UDim2.fromOffset(398, 52), UDim2.fromOffset(364, 298), C.orange, function()
			actions.buyLevel(nextIndex)
		end)
		Kit.pulse(open, true)
	end

	panel.Visible = true
	Kit.rise(panel)

	task.spawn(function()
		task.wait(0.35)
		local counter = Instance.new("NumberValue")
		counter.Changed:Connect(function(value)
			pay.Text = `${Kit.number(value)}`
		end)
		TweenService:Create(counter, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Value = result.pay }):Play()
		if result.pay > 0 then
			Kit.play("cash")
		end
		for index = 1, result.stars do
			task.wait(0.4)
			if shown ~= mine then
				return
			end
			local star = row:FindFirstChild(`Star{index}`) :: TextLabel
			star.TextColor3 = C.yellow
			Kit.pop(star, 2)
			Kit.play("click", 0.9 + index * 0.25)
		end
		if result.stars == 3 or affordable then
			confetti()
			Kit.play("win")
		end
	end)
end

function Results.start(gui: ScreenGui, callbacks: { again: () -> (), buyLevel: (number) -> (), garage: () -> () })
	actions = callbacks
	local holder = Kit.box(gui, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), C.ink, { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 4 })
	Kit.fit(gui, holder, 900, 590)
	panel, content = Kit.panel(holder, "DELIVERED!", "trophy", C.red, 800, 448)
end

return Results
