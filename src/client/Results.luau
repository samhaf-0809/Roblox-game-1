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
		Size = UDim2.fromOffset(330, 318), Position = UDim2.fromOffset(0, 4), BackgroundColor3 = C.sand, BorderSizePixel = 0,
		AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollBarThickness = 6, ScrollBarImageColor3 = C.ink,
	}, content)
	Kit.round(list, 16)
	Kit.make("UIListLayout", { Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Center }, list)
	Kit.make("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, list)
	if #result.items == 0 then
		Kit.text(list, "You drove off with an empty van!", 20, UDim2.new(1, -24, 0, 70), UDim2.new())
	end
	for _, item in result.items do
		local safe = item.fate == "safe"
		local row = Kit.box(list, UDim2.new(1, -20, 0, 32), UDim2.new(), if safe then Color3.fromRGB(206, 236, 198) else Color3.fromRGB(246, 206, 200))
		Kit.round(row, 9)
		Kit.text(row, `{if safe then "✓" elseif item.fate == "broken" then "💥" else "×"}  {if item.golden then "⭐ " else ""}{item.name}`, 17, UDim2.new(1, -90, 1, 0), UDim2.fromOffset(12, 0), nil, { TextXAlignment = Enum.TextXAlignment.Left })
		Kit.text(row, if safe then `${Kit.number(item.value)}` else item.fate, 17, UDim2.new(0, 74, 1, 0), UDim2.new(1, -82, 0, 0), if safe then Color3.fromRGB(34, 120, 60) else Color3.fromRGB(180, 60, 56), { TextXAlignment = Enum.TextXAlignment.Right })
	end

	-- Right: stars, pay and what to do next.
	local row = Kit.stars(content, 0, 76, UDim2.fromOffset(550, 2))
	local pay = Kit.text(content, "$0", 54, UDim2.fromOffset(400, 60), UDim2.fromOffset(350, 88), C.green)
	Kit.outline(pay, 3)
	Kit.text(content, string.format("$%s cargo  x  %.2f speed bonus", Kit.number(result.value), result.bonus), 19, UDim2.fromOffset(400, 26), UDim2.fromOffset(350, 150))
	local targets = Levels[result.level].stars
	local goal = if result.stars < 3 then `Next star at ${Kit.number(targets[result.stars + 1])}` else "All three stars!"
	-- The next level is the thing to save for, so it takes over the line.
	local nextIndex = if profile then profile.level + 1 else 0
	local nextLevel = Levels[nextIndex]
	local affordable = profile ~= nil and nextLevel ~= nil and profile.cash >= nextLevel.price
	if profile and nextLevel then
		goal = if affordable then `You can afford {nextLevel.name}!` else `${Kit.number(nextLevel.price - profile.cash)} to go for {nextLevel.name}`
	end
	Kit.text(content, goal, 22, UDim2.fromOffset(400, 30), UDim2.fromOffset(350, 180), Color3.fromRGB(206, 96, 20))
	Kit.button(content, "GO AGAIN", 27, UDim2.fromOffset(190, 62), UDim2.fromOffset(354, 224), C.orange, actions.again)
	Kit.button(content, "GARAGE", 27, UDim2.fromOffset(190, 62), UDim2.fromOffset(556, 224), C.blue, actions.garage)
	if affordable then
		Kit.button(content, `OPEN {string.upper(nextLevel.name)}  ${Kit.number(nextLevel.price)}`, 21, UDim2.fromOffset(392, 46), UDim2.fromOffset(354, 298), C.green, function()
			actions.buyLevel(nextIndex)
		end)
	end

	panel.Visible = true
	Kit.pop(panel, 0.7)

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
			Kit.play("win")
		end
	end)
end

function Results.start(gui: ScreenGui, callbacks: { again: () -> (), buyLevel: (number) -> (), garage: () -> () })
	actions = callbacks
	local holder = Kit.box(gui, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), C.ink, { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 4 })
	Kit.fit(gui, holder, 900, 540)
	panel, content = Kit.panel(holder, "DELIVERED!", C.orange, 800, 420)
end

return Results
