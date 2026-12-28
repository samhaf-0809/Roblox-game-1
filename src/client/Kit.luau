--!strict
-- The look every menu shares: white outlined text on bright studded panels.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Icons = require(script.Parent:WaitForChild("Icons"))

local rgb = Color3.fromRGB

local Kit = {}

Kit.color = {
	ink = rgb(14, 14, 24),
	panel = rgb(46, 48, 62),
	white = rgb(255, 255, 255),
	orange = rgb(255, 146, 22),
	yellow = rgb(255, 204, 34),
	green = rgb(92, 222, 28),
	blue = rgb(24, 162, 255),
	red = rgb(255, 44, 84),
	purple = rgb(166, 44, 255),
	pink = rgb(255, 84, 176),
	grey = rgb(132, 136, 152),
}
-- Phones and tablets, which get their own layout.
Kit.phone = UserInputService.PreferredInput == Enum.PreferredInput.Touch or (UserInputService.TouchEnabled and not UserInputService.MouseEnabled)
Kit.font = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
Kit.rainbow = ColorSequence.new({
	ColorSequenceKeypoint.new(0, rgb(178, 70, 255)), ColorSequenceKeypoint.new(0.25, rgb(255, 74, 160)), ColorSequenceKeypoint.new(0.5, rgb(255, 170, 40)),
	ColorSequenceKeypoint.new(0.75, rgb(110, 226, 60)), ColorSequenceKeypoint.new(1, rgb(40, 180, 255)),
})

local POP = TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local QUICK = TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

type Props = { [string]: any }

function Kit.make(class: string, props: Props, parent: Instance?): any
	local object = Instance.new(class :: any) :: any
	for key, value in props do
		object[key] = value
	end
	if parent then
		object.Parent = parent
	end
	return object
end

function Kit.round(object: GuiObject, radius: number)
	Kit.make("UICorner", { CornerRadius = UDim.new(0, radius) }, object)
end

function Kit.outline(object: GuiObject, thickness: number, color: Color3?)
	Kit.make("UIStroke", {
		Color = color or Kit.color.ink,
		Thickness = thickness,
		ApplyStrokeMode = if object:IsA("TextLabel") then Enum.ApplyStrokeMode.Contextual else Enum.ApplyStrokeMode.Border,
	}, object)
end

function Kit.box(parent: Instance?, size: UDim2, position: UDim2, color: Color3, props: Props?): Frame
	local frame = Kit.make("Frame", { Size = size, Position = position, BackgroundColor3 = color, BorderSizePixel = 0 })
	for key, value in props or {} do
		frame[key] = value
	end
	frame.Parent = parent
	return frame
end

-- White, outlined, and shrinks to fit its box.
function Kit.text(parent: Instance?, text: string, textSize: number, size: UDim2, position: UDim2, color: Color3?, props: Props?): TextLabel
	local label = Kit.make("TextLabel", {
		Size = size,
		Position = position,
		BackgroundTransparency = 1,
		FontFace = Kit.font,
		Text = text,
		TextSize = textSize,
		TextScaled = true,
		TextColor3 = color or Kit.color.white,
		TextWrapped = true,
	})
	for key, value in props or {} do
		label[key] = value
	end
	-- On phones small print may grow into whatever room its box has.
	local most = if Kit.phone and textSize < 22 then math.min(22, textSize * 1.3) else textSize
	Kit.make("UITextSizeConstraint", { MaxTextSize = most, MinTextSize = 6 }, label)
	-- Relative to the letters, so it stays in proportion on small phones.
	Kit.make("UIStroke", { Color = Kit.color.ink, Thickness = 0.095, StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize }, label)
	label.Parent = parent
	return label
end

-- Studs, a glossy sweep and top-to-bottom shading over a coloured surface.
-- Goes on before anything else, so the contents sit on top.
function Kit.surface(object: GuiObject, width: number, height: number, radius: number, colors: ColorSequence?)
	Kit.make("UIGradient", {
		Rotation = if colors then 35 else 90,
		Color = colors or ColorSequence.new(rgb(255, 255, 255), rgb(196, 188, 208)),
	}, object)
	local clip = Kit.make("Frame", { Name = "Studs", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 0 }, object)
	local step = 20
	for y = 0, math.ceil(height / step) - 1 do
		-- One wide row of studs is one label, which is far cheaper than a frame per stud.
		local row = string.rep("● ", math.ceil(width / 15) + 1)
		for _, layer in { { 1.5, Kit.color.ink, 0.82 }, { 0, Kit.color.white, 0.86 } } do
			Kit.make("TextLabel", {
				BackgroundTransparency = 1, Font = Enum.Font.SourceSans, Text = row, TextSize = 26, TextWrapped = false,
				TextColor3 = layer[2], TextTransparency = layer[3], TextXAlignment = Enum.TextXAlignment.Left,
				Size = UDim2.new(1, 0, 0, step), Position = UDim2.fromOffset(3, y * step + (layer[1] :: number)), ZIndex = 0,
			}, clip)
		end
	end
	local gloss = Kit.make("Frame", { Name = "Gloss", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Kit.color.white, BorderSizePixel = 0, ZIndex = 0 }, object)
	Kit.round(gloss, radius)
	Kit.make("UIGradient", { Rotation = 25, Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.28, 1), NumberSequenceKeypoint.new(0.29, 0.78), NumberSequenceKeypoint.new(0.45, 0.78),
		NumberSequenceKeypoint.new(0.46, 1), NumberSequenceKeypoint.new(0.52, 1), NumberSequenceKeypoint.new(0.53, 0.84), NumberSequenceKeypoint.new(0.58, 0.84),
		NumberSequenceKeypoint.new(0.59, 1), NumberSequenceKeypoint.new(1, 1),
	}) }, gloss)
end

-- One of our 3D icons, or an emoji when there is no model for it yet.
function Kit.icon(parent: Instance?, name: string?, size: number, position: UDim2, fallback: string?, props: Props?): GuiObject
	local icon: any
	if name and Icons.has(name) then
		icon = Icons.make(name)
	else
		icon = Kit.make("TextLabel", { BackgroundTransparency = 1, Text = fallback or "?", TextScaled = true, FontFace = Kit.font })
	end
	icon.Name = "Icon"
	icon.Size = UDim2.fromOffset(size, size)
	icon.Position = position
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	for key, value in props or {} do
		icon[key] = value
	end
	icon.Parent = parent
	return icon
end

-- A bright studded card with a dark border.
function Kit.card(parent: Instance?, width: number, height: number, position: UDim2, color: Color3, colors: ColorSequence?): Frame
	local card = Kit.box(nil, UDim2.fromOffset(width, height), position, if colors then Kit.color.white else color)
	Kit.surface(card, width, height, 8, colors)
	Kit.round(card, 8)
	Kit.outline(card, 4)
	card.Parent = parent
	return card
end

-- A dark bar that fills up. Returns the bar and its fill.
function Kit.meter(parent: Instance?, size: UDim2, position: UDim2, color: Color3): (Frame, Frame)
	local bar = Kit.box(parent, size, position, Kit.color.panel)
	Kit.round(bar, 7)
	Kit.outline(bar, 4)
	local fill = Kit.box(bar, UDim2.fromScale(0, 1), UDim2.new(), color)
	Kit.round(fill, 7)
	Kit.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(255, 255, 255), rgb(190, 184, 206)) }, fill)
	return bar, fill
end

local sounds: { [string]: Sound } = {}
function Kit.play(name: string, pitch: number?)
	local sound = sounds[name]
	if not sound then
		sound = Kit.make("Sound", { SoundId = (Config.SOUNDS :: any)[name], Volume = 0.5 }, SoundService)
		sounds[name] = sound
	end
	sound.PlaybackSpeed = pitch or 1
	sound:Play()
end

-- A glossy button that grows on hover and sinks when pressed.
function Kit.button(parent: Instance?, text: string, textSize: number, size: UDim2, position: UDim2, color: Color3, action: () -> (), props: Props?): TextButton
	local button = Kit.make("TextButton", {
		Size = size,
		Position = position,
		BackgroundColor3 = color,
		AutoButtonColor = false,
		Text = "",
		BorderSizePixel = 0,
	})
	for key, value in props or {} do
		button[key] = value
	end
	Kit.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(255, 255, 255), rgb(178, 170, 196)) }, button)
	Kit.round(button, 7)
	Kit.outline(button, 4)
	-- A lighter line just inside the border.
	local shine = Kit.box(button, UDim2.new(1, -6, 1, -6), UDim2.fromOffset(3, 3), Kit.color.white, { BackgroundTransparency = 0.88, Name = "Shine", ZIndex = 0 })
	Kit.round(shine, 5)
	Kit.make("UIStroke", { Color = Kit.color.white, Transparency = 0.55, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, shine)
	Kit.text(button, text, textSize, UDim2.new(1, -14, 1, -8), UDim2.fromOffset(7, 4), Kit.color.white, { Name = "Label" })
	local scale = Kit.make("UIScale", {}, button)
	local function to(value: number)
		TweenService:Create(scale, QUICK, { Scale = value }):Play()
	end
	button.MouseEnter:Connect(function()
		to(1.04)
	end)
	button.MouseLeave:Connect(function()
		to(1)
	end)
	button.MouseButton1Down:Connect(function()
		to(0.93)
	end)
	button.MouseButton1Up:Connect(function()
		to(1.04)
	end)
	button.Activated:Connect(function()
		Kit.play("click")
		action()
	end)
	button.Parent = parent
	return button
end

-- A square picture button with its name along the bottom.
function Kit.tile(parent: Instance?, name: string, icon: string, size: number, color: Color3, action: () -> (), props: Props?): TextButton
	local tile = Kit.button(parent, name, 19, UDim2.fromOffset(size, size), UDim2.new(), color, action, props)
	Kit.surface(tile, size, size, 7)
	local label = tile:FindFirstChild("Label") :: TextLabel
	label.Size = UDim2.new(1, 4, 0, 26)
	label.Position = UDim2.new(0, -2, 1, -27)
	label.ZIndex = 3
	local picture = Kit.icon(tile, icon, size * 0.78, UDim2.fromScale(0.5, 0.42), nil, { ZIndex = 2 })
	tile.MouseEnter:Connect(function()
		TweenService:Create(picture, POP, { Rotation = -9 }):Play()
	end)
	tile.MouseLeave:Connect(function()
		TweenService:Create(picture, POP, { Rotation = 0 }):Play()
	end)
	return tile
end

-- Makes something worth pressing glow (or wiggle, if it isn't a button) until
-- it is turned off. Never resizes text, which is slow to do every frame.
local pulses: { [GuiObject]: Tween } = {}
function Kit.pulse(object: GuiObject, on: boolean)
	local running = pulses[object]
	if on == (running ~= nil) then
		return
	end
	local shine = object:FindFirstChild("Shine") :: Frame?
	if running then
		running:Cancel()
		pulses[object] = nil
		if shine then
			shine.BackgroundTransparency = 0.88
		else
			object.Rotation = 0
		end
		return
	end
	if not shine then
		object.Rotation = -14
	end
	local tween = TweenService:Create(shine or object, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), if shine then { BackgroundTransparency = 0.45 } else { Rotation = 14 })
	pulses[object] = tween
	tween:Play()
	object.Destroying:Once(function()
		tween:Cancel()
		pulses[object] = nil
	end)
end

function Kit.setButton(button: TextButton, text: string, color: Color3)
	(button:FindFirstChild("Label") :: TextLabel).Text = text
	button.BackgroundColor3 = color
end

function Kit.pop(object: GuiObject, from: number?)
	local scale = object:FindFirstChildOfClass("UIScale") or Kit.make("UIScale", {}, object)
	scale.Scale = from or 0.7
	TweenService:Create(scale, POP, { Scale = 1 }):Play()
end

-- Bounces a panel up into place. It moves rather than grows, because resizing
-- would redraw every 3D icon on it each frame and they'd show up late.
function Kit.rise(panel: GuiObject)
	local home = UDim2.fromScale(0.5, 0.53)
	panel.Position = home + UDim2.fromOffset(0, 90)
	TweenService:Create(panel, POP, { Position = home }):Play()
end

-- Menus are laid out at one size, then shrunk to fit the screen.
function Kit.fit(gui: ScreenGui, holder: GuiObject, width: number, height: number)
	local scale = Kit.make("UIScale", {}, holder)
	local function update()
		local screen = gui.AbsoluteSize
		scale.Scale = math.clamp(math.min(screen.X / width, screen.Y / height), 0.4, 1.25)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
	update()
end

-- 1234567 becomes 1,234,567.
function Kit.number(value: number): string
	local text = tostring(math.floor(value + 0.5))
	local result, count = text, 1
	while count > 0 do
		result, count = string.gsub(result, "^(-?%d+)(%d%d%d)", "%1,%2")
	end
	return result
end

function Kit.stars(parent: Instance?, count: number, size: number, position: UDim2): Frame
	local row = Kit.box(parent, UDim2.fromOffset(size * 3.3, size), position, Kit.color.white, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0) })
	for i = 1, 3 do
		Kit.text(row, "★", size, UDim2.fromOffset(size * 1.1, size), UDim2.fromOffset((i - 1) * size * 1.1, 0), if i <= count then Kit.color.yellow else rgb(96, 98, 116), { Name = `Star{i}`, TextScaled = false })
	end
	return row
end

-- A see-through dark panel under a bright title bar, with an icon that pokes
-- out of the corner. Returns the panel and its content area.
function Kit.panel(parent: Instance, title: string, icon: string, color: Color3, width: number, height: number, close: (() -> ())?): (Frame, Frame)
	local panel = Kit.box(parent, UDim2.fromOffset(width, height), UDim2.fromScale(0.5, 0.53), Kit.color.panel, { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 0.18, Visible = false, Active = true })
	Kit.round(panel, 8)
	Kit.outline(panel, 5)
	local inner = Kit.box(panel, UDim2.new(1, -10, 1, -74), UDim2.fromOffset(5, 69), Kit.color.ink, { BackgroundTransparency = 1 })
	Kit.round(inner, 6)
	Kit.outline(inner, 2, rgb(134, 138, 156))
	local header = Kit.card(panel, width, 64, UDim2.new(), color)
	header.Name = "Header"
	Kit.text(header, title, 38, UDim2.new(1, -190, 1, -8), UDim2.fromOffset(88, 4), Kit.color.white, { Name = "Title", TextXAlignment = Enum.TextXAlignment.Left })
	Kit.icon(header, icon, 104, UDim2.fromOffset(28, 24), nil, { Rotation = -8, ZIndex = 4 })
	if close then
		local cross = Kit.button(header, "X", 30, UDim2.fromOffset(50, 46), UDim2.new(1, -60, 0, 9), Kit.color.red, close)
		if Kit.phone then
			-- Easier to hit with a thumb than it looks.
			local reach = Kit.make("TextButton", { Size = UDim2.new(1, 30, 1, 40), Position = UDim2.fromOffset(-4, -22), BackgroundTransparency = 1, Text = "", ZIndex = 6 }, cross) :: TextButton
			reach.Activated:Connect(close)
		end
	end
	local content = Kit.box(panel, UDim2.new(1, -36, 1, -100), UDim2.fromOffset(18, 84), Kit.color.ink, { BackgroundTransparency = 1 })
	return panel, content
end

return Kit
