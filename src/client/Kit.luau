--!strict
-- The look every menu shares: chunky, bright, thick dark outlines.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local rgb = Color3.fromRGB

local Kit = {}

Kit.color = {
	ink = rgb(44, 32, 66),
	cream = rgb(255, 246, 228),
	sand = rgb(240, 222, 190),
	white = rgb(255, 255, 255),
	orange = rgb(255, 138, 51),
	yellow = rgb(255, 204, 60),
	green = rgb(88, 200, 96),
	blue = rgb(72, 156, 255),
	red = rgb(242, 84, 84),
	purple = rgb(168, 104, 240),
	grey = rgb(170, 164, 184),
}
Kit.font = Enum.Font.FredokaOne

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

function Kit.text(parent: Instance?, text: string, textSize: number, size: UDim2, position: UDim2, color: Color3?, props: Props?): TextLabel
	local label = Kit.make("TextLabel", {
		Size = size,
		Position = position,
		BackgroundTransparency = 1,
		Font = Kit.font,
		Text = text,
		TextSize = textSize,
		TextColor3 = color or Kit.color.ink,
		TextWrapped = true,
	})
	for key, value in props or {} do
		label[key] = value
	end
	label.Parent = parent
	return label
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

-- A button with a dark lip under it that sinks when pressed.
function Kit.button(parent: Instance?, text: string, textSize: number, size: UDim2, position: UDim2, color: Color3, action: () -> (), props: Props?): TextButton
	local button = Kit.make("TextButton", {
		Size = size,
		Position = position,
		BackgroundColor3 = color,
		AutoButtonColor = false,
		Font = Kit.font,
		Text = "",
		BorderSizePixel = 0,
	})
	for key, value in props or {} do
		button[key] = value
	end
	Kit.round(button, 14)
	Kit.outline(button, 3)
	Kit.make("UIGradient", { Rotation = 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, rgb(255, 255, 255)), ColorSequenceKeypoint.new(0.8, rgb(236, 236, 236)),
		ColorSequenceKeypoint.new(0.83, rgb(170, 170, 170)), ColorSequenceKeypoint.new(1, rgb(170, 170, 170)),
	}) }, button)
	local label = Kit.text(button, text, textSize, UDim2.new(1, -12, 0.84, 0), UDim2.fromOffset(6, 0), Kit.color.white, { Name = "Label" })
	Kit.outline(label, 2)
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

function Kit.setButton(button: TextButton, text: string, color: Color3)
	(button:FindFirstChild("Label") :: TextLabel).Text = text
	button.BackgroundColor3 = color
end

function Kit.pop(object: GuiObject, from: number?)
	local scale = object:FindFirstChildOfClass("UIScale") or Kit.make("UIScale", {}, object)
	scale.Scale = from or 0.7
	TweenService:Create(scale, POP, { Scale = 1 }):Play()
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
		local star = Kit.text(row, "★", size, UDim2.fromOffset(size * 1.1, size), UDim2.fromOffset((i - 1) * size * 1.1, 0), if i <= count then Kit.color.yellow else rgb(196, 186, 206), { Name = `Star{i}` })
		Kit.outline(star, math.max(2, size / 14))
	end
	return row
end

-- A titled panel with a close button. Returns the panel and its content area.
function Kit.panel(parent: Instance, title: string, color: Color3, width: number, height: number, close: (() -> ())?): (Frame, Frame)
	local panel = Kit.box(parent, UDim2.fromOffset(width, height), UDim2.fromScale(0.5, 0.52), Kit.color.cream, { AnchorPoint = Vector2.new(0.5, 0.5), Visible = false, Active = true })
	Kit.round(panel, 26)
	Kit.outline(panel, 5)
	local ribbon = Kit.box(panel, UDim2.new(0, math.min(420, width - 120), 0, 64), UDim2.new(0.5, 0, 0, -30), color, { AnchorPoint = Vector2.new(0.5, 0) })
	Kit.round(ribbon, 20)
	Kit.outline(ribbon, 5)
	local heading = Kit.text(ribbon, title, 34, UDim2.fromScale(1, 1), UDim2.new(), Kit.color.white, { Name = "Title" })
	Kit.outline(heading, 3)
	if close then
		Kit.button(panel, "X", 26, UDim2.fromOffset(52, 52), UDim2.new(1, -34, 0, -18), Kit.color.red, close)
	end
	local content = Kit.box(panel, UDim2.new(1, -48, 1, -76), UDim2.fromOffset(24, 52), Kit.color.cream, { BackgroundTransparency = 1 })
	return panel, content
end

return Kit
