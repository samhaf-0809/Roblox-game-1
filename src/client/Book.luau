--!strict
-- The collection book menu: levels down the side, the four kinds along the top,
-- and a card for each thing. What isn't found yet is a black shape.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared:WaitForChild("Book"))
local Levels = require(Shared:WaitForChild("Levels"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Lane = require(script.Parent:WaitForChild("Lane"))

local C = Kit.color
local Book = {}

local COLORS: { [string]: Color3 } = { normal = C.blue, golden = C.yellow, giant = C.green, rainbow = C.white }
local ACROSS, WIDE, TALL = 5, 146, 164

local latest: Rules.Found = {}
local seen: number? = nil -- how much was in it when last looked at

local function filled(found: Rules.Found): number
	local count = 0
	for page in Rules.pages do
		for _, kind in Rules.kinds do
			count += Rules.count(found, page, kind)
		end
	end
	return count
end

-- Whether something has gone in since the book was last open.
function Book.unseen(): boolean
	return seen ~= nil and filled(latest) > seen
end

-- Returns the panel and what to do whenever the profile changes.
function Book.build(holder: Instance, close: () -> ()): (Frame, (any) -> ())
	local panel, content = Kit.panel(holder, "Collection Book", "book", C.red, 1010, 572, close)
	local page, kind = 1, Rules.kinds[1]
	local header = panel:FindFirstChild("Header") :: Frame
	local boost = Kit.text(header, "", 25, UDim2.fromOffset(390, 44), UDim2.new(1, -470, 0, 10), C.yellow, { TextXAlignment = Enum.TextXAlignment.Right })
	local cards = Kit.box(content, UDim2.fromOffset(770, 344), UDim2.fromOffset(204, 82), C.ink, { BackgroundTransparency = 1 })
	local line = Kit.text(content, "", 21, UDim2.fromOffset(770, 34), UDim2.fromOffset(204, 436), C.white)
	local drawn = ""

	local levels: { { button: TextButton, count: TextLabel } } = {}
	local kinds: { { button: TextButton, count: TextLabel } } = {}

	local function draw()
		for index, level in levels do
			local found = 0
			for _, each in Rules.kinds do
				found += Rules.count(latest, index, each)
			end
			local all = #Rules.pages[index] * #Rules.kinds
			level.count.Text = `{found}/{all}`
			level.count.TextColor3 = if found == all then C.yellow else C.white
			level.button.BackgroundColor3 = if index == page then C.orange else C.grey
		end
		local size = #Rules.pages[page]
		for index, tab in kinds do
			local each = Rules.kinds[index]
			local count = Rules.count(latest, page, each)
			tab.count.Text = if count == size then `✓ +{each.boost}% PAY` else `{count}/{size}`
			tab.count.TextColor3 = if count == size then C.yellow else C.white
			tab.button.BackgroundColor3 = if each == kind then C.orange else C.grey
		end
		boost.Text = `{filled(latest)}/{Rules.total} found   +{math.round((Rules.boost(latest) - 1) * 100)}% pay`
		line.Text = if Rules.isFull(latest, page, kind)
			then `Page finished! All your runs pay {kind.boost}% more, forever`
			else `Deliver {if kind.id == "normal" then "everything" else `every {kind.name} one`} on this page for +{kind.boost}% pay forever`

		local now = `{page} {kind.id}`
		for _, name in Rules.pages[page] do
			now ..= if Rules.has(latest, name, kind) then " 1" else " 0"
		end
		if now == drawn then
			return -- the pictures take a moment to make
		end
		drawn = now
		cards:ClearAllChildren()
		for index, name in Rules.pages[page] do
			local has = Rules.has(latest, name, kind)
			local at = UDim2.fromOffset((index - 1) % ACROSS * 156 + 2, (index - 1) // ACROSS * 176 + 2)
			local card = Kit.card(cards, WIDE, TALL, at, if has then COLORS[kind.id] else C.grey, if has and kind.id == "rainbow" then Kit.rainbow else nil)
			local picture = Kit.icon(card, Icons.cargo(name, kind.id), if kind.id == "giant" then 112 else 88, UDim2.new(0.5, 0, 0, 58), "?")
			if not has and picture:IsA("ViewportFrame") then
				picture.ImageColor3 = Color3.new(0, 0, 0)
				picture.ImageTransparency = 0.35
			end
			Kit.text(card, name, 19, UDim2.new(1, -12, 0, 26), UDim2.fromOffset(6, 108), C.white, { ZIndex = 3 })
			local reward = Rules.reward(name, kind)
			Kit.text(card, if has then "FOUND" else `FIRST ONE +${Kit.number(reward)}`, 15, UDim2.new(1, -12, 0, 22), UDim2.fromOffset(6, 136), if has then C.white else C.yellow, { ZIndex = 3 })
		end
	end

	local function look()
		if panel.Visible then
			seen = filled(latest)
			draw()
		end
	end

	-- A tab with its name on top and how much is found underneath.
	local function tab(on: Instance, width: number, height: number, at: UDim2, name: string, left: number, action: () -> ()): { button: TextButton, count: TextLabel }
		local button = Kit.button(on, "", 18, UDim2.fromOffset(width, height), at, C.grey, action)
		local align = { TextXAlignment = if left > 0 then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center }
		Kit.text(button, name, if left > 0 then 17 else 22, UDim2.new(1, -left - 12, 0.5, 0), UDim2.fromOffset(left + 6, 3), C.white, align)
		return { button = button, count = Kit.text(button, "", if left > 0 then 16 else 20, UDim2.new(1, -left - 12, 0.5, -6), UDim2.new(0, left + 6, 0.5, 2), C.white, align) }
	end
	local shelf = Kit.make("ScrollingFrame", {
		Size = UDim2.new(0, 206, 1, 8), Position = UDim2.fromOffset(-4, -4), BackgroundTransparency = 1, BorderSizePixel = 0,
		CanvasSize = UDim2.fromOffset(0, #Levels.list * 59 + 6), ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 6, ScrollBarImageColor3 = C.white,
	}, content) :: ScrollingFrame
	for index, level in Levels.list do
		levels[index] = tab(shelf, 184, 52, UDim2.fromOffset(6, (index - 1) * 59 + 6), level.name, 46, function()
			page = index
			look()
		end)
		Kit.icon(levels[index].button, Icons.theme[level.theme], 46, UDim2.fromOffset(26, 25), level.icon)
	end
	for index, each in Rules.kinds do
		kinds[index] = tab(content, 183, 66, UDim2.fromOffset(206 + (index - 1) * 195, 2), each.name, 0, function()
			kind = each
			look()
		end)
	end

	-- Open on the level you're playing.
	panel:GetPropertyChangedSignal("Visible"):Connect(function()
		if panel.Visible then
			page = Lane.own("Level") or 1
			shelf.CanvasPosition = Vector2.new(0, (page - 4) * 59)
			look()
		end
	end)

	return panel, function(profile)
		latest = profile.book
		seen = seen or filled(latest)
		look()
	end
end

return Book
