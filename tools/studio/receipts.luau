-- Studio Edit command bar. Exercise the actual callback with no platform purchases or writes.
local source = game.ScriptEditorService:GetEditorSource(game.ServerScriptService.Server.Systems.Shop)
local module = Instance.new("ModuleScript")
local start = assert(source:find("local Data =", 1, true))
local body = assert(source:find("local Shop =", start, true))
local stop = assert(source:find("local function crown", body, true))
module.Source = source:sub(1, start-1) .. "return function(Data, Players, Progress)\n"
	.. source:sub(body, stop-1) .. "return receive end"
local factory = require(module)
module:Destroy()
local player = { Parent = true }
local profile = { receipts = {}, fleet = {}, upgrades = {} }
local function get() return profile end
local saved, rides = false, 0
local receive = factory({
	get = get, real = get, saveNow = function() return saved end,
}, {
	GetPlayerByUserId = function(_, id) return if id == 1 then player else nil end,
}, {
	send = function() end, notice = function() end, dress = function() assert(saved) end,
	ride = function() rides += 1 return true end,
})
local pending = Enum.ProductPurchaseDecision.NotProcessedYet
local granted = Enum.ProductPurchaseDecision.PurchaseGranted
local receipt = { ProductId = 3754875952, PlayerId = 1, PurchaseId = "oldest" }
assert(receive(receipt) == pending and rides == 0)
assert(profile.upgrades.engine == 2 and profile.fleet.pickup)
saved = true
assert(receive(receipt) == granted and profile.upgrades.engine == 2)
for index = 1, 55 do
	receipt.PurchaseId = tostring(index)
	assert(receive(receipt) == granted)
end
receipt.PurchaseId = "oldest"
assert(receive(receipt) == granted and rides == 55 and profile.receipts.oldest)
receipt.PurchaseId = ""
assert(receive(receipt) == pending)
receipt.PurchaseId = "unknown"
receipt.ProductId = -1
assert(receive(receipt) == pending and not profile.receipts.unknown)
return "Passed save failure, retry, replay after 55 newer receipts, invalid ID and unknown product"
