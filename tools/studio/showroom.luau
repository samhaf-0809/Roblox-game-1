-- Edit command bar. Verify server-side trades with synthetic profiles.
local source = game.ScriptEditorService:GetEditorSource(game.ServerScriptService.Server.Systems.Showroom)
local module = Instance.new("ModuleScript")
local start = assert(source:find("local Cargo =", 1, true))
local body = assert(source:find("export type Find", start, true))
module.Source = source:sub(1, start-1) .. "return function(Data, Progress)\n" .. source:sub(body) .. "\nend"
local factory = require(module)
module:Destroy()
local profile = { cash = 10, showroom = { items = {}, since = 0, held = 0 } }
local player = Instance.new("Folder")
local calls = {}
local shop = factory({get = function() return profile end}, {
	listen = function(name, _, handler) calls[name] = handler end,
	notice = function() end, send = function() end,
})
shop.start()
local items = profile.showroom.items
local slots = require(game.ReplicatedStorage.Shared.Config).SHOW_SLOTS
for i = 1, slots do
	items[i] = { name = "Old", rare = "golden", value = 50 }
end
local offer = {piece = {name = "New", rare = "giant", value = 100}, cost = 80}
shop.offer(player, {offer})
local request = {index = 1, name = "New", rare = "giant", cost = 80, slot = 1, oldName = "Old", oldRare = "golden", oldValue = 50}
calls.KeepFind(player, request)
assert(items[1].name == "Old" and profile.cash == 10)
profile.cash = 100
request.oldValue = 99
calls.KeepFind(player, request)
assert(items[1].name == "Old" and profile.cash == 100)
request.oldValue = 50
calls.KeepFind(player, request)
assert(items[1].name == "New" and profile.cash == 70 and #items == slots)
calls.KeepFind(player, request)
assert(profile.cash == 70)
shop.offer(player, {offer})
request.slot = nil
calls.KeepFind(player, request)
calls.SellFind(player, 2)
assert(#items == slots - 1 and profile.cash == 120, "sale triggered a queued purchase")
calls.KeepFind(player, request)
assert(#items == slots and profile.cash == 40)
player:Destroy()
return "Passed affordability, stale item, swap, duplicate, ordinary sale and keep"
