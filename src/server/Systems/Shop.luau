--!strict
-- The Robux shop: hands over what was bought, and puts the crown on VIPs. The buying
-- itself is Roblox's own window, opened by the player's screen.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Items = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Shop"))
local Data = require(script.Parent:WaitForChild("Data"))
local Passes = require(script.Parent:WaitForChild("Passes"))
local Progress = require(script.Parent:WaitForChild("Progress"))

local Shop = {}

local RECEIPTS = 50 -- how many of the latest ones a save remembers

-- Writes a receipt into a save with whatever it paid for. False if it was in there already.
function Shop.give(profile: Data.Profile, item: Items.Item, receipt: string, now: number): boolean
	if profile.receipts[receipt] then
		return false
	end
	if item.key == "starter" then
		Items.giveStarter(profile)
		profile.starter = true
	end
	profile.receipts[receipt] = now
	local count, oldest = 0, receipt
	for id, when in profile.receipts do
		count += 1
		if when < profile.receipts[oldest] then
			oldest = id
		end
	end
	if count > RECEIPTS then
		profile.receipts[oldest] = nil
	end
	return true
end

-- Roblox keeps asking, on every visit, until this says the purchase was granted. That is
-- only once it is safely in their save.
local function receive(receipt: { [string]: any }): Enum.ProductPurchaseDecision
	local later = Enum.ProductPurchaseDecision.NotProcessedYet
	local item = Items.byId("product", receipt.ProductId)
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not item or not player then
		return later
	end
	-- They may still be loading.
	local started = os.clock()
	while player.Parent and not Data.real(player) and os.clock() - started < 30 do
		task.wait(0.5)
	end
	local profile = Data.real(player)
	if not profile then
		return later
	end
	local id = tostring(receipt.PurchaseId)
	local new = Shop.give(profile, item, id, os.time())
	local playing = Data.get(player)
	if playing and playing ~= profile then
		Shop.give(playing, item, id, os.time()) -- the owner, trying things out on a copy
	end
	if new then
		Progress.dress(player)
		if item.key ~= "starter" or not Progress.ride(player, Items.STARTER.vehicle) then
			Progress.notice(player, `Thank you! The {item.name} is yours`)
		end
	end
	return if Data.saveNow(player) then Enum.ProductPurchaseDecision.PurchaseGranted else later
end

-- A crown and "VIP" over their head, for everyone to see.
local function crown(player: Player)
	local head = player.Character and player.Character:FindFirstChild("Head")
	if not head then
		return
	end
	local old = head:FindFirstChild("VipTag")
	local vip = Passes.of(player).vip == true
	if old and not vip then
		old:Destroy()
	elseif vip and not old then
		local tag = Instance.new("BillboardGui")
		tag.Name = "VipTag"
		tag.Size = UDim2.fromScale(4, 1.1)
		tag.StudsOffsetWorldSpace = Vector3.new(0, 2.7, 0)
		tag.MaxDistance = 90
		tag.LightInfluence = 0
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Text = "👑 VIP"
		label.TextScaled = true
		label.TextColor3 = Color3.fromRGB(255, 212, 50)
		label.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
		local edge = Instance.new("UIStroke")
		edge.Color, edge.StrokeSizingMode, edge.Thickness = Color3.fromRGB(60, 30, 6), Enum.StrokeSizingMode.ScaledSize, 0.1
		edge.Parent = label
		label.Parent = tag
		tag.Parent = head
	end
end

function Shop.start()
	Passes.changed = function(player)
		Progress.dress(player)
		crown(player)
	end
	Passes.start(function(player, item)
		local vehicle = item.vehicle
		if not (vehicle and Progress.ride(player, vehicle)) then
			Progress.notice(player, `Thank you! {item.name} is yours`)
		end
	end)
	MarketplaceService.ProcessReceipt = receive
	local function watch(player: Player)
		player.CharacterAppearanceLoaded:Connect(function()
			crown(player)
		end)
		crown(player)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
end

return Shop
