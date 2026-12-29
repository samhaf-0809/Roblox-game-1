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

-- Keep every starter receipt with its grant. An old unresolved purchase may
-- be retried long after newer purchases. Unknown products must stay pending.
function Shop.give(profile: Data.Profile, item: Items.Item, receipt: string, now: number): boolean
	if item.key ~= "starter" or receipt == "" or profile.receipts[receipt] then
		return false
	end
	Items.giveStarter(profile)
	profile.starter = true
	profile.receipts[receipt] = now
	return true
end

-- Roblox keeps asking, on every visit, until this says the purchase was granted. That is
-- only once it is safely in their save.
local function receive(receipt: { [string]: any }): Enum.ProductPurchaseDecision
	local later = Enum.ProductPurchaseDecision.NotProcessedYet
	local item = Items.byId("product", receipt.ProductId)
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local id = receipt.PurchaseId
	if not item or item.key ~= "starter" or not player or typeof(id) ~= "string" or id == "" then
		return later
	end
	-- They may still be loading.
	local started = os.clock()
	while player.Parent and not Data.real(player) and os.clock() - started < 30 do
		task.wait(0.5)
	end
	local profile = Data.real(player)
	if not profile or not player.Parent then
		return later
	end
	local new = Shop.give(profile, item, id, os.time())
	local playing = Data.get(player)
	if new and playing and playing ~= profile then
		Shop.give(playing, item, id, os.time()) -- the owner, trying things out on a copy
	end
	-- Even a duplicate in memory may be waiting for its first successful save.
	if not Data.saveNow(player) then
		if new and player.Parent and Data.get(player) == playing then
			Progress.send(player)
			Progress.notice(player, "Your pack is available. Saving the purchase is still pending.")
		end
		return later
	end
	if new and player.Parent and Data.get(player) == playing then
		Progress.dress(player)
		if not Progress.ride(player, Items.STARTER.vehicle) then
			Progress.notice(player, `Thank you! The {item.name} is yours`)
		end
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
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
