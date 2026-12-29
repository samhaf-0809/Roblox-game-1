--!strict
-- The Levels, Vehicles, Garage, Daily reward and Showroom menus, and the wrong-vehicle
-- pop-up. The book, the jobs, the Robux shop and the admin panel have files of their own.
-- One is open at a time.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Daily = require(Shared:WaitForChild("Daily"))
local JobRules = require(Shared:WaitForChild("Jobs"))
local Levels = require(Shared:WaitForChild("Levels"))
local Rules = require(Shared:WaitForChild("ShowroomRules"))
local Luck = require(Shared:WaitForChild("Luck"))
local ShopItems = require(Shared:WaitForChild("Shop"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))
local Vehicles = require(Shared:WaitForChild("Vehicles"))
local Admin = require(script.Parent:WaitForChild("Admin"))
local Book = require(script.Parent:WaitForChild("Book"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Jobs = require(script.Parent:WaitForChild("Jobs"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Lane = require(script.Parent:WaitForChild("Lane"))
local Shop = require(script.Parent:WaitForChild("Shop"))

export type Profile = {
	cash: number,
	gold: boolean,
	level: number,
	upgrades: { [string]: number },
	fleet: { [string]: boolean },
	ride: string,
	boat: string,
	rocket: string,
	safeRuns: number,
	runs: number,
	stars: { [string]: number },
	canClaim: boolean,
	streak: number,
	saving: boolean,
	showroom: Rules.Showroom,
	book: { [string]: number },
	jobs: JobRules.State,
	passes: { [string]: boolean }, -- what they have from the Robux shop
	starter: boolean,
}

local C = Kit.color
local me = Players.LocalPlayer
local SLIDE = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local Menus = {}
Menus.openName = nil :: string?

local panels: { [string]: Frame } = {}
local refreshers: { (Profile) -> () } = {}
local shade: Frame
export type Offer = { index: number, name: string, rare: string?, cost: number, slot: number?, oldName: string?, oldRare: string?, oldValue: number? }
local replacement: Offer? = nil
local refreshTrade: () -> ()

function Menus.close()
	replacement = nil
	if Menus.openName then
		panels[Menus.openName].Visible = false
		Menus.openName = nil
	end
	shade.Visible = false
end

function Menus.open(name: string)
	local was = Menus.openName
	Menus.close()
	if was == name then
		return
	end
	Menus.openName = name
	shade.Visible = true
	panels[name].Visible = true
	Kit.rise(panels[name])
end

function Menus.replace(offer: Offer)
	Menus.open("Showroom")
	replacement = offer
	refreshTrade()
end

function Menus.isUnlocked(profile: Profile, index: number): boolean
	return index <= profile.level
end

-- Arrows on the sides of a menu that slide a full page along. Each one only shows while
-- there is more that way. Swiping and the mouse wheel work too.
local function arrows(panel: Frame, page: ScrollingFrame)
	local buttons: { [number]: TextButton } = {}
	local function furthest(): number
		return math.max(0, page.AbsoluteCanvasSize.X - page.AbsoluteWindowSize.X)
	end
	local function refresh()
		local at = page.CanvasPosition.X
		buttons[-1].Visible = page.Visible and at > 4
		buttons[1].Visible = page.Visible and at < furthest() - 4
	end
	for _, way in { -1, 1 } do
		buttons[way] = Kit.button(panel, if way < 0 then "<" else ">", 44, UDim2.fromOffset(62, 78), UDim2.new(if way < 0 then 0 else 1, way * 2, 0.5, 30), C.orange, function()
			local to = math.clamp(page.CanvasPosition.X + way * page.AbsoluteWindowSize.X, 0, furthest())
			TweenService:Create(page, SLIDE, { CanvasPosition = Vector2.new(to, 0) }):Play()
		end, { AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 6, Visible = false })
	end
	for _, name in { "CanvasPosition", "AbsoluteCanvasSize", "AbsoluteWindowSize", "Visible" } do
		page:GetPropertyChangedSignal(name :: any):Connect(refresh)
	end
end

-- Splits a menu into a page for each world, with a button for each. The pages slide
-- sideways when they are full.
local function pages(panel: Frame, content: Frame): { [string]: Frame }
	local header = panel:FindFirstChild("Header") :: Frame
	local list: { [string]: Frame } = {}
	local tabs: { [string]: TextButton } = {}
	local function show(id: string)
		for each, page in list do
			page.Visible = each == id
			tabs[each].BackgroundColor3 = if each == id then C.orange else C.grey
		end
	end
	for index, world in Levels.worlds do
		local page = Kit.make("ScrollingFrame", {
			Size = UDim2.new(1, 12, 1, 4), Position = UDim2.fromOffset(-6, -4), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false,
			AutomaticCanvasSize = Enum.AutomaticSize.X, CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.X,
			ScrollBarThickness = 0,
		}, content)
		Kit.make("UIPadding", { PaddingRight = UDim.new(0, 6) }, page) -- or the last card loses its edge
		arrows(panel, page)
		list[world.id] = page
		tabs[world.id] = Kit.button(header, world.name, 24, UDim2.fromOffset(120, 46), UDim2.new(1, -198 - (#Levels.worlds - index) * 130, 0, 9), C.grey, function()
			show(world.id)
		end)
	end
	-- Open on the world you're in.
	panel:GetPropertyChangedSignal("Visible"):Connect(function()
		if panel.Visible then
			show(Levels.worldOf(Lane.own("Level") or 1))
		end
	end)
	return list
end

-- Where the next card on a page goes.
local function placer(): (string) -> UDim2
	local count: { [string]: number } = {}
	return function(page: string): UDim2
		count[page] = (count[page] or 0) + 1
		return UDim2.fromOffset((count[page] - 1) * 196 + 6, 6)
	end
end

local function levels(holder: Instance, pick: (number) -> (), buy: (number) -> ())
	local current: Profile? = nil
	local panel, content = Kit.panel(holder, "Levels", "map", C.green, 1010, 446, Menus.close)
	panels.Levels = panel
	local worlds = pages(panel, content)
	local place = placer()
	for index, level in Levels.list do
		local hue, saturation, value = level.color:ToHSV()
		local bright = Color3.fromHSV(hue, math.min(1, saturation * 1.45), math.min(1, value * 1.15))
		local card = Kit.card(worlds[Levels.worldOf(index)], 182, 342, place(Levels.worldOf(index)), bright)
		local picture = Kit.icon(card, Icons.theme[level.theme], 128, UDim2.new(0.5, 0, 0, 84), level.icon)
		local lock = Kit.icon(card, "lock", 72, UDim2.new(0.5, 34, 0, 118), "🔒", { ZIndex = 3 })
		Kit.text(card, level.name, 25, UDim2.new(1, -12, 0, 32), UDim2.fromOffset(6, 152))
		Kit.text(card, level.blurb, 16, UDim2.new(1, -16, 0, 44), UDim2.fromOffset(8, 184))
		local starBox = Kit.box(card, UDim2.new(1, 0, 0, 44), UDim2.fromOffset(0, 228), C.ink, { BackgroundTransparency = 1 })
		local button = Kit.button(card, "PLAY", 26, UDim2.new(1, -24, 0, 50), UDim2.new(0, 12, 1, -62), C.green, function()
			if current and Menus.isUnlocked(current, index) then
				pick(index)
			else
				buy(index)
			end
		end)
		table.insert(refreshers, function(profile)
			current = profile
			starBox:ClearAllChildren()
			local open = Menus.isUnlocked(profile, index)
			local isNext = index == profile.level + 1
			local ready = isNext and profile.cash >= level.price
			lock.Visible = not open
			if picture:IsA("ViewportFrame") then
				picture.ImageColor3 = if open or isNext then C.white else Color3.fromRGB(120, 120, 140)
			end
			if open then
				Kit.stars(starBox, profile.stars[tostring(index)] or 0, 38, UDim2.fromScale(0.5, 0))
				Kit.setButton(button, "PLAY", C.green)
			else
				Kit.text(starBox, if ready then "READY TO OPEN!" elseif isNext then "NEXT UP" else "LOCKED", 19, UDim2.new(1, -12, 1, 0), UDim2.fromOffset(6, 0), if isNext then C.yellow else C.white)
				Kit.setButton(button, `${Kit.number(level.price)}`, if ready then C.orange elseif isNext then C.grey else C.red)
			end
			Kit.pulse(button, ready)
			button.Active = open or isNext
			button.Interactable = open or isNext
		end)
	end
end

-- Bars for comparing vehicles, each as a share of the best one.
local function gauges(vehicle: Vehicles.Vehicle): { { name: string, value: number } }
	local function space(of: Vehicles.Vehicle): number
		local rack = if of.rack then of.rack.to - of.rack.from else 0
		return of.width * (of.length - of.bedFrom + rack * 0.7)
	end
	local speed, room, calm = 0, 0, 0
	for _, other in Vehicles.list do
		speed, room, calm = math.max(speed, other.topSpeed), math.max(room, space(other)), math.max(calm, other.soft * other.walls)
	end
	return { { name = "Speed", value = vehicle.topSpeed / speed }, { name = "Space", value = space(vehicle) / room }, { name = "Safety", value = vehicle.soft * vehicle.walls / calm } }
end

local function vehicles(holder: Instance, buy: (string) -> (), use: (string) -> ())
	local current: Profile? = nil
	local panel, content = Kit.panel(holder, "Vehicles", Icons.vehicle(Vehicles.list[4]), C.purple, 1010, 446, Menus.close)
	panels.Vehicles = panel
	local worlds = pages(panel, content)
	local place = placer()
	for _, vehicle in Vehicles.list do
		local world = Vehicles.worldOf(vehicle)
		local card = Kit.card(worlds[world], 182, 342, place(world), vehicle.color)
		local item = ShopItems.find(vehicle.pass)
		if item then
			-- Nobody sees these before the shop has something to sell.
			card.Visible = ShopItems.isOpen() or me:GetAttribute("Admin") == true
			me:GetAttributeChangedSignal("Admin"):Connect(function()
				card.Visible = ShopItems.isOpen() or me:GetAttribute("Admin") == true
			end)
		end
		Kit.icon(card, Icons.vehicle(vehicle), 138, UDim2.new(0.5, 0, 0, 68), vehicle.icon)
		Kit.text(card, vehicle.name, 24, UDim2.new(1, -12, 0, 30), UDim2.fromOffset(6, 128))
		Kit.text(card, vehicle.blurb, 15, UDim2.new(1, -16, 0, 38), UDim2.fromOffset(8, 157))
		for row, gauge in gauges(vehicle) do
			Kit.text(card, gauge.name, 15, UDim2.fromOffset(56, 20), UDim2.fromOffset(8, 178 + row * 25), C.white, { TextXAlignment = Enum.TextXAlignment.Left })
			local _, fill = Kit.meter(card, UDim2.fromOffset(98, 14), UDim2.fromOffset(72, 181 + row * 25), C.yellow)
			fill.Size = UDim2.fromScale(gauge.value, 1)
		end
		local button = Kit.button(card, "", 26, UDim2.new(1, -24, 0, 50), UDim2.new(0, 12, 1, -62), C.green, function()
			if current and Vehicles.owns(current.fleet, vehicle, current.passes) then
				use(vehicle.id)
			elseif item then
				Shop.buy(item)
			else
				buy(vehicle.id)
			end
		end)
		local function refresh(profile: Profile)
			current = profile
			local locked = profile.level < Levels.first[world]
			local using = (profile :: any)[Vehicles.slots[world].key] == vehicle.id
			local owned = Vehicles.owns(profile.fleet, vehicle, profile.passes)
			local ready = not owned and not item and not locked and profile.cash >= vehicle.price
			if locked then
				Kit.setButton(button, "LOCKED", C.red)
			elseif owned then
				Kit.setButton(button, if using then "IN USE" else "USE", if using then C.grey else C.green)
			elseif item then
				local text, color, on = Shop.offer(item, profile.level)
				Kit.setButton(button, text, color)
				button.Interactable = on
				return
			else
				Kit.setButton(button, `${Kit.number(vehicle.price)}`, if ready then C.orange else C.grey)
			end
			Kit.pulse(button, ready)
			button.Interactable = not locked and not (owned and using)
		end
		table.insert(refreshers, refresh)
		if item then
			Shop.watch(function()
				if current then
					refresh(current)
				end
			end)
		end
	end
	panel:GetPropertyChangedSignal("Visible"):Connect(function()
		if panel.Visible then
			Shop.price()
		end
	end)
end

-- What the pop-up says on a level of each world.
local WRONG = {
	land = { line = "can't drive on land!", kind = "land" },
	water = { line = "can't go on water!", kind = "sea" },
	space = { line = "can't fly in space!", kind = "space" },
}

-- Without this, using another world's vehicle looks as if nothing happened.
local function wrongVehicle(holder: Instance): (Vehicles.Vehicle, string) -> ()
	local panel, content = Kit.panel(holder, "Wrong vehicle!", "lock", C.red, 560, 380, Menus.close)
	panels.WrongVehicle = panel
	local picture: GuiObject? = nil
	local line = Kit.text(content, "", 32, UDim2.new(1, 0, 0, 44), UDim2.fromOffset(0, 134), C.yellow)
	local hint = Kit.text(content, "", 23, UDim2.new(1, 0, 0, 30), UDim2.fromOffset(0, 180))
	local button = Kit.button(content, "", 30, UDim2.fromOffset(340, 62), UDim2.new(0.5, -170, 0, 214), C.green, function()
		Menus.open("Vehicles")
	end)
	return function(vehicle: Vehicles.Vehicle, world: string)
		local words = (WRONG :: any)[world]
		if picture then
			picture:Destroy()
		end
		picture = Kit.icon(content, Icons.vehicle(vehicle), 134, UDim2.new(0.5, 0, 0, 66), vehicle.icon)
		line.Text = `The {vehicle.name} {words.line}`
		hint.Text = `Pick a {words.kind} vehicle for this level.`
		Kit.setButton(button, `{string.upper(words.kind)} VEHICLES`, C.green)
		Menus.open("WrongVehicle")
	end
end

-- What a level of an upgrade gives. Percentages, because it fits every vehicle.
local function effect(id: string, owned: number): string
	local base, stats = Upgrades.stats({}), Upgrades.stats({ [id] = owned })
	local function share(now: number, before: number): number
		return math.floor(now / before * 100 + 0.5)
	end
	if id == "engine" then
		return `Speed {share(stats.topSpeed, base.topSpeed)}%`
	elseif id == "suspension" then
		return `Softness {math.floor(stats.springDamping * 100 + 0.5)}%`
	elseif id == "walls" then
		return `Height {share(stats.wallHeight, base.wallHeight)}%`
	end
	local seconds, luck = Upgrades.depot({ [id] = owned })
	if id == "luck" then
		return `Luck {Luck.text(luck)}`
	elseif id == "swaps" then
		return `Seconds {seconds}`
	end
	return `Extra length {stats.bedExtra}`
end

local function garage(holder: Instance, buy: (string) -> ())
	-- Three across, two down.
	local panel, content = Kit.panel(holder, "Garage", "wrench", C.orange, 1010, 572, Menus.close)
	panels.Garage = panel
	local colors = { C.blue, C.purple, C.red, C.green, C.pink, C.orange }
	for index, def in Upgrades.list do
		local at = UDim2.fromOffset((index - 1) % 3 * 326, (index - 1) // 3 * 236 + 2)
		local card = Kit.card(content, 312, 224, at, colors[(index - 1) % #colors + 1])
		Kit.icon(card, Icons.upgrade[def.id], 92, UDim2.fromOffset(56, 58), def.icon)
		Kit.text(card, def.name, 26, UDim2.fromOffset(196, 32), UDim2.fromOffset(108, 8))
		Kit.text(card, def.blurb, 16, UDim2.fromOffset(196, 42), UDim2.fromOffset(108, 40))
		local change = Kit.text(card, "", 19, UDim2.fromOffset(196, 26), UDim2.fromOffset(108, 82), C.yellow)
		local pips: { Frame } = {}
		local pitch = math.min(34, 294 / def.max)
		local width = def.max * pitch - 6
		for i = 1, def.max do
			local pip = Kit.box(card, UDim2.fromOffset(pitch - 6, 16), UDim2.new(0.5, (i - 1) * pitch - width / 2, 0, 124), C.panel)
			Kit.round(pip, 4)
			Kit.outline(pip, 3)
			table.insert(pips, pip)
		end
		local button = Kit.button(card, "", 27, UDim2.new(1, -24, 0, 50), UDim2.new(0, 12, 1, -60), C.green, function()
			buy(def.id)
		end)
		table.insert(refreshers, function(profile)
			local owned = profile.upgrades[def.id] or 0
			for i, pip in pips do
				pip.BackgroundColor3 = if i <= owned then C.yellow else C.panel
			end
			local price = Upgrades.price(def, owned)
			if price then
				change.Text = `{effect(def.id, owned)} → {string.match(effect(def.id, owned + 1), "[%d%.]+%%?$")}`
				Kit.setButton(button, `${Kit.number(price)}`, if profile.cash >= price then C.green else C.grey)
			else
				change.Text = effect(def.id, owned)
				Kit.setButton(button, "MAX", C.orange)
			end
		end)
	end
end

-- Three across, two down, and the big last day standing beside them.
local function daily(holder: Instance, claim: () -> ())
	local panel, content = Kit.panel(holder, "Daily Rewards", "calendar", C.blue, 850, 466, Menus.close)
	panels.Daily = panel
	local count = #Config.DAILY_REWARDS
	local colors = { C.blue, C.blue, C.blue, C.purple, C.purple, C.orange }
	local buttons: { TextButton } = {}
	local amounts: { TextLabel } = {}
	local nextDay = 0 -- the card that shows the countdown, 0 for none
	for index in Config.DAILY_REWARDS do
		local last = index == count
		local width, height = if last then 200 else 190, if last then 366 else 176
		local at = if last then UDim2.fromOffset(612, 0) else UDim2.fromOffset((index - 1) % 3 * 204, (index - 1) // 3 * 190)
		local card = Kit.card(content, width, height, at, colors[index] or C.blue, if last then Kit.rainbow else nil)
		Kit.icon(card, if last then "goldvan" elseif index > 3 then "coins" else "cash", if last then 190 else 104, UDim2.new(0.5, 0, 0, if last then 142 else 78))
		Kit.text(card, `DAY {index}`, if last then 40 else 27, UDim2.new(1, -8, 0, if last then 48 else 32), UDim2.fromOffset(4, 6), if last then C.yellow else C.white, { ZIndex = 3 })
		amounts[index] = Kit.text(card, "", if last then 36 else 27, UDim2.new(1, -10, 0, if last then 42 else 32), UDim2.new(0, 5, 0, if last then 222 else 96), Color3.fromRGB(170, 255, 90), { ZIndex = 3 })
		if last then
			Kit.text(card, "+ GOLD PAINT!", 25, UDim2.new(1, -10, 0, 32), UDim2.fromOffset(5, 264), C.yellow, { ZIndex = 3 })
		end
		buttons[index] = Kit.button(card, "", if last then 28 else 21, UDim2.new(1, -20, 0, if last then 50 else 36), UDim2.new(0, 10, 1, if last then -60 else -44), C.red, claim)
	end
	table.insert(refreshers, function(profile)
		local slot = if profile.streak > 0 then Daily.slot(profile.streak, count) else 0
		nextDay = if profile.canClaim then 0 else slot % count + 1
		for index, label in amounts do
			label.Text = `+${Kit.number(Daily.reward(index, profile.level) * (if profile.passes.vip then ShopItems.VIP_DAILY else 1))}`
		end
		for index, button in buttons do
			local due = index == slot and profile.canClaim
			if due then
				Kit.setButton(button, "CLAIM", C.green)
			elseif index <= slot and not (nextDay == 1 and index == 1) then
				Kit.setButton(button, "CLAIMED", C.orange)
			elseif index == nextDay then
				Kit.setButton(button, "TOMORROW", C.grey)
			else
				Kit.setButton(button, "LOCKED", C.red)
			end
			button.Interactable = due
			Kit.pulse(button, due)
		end
	end)
	-- Days turn over at midnight UTC, the same clock the server uses.
	task.spawn(function()
		while true do
			if panel.Visible and nextDay > 0 then
				local left = 86400 - math.floor(workspace:GetServerTimeNow()) % 86400
				Kit.setButton(buttons[nextDay], string.format("%02d:%02d:%02d", left // 3600, left // 60 % 60, left % 60), C.grey)
			end
			task.wait(0.5)
		end
	end)
end

-- The rare finds you kept, what they earn, and what's waiting.
local function showroom(holder: Instance, sell: (number) -> (), collect: () -> (), replace: (Offer) -> ())
	local panel, content = Kit.panel(holder, "Showroom", "stand", C.pink, 830, 500, Menus.close)
	panels.Showroom = panel
	local cards = Kit.box(content, UDim2.new(1, 0, 0, 324), UDim2.new(), C.ink, { BackgroundTransparency = 1 })
	local line = Kit.text(content, "", 23, UDim2.fromOffset(490, 52), UDim2.fromOffset(4, 340), C.white, { TextXAlignment = Enum.TextXAlignment.Left })
	local button = Kit.button(content, "COLLECT", 27, UDim2.fromOffset(280, 54), UDim2.new(1, -284, 0, 338), C.green, collect)
	local current: Rules.Showroom? = nil
	local buttons: { [number]: TextButton } = {}
	local function count()
		if not current then
			return
		end
		local rate = Rules.rate(current.items)
		local waiting = math.floor(Rules.waiting(current.held, rate, current.since, workspace:GetServerTimeNow()))
		local full = rate > 0 and waiting >= math.floor(rate * Config.SHOW_HOURS * 60)
		line.Text = if #current.items == 0 then "Deliver a rare find, then press KEEP" elseif full then "Full! Collect to start earning again" else `Earning ${Kit.number(rate)} a minute, half while you're away`
		if replacement then
			line.Text = `Swap one for {replacement.rare} {replacement.name} (${Kit.number(replacement.cost)})`
		end
		Kit.setButton(button, `COLLECT ${Kit.number(waiting)}`, if waiting > 0 then C.green else C.grey)
		button.Interactable = waiting > 0
	end
	refreshTrade = function()
		if not current then
			return
		end
		for slot, control in buttons do
			local value = current.items[slot].value
			if replacement then
				local net = value - replacement.cost
				Kit.setButton(control, `SWAP {if net < 0 then "-" else "+"}${Kit.number(math.abs(net))}`, C.orange)
			else
				Kit.setButton(control, `SELL ${Kit.number(value)}`, C.red)
			end
		end
		count()
	end
	panel:GetPropertyChangedSignal("Visible"):Connect(refreshTrade)
	me:GetAttributeChangedSignal("Kept"):Connect(function()
		if replacement then
			Menus.close()
		end
	end)
	local shown = ""
	table.insert(refreshers, function(profile)
		current = profile.showroom
		count()
		local now = ""
		for _, piece in profile.showroom.items do
			now ..= `{piece.rare} {piece.name};`
		end
		if now == shown and #cards:GetChildren() > 0 then
			return -- the pictures take a moment to make
		end
		shown = now
		cards:ClearAllChildren()
		table.clear(buttons)
		-- Most valuable first. The server knows each by its place in its own list.
		local order: { number } = {}
		for index in profile.showroom.items do
			table.insert(order, index)
		end
		table.sort(order, function(a, b)
			local one, two = profile.showroom.items[a].value, profile.showroom.items[b].value
			return if one == two then a < b else one > two
		end)
		for index = 1, Config.SHOW_SLOTS do
			local choice = order[index]
			local piece = if choice then profile.showroom.items[choice] else nil
			local at = UDim2.fromOffset((index - 1) % 3 * 266, (index - 1) // 3 * 166 + 2)
			local card = Kit.card(cards, 252, 152, at, if piece then C.orange else C.grey, if piece and string.find(piece.rare, "rainbow") then Kit.rainbow else nil)
			if piece then
				Kit.icon(card, Icons.cargo(piece.name, piece.rare), 104, UDim2.fromOffset(60, 76), "?")
				Kit.text(card, string.upper(piece.rare), 19, UDim2.fromOffset(136, 24), UDim2.fromOffset(112, 8), C.yellow)
				Kit.text(card, piece.name, 20, UDim2.fromOffset(136, 28), UDim2.fromOffset(112, 32))
				Kit.text(card, `+${Kit.number(piece.value * Config.SHOW_RATE)} a min`, 17, UDim2.fromOffset(136, 24), UDim2.fromOffset(112, 62), Color3.fromRGB(170, 255, 90))
				buttons[choice] = Kit.button(card, `SELL ${Kit.number(piece.value)}`, 18, UDim2.fromOffset(130, 40), UDim2.fromOffset(114, 98), C.red, function()
					if replacement then
						local offer = table.clone(replacement)
						offer.slot, offer.oldName, offer.oldRare, offer.oldValue = choice, piece.name, piece.rare, piece.value
						replace(offer)
					else
						sell(choice)
					end
				end)
			else
				Kit.text(card, "EMPTY", 26, UDim2.new(1, 0, 0, 40), UDim2.new(0, 0, 0.5, -20), Color3.fromRGB(196, 198, 212))
			end
		end
		refreshTrade()
	end)
	task.spawn(function()
		while true do
			if panel.Visible then
				count()
			end
			task.wait(0.5)
		end
	end)
end

function Menus.refresh(profile: Profile)
	for _, refresh in refreshers do
		refresh(profile)
	end
end

function Menus.start(gui: ScreenGui, actions: { pick: (number) -> (), buyLevel: (number) -> (), buy: (string) -> (), buyVehicle: (string) -> (), useVehicle: (string) -> (), claim: () -> (), claimJob: (string) -> (), sell: (number) -> (), replace: (Offer) -> (), collect: () -> (), admin: (string) -> () })
	shade = Kit.box(gui, UDim2.new(1, 0, 1, 200), UDim2.fromOffset(0, -100), C.ink, { BackgroundTransparency = 0.5, Visible = false, ZIndex = 5 })
	local holder = Kit.box(gui, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), C.ink, { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 6 })
	shade:GetPropertyChangedSignal("Visible"):Connect(function()
		gui:SetAttribute("MenuOpen", shade.Visible) -- phones clear the rest away
	end)
	if not Kit.phone then
		Kit.fit(gui, holder, 1080, 590)
	end
	levels(holder, actions.pick, actions.buyLevel)
	local showWrong = wrongVehicle(holder)
	local function use(id: string)
		local vehicle = Vehicles.find(id)
		local world = Levels.worldOf(Lane.own("Level") or 1)
		if vehicle and Vehicles.worldOf(vehicle) ~= world then
			showWrong(vehicle, world)
		else
			actions.useVehicle(id)
		end
	end
	vehicles(holder, actions.buyVehicle, use)
	garage(holder, actions.buy)
	daily(holder, actions.claim)
	showroom(holder, actions.sell, actions.collect, actions.replace)
	local bookPanel, bookRefresh = Book.build(holder, Menus.close)
	panels.Book = bookPanel
	table.insert(refreshers, bookRefresh)
	local jobsPanel, jobsRefresh = Jobs.build(holder, Menus.close, actions.claimJob)
	panels.Jobs = jobsPanel
	table.insert(refreshers, function(profile)
		jobsRefresh(profile.jobs, profile.level)
	end)
	local shopPanel, shopRefresh = Shop.build(holder, Menus.close, use)
	panels.Shop = shopPanel
	table.insert(refreshers, shopRefresh)
	local adminPanel, adminRefresh = Admin.build(holder, Menus.close, actions.admin)
	panels.Admin = adminPanel
	table.insert(refreshers, adminRefresh)
	if Kit.phone then
		-- Each as big as the screen allows, so the small print can be read.
		for name, panel in panels do
			local margin = if name == "Vehicles" then 90 else 40 -- room for its arrows
			Kit.fit(gui, panel, panel.Size.X.Offset + margin, panel.Size.Y.Offset + 44)
		end
	end
end

return Menus
