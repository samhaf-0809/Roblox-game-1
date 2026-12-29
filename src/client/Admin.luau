--!strict
-- The owner's test controls. The server checks who is asking, not this.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EventKinds = require(Shared:WaitForChild("EventKinds"))
local Levels = require(Shared:WaitForChild("Levels"))
local Powerups = require(Shared:WaitForChild("Powerups"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))
local Vehicles = require(Shared:WaitForChild("Vehicles"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local C = Kit.color
local Admin = {}

type Choice = { text: string, ask: string, color: Color3? }

local LEFT, WIDE, TALL = 118, 856, 47

-- Returns what to do whenever the profile changes.
function Admin.build(holder: Instance, close: () -> (), ask: (string) -> ()): (Frame, (any) -> ())
	local panel, content = Kit.panel(holder, "Admin (test mode)", "wrench", C.red, 1010, 572, close)
	local owned: { [string]: TextButton } = {}
	local line = 0

	local function row(title: string, color: Color3, choices: { Choice })
		Kit.text(content, title, 20, UDim2.fromOffset(LEFT - 10, TALL - 9), UDim2.fromOffset(0, line * TALL + 2), C.white, { TextXAlignment = Enum.TextXAlignment.Left })
		local each = WIDE / #choices
		for index, choice in choices do
			local button = Kit.button(content, choice.text, 17, UDim2.fromOffset(each - 8, TALL - 9), UDim2.fromOffset(LEFT + (index - 1) * each, line * TALL + 2), choice.color or color, function()
				ask(choice.ask)
			end)
			owned[choice.ask] = button
		end
		line += 1
	end

	row("Cash", C.green, {
		{ text = "+$1,000", ask = "cash:1000" }, { text = "+$100,000", ask = "cash:100000" },
		{ text = "+$10 million", ask = "cash:10000000" }, { text = "+$100 million", ask = "cash:100000000" }, { text = "Set to $0", ask = "cash:0", color = C.grey },
	})
	local levels, roads, others, upgrades, events, powers = {}, {}, {}, {}, {}, {}
	for index in Levels.list do
		table.insert(levels, { text = tostring(index), ask = `level:{index}` })
	end
	for _, vehicle in Vehicles.list do
		table.insert(if Vehicles.worldOf(vehicle) == "land" then roads else others, { text = vehicle.name, ask = `vehicle:{vehicle.id}` })
	end
	for _, def in Upgrades.list do
		table.insert(upgrades, { text = def.name, ask = `upgrade:{def.id}` })
	end
	table.insert(upgrades, { text = "Max all", ask = "upgrade:all", color = C.green })
	table.insert(upgrades, { text = "None", ask = "upgrade:none", color = C.grey })
	for _, kind in EventKinds.list do
		table.insert(events, { text = kind.name, ask = `event:{kind.id}` })
	end
	table.insert(events, { text = "Stop event", ask = "event:none", color = C.grey })
	for _, kind in Powerups.list do
		table.insert(powers, { text = `{kind.name} on next drive`, ask = `power:{kind.id}` })
	end
	row("Go to level", C.blue, levels)
	row("Drive", C.purple, roads)
	row("At sea, space", C.purple, others)
	row("Upgrades", C.orange, upgrades)
	row("New cargo", C.pink, {
		{ text = "Swap now", ask = "depot:" }, { text = "With golden", ask = "depot:golden" }, { text = "With rainbow", ask = "depot:rainbow" },
		{ text = "With giant", ask = "depot:giant" }, { text = "With all three", ask = "depot:giant rainbow golden" }, { text = "Big, lift alone", ask = "depot:big" },
	})
	row("Event", C.blue, events)
	row("Power-up", C.green, powers)
	row("Robux shop", C.green, {
		{ text = "", ask = "passes" },
		{ text = "2x Cash on/off", ask = "shop:double" }, { text = "VIP on/off", ask = "shop:vip" }, { text = "Give starter pack", ask = "shop:starter" },
		{ text = "Trolley on/off", ask = "shop:trolley" }, { text = "Pirate on/off", ask = "shop:pirate" }, { text = "Rocket on/off", ask = "shop:hover" },
	})
	row("Save", C.orange, {
		{ text = "Start as a new player", ask = "fresh" }, { text = "Daily reward ready", ask = "daily" }, { text = "Fill this book page", ask = "book:all" },
		{ text = "Finish all jobs", ask = "jobs:done" }, { text = "New jobs", ask = "jobs:new" },
		{ text = "Put my real save back", ask = "restore", color = C.red },
	})

	local me = Players.LocalPlayer
	local function passes()
		local off = me:GetAttribute("PassesOff") == true
		Kit.setButton(owned.passes, if off then "My passes: OFF" else "My passes: ON", if off then C.red else C.blue)
	end
	me:GetAttributeChangedSignal("PassesOff"):Connect(passes)
	passes()

	return panel, function(profile)
		for _, def in Upgrades.list do
			local button = owned[`upgrade:{def.id}`]
			local count = profile.upgrades[def.id] or 0
			Kit.setButton(button, `{def.name} {count}/{def.max}`, if count > 0 then C.orange else C.grey)
		end
	end
end

return Admin
