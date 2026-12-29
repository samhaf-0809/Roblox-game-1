-- Run in Studio Edit mode with the dev sources.
local source = game.ScriptEditorService:GetEditorSource(game.ServerScriptService.Server.Systems.Travel)
local module = Instance.new("ModuleScript")
module.Source = source
local Travel = require(module)
module:Destroy()
for _, speed in {32, 50, 74, 120} do
	local check = Travel.new(speed, 0)
	local z = 0
	for i = 1, 100 do
		local multiplier = if i > 50 then 1.5 else 1
		z -= speed * multiplier * 0.1
		if i % 10 == 0 then
			assert(check(Vector3.new(0, 4, z), i / 10, multiplier))
		end
	end
end
local check = Travel.new(32, 0)
assert(not check(Vector3.new(0, 3, -650), 60, 1))
assert(not check(Vector3.new(0, 3, -650), 120, 1))
assert(not check(Vector3.new(0, 0/0, -3), 121, 1))
assert(check(Vector3.new(2, 3, -6), 121.1, 1))
assert(check(Vector3.new(3, -14, -8), 121.2, 1))
return "Passed delayed samples, boosts, idle time, invalid positions, recovery and falls"
