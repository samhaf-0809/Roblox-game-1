--!strict
-- The Robux shop menu. It only opens Roblox's own buying window: the server decides what
-- anyone really has, and Roblox decides the price.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Levels = require(Shared:WaitForChild("Levels"))
local Items = require(Shared:WaitForChild("Shop"))
local Vehicles = require(Shared:WaitForChild("Vehicles"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local C = Kit.color
local me = Players.LocalPlayer
local Shop = {}

Shop.ROBUX = utf8.char(0xE002) -- Roblox's own sign for it

local GREEN = Color3.fromRGB(0, 190, 90)
local ICONS = { double = "cash", vip = "crown", starter = "gift" }
local COLORS = { double = C.green, vip = C.orange, starter = C.blue, trolley = C.pink, pirate = Color3.fromRGB(196, 110, 50), hover = Color3.fromRGB(24, 176, 196) }

local prices: { [string]: number } = {} -- in Robux, once Roblox has said
local closed: { [string]: boolean } = {} -- not for sale right now
local asked = false
local refreshers: { () -> () } = {}

-- Asks Roblox what everything costs, the first time somebody looks.
local function price()
	if asked then
		return
	end
	asked = true
	for _, item in Items.list do
		if item.id ~= 0 then
			task.spawn(function()
				local ok, info = pcall(function(): any
					return MarketplaceService:GetProductInfoAsync(item.id, if item.kind == "pass" then Enum.InfoType.GamePass else Enum.InfoType.Product)
				end)
				if ok and info then
					prices[item.key], closed[item.key] = info.PriceInRobux, not info.IsForSale
				else
					asked = false -- have another go next time
				end
				for _, refresh in refreshers do
					refresh()
				end
			end)
		end
	end
end

-- What a button that sells `item` says, and whether it can be pressed.
function Shop.offer(item: Items.Item, level: number): (string, Color3, boolean)
	local vehicle = Vehicles.find(item.vehicle)
	if item.id == 0 or closed[item.key] then
		return "COMING SOON", C.grey, false
	elseif vehicle and level < Levels.first[Vehicles.worldOf(vehicle)] then
		return `REACH LEVEL {Levels.first[Vehicles.worldOf(vehicle)]}`, C.grey, false
	end
	return if prices[item.key] then `{Shop.ROBUX} {Kit.number(prices[item.key])}` else "BUY", GREEN, true
end

-- Opens Roblox's buying window.
function Shop.buy(item: Items.Item)
	if item.id == 0 then
		return
	elseif item.kind == "pass" then
		MarketplaceService:PromptGamePassPurchase(me, item.id)
	else
		MarketplaceService:PromptProductPurchase(me, item.id)
	end
end

-- Runs `refresh` again whenever a price comes in.
function Shop.watch(refresh: () -> ())
	table.insert(refreshers, refresh)
end
Shop.price = price

function Shop.build(holder: Instance, close: () -> (), use: (string) -> ()): (Frame, (any) -> ())
	local panel, content = Kit.panel(holder, "Shop", "bag", GREEN, 1010, 572, close)
	local now: any = nil
	for index, item in Items.list do
		-- Three across, two down.
		local at = UDim2.fromOffset((index - 1) % 3 * 326, (index - 1) // 3 * 236 + 2)
		local card = Kit.card(content, 312, 224, at, COLORS[item.key], if item.key == "vip" then Kit.rainbow else nil)
		local vehicle = Vehicles.find(item.vehicle)
		Kit.icon(card, if vehicle then Icons.vehicle(vehicle) else ICONS[item.key], if vehicle then 142 else 108, UDim2.fromOffset(72, 78), if vehicle then vehicle.icon else nil)
		Kit.text(card, item.name, 27, UDim2.fromOffset(164, 34), UDim2.fromOffset(142, 10), C.yellow)
		Kit.text(card, item.blurb, 18, UDim2.fromOffset(160, 92), UDim2.fromOffset(144, 48))
		if vehicle then
			Kit.text(card, "SHOP ONLY", 17, UDim2.fromOffset(136, 20), UDim2.fromOffset(4, 136), C.yellow)
		end
		local button
		button = Kit.button(card, "", 27, UDim2.new(1, -24, 0, 50), UDim2.new(0, 12, 1, -60), GREEN, function()
			if vehicle and now and now.passes[item.key] then
				use(vehicle.id)
			else
				Shop.buy(item)
			end
		end)
		table.insert(refreshers, function()
			if not now then
				return
			end
			local text, color, on = Shop.offer(item, now.level)
			if now.passes[item.key] or (item.key == "starter" and now.starter) then
				text, color, on = "OWNED", C.orange, false
				if vehicle and now.level >= Levels.first[Vehicles.worldOf(vehicle)] then
					local using = now[Vehicles.slots[Vehicles.worldOf(vehicle)].key] == vehicle.id
					text, color, on = if using then "IN USE" else "USE", if using then C.grey else C.green, not using
				end
			elseif item.key == "starter" and not Items.starterFits(now) then
				text, color, on = "NEW PLAYERS ONLY", C.grey, false
			end
			Kit.setButton(button, text, color)
			button.Interactable = on
		end)
	end
	panel:GetPropertyChangedSignal("Visible"):Connect(function()
		if panel.Visible then
			price()
		end
	end)
	return panel, function(profile)
		now = profile
		for _, refresh in refreshers do
			refresh()
		end
	end
end

return Shop
