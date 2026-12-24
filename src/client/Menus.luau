--!strict
-- The Levels, Garage and Daily reward menus. One is open at a time.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Daily = require(Shared:WaitForChild("Daily"))
local Levels = require(Shared:WaitForChild("Levels"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))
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
	Kit.pop(panels[name], 0.8)
end

function Menus.isUnlocked(profile: Profile, index: number): boolean
	return index <= profile.level
end

local function levels(holder: Instance, pick: (number) -> (), buy: (number) -> ())
	local current: Profile? = nil
	local panel, content = Kit.panel(holder, "PICK A LEVEL", C.green, 1010, 430, Menus.close)
	panels.Levels = panel
	for index, level in Levels do
		local card = Kit.box(content, UDim2.fromOffset(180, 336), UDim2.fromOffset((index - 1) * 195, 6), level.color)
		Kit.round(card, 20)
		Kit.outline(card, 4)
		Kit.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(190, 180, 210)) }, card)
		Kit.text(card, level.icon, 62, UDim2.new(1, 0, 0, 80), UDim2.fromOffset(0, 12))
		local name = Kit.text(card, level.name, 24, UDim2.new(1, -12, 0, 54), UDim2.fromOffset(6, 92), C.white)
		Kit.outline(name, 2.5)
		local blurb = Kit.text(card, level.blurb, 16, UDim2.new(1, -20, 0, 54), UDim2.fromOffset(10, 148), C.white)
		Kit.outline(blurb, 1.5)
		local starBox = Kit.box(card, UDim2.new(1, 0, 0, 44), UDim2.fromOffset(0, 208), C.ink, { BackgroundTransparency = 1 })
		local button = Kit.button(card, "PLAY", 24, UDim2.new(1, -28, 0, 56), UDim2.new(0, 14, 1, -70), C.orange, function()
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
			if open then
				Kit.stars(starBox, profile.stars[tostring(index)] or 0, 36, UDim2.fromScale(0.5, 0.05))
				Kit.setButton(button, "PLAY", C.orange)
			else
				local isNext = index == profile.level + 1
				Kit.text(starBox, "🔒", 34, UDim2.fromScale(1, 1), UDim2.new())
				Kit.setButton(button, `$ {Kit.number(level.price)}`, if isNext and profile.cash >= level.price then C.green else C.grey)
				open = isNext
			end
			button.Active = open
			button.Interactable = open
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
	local panel, content = Kit.panel(holder, "GARAGE", C.blue, 910, 430, Menus.close)
	panels.Garage = panel
	for index, def in Upgrades.list do
		local card = Kit.box(content, UDim2.fromOffset(202, 336), UDim2.fromOffset((index - 1) * 219, 6), C.sand)
		Kit.round(card, 20)
		Kit.outline(card, 4)
		Kit.text(card, def.icon, 56, UDim2.new(1, 0, 0, 72), UDim2.fromOffset(0, 10))
		Kit.text(card, def.name, 25, UDim2.new(1, 0, 0, 30), UDim2.fromOffset(0, 84))
		Kit.text(card, def.blurb, 16, UDim2.new(1, -20, 0, 40), UDim2.fromOffset(10, 116), Color3.fromRGB(104, 84, 116))
		local change = Kit.text(card, "", 17, UDim2.new(1, -8, 0, 40), UDim2.fromOffset(4, 162), Color3.fromRGB(40, 130, 70))
		local pips: { Frame } = {}
		local width = def.max * 30 - 6
		for i = 1, def.max do
			local pip = Kit.box(card, UDim2.fromOffset(24, 16), UDim2.new(0.5, (i - 1) * 30 - width / 2, 0, 220), C.white)
			Kit.round(pip, 6)
			Kit.outline(pip, 2.5)
			table.insert(pips, pip)
		end
		local button = Kit.button(card, "", 24, UDim2.new(1, -28, 0, 58), UDim2.new(0, 14, 1, -72), C.green, function()
			buy(def.id)
		end)
		table.insert(refreshers, function(profile)
			local owned = profile.upgrades[def.id] or 0
			for i, pip in pips do
				pip.BackgroundColor3 = if i <= owned then C.orange else C.white
			end
			local price = Upgrades.price(def, owned)
			if price then
				change.Text = `{effect(def.id, owned)} → {string.match(effect(def.id, owned + 1), "[%d%.]+$")}`
				Kit.setButton(button, `$ {Kit.number(price)}`, if profile.cash >= price then C.green else C.grey)
			else
				change.Text = effect(def.id, owned)
				Kit.setButton(button, "MAX", C.yellow)
			end
		end)
	end
end

local function daily(holder: Instance, claim: () -> ())
	local panel, content = Kit.panel(holder, "DAILY REWARD", C.purple, 910, 400, Menus.close)
	panels.Daily = panel
	local count = #Config.DAILY_REWARDS
	local caption = Kit.text(content, "", 21, UDim2.new(1, 0, 0, 30), UDim2.fromOffset(0, 0))
	local boxes: { { frame: Frame, tick: TextLabel } } = {}
	for index, reward in Config.DAILY_REWARDS do
		local last = index == count
		local card = Kit.box(content, UDim2.fromOffset(112, 176), UDim2.fromOffset((index - 1) * 125, 42), C.sand)
		Kit.round(card, 16)
		Kit.outline(card, 4)
		Kit.text(card, `Day {index}`, 21, UDim2.new(1, 0, 0, 32), UDim2.fromOffset(0, 6))
		Kit.text(card, if last then "🚐" elseif index > 3 then "💰" else "💵", 44, UDim2.new(1, 0, 0, 60), UDim2.fromOffset(0, 42))
		Kit.text(card, `${Kit.number(reward)}`, 23, UDim2.new(1, 0, 0, 28), UDim2.fromOffset(0, 106))
		if last then
			Kit.text(card, "+ GOLD VAN", 15, UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 138), Color3.fromRGB(186, 110, 10))
		end
		local tick = Kit.text(card, "✓", 84, UDim2.fromScale(1, 1), UDim2.new(), C.green, { Visible = false, ZIndex = 3 })
		Kit.outline(tick, 4)
		table.insert(boxes, { frame = card, tick = tick })
	end
	local button = Kit.button(content, "CLAIM", 30, UDim2.fromOffset(260, 66), UDim2.new(0.5, 0, 1, -72), C.green, claim, { AnchorPoint = Vector2.new(0.5, 0) })
	table.insert(refreshers, function(profile)
		local slot = if profile.streak > 0 then Daily.slot(profile.streak, count) else 0
		for index, entry in boxes do
			local claimed = index < slot or (index == slot and not profile.canClaim)
			entry.tick.Visible = claimed
			entry.frame.BackgroundColor3 = if index == slot and profile.canClaim then C.yellow elseif claimed then Color3.fromRGB(206, 232, 198) else C.sand
		end
		caption.Text = if profile.canClaim then "Come back every day. Miss one and it starts again." else `{profile.streak} day streak! Come back tomorrow for the next one.`
		Kit.setButton(button, if profile.canClaim then "CLAIM" else "CLAIMED", if profile.canClaim then C.green else C.grey)
		button.Interactable = profile.canClaim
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
	Kit.fit(gui, holder, 1100, 560)
	levels(holder, actions.pick, actions.buyLevel)
	garage(holder, actions.buy)
	daily(holder, actions.claim)
end

return Menus
