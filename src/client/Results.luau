--!strict
-- The end of run screen: what survived, the pay counting up, and the stars.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local EventKinds = require(Shared:WaitForChild("EventKinds"))
local Levels = require(Shared:WaitForChild("Levels"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))
local Vehicles = require(Shared:WaitForChild("Vehicles"))
local Jobs = require(script.Parent:WaitForChild("Jobs"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Menus = require(script.Parent:WaitForChild("Menus"))

export type Result = {
	level: number,
	crashed: boolean,
	items: { { name: string, value: number, rare: string?, big: boolean?, new: boolean?, fate: string, cost: number? } },
	value: number,
	times: number, -- what the speed multiplied the cargo by
	seconds: number,
	trip: number, -- earned along the way
	best: number, -- the best run before this one
	pay: number,
	stars: number,
	event: string?, -- the timed event that raised the pay
	power: number?, -- what a power-up did to the pay
	bookPay: number?, -- and what finished book pages did
	bookCount: number, -- new entries in the collection book
	bookCash: number, -- what those paid, on top of everything else
	order: string,
	reward: number, -- 0 if the order wasn't met
	extra: number, -- streak bonus
	passes: number?, -- what 2x Cash and VIP added to all of that
	streak: number,
	helped: string?, -- whose run it was, if you rode along
	most: number?, -- the most you can earn riding along, if this run paid more
}

local C = Kit.color
local Results = {}

local panel: Frame
local content: Frame
type Actions = { again: () -> (), buyLevel: (number) -> (), buy: (string) -> (), open: (string) -> (), keep: (Menus.Offer) -> (), full: () -> boolean }
local actions: Actions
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
	local total = result.pay + result.reward + result.extra -- what records and stars go by
	local passes = result.passes or 0
	local title = panel:FindFirstChild("Title", true) :: TextLabel
	local best = result.helped == nil and result.best > 0 and total > result.best
	local spotless = true
	for _, item in result.items do
		spotless = spotless and item.fate == "safe"
	end
	title.Text = if result.crashed then "LOAD LOST!" elseif best then "NEW BEST!" elseif result.stars == 3 then (if spotless then "PERFECT RUN!" else "THREE STARS!") elseif result.stars > 0 then "DELIVERED!" else "NOT ENOUGH..."

	-- Left: what happened to each item.
	local list = Kit.make("ScrollingFrame", {
		Size = UDim2.fromOffset(340, 348), Position = UDim2.fromOffset(0, 0), BackgroundColor3 = C.ink, BackgroundTransparency = 0.45, BorderSizePixel = 0,
		AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollBarThickness = 6, ScrollBarImageColor3 = C.white,
	}, content)
	Kit.round(list, 8)
	Kit.make("UIStroke", { Color = C.ink, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, list)
	Kit.make("UIListLayout", { Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, list)
	Kit.make("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10) }, list)
	if #result.items == 0 then
		Kit.text(list, "You drove off with nothing!", 20, UDim2.new(1, -24, 0, 70), UDim2.new())
	end
	local me = Players.LocalPlayer
	for index, item in result.items do
		local safe = item.fate == "safe"
		local row = Kit.box(list, UDim2.new(1, -26, 0, 34), UDim2.new(), if safe then Color3.fromRGB(64, 176, 40) else Color3.fromRGB(206, 40, 72))
		-- Finds you can keep go on top, each with its button underneath.
		row.LayoutOrder = if item.cost and not result.helped then index * 2 else 1000 + index
		Kit.round(row, 6)
		Kit.outline(row, 3)
		Kit.text(row, `{if safe then "✓" elseif item.fate == "broken" then "💥" else "×"}  {if item.new and not result.helped then "NEW! " else ""}{if item.big then "🤝 " elseif item.rare then string.upper(item.rare) .. " " else ""}{item.name}`, 18, UDim2.new(1, -100, 1, -6), UDim2.fromOffset(10, 3), if item.rare or item.big then C.yellow else C.white, { TextXAlignment = Enum.TextXAlignment.Left })
		Kit.text(row, if safe then `${Kit.number(item.value)}` else item.fate, 18, UDim2.new(0, 76, 1, -6), UDim2.new(1, -86, 0, 3), C.white, { TextXAlignment = Enum.TextXAlignment.Right })
		-- A rare find can go in the showroom instead of being sold.
		if item.cost and not result.helped then
			local cost = item.cost
			local keep
			keep = Kit.button(list, `KEEP FOR ${Kit.number(cost)}: +${Kit.number(item.value * Config.SHOW_RATE)} A MIN`, 19, UDim2.new(1, -26, 0, 40), UDim2.new(), C.orange, function()
				local offer = { index = index, name = item.name, rare = item.rare, cost = cost }
				if actions.full() then
					Menus.replace(offer)
				else
					actions.keep(offer)
				end
			end, { LayoutOrder = index * 2 + 1 })
			Kit.pulse(keep, true)
			-- The server says when it is really in.
			local changed
			changed = me:GetAttributeChangedSignal("Kept"):Connect(function()
				if string.find(me:GetAttribute("Kept") or "", `[{index}]`, 1, true) then
					changed:Disconnect()
					keep.Interactable = false
					Kit.setButton(keep, "IN YOUR SHOWROOM!", C.grey)
					Kit.pulse(keep, false)
				end
			end)
			keep.Destroying:Connect(function()
				changed:Disconnect()
			end)
		end
	end

	-- Right: stars, pay and what to do next.
	local row = Kit.stars(content, 0, 72, UDim2.fromOffset(566, -8))
	local pay = Kit.text(content, "$0", 62, UDim2.fromOffset(400, 56), UDim2.fromOffset(362, 66), Color3.fromRGB(150, 255, 70))
	local sum = if Kit.phone or passes > 0 then string.format("Road $%s + cargo $%s x%.2f", Kit.number(result.trip), Kit.number(result.value), result.times)
		else string.format("$%s on the way + $%s cargo x%.2f speed (%.1fs)", Kit.number(result.trip), Kit.number(result.value), result.times, result.seconds)
	Kit.text(content, sum .. (if result.power then `, all x{result.power}` else "") .. (if result.bookPay then `, book +{math.round((result.bookPay - 1) * 100)}%` else "") .. (if passes > 0 then `, passes +${Kit.number(passes)}` else ""), 19, UDim2.fromOffset(400, 24), UDim2.fromOffset(362, if result.event then 116 else 122))
	local event = EventKinds.find(result.event)
	if event then
		Kit.text(content, `{event.icon} {event.name}: everything x{event.pay}`, 19, UDim2.fromOffset(400, 24), UDim2.fromOffset(362, 137), event.color:Lerp(C.white, 0.35))
	end
	local met = result.reward > 0
	Kit.text(content, if met then `✓ {result.order}  +${Kit.number(result.reward)}` else `× {result.order}`, 18, UDim2.fromOffset(400, 24), UDim2.fromOffset(362, if event then 158 else 148), if met then Color3.fromRGB(150, 255, 70) else Color3.fromRGB(190, 192, 206))
	local streak = if result.most then `The most you can earn helping at your level` elseif result.helped then `Same pay as {result.helped}. Thanks for helping!` elseif result.extra > 0 then `🔥 Safe streak {result.streak}  +${Kit.number(result.extra)}` elseif result.streak > 0 then `🔥 Safe streak {result.streak}! Next run pays more` else "Lose nothing to start a safe streak"
	if result.bookCount > 0 then
		streak = `📖 {result.bookCount} new in your book  +${Kit.number(result.bookCash)}` .. (if result.extra > 0 then `   🔥 Streak +${Kit.number(result.extra)}` else "")
	end
	Kit.text(content, streak, 18, UDim2.fromOffset(400, 24), UDim2.fromOffset(362, if event then 179 else 173), if result.bookCount > 0 then C.yellow elseif result.streak > 0 then C.orange else Color3.fromRGB(190, 192, 206))
	local targets = Levels.list[result.level].stars
	local goal = if result.stars < 3 then `Next star at ${Kit.number(targets[result.stars + 1])}` else "All three stars!"
	if result.best > 0 and total <= result.best then
		goal = `Your best here: ${Kit.number(result.best)}`
	end
	-- The next level is the thing to save for, so it takes over the line.
	local nextIndex = if profile then profile.level + 1 else 0
	local nextLevel = Levels.list[nextIndex]
	local affordable = profile ~= nil and nextLevel ~= nil and profile.cash >= nextLevel.price
	if profile and nextLevel then
		goal = if affordable then `You can afford {nextLevel.name}!` else `${Kit.number(nextLevel.price - profile.cash)} to go for {nextLevel.name}`
	end
	-- A new vehicle usually comes first.
	local vehicle = if profile then Vehicles.nextFor(profile.fleet, profile.level) else nil
	local canRide = profile ~= nil and vehicle ~= nil and profile.cash >= vehicle.price and not (affordable and nextLevel.price < vehicle.price)
	if profile and vehicle and not affordable and (not nextLevel or vehicle.price < nextLevel.price) then
		goal = if canRide then `You can afford the {vehicle.name}!` else `${Kit.number(vehicle.price - profile.cash)} to go for the {vehicle.name}`
	end
	Kit.text(content, goal, 23, UDim2.fromOffset(400, 30), UDim2.fromOffset(362, 202), C.yellow)
	if result.helped then
		-- It's a friend's run, so there is nothing to restart or spend here.
		affordable, canRide = false, false
		Kit.button(content, "NICE!", 28, UDim2.fromOffset(398, 52), UDim2.fromOffset(364, 240), C.green, Results.hide)
	else
		Kit.button(content, "GO AGAIN", 28, UDim2.fromOffset(192, 52), UDim2.fromOffset(364, 240), C.green, actions.again)
		-- A finished job is worth more than a look round the garage.
		local jobs = profile ~= nil and Jobs.anyReady(profile.jobs)
		local other = Kit.button(content, if jobs then "GET JOB CASH" else "GARAGE", if jobs then 23 else 28, UDim2.fromOffset(192, 52), UDim2.fromOffset(570, 240), if jobs then C.orange else C.purple, function()
			actions.open(if jobs then "Jobs" else "Garage")
		end)
		Kit.pulse(other, jobs)
	end
	if canRide and vehicle then
		Kit.pulse(Kit.button(content, `GET THE {string.upper(vehicle.name)}`, 24, UDim2.fromOffset(398, 48), UDim2.fromOffset(364, 304), C.orange, function()
			actions.open("Vehicles")
		end), true)
	elseif affordable then
		local open = Kit.button(content, `OPEN {string.upper(nextLevel.name)}  ${Kit.number(nextLevel.price)}`, 24, UDim2.fromOffset(398, 48), UDim2.fromOffset(364, 304), C.orange, function()
			actions.buyLevel(nextIndex)
		end)
		Kit.pulse(open, true)
	elseif profile and not result.helped then
		-- Otherwise offer the cheapest upgrade there is money for.
		local cheapest, cost = nil :: Upgrades.Def?, profile.cash
		for _, def in Upgrades.list do
			local price = Upgrades.price(def, profile.upgrades[def.id] or 0)
			if price and price <= cost then
				cheapest, cost = def, price
			end
		end
		if cheapest then
			local def = cheapest
			local upgrade
			upgrade = Kit.button(content, `{string.upper(def.name)} +1  ${Kit.number(cost)}`, 24, UDim2.fromOffset(398, 48), UDim2.fromOffset(364, 304), C.blue, function()
				actions.buy(def.id)
				upgrade.Interactable = false
				Kit.setButton(upgrade, "BOUGHT!", C.grey)
			end)
			Kit.pulse(upgrade, true)
		end
	end

	panel.Visible = true
	Kit.rise(panel)

	task.spawn(function()
		task.wait(0.35)
		local counter = Instance.new("NumberValue")
		counter.Changed:Connect(function(value)
			pay.Text = `${Kit.number(value)}`
		end)
		TweenService:Create(counter, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Value = total + passes + result.bookCash }):Play()
		if total + result.bookCash > 0 then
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
		if result.stars == 3 or affordable or canRide then
			confetti()
			Kit.play("win")
		end
	end)
end

function Results.start(gui: ScreenGui, callbacks: Actions)
	actions = callbacks
	local holder = Kit.box(gui, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), C.ink, { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 4 })
	Kit.fit(gui, holder, if Kit.phone then 850 else 900, if Kit.phone then 492 else 590)
	panel, content = Kit.panel(holder, "DELIVERED!", "trophy", C.red, 800, 448)
end

return Results
