--!strict
-- The Levels, Garage and Daily reward menus. One is open at a time.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Daily = require(Shared:WaitForChild("Daily"))
local Levels = require(Shared:WaitForChild("Levels"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))

export type Profile = {
	cash: number,
	gold: boolean,
	level: number,
	upgrades: { [string]: number },
	stars: { [string]: number },
	canClaim: boolean,
	streak: number,
	saving: boolean,
}

local C = Kit.color
local Menus = {}
Menus.openName = nil :: string?

local panels: { [string]: Frame } = {}
local refreshers: { (Profile) -> () } = {}
local shade: Frame

function Menus.close()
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

function Menus.isUnlocked(profile: Profile, index: number): boolean
	return index <= profile.level
end

local function levels(holder: Instance, pick: (number) -> (), buy: (number) -> ())
	local current: Profile? = nil
	local panel, content = Kit.panel(holder, "Levels", "map", C.green, 1010, 446, Menus.close)
	panels.Levels = panel
	for index, level in Levels do
		local hue, saturation, value = level.color:ToHSV()
		local bright = Color3.fromHSV(hue, math.min(1, saturation * 1.45), math.min(1, value * 1.15))
		local card = Kit.card(content, 182, 342, UDim2.fromOffset((index - 1) * 198, 2), bright)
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

-- What a level of an upgrade gives, in plain numbers.
local function effect(id: string, owned: number): string
	local stats = Upgrades.stats({ [id] = owned })
	if id == "engine" then
		return `Top speed {stats.topSpeed}`
	elseif id == "suspension" then
		return `Softness {math.floor(stats.springDamping * 100 + 0.5)}`
	elseif id == "walls" then
		return string.format("Height %.1f", stats.wallHeight)
	end
	return `Length {14 + stats.bedExtra}`
end

local function garage(holder: Instance, buy: (string) -> ())
	local count = #Upgrades.list
	local panel, content = Kit.panel(holder, "Garage", "wrench", C.orange, count * 222 + 22, 446, Menus.close)
	panels.Garage = panel
	local colors = { C.blue, C.purple, C.red, C.green }
	for index, def in Upgrades.list do
		local card = Kit.card(content, 206, 342, UDim2.fromOffset((index - 1) * 222, 2), colors[(index - 1) % #colors + 1])
		Kit.icon(card, Icons.upgrade[def.id], 112, UDim2.new(0.5, 0, 0, 72), def.icon)
		Kit.text(card, def.name, 27, UDim2.new(1, -12, 0, 32), UDim2.fromOffset(6, 132))
		Kit.text(card, def.blurb, 16, UDim2.new(1, -16, 0, 42), UDim2.fromOffset(8, 164))
		local change = Kit.text(card, "", 19, UDim2.new(1, -12, 0, 28), UDim2.fromOffset(6, 208), C.yellow)
		local pips: { Frame } = {}
		local width = def.max * 34 - 6
		for i = 1, def.max do
			local pip = Kit.box(card, UDim2.fromOffset(28, 18), UDim2.new(0.5, (i - 1) * 34 - width / 2, 0, 246), C.panel)
			Kit.round(pip, 4)
			Kit.outline(pip, 3)
			table.insert(pips, pip)
		end
		local button = Kit.button(card, "", 27, UDim2.new(1, -24, 0, 50), UDim2.new(0, 12, 1, -62), C.green, function()
			buy(def.id)
		end)
		table.insert(refreshers, function(profile)
			local owned = profile.upgrades[def.id] or 0
			for i, pip in pips do
				pip.BackgroundColor3 = if i <= owned then C.yellow else C.panel
			end
			local price = Upgrades.price(def, owned)
			if price then
				change.Text = `{effect(def.id, owned)} → {string.match(effect(def.id, owned + 1), "[%d%.]+$")}`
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
	local nextDay = 0 -- the card that shows the countdown, 0 for none
	for index, reward in Config.DAILY_REWARDS do
		local last = index == count
		local width, height = if last then 200 else 190, if last then 366 else 176
		local at = if last then UDim2.fromOffset(612, 0) else UDim2.fromOffset((index - 1) % 3 * 204, (index - 1) // 3 * 190)
		local card = Kit.card(content, width, height, at, colors[index] or C.blue, if last then Kit.rainbow else nil)
		Kit.icon(card, if last then "goldvan" elseif index > 3 then "coins" else "cash", if last then 190 else 104, UDim2.new(0.5, 0, 0, if last then 142 else 78))
		Kit.text(card, `DAY {index}`, if last then 40 else 27, UDim2.new(1, -8, 0, if last then 48 else 32), UDim2.fromOffset(4, 6), if last then C.yellow else C.white, { ZIndex = 3 })
		Kit.text(card, `+${Kit.number(reward)}`, if last then 36 else 27, UDim2.new(1, -10, 0, if last then 42 else 32), UDim2.new(0, 5, 0, if last then 222 else 96), Color3.fromRGB(170, 255, 90), { ZIndex = 3 })
		if last then
			Kit.text(card, "+ GOLD VAN!", 25, UDim2.new(1, -10, 0, 32), UDim2.fromOffset(5, 264), C.yellow, { ZIndex = 3 })
		end
		buttons[index] = Kit.button(card, "", if last then 28 else 21, UDim2.new(1, -20, 0, if last then 50 else 36), UDim2.new(0, 10, 1, if last then -60 else -44), C.red, claim)
	end
	table.insert(refreshers, function(profile)
		local slot = if profile.streak > 0 then Daily.slot(profile.streak, count) else 0
		nextDay = if profile.canClaim then 0 else slot % count + 1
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

function Menus.refresh(profile: Profile)
	for _, refresh in refreshers do
		refresh(profile)
	end
end

function Menus.start(gui: ScreenGui, actions: { pick: (number) -> (), buyLevel: (number) -> (), buy: (string) -> (), claim: () -> () })
	shade = Kit.box(gui, UDim2.new(1, 0, 1, 200), UDim2.fromOffset(0, -100), C.ink, { BackgroundTransparency = 0.5, Visible = false, ZIndex = 5 })
	local holder = Kit.box(gui, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), C.ink, { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 6 })
	Kit.fit(gui, holder, 1080, 590)
	levels(holder, actions.pick, actions.buyLevel)
	garage(holder, actions.buy)
	daily(holder, actions.claim)
end

return Menus
