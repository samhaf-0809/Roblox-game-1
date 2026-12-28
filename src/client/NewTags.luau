--!strict
-- A little book beside the price of anything at the depot that would fill a gap in
-- your collection book. The labels are the same for everybody but the book is your
-- own, so each player's screen adds these for itself.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Book = require(Shared:WaitForChild("Book"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local NewTags = {}

local found: Book.Found? = nil
local badges: { [Instance]: Frame } = {}

local function badge(label: TextLabel): Frame
	local price = string.match(label.Text, "\n(.*)") or ""
	local x = 0.4 - 0.028 * #price -- clear of the price, however long it is
	local spot = Kit.box(label, UDim2.fromScale(0.46, 0.46), UDim2.fromScale(x, 0.74), Kit.color.red, { Name = "New", AnchorPoint = Vector2.new(0.5, 0.5), SizeConstraint = Enum.SizeConstraint.RelativeYY })
	Kit.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, spot)
	Kit.make("UIStroke", { Color = Kit.color.ink, Thickness = 0.09, StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, spot)
	Kit.make("TextLabel", { Size = UDim2.fromScale(0.74, 0.74), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Text = "📖", TextScaled = true }, spot)
	return spot
end

local function show(model: Instance)
	local label = model:FindFirstChildWhichIsA("TextLabel", true)
	if not label or not found then
		return
	end
	-- Once the van sets off, the label is only there for cracks and lit fuses.
	local waiting = string.find(label.Text, "\n", 1, true) ~= nil
	local wanted = waiting and Book.isNew(found, model.Name, model:GetAttribute("Rare") :: string?)
	if wanted and not badges[model] then
		badges[model] = badge(label)
	end
	if badges[model] then
		badges[model].Visible = wanted
	end
end

function NewTags.setBook(book: Book.Found)
	found = book
	for _, model in CollectionService:GetTagged("Cargo") do
		show(model)
	end
end

function NewTags.start()
	local function added(model: Instance)
		local body = model:WaitForChild("Body", 10)
		local tag = body and body:WaitForChild("BillboardGui", 10)
		local label = tag and tag:WaitForChild("TextLabel", 10)
		if label then
			(label :: TextLabel):GetPropertyChangedSignal("Text"):Connect(function()
				show(model)
			end)
			show(model)
		end
	end
	CollectionService:GetInstanceAddedSignal("Cargo"):Connect(added)
	CollectionService:GetInstanceRemovedSignal("Cargo"):Connect(function(model)
		badges[model] = nil
	end)
	for _, model in CollectionService:GetTagged("Cargo") do
		task.spawn(added, model)
	end
end

return NewTags
