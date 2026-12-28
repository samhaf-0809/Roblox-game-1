--!strict
-- A little book beside the price of anything at the depot that would fill a gap in
-- your collection book. The labels are the same for everybody but the book is your
-- own, so each player's screen adds these for itself.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Book = require(Shared:WaitForChild("Book"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local PAGE, INK = Color3.fromRGB(235, 235, 235), Color3.fromRGB(25, 25, 25)

local NewTags = {}

local found: Book.Found? = nil
local badges: { [Instance]: Frame } = {}

local function badge(label: TextLabel): Frame
	local price = string.match(label.Text, "\n(.*)") or ""
	local x = 0.4 - 0.028 * #price -- clear of the price, however long it is
	local spot = Kit.box(label, UDim2.fromScale(0.36, 0.36), UDim2.fromScale(x, 0.74), PAGE, { Name = "New", AnchorPoint = Vector2.new(0.5, 0.5), SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1 })
	-- An open book: two pages leaning on the spine, with a couple of lines of writing.
	for _, side in { -1, 1 } do
		local page = Kit.box(spot, UDim2.fromScale(0.46, 0.68), UDim2.fromScale(0.5 + side * 0.24, 0.5), PAGE, { AnchorPoint = Vector2.new(0.5, 0.5), Rotation = side * -9 })
		Kit.make("UIStroke", { Color = INK, Thickness = 0.16, StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, page)
		for _, y in { 0.32, 0.62 } do
			Kit.box(page, UDim2.fromScale(0.6, 0.11), UDim2.fromScale(0.5, y), INK, { AnchorPoint = Vector2.new(0.5, 0.5) })
		end
	end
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
		if Kit.phone and tag and (tag :: BillboardGui).MaxDistance == 50 then
			(tag :: BillboardGui).MaxDistance = 32 -- fewer at once on a small screen
		end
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
