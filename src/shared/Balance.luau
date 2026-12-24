--!strict
-- Keeps a vehicle from diving off ramps: gentle on the road, firm as soon as its
-- front or back wheels have nothing under them. The driver's own computer runs
-- this for the vehicle it simulates, so it acts at once; the server runs it too.
local Config = require(script.Parent:WaitForChild("Config"))

local Balance = {}

-- `van` is the vehicle's model, and `cargo` what to look past.
function Balance.step(van: Instance, cargo: Instance?)
	local chassis = van:FindFirstChild("Chassis") :: BasePart?
	local hold = if chassis then chassis:FindFirstChild("Balance") :: AlignOrientation? else nil
	if not chassis or not hold or chassis.Anchored then
		return
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = if cargo then { van, cargo } else { van }
	params.RespectCanCollide = true
	local front, back = false, false
	for _, wheel in van:GetChildren() do
		if wheel:IsA("BasePart") and wheel.Name == "Wheel" and wheel.CanCollide then
			local ahead = chassis.CFrame:PointToObjectSpace(wheel.Position).Z < 0
			if (if ahead then front else back) then
				continue -- the other one on this axle already has the road
			end
			if workspace:Raycast(wheel.Position, Vector3.yAxis * -(wheel.Size.Y / 2 + 0.9), params) then
				if ahead then
					front = true
				else
					back = true
				end
			end
		end
	end
	local share = if front and back then Config.BALANCE_ROAD else Config.BALANCE_AIR
	local torque = share * ((hold:GetAttribute("Weight") :: number?) or 0)
	if math.abs(hold.MaxTorque - torque) > 1 then
		hold.MaxTorque = torque
	end
end

return Balance
