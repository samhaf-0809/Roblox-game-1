--!strict
-- The hourly, daily and weekly jobs menu.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared:WaitForChild("Jobs"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local C = Kit.color
local ICONS = { runs = "flag", things = "box", far = "map", orders = "clipboard", stars = "trophy", safe = "van", power = "bolt", rare = "stand", jobs = "calendar" } :: { [string]: string }
local WIDE, TALL, GAP = 312, 104, 19 -- of a card, and between the columns

local Jobs = {}

function Jobs.anyReady(state: Rules.State): boolean
	for _, entry in Rules.list(state) do
		if Rules.isReady(state, entry) then
			return true
		end
	end
	return false
end

local function countdown(seconds: number): string
	local hours = seconds // 3600
	if hours >= 24 then
		return `{hours // 24}d {hours % 24}h`
	elseif hours == 0 then
		return string.format("%02d:%02d", seconds // 60, seconds % 60)
	end
	return string.format("%02d:%02d:%02d", hours, seconds // 60 % 60, seconds % 60)
end

-- Written short, to fit on the button: $4,500, $300K, $3.6M.
local function cash(amount: number): string
	if amount >= 1e6 then
		return `${math.floor(amount / 1e4) / 100}M`
	elseif amount >= 1e4 then
		return `${math.floor(amount / 100) / 10}K`
	end
	return `${Kit.number(amount)}`
end

type Card = { frame: Frame, text: TextLabel, count: TextLabel, fill: Frame, button: TextButton, icon: GuiObject?, kind: string }

function Jobs.build(holder: Instance, close: () -> (), claim: (string) -> ()): (Frame, (state: Rules.State, level: number) -> ())
	local panel, content = Kit.panel(holder, "Jobs", "clipboard", C.orange, 1010, 470, close)
	local cards: { [string]: Card } = {}
	local clocks: { [Rules.Period]: TextLabel } = {}
	for column, about in { { "hour", "THIS HOUR", C.green }, { "day", "TODAY", C.blue }, { "week", "THIS WEEK", C.purple } } :: { { any } } do
		local period, title, color = about[1], about[2], about[3]
		local x = (column - 1) * (WIDE + GAP)
		Kit.text(content, title, 26, UDim2.fromOffset(150, 32), UDim2.fromOffset(x + 4, -4), C.white, { TextXAlignment = Enum.TextXAlignment.Left })
		clocks[period] = Kit.text(content, "", 20, UDim2.fromOffset(152, 32), UDim2.fromOffset(x + WIDE - 156, -4), C.yellow, { TextXAlignment = Enum.TextXAlignment.Right })
		for index = 1, 3 do
			local key = `{period}{index}`
			local frame = Kit.card(content, WIDE, TALL, UDim2.fromOffset(x, 34 + (index - 1) * (TALL + 10)), color)
			local text = Kit.text(frame, "", 20, UDim2.fromOffset(232, 50), UDim2.fromOffset(74, 4), C.white, { TextXAlignment = Enum.TextXAlignment.Left })
			local _, fill = Kit.meter(frame, UDim2.fromOffset(102, 26), UDim2.fromOffset(76, 65), C.yellow)
			local count = Kit.text(frame, "", 18, UDim2.fromOffset(96, 26), UDim2.fromOffset(79, 65), C.white, { ZIndex = 3 })
			local button = Kit.button(frame, "", 19, UDim2.fromOffset(118, 42), UDim2.fromOffset(187, 56), C.grey, function()
				claim(key)
			end)
			cards[key] = { frame = frame, text = text, count = count, fill = fill, button = button, icon = nil, kind = "" }
		end
	end

	task.spawn(function()
		while true do
			if panel.Visible then
				for period, seconds in Rules.secondsLeft(math.floor(workspace:GetServerTimeNow())) do
					clocks[period].Text = `New in {countdown(seconds)}`
				end
			end
			task.wait(0.5)
		end
	end)

	return panel, function(state, level)
		for _, entry in Rules.list(state) do
			local card, job = cards[entry.key], entry.job
			if card.kind ~= job.kind then
				card.kind = job.kind
				if card.icon then
					card.icon:Destroy()
				end
				card.icon = Kit.icon(card.frame, ICONS[job.kind], 62, UDim2.fromOffset(38, 52))
			end
			card.text.Text = job.text
			card.count.Text = `{Kit.number(entry.done)} / {Kit.number(job.need)}`
			card.fill.Size = UDim2.fromScale(entry.done / job.need, 1)
			card.fill.Visible = entry.done > 0
			local ready, reward = Rules.isReady(state, entry), cash(Rules.reward(job, level))
			if ready then
				Kit.setButton(card.button, `GET {reward}`, C.green)
			elseif state.claimed[entry.key] then
				Kit.setButton(card.button, "DONE!", C.orange)
			else
				Kit.setButton(card.button, `+{reward}`, C.grey)
			end
			card.button.Interactable = ready
			Kit.pulse(card.button, ready)
		end
	end
end

return Jobs
