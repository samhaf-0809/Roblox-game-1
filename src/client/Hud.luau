--!strict
-- What you see while playing: cash, menu buttons, the load, the drive.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CollectionBook = require(Shared:WaitForChild("Book"))
local Config = require(Shared:WaitForChild("Config"))
local EventKinds = require(Shared:WaitForChild("EventKinds"))
local Levels = require(Shared:WaitForChild("Levels"))
local Luck = require(Shared:WaitForChild("Luck"))
local ShopItems = require(Shared:WaitForChild("Shop"))
local Vehicles = require(Shared:WaitForChild("Vehicles"))
local Book = require(script.Parent:WaitForChild("Book"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Lane = require(script.Parent:WaitForChild("Lane"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local Phone = require(script.Parent:WaitForChild("Phone"))

local C = Kit.color
local me = Players.LocalPlayer
local Hud = {}

local cash: TextLabel
local cashRow: Frame
local refreshCashTip: (() -> ())? = nil
local dots: { [string]: Frame } = {} -- on the menu buttons with something to see
local goalName: TextLabel
local goalPrice: TextLabel
local goalFill: Frame
local packing: Frame
local driving: Frame
local earned: TextLabel
local load: TextLabel
local starsShown = 0
local vanIcon: GuiObject
local vanShown = ""
local fill: Frame
local times: TextLabel
local helping: TextLabel
local orders: { TextLabel } = {}
local streak: TextLabel
local driveLoad: TextLabel
local power: TextLabel
local speed: TextLabel
local tools: Frame
local rotate: TextButton
local startOver: TextButton
local toast: TextLabel
local shownCash: number? = nil
local profileNow: Menus.Profile? = nil
local luckRow: Frame
local luckTotal: TextLabel
local luckParts: { charm: TextLabel, book: TextLabel, event: TextLabel }
local luckSum: TextLabel
local shownLuck: number? = nil
local toastId = 0

local MONEY = Color3.fromRGB(150, 255, 70)
local TILE, STEP = 78, 86 -- a menu button, and from one to the next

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

-- How much likelier rare finds are right now, and what it is made of.
local function showLuck()
	if not profileNow or not luckTotal then
		return
	end
	local total, parts = Luck.of(profileNow.upgrades, profileNow.book, workspace:GetAttribute("Event"))
	luckTotal.Text = `{Luck.text(total)} luck`
	luckTotal.TextColor3 = if parts.event > 1 then C.yellow else MONEY
	for name, label in luckParts :: any do
		local times = (parts :: any)[name]
		label.Text = Luck.text(times)
		label.TextColor3 = if times > 1 then MONEY else C.grey
	end
	luckSum.Text = `All multiplied together: {Luck.text(total)} chance of golden, giant and rainbow cargo`
	if shownLuck and math.abs(total - shownLuck) > 0.001 then
		Kit.pop(luckRow, 0.6)
	end
	shownLuck = total
end

function Hud.setProfile(profile: Menus.Profile)
	profileNow = profile
	showLuck()
	if refreshCashTip then
		refreshCashTip()
	end
	if shownCash and profile.cash > shownCash then
		Kit.pop(cash, 1.3)
		floatGain(profile.cash - shownCash)
	end
	shownCash = profile.cash
	cash.Text = `${Kit.number(profile.cash)}`
	dots.Daily.Visible = profile.canClaim
	dots.Book.Visible = Book.unseen()
	streak.Text = if profile.safeRuns > 0 then `🔥 Safe streak {profile.safeRuns}: +{math.round(math.min(profile.safeRuns, Config.STREAK_MAX) * Config.STREAK_BONUS * 100)}%` else ""
	-- Whichever is cheaper: the next level or the next vehicle.
	local nextLevel = Levels.list[profile.level + 1]
	local nextVehicle = Vehicles.nextFor(profile.fleet, profile.level)
	local name, price = "", 0
	if nextLevel then
		name, price = nextLevel.name, nextLevel.price
	end
	if nextVehicle and (price == 0 or nextVehicle.price < price) then
		name, price = nextVehicle.name, nextVehicle.price
	end
	local part = if price > 0 then math.clamp(profile.cash / price, 0, 1) else 1
	goalName.Text = if price > 0 then `Next: {name}` else "You own everything!"
	goalPrice.Text = if price == 0 then "MAX" elseif part == 1 then "READY!" else `${Kit.number(price)}`
	goalFill.BackgroundColor3 = if part == 1 then C.green else C.blue
	TweenService:Create(goalFill, TweenInfo.new(0.5), { Size = UDim2.fromScale(part, 1) }):Play()
end

function Hud.notice(text: string)
	toastId += 1
	local mine = toastId
	toast.Text = text
	toast.Visible = true
	toast.Parent:SetAttribute("Notice", true)
	Kit.pop(toast, 0.6)
	task.delay(3, function()
		if toastId == mine then
			toast.Visible = false
			toast.Parent:SetAttribute("Notice", nil)
		end
	end)
end

function Hud.setSpeed(value: number)
	speed.Text = tostring(math.floor(value + 0.5))
end

local function refresh()
	local phase = Lane.get("Phase")
	local index = Lane.get("Level") or 1
	local level = Levels.list[index]
	local count, value = Lane.get("LoadCount") or 0, Lane.get("LoadValue") or 0
	local ride = Vehicles.find(Lane.get("Vehicle"))
	if ride and ride.id ~= vanShown then
		vanShown = ride.id
		local track = vanIcon.Parent
		vanIcon:Destroy()
		vanIcon = Kit.icon(track, Icons.vehicle(ride), if Kit.phone then 44 else 70, UDim2.fromScale(0, 0.42), ride.icon, { ZIndex = 3 })
	end
	packing.Visible = phase == "Packing"
	driving.Visible = phase == "Driving"
	tools.Visible = phase == "Packing" or phase == "Driving"
	startOver.Visible = Lane.isMine()
	power.Text = Lane.get("Power") or ""
	helping.Text = if me:GetAttribute("Testing") then "TEST MODE: your real save is frozen" elseif phase and not Lane.isMine() then `Helping {Lane.get("OwnerName")}` else ""
	rotate.Visible = phase == "Packing"
	earned.Text = `+${Kit.number(Lane.get("Banked") or 0)}`
	-- What is aboard, and what the next star takes.
	local won = 0
	for star = 1, 3 do
		if value >= level.stars[star] then
			won = star
		end
	end
	local target = level.stars[won + 1]
	local goal = if target then `<font color="#ffd93b">{string.rep("★", won + 1)}</font> at ${if target >= 1e6 then `{target / 1e6}M` else Kit.number(target)}` else `<font color="#ffd93b">★★★</font>`
	load.Text = if count == 0 then goal else `{count} {if count == 1 then "item" else "items"} · ${Kit.number(value)}   |   {goal}`
	load.TextColor3 = if won > 0 then MONEY else C.white
	if won > starsShown then
		Kit.pop(load, 1.3)
	end
	starsShown = won
	for _, label in orders do
		label.Text = `📋 {Lane.get("Order") or ""}  +${Kit.number(Lane.get("OrderReward") or 0)}`
	end
	driveLoad.Text = `{count} {if count == 1 then "item" else "items"}  ${Kit.number(value)}`
	-- Climbs with speed. Green for quick right now, red for slow.
	local pace = Lane.get("Pace")
	times.Text = string.format("x%.2f speed", Lane.get("Multiplier") or 1)
	times.TextColor3 = if pace == "great" then MONEY elseif pace == "slow" then C.red:Lerp(C.white, 0.25) else C.yellow
	local progress = Lane.get("Progress") or 0
	TweenService:Create(fill, TweenInfo.new(0.15), { Size = UDim2.fromScale(progress, 1) }):Play()
	TweenService:Create(vanIcon, TweenInfo.new(0.15), { Position = UDim2.fromScale(progress, 0.42) }):Play()
end

local function tooltip(row: Frame, tip: Frame)
	local spot = Kit.make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 5 }, row) :: TextButton
	local function touching(): boolean
		return UserInputService.PreferredInput == Enum.PreferredInput.Touch
	end
	spot.MouseEnter:Connect(function()
		tip.Visible = tip.Visible or not touching()
	end)
	spot.MouseLeave:Connect(function()
		tip.Visible = tip.Visible and touching()
	end)
	spot.Activated:Connect(function()
		if touching() then
			tip.Visible = not tip.Visible
		end
	end)
	row:GetPropertyChangedSignal("Visible"):Connect(function()
		tip.Visible = false
	end)
end

-- The balance is shown while packing, before speed and pickups are known.
local function cashCounter(gui: ScreenGui)
	local tip = Kit.box(gui, UDim2.fromOffset(330, 228), UDim2.new(), C.panel, { Name = "CashTip", BackgroundTransparency = 0.08, Visible = false, ZIndex = 8 })
	Kit.round(tip, 8)
	Kit.outline(tip, 4)
	Kit.fit(gui, tip, 720, 430)
	local title = Kit.text(tip, "", 22, UDim2.new(1, -24, 0, 30), UDim2.fromOffset(12, 7), C.yellow)
	local labels = {}
	for i, name in { "2x Cash pass", "VIP", "Collection book", "Event" } do
		local y = 13 + i * 28
		Kit.text(tip, name, 19, UDim2.fromOffset(215, 26), UDim2.fromOffset(12, y), C.white, { TextXAlignment = Enum.TextXAlignment.Left })
		labels[i] = Kit.text(tip, "", 21, UDim2.fromOffset(90, 26), UDim2.new(1, -102, 0, y), C.grey, { TextXAlignment = Enum.TextXAlignment.Right })
	end
	local streakLine = Kit.text(tip, "", 17, UDim2.new(1, -24, 0, 28), UDim2.fromOffset(12, 155), C.yellow)
	Kit.text(tip, "Speed and pickups can add more during the drive.", 15, UDim2.new(1, -24, 0, 36), UDim2.fromOffset(12, 184), C.white)
	local function update()
		local profile = profileNow
		if not tip.Visible or not profile then
			return
		end
		local origin = cashRow.AbsolutePosition - gui.AbsolutePosition
		local room = gui.AbsoluteSize - tip.AbsoluteSize
		local x = if Kit.phone then origin.X + cashRow.AbsoluteSize.X - tip.AbsoluteSize.X else origin.X + cashRow.AbsoluteSize.X + 8
		local y = if Kit.phone then origin.Y + cashRow.AbsoluteSize.Y + 6 else origin.Y + cashRow.AbsoluteSize.Y - tip.AbsoluteSize.Y
		tip.Position = UDim2.fromOffset(math.clamp(x, 6, math.max(6, room.X - 6)), math.clamp(y, 6, math.max(6, room.Y - 6)))
		local passes = profile.passes
		local book = CollectionBook.boost(profile.book)
		local event = EventKinds.find(workspace:GetAttribute("Event"))
		local boost = if event then event.pay else 1
		local total = ShopItems.pay(passes) * book * boost
		title.Text = `Your delivery cash  {Luck.text(total)}`
		for i, value in { if passes.double then 2 else 1, if passes.vip then ShopItems.VIP_PAY else 1, book, boost } do
			labels[i].Text = Luck.text(value)
			labels[i].TextColor3 = if value > 1 then MONEY else C.grey
		end
		local extra = math.min(profile.safeRuns, Config.STREAK_MAX) * Config.STREAK_BONUS
		streakLine.Text = if extra > 0 then `Safe delivery ({Config.STREAK_ITEMS}+ items)  {Luck.text(total * (1 + extra))}` else `Deliver {Config.STREAK_ITEMS}+ safely to start a streak`
	end
	refreshCashTip = update
	tooltip(cashRow, tip)
	tip:GetPropertyChangedSignal("Visible"):Connect(update)
	workspace:GetAttributeChangedSignal("Event"):Connect(update)
	cashRow:GetPropertyChangedSignal("AbsolutePosition"):Connect(update)
	local function hide()
		tip.Visible = false
	end
	gui:GetAttributeChangedSignal("MenuOpen"):Connect(hide)
	packing:GetPropertyChangedSignal("Visible"):Connect(hide)
end

-- The luck counter, plain like the cash. Pointing at it, or tapping it on a touch
-- screen, says where the luck comes from.
local function luckCounter(holder: Frame)
	luckRow = Kit.box(holder, UDim2.fromOffset(236, 44), UDim2.new(0, 0, 1, 36), C.ink, { BackgroundTransparency = 1 })
	local line = Kit.box(luckRow, UDim2.fromScale(1, 1), UDim2.new(), C.ink, { BackgroundTransparency = 1 })
	Kit.make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, line)
	Kit.icon(line, "clover", 42, UDim2.new(), "🍀")
	luckTotal = Kit.text(line, "x1 luck", 30, UDim2.fromScale(0, 1), UDim2.new(), MONEY, { AutomaticSize = Enum.AutomaticSize.X, TextScaled = false, TextWrapped = false, LayoutOrder = 2 })

	local tip = Kit.box(luckRow, UDim2.fromOffset(330, 176), UDim2.new(0, -4, 1, 0), C.panel, { AnchorPoint = Vector2.new(1, 1), BackgroundTransparency = 0.08, Visible = false, ZIndex = 8 })
	Kit.round(tip, 8)
	Kit.outline(tip, 4)
	Kit.text(tip, "Where your luck comes from", 21, UDim2.new(1, -24, 0, 28), UDim2.fromOffset(12, 8), C.yellow, { TextXAlignment = Enum.TextXAlignment.Left })
	local function part(row: number, name: string): TextLabel
		local y = 14 + row * 29
		Kit.text(tip, name, 19, UDim2.fromOffset(230, 26), UDim2.fromOffset(12, y), C.white, { TextXAlignment = Enum.TextXAlignment.Left })
		return Kit.text(tip, "", 21, UDim2.fromOffset(80, 26), UDim2.new(1, -92, 0, y), C.white, { TextXAlignment = Enum.TextXAlignment.Right })
	end
	luckParts = { charm = part(1, "Lucky charm (Garage)"), book = part(2, "Collection book"), event = part(3, "Lucky Finds event") }
	luckSum = Kit.text(tip, "", 16, UDim2.new(1, -24, 0, 40), UDim2.fromOffset(12, 130), C.white, { TextXAlignment = Enum.TextXAlignment.Left })

	tooltip(luckRow, tip)
end

-- The timed event going on now, or how long until the next one.
local function events(gui: ScreenGui): { [string]: any }
	local holder = Kit.box(gui, UDim2.fromOffset(236, 70), UDim2.new(1, -14, 0.38, 0), C.ink, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5) })
	Kit.fit(gui, holder, 1000, 600)
	local pill = Kit.text(holder, "", 21, UDim2.fromOffset(236, 28), UDim2.fromOffset(0, 21), C.white, { TextXAlignment = Enum.TextXAlignment.Right, RichText = true })
	local waiting = Kit.text(holder, "", 18, UDim2.fromScale(1, 0.4), UDim2.fromScale(0, 0.3), C.white, { TextXAlignment = Enum.TextXAlignment.Right })

	local swap = Kit.text(holder, "", 20, UDim2.fromOffset(236, 26), UDim2.new(0, 0, 1, 6), C.yellow, { TextXAlignment = Enum.TextXAlignment.Right })

	luckCounter(holder)

	local rare = Kit.text(holder, "", 22, UDim2.fromOffset(236, 58), UDim2.new(0, 0, 1, 86), Color3.fromRGB(255, 120, 230), { TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Top })

	local splash = Kit.box(gui, UDim2.fromOffset(700, 130), UDim2.fromScale(0.5, 0.4), C.ink, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Visible = false, ZIndex = 9 })
	if Kit.phone then
		-- Popping it sets its own scale, so a holder keeps it between the side columns.
		local between = Kit.box(gui, UDim2.fromOffset(700, 130), UDim2.new(0.5, -20, 0.4, 0), C.ink, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 9 })
		local scale = Kit.make("UIScale", {}, between)
		local function size()
			scale.Scale = math.clamp((gui.AbsoluteSize.X - 390) / 700, 0.4, 1)
		end
		gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(size)
		size()
		splash.Parent, splash.Position = between, UDim2.fromScale(0.5, 0.5)
	else
		Kit.fit(gui, splash, 1000, 600)
	end
	local title = Kit.text(splash, "", 74, UDim2.new(1, 0, 0, 84), UDim2.new())
	local blurb = Kit.text(splash, "", 28, UDim2.new(1, 0, 0, 38), UDim2.fromOffset(0, 88), C.yellow)

	local function show()
		local kind = EventKinds.find(workspace:GetAttribute("Event"))
		pill.Visible = kind ~= nil
		waiting.Visible = kind == nil
		if kind then
			title.Text, blurb.Text = `{kind.icon} {kind.name} {kind.icon}`, kind.blurb
			title.TextColor3 = kind.color:Lerp(C.white, 0.25)
			splash.Visible = true
			Kit.pop(splash, 0.4)
			Kit.pop(pill, 0.6)
			Kit.play("win")
			task.delay(3.5, function()
				splash.Visible = false
			end)
		end
	end
	workspace:GetAttributeChangedSignal("Event"):Connect(show)
	workspace:GetAttributeChangedSignal("Event"):Connect(showLuck)
	show()
	Lane.changed:Connect(function()
		holder.Visible = Lane.get("Phase") ~= "Results"
		luckRow.Visible = Lane.get("Phase") == "Packing"
		rare.Text = if Lane.get("Phase") == "Packing" and Lane.get("Rare") then `At the depot: {Lane.get("Rare")}` else ""
	end)
	task.spawn(function()
		while true do
			local left = math.max(0, math.ceil((workspace:GetAttribute("EventClock") or 0) - workspace:GetServerTimeNow()))
			local text = string.format("%d:%02d", left // 60, left % 60)
			local kind = EventKinds.find(workspace:GetAttribute("Event"))
			pill.Text = if kind then `{kind.icon} {kind.name} <font color="#ffd93b">{text}</font>` else ""
			waiting.Text = `Next event {text}`
			local swapIn = math.ceil((Lane.get("SwapAt") or 0) - workspace:GetServerTimeNow())
			swap.Visible = Lane.get("Phase") == "Packing" and swapIn >= 0 and swapIn <= 5
			swap.Text = `New cargo in {swapIn}`
			task.wait(0.25)
		end
	end)
	return { pill = pill, waiting = waiting, swap = swap, luck = luckRow, rare = rare }
end

function Hud.start(gui: ScreenGui, actions: { rotate: () -> (), restart: () -> (), invite: () -> () })
	local clear = { BackgroundTransparency = 1 }

	-- Left side: small picture buttons with the cash under them. Jobs are not among them:
	-- each player has somebody at their own depot for those (see JobGiver).
	local side = Kit.box(gui, UDim2.fromOffset(180, 344), UDim2.new(0, 14, 0.54, 0), C.ink, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5) })
	Kit.fit(gui, side, 960, 600)
	local tiles = {}
	local function tile(parent: Instance, name: string, icon: string, color: Color3, action: () -> ()): TextButton
		return Kit.tile(parent, name, icon, TILE, color, action)
	end
	for index, menu in { { "Levels", "map", Color3.fromRGB(24, 176, 196) }, { "Garage", "wrench", C.orange }, { "Vehicles", "van", C.purple }, { "Book", "book", C.red }, { "Daily", "gift", C.blue }, { "Showroom", "stand", C.pink }, { "Invite", "friends", C.yellow } } do
		local name = menu[1] :: string
		local button = tile(side, name, menu[2] :: string, menu[3] :: Color3, function()
			if name == "Invite" then
				actions.invite()
				return
			end
			Menus.open(name)
			if name == "Book" then
				dots.Book.Visible = false
			end
		end)
		button.Position = UDim2.fromOffset((index - 1) % 2 * STEP, (index - 1) // 2 * STEP)
		table.insert(tiles, button)
		if name == "Daily" or name == "Book" then
			local dot = Kit.box(button, UDim2.fromOffset(28, 28), UDim2.new(1, -17, 0, -11), if name == "Book" then C.green else C.red, { ZIndex = 5, Visible = false })
			Kit.round(dot, 14)
			Kit.outline(dot, 3)
			Kit.text(dot, "!", 22, UDim2.fromScale(1, 1), UDim2.new())
			Kit.pulse(dot, true)
			dots[name] = dot
		end
	end
	cashRow = Kit.box(side, UDim2.fromOffset(250, 48), UDim2.fromOffset(0, 4 * STEP), C.ink, clear)
	Kit.icon(cashRow, "cash", 52, UDim2.fromOffset(24, 24))
	cash = Kit.text(cashRow, "$0", 34, UDim2.fromOffset(196, 48), UDim2.fromOffset(56, 0), MONEY, { TextXAlignment = Enum.TextXAlignment.Left })
	streak = Kit.text(side, "", 20, UDim2.fromOffset(250, 28), UDim2.fromOffset(0, 4 * STEP + 50), C.yellow, { TextXAlignment = Enum.TextXAlignment.Left })

	-- Right side: the Robux shop on its own, and the owner's button under it.
	local right = Kit.box(gui, UDim2.fromOffset(TILE, TILE + STEP), UDim2.new(1, -14, 0.68, 0), C.ink, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5) })
	Kit.fit(gui, right, 960, 600)
	local shop = tile(right, "Shop", "bag", C.green, function()
		Menus.open("Shop")
	end)
	local admin = tile(right, "Admin", "wrench", C.red, function()
		Menus.open("Admin")
	end)
	admin.Position = UDim2.fromOffset(0, STEP)
	if Kit.phone then
		-- Side by side, so the pair stays clear of the news above.
		right.Size, admin.Position = UDim2.fromOffset(TILE, TILE), UDim2.fromOffset(-STEP, 0)
	end
	local function showAdmin()
		-- Until something is for sale only the owner sees the shop.
		shop.Visible = ShopItems.isOpen() or me:GetAttribute("Admin") == true
		admin.Visible = me:GetAttribute("Admin") == true
	end
	me:GetAttributeChangedSignal("Admin"):Connect(showAdmin)
	showAdmin()

	-- Top: what to save for next, then the level while packing or the journey while driving.
	local top = Kit.box(gui, UDim2.fromOffset(480, 200), UDim2.new(0.5, 0, 0, 8), C.ink, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0) })
	Kit.fit(gui, top, 1200, 640)
	packing = Kit.box(top, UDim2.fromScale(1, 1), UDim2.new(), C.ink, clear)
	local bar, barFill = Kit.meter(packing, UDim2.new(1, 0, 0, 30), UDim2.new(), C.blue)
	goalFill = barFill
	goalName = Kit.text(bar, "", 19, UDim2.new(0.55, -12, 1, 0), UDim2.fromOffset(12, 0), C.white, { TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3 })
	goalPrice = Kit.text(bar, "", 19, UDim2.new(0.45, -12, 1, 0), UDim2.fromScale(0.55, 0), C.white, { TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 3 })
	load = Kit.text(packing, "", 20, UDim2.new(1, 0, 0, 26), UDim2.fromOffset(0, 34), C.white, { RichText = true })

	orders[1] = Kit.text(packing, "", 17, UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 60), C.yellow)

	driving = Kit.box(top, UDim2.fromScale(1, 1), UDim2.new(), C.ink, clear)
	local track
	track, fill = Kit.meter(driving, UDim2.new(1, -60, 0, 26), UDim2.fromOffset(30, 20), C.green)
	vanIcon = Kit.icon(track, "van", 58, UDim2.fromScale(0, 0.42), "🚚", { ZIndex = 3 })
	local flag = Kit.icon(track, "flag", 52, UDim2.new(1, 12, 0.2, 0), "🏁", { ZIndex = 2 })
	local box = Kit.icon(driving, "box", 44, UDim2.fromOffset(58, 136), "📦")
	driveLoad = Kit.text(driving, "", 26, UDim2.fromOffset(186, 40), UDim2.fromOffset(86, 116), C.white, { TextXAlignment = Enum.TextXAlignment.Left })
	local bolt = Kit.icon(driving, "bolt", 44, UDim2.fromOffset(312, 136), "⚡")
	times = Kit.text(driving, "", 26, UDim2.fromOffset(150, 40), UDim2.fromOffset(338, 116), C.yellow, { TextXAlignment = Enum.TextXAlignment.Left })
	earned = Kit.text(driving, "+$0", 50, UDim2.new(1, 0, 0, 54), UDim2.fromOffset(0, 58), MONEY)

	orders[2] = Kit.text(driving, "", 18, UDim2.new(1, 0, 0, 26), UDim2.fromOffset(0, 158), C.white)

	power = Kit.text(driving, "", 26, UDim2.new(1, 0, 0, 32), UDim2.fromOffset(0, 184), C.yellow)

	-- Bottom: tools, and a speedometer.
	tools = Kit.box(gui, UDim2.fromOffset(350, 60), UDim2.new(0.5, 0, 1, -12), C.ink, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1) })
	Kit.make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 14) }, tools)
	Kit.fit(gui, tools, 1000, 600)
	local toolSize, toolText = UDim2.fromOffset(136, 44), 20
	if Kit.phone then
		toolSize, toolText = UDim2.fromOffset(164, 54), 23 -- thumbs need the room
	end
	rotate = Kit.button(tools, if Kit.phone then "Rotate" else "Rotate (R)", toolText, toolSize, UDim2.new(), C.purple, actions.rotate)
	local sure = false
	startOver = Kit.button(tools, "Start over", toolText, toolSize, UDim2.new(), C.red, function()
		-- It is next to the jump button on phones, so it asks before throwing a load away.
		if Kit.phone and not sure and (Lane.get("LoadCount") or 0) > 0 then
			sure = true
			Kit.setButton(startOver, "Tap again", C.orange)
			task.delay(2.5, function()
				sure = false
				Kit.setButton(startOver, "Start over", C.red)
			end)
			return
		end
		actions.restart()
	end)

	local dial = Kit.box(gui, UDim2.fromOffset(150, 96), UDim2.new(1, -18, 1, -190), C.ink, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1) })
	Kit.fit(gui, dial, 1000, 600)
	speed = Kit.text(dial, "0", 66, UDim2.new(1, 0, 0, 66), UDim2.new(), C.white)
	Kit.text(dial, "SPEED", 22, UDim2.new(1, 0, 0, 26), UDim2.fromOffset(0, 64), C.yellow)

	local news = events(gui)
	showLuck()
	helping = Kit.text(gui, "", 26, UDim2.fromOffset(420, 34), UDim2.new(0.5, 0, 1, -84), C.yellow, { AnchorPoint = Vector2.new(0.5, 1) })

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

	if Kit.phone then
		Phone.lay(gui, {
			tiles = tiles, cash = cashRow, streak = streak, packing = packing, goal = bar, load = load, orders = orders,
			driving = driving, track = track, trackIcons = { vanIcon, flag }, driveIcons = { box, bolt }, driveLoad = driveLoad,
			times = times, earned = earned, power = power, tools = tools, right = right, dial = dial, helping = helping, toast = toast,
			pill = news.pill, waiting = news.waiting, swap = news.swap, luck = news.luck, rare = news.rare,
		})
	end

	cashCounter(gui)
	local function showDial()
		local phase = Lane.get("Phase")
		side.Visible = phase ~= "Driving" and phase ~= "Results"
		right.Visible = side.Visible
		dial.Visible = phase == "Driving"
	end
	me:GetAttributeChangedSignal("Testing"):Connect(refresh)
	Lane.changed:Connect(function()
		refresh()
		showDial()
	end)
	refresh()
	showDial()
end

return Hud
