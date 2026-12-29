--!strict
-- Rearranges the HUD for touch screens, so the middle stays clear: menu buttons down the
-- left edge, news down the right, progress in the strip beside Roblox's own buttons, and
-- the tools next to the jump button. Computers keep the layout Hud builds.
local GuiService = game:GetService("GuiService")

local Kit = require(script.Parent:WaitForChild("Kit"))
local Lane = require(script.Parent:WaitForChild("Lane"))

local C = Kit.color
local Phone = {}

export type Parts = {
	tiles: { TextButton }, -- in the order they go down the side
	cash: Frame,
	streak: TextLabel,
	packing: Frame,
	goal: Frame,
	load: TextLabel,
	orders: { TextLabel },
	driving: Frame,
	track: Frame,
	trackIcons: { GuiObject },
	driveIcons: { GuiObject },
	driveLoad: TextLabel,
	times: TextLabel,
	earned: TextLabel,
	power: TextLabel,
	tools: Frame,
	right: Frame,
	dial: Frame,
	helping: TextLabel,
	toast: TextLabel,
	pill: TextLabel,
	waiting: TextLabel,
	swap: TextLabel,
	luck: Frame,
	rare: TextLabel,
}

local STRIP = 58 -- how tall Roblox's bar along the top is
local COLUMN = 176
local clear = { BackgroundTransparency = 1 }

local function resize(label: TextLabel, textSize: number, size: UDim2)
	label.Size = size
	label.TextSize = textSize;
	(label:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint).MaxTextSize = textSize
end

function Phone.lay(gui: ScreenGui, parts: Parts)
	-- Each group is laid out for one size of phone, then scaled to this one.
	local groups: { { scale: UIScale, by: number } } = {}
	local function group(size: UDim2, position: UDim2, anchor: Vector2, by: number?): Frame
		local frame = Kit.box(gui, size, position, C.ink, { BackgroundTransparency = 1, AnchorPoint = anchor })
		table.insert(groups, { scale = Kit.make("UIScale", {}, frame), by = by or 1 })
		return frame
	end

	-- Hud has already set the buttons out two across; the shop's side goes by the jump button.
	local side = group(UDim2.fromOffset(190, 380), UDim2.fromOffset(2, 6), Vector2.zero, 0.58)
	for _, tile in parts.tiles do
		tile.Parent = side
	end

	-- The strip along the top.
	local strip = group(UDim2.fromOffset(500, STRIP), UDim2.new(), Vector2.zero)
	for _, phase in { parts.packing, parts.driving } do
		phase.Parent = strip
	end
	parts.goal.Size, parts.goal.Position = UDim2.new(1, -170, 0, 24), UDim2.fromOffset(4, 8)
	parts.load.Size, parts.load.Position = UDim2.new(1, -170, 0, 19), UDim2.fromOffset(4, 36)
	local money = Kit.box(parts.packing, UDim2.fromOffset(250, 48), UDim2.new(1, 0, 0, 8), C.ink, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0) })
	Kit.make("UIScale", { Scale = 0.62 }, money)
	parts.cash.Parent = money
	parts.cash.Position = UDim2.new()
	parts.track.Size, parts.track.Position = UDim2.new(1, -200, 0, 15), UDim2.fromOffset(20, 24)
	for _, icon in parts.trackIcons do
		icon.Size = UDim2.fromOffset(36, 36)
	end
	for _, icon in parts.driveIcons do
		icon.Visible = false
	end
	resize(parts.earned, 28, UDim2.fromOffset(150, 32))
	parts.earned.AnchorPoint, parts.earned.Position = Vector2.new(1, 0), UDim2.new(1, 0, 0, 14)
	parts.earned.TextXAlignment = Enum.TextXAlignment.Right

	-- Down the right: whatever there is to say, with no gaps.
	local column = group(UDim2.fromOffset(COLUMN, 230), UDim2.new(1, -2, 0, 6), Vector2.new(1, 0))
	column.ZIndex = 6 -- its luck explanation goes over everything
	column.AutomaticSize, column.Size = Enum.AutomaticSize.Y, UDim2.fromOffset(COLUMN + 10, 0)
	column.BackgroundTransparency = 0
	Kit.round(column, 8)
	-- Dark behind the words, fading away towards the middle.
	Kit.make("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.35, 0.4), NumberSequenceKeypoint.new(1, 0.25) }) }, column)
	Kit.make("UIPadding", { PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5), PaddingRight = UDim.new(0, 5) }, column)
	Kit.make("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, column)
	local lines: { { label: TextLabel, phase: string? } } = {}
	local function line(label: TextLabel, order: number, textSize: number, height: number, phase: string?, ours: boolean?)
		resize(label, textSize, UDim2.fromOffset(COLUMN, height))
		label.LayoutOrder = order
		label.TextXAlignment, label.TextYAlignment = Enum.TextXAlignment.Right, Enum.TextYAlignment.Top
		label.Parent = column
		if ours ~= false then
			table.insert(lines, { label = label, phase = phase })
		end
	end
	line(parts.pill, 1, 15, 18, nil, false)
	line(parts.waiting, 2, 14, 17, nil, false)
	line(parts.driveLoad, 3, 15, 18, "Driving")
	line(parts.times, 4, 15, 18, "Driving")
	line(parts.orders[1], 5, 14, 34, "Packing")
	line(parts.orders[2], 5, 14, 34, "Driving")
	line(parts.power, 6, 15, 18, "Driving")
	line(parts.swap, 7, 14, 17, nil, false)
	local luck = Kit.box(column, UDim2.fromOffset(COLUMN, 27), UDim2.new(), C.ink, clear)
	luck.LayoutOrder = 8
	local fit = Kit.box(luck, UDim2.fromOffset(236, 44), UDim2.fromScale(1, 0), C.ink, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0) })
	Kit.make("UIScale", { Scale = 0.6 }, fit)
	parts.luck.Parent = fit
	parts.luck.Position = UDim2.new()
	line(parts.rare, 9, 14, 34, "Packing")
	line(parts.streak, 10, 13, 16, "Packing")

	-- Beside and above the jump button, which is bigger on tablets.
	for _, holder in { parts.tools, parts.dial } do
		(holder:FindFirstChildOfClass("UIScale") :: UIScale):Destroy() -- the groups do the scaling here
	end
	local tools = group(UDim2.fromOffset(170, 122), UDim2.new(), Vector2.one, 0.66)
	parts.tools.Parent = tools
	parts.tools.Size, parts.tools.Position, parts.tools.AnchorPoint = UDim2.fromScale(1, 1), UDim2.new(), Vector2.zero
	local list = parts.tools:FindFirstChildOfClass("UIListLayout") :: UIListLayout
	list.FillDirection, list.VerticalAlignment, list.Padding = Enum.FillDirection.Vertical, Enum.VerticalAlignment.Bottom, UDim.new(0, 12)
	local dial = group(UDim2.fromOffset(150, 96), UDim2.new(), Vector2.one, 0.6)
	parts.dial.Parent = dial
	parts.dial.Position, parts.dial.AnchorPoint = UDim2.new(), Vector2.zero

	-- Messages go under the strip, clear of your character.
	resize(parts.toast, 15, UDim2.fromOffset(0, 30))
	parts.toast.AnchorPoint = Vector2.new(0.5, 0)
	parts.toast.TextWrapped, parts.toast.AutomaticSize = true, Enum.AutomaticSize.XY
	local widest = Kit.make("UISizeConstraint", {}, parts.toast)
	resize(parts.helping, 14, UDim2.fromOffset(300, 18))
	parts.helping.Position = UDim2.new(0.5, 0, 1, -4)

	-- The shop and the owner's button, side by side above the jump button.
	local shopSide = group(parts.right.Size, UDim2.new(), Vector2.one, 0.58)
	parts.right.Parent = shopSide
	local fitted = parts.right:FindFirstChildOfClass("UIScale") :: UIScale
	fitted:Destroy()
	parts.right.Size, parts.right.Position, parts.right.AnchorPoint = UDim2.fromScale(1, 1), UDim2.new(), Vector2.zero

	local function update()
		local screen, free = gui.AbsoluteSize, GuiService.TopbarInset
		local scale = math.clamp(math.min(screen.X / 734, screen.Y / 330), 0.75, 1.5)
		for _, each in groups do
			each.scale.Scale = scale * each.by
		end
		local left = math.max(free.Min.X, 0) + 8
		-- On portrait phones the Roblox controls can leave less room than
		-- the cash counter alone needs. Give progress a full-width row.
		local narrow = screen.X - left < 380 * scale
		local below = if narrow then math.ceil(STRIP * scale) + 4 else math.max(0, STRIP * (scale - 1))
		-- Over the strip while a menu is open, so it never hides the menu's title.
		local menu = gui:GetAttribute("MenuOpen") == true
		parts.toast.Position = if narrow then UDim2.new(0.5, 0, 0, below) else UDim2.new(0.5, if menu then 40 else -20, 0, if menu then 12 - STRIP else 6 + below)
		widest.MaxSize = Vector2.new(if narrow then screen.X - 16 else screen.X - 270 * scale, 60)
		local offset = if narrow then below + 44 else below
		side.Position = UDim2.fromOffset(2, 6 + offset)
		column.Position = UDim2.new(1, -2, 0, 6 + (if narrow then offset else 0))
		strip.Position = if narrow then UDim2.fromOffset(4, 0) else UDim2.fromOffset(left, -STRIP + (STRIP - STRIP * math.min(scale, 1)) / 2)
		strip.Size = UDim2.fromOffset((screen.X - strip.Position.X.Offset - 4) / scale, STRIP)
		gui:SetAttribute("GuideOffset", if narrow then below + 4 else nil)
		local small = math.min(screen.X, screen.Y + STRIP) <= 500
		tools.Position = UDim2.new(1, if small then -105 else -182, 1, if small then -20 else -90)
		dial.Position = UDim2.new(1, if small then -14 else -65, 1, if small then -98 else -220)
		-- The shop shares the speedometer's spot: one shows while packing, the other while driving.
		shopSide.Position = dial.Position - UDim2.fromOffset(0, 8) -- clear of the buttons under it
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(update)
	gui:GetAttributeChangedSignal("MenuOpen"):Connect(update)
	update()

	local function show()
		local phase = Lane.get("Phase")
		local menu = gui:GetAttribute("MenuOpen") == true
		side.Visible = phase ~= "Driving" and phase ~= "Results" and not menu
		shopSide.Visible = side.Visible
		column.Visible = phase ~= "Results" and not menu
		tools.Visible, dial.Visible = not menu, not menu
		luck.Visible = parts.luck.Visible
		for _, each in lines do
			each.label.Visible = each.label.Text ~= "" and (each.phase == nil or each.phase == phase)
		end
	end
	for _, each in lines do
		each.label:GetPropertyChangedSignal("Text"):Connect(show)
	end
	parts.luck:GetPropertyChangedSignal("Visible"):Connect(show)
	Lane.changed:Connect(show)
	gui:GetAttributeChangedSignal("MenuOpen"):Connect(show)
	show()
end

return Phone
