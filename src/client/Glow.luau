--!strict
-- Makes everything that glows light up what is around it: lava cracks, lamps, headlights,
-- crystals. Hundreds of real lights would be slow, so there are only a few, and they
-- move to the glowing things nearest to where this player is looking.
local RunService = game:GetService("RunService")

local LIGHTS = 22
local FAR = 190 -- nothing further off than this is lit
local APART = 7 -- one light does for several glowing things this close together
local LONG = 12 -- things longer than this shine from a whole side instead of the middle
local SECONDS = 0.3 -- between looking for the nearest ones
local FADE = 5 -- how fast they come on
local LIFT = 2 -- something lying flat shines from this far up, or it would miss the ground

local Glow = {}
Glow.strength = 1 -- less by day

type Lamp = { light: Light, spot: Attachment, bright: number, on: BasePart?, wanted: BasePart?, power: number }

local glowing: { [BasePart]: boolean } = {}
local lamps: { Lamp } = {}

local function glows(thing: Instance): boolean
	if not thing:IsA("BasePart") or thing.Material ~= Enum.Material.Neon then
		return false
	end
	local _, _, value = thing.Color:ToHSV()
	return value > 0.4 and not thing:FindFirstAncestor("Space") -- the sky has its own light
end

-- How far a glowing part is from `eye`, measured to its nearest end if it is long.
local function distance(part: BasePart, eye: Vector3): number
	local at = part.CFrame:PointToObjectSpace(eye)
	local half = part.Size / 2
	local nearest = Vector3.new(math.clamp(at.X, -half.X, half.X), math.clamp(at.Y, -half.Y, half.Y), math.clamp(at.Z, -half.Z, half.Z))
	return (nearest - at).Magnitude
end

local function longest(part: BasePart): number
	return math.max(part.Size.X, part.Size.Y, part.Size.Z)
end

local function choose()
	local camera = workspace.CurrentCamera.CFrame
	local eye = camera.Position + camera.LookVector * Vector3.new(35, 0, 35)
	local near: { { part: BasePart, far: number } } = {}
	for part in glowing do
		if part.Transparency < 0.6 then
			local far = distance(part, eye)
			if far < FAR then
				table.insert(near, { part = part, far = far })
			end
		end
	end
	table.sort(near, function(a, b)
		return a.far < b.far
	end)

	local picked: { BasePart } = {}
	local isPicked: { [BasePart]: boolean } = {}
	for _, each in near do
		if #picked >= #lamps then
			break
		end
		local crowded = false
		if longest(each.part) <= LONG then
			for _, other in picked do
				if longest(other) <= LONG and (other.Position - each.part.Position).Magnitude < APART then
					crowded = true
					break
				end
			end
		end
		if not crowded then
			table.insert(picked, each.part)
			isPicked[each.part] = true
		end
	end

	-- Whatever is still wanted keeps its light, so nothing flickers.
	local free: { Lamp } = {}
	for _, lamp in lamps do
		if lamp.wanted and isPicked[lamp.wanted] then
			isPicked[lamp.wanted] = false
		else
			lamp.wanted = nil
			table.insert(free, lamp)
		end
	end
	for _, part in picked do
		if isPicked[part] then
			local lamp = table.remove(free) :: Lamp
			lamp.wanted = part
		end
	end
end

-- Moves a light, once it is dark, to what it should shine from next.
local function move(lamp: Lamp)
	local part = lamp.wanted
	lamp.on = part
	if not part then
		lamp.light.Parent, lamp.spot.Parent = nil, nil
		return
	end
	local long = longest(part) > LONG
	if long ~= lamp.light:IsA("SurfaceLight") then
		lamp.light:Destroy()
		lamp.light = Instance.new(if long then "SurfaceLight" else "PointLight") :: any
		lamp.light.Shadows = false
	end
	if long then
		local light = lamp.light :: SurfaceLight
		light.Angle, light.Range = 160, 16
		-- Kerbs run along Z: shine over the road, not away from it.
		light.Face = if part.Size.X >= part.Size.Z then Enum.NormalId.Top elseif part.CFrame:PointToObjectSpace(workspace.CurrentCamera.CFrame.Position).X > 0 then Enum.NormalId.Right else Enum.NormalId.Left
		light.Parent = part
		lamp.bright = 1.2
	else
		local flat = math.min(part.Size.X, part.Size.Y, part.Size.Z) < 0.3;
		(lamp.light :: PointLight).Range = if flat then 11 else math.clamp(9 + longest(part) * 2.2, 10, 30)
		lamp.spot.Parent = part
		lamp.spot.WorldPosition = part.Position + Vector3.yAxis * (if flat then LIFT else 0)
		lamp.light.Parent = lamp.spot
		lamp.bright = math.clamp(longest(part) / 3, 0.35, 1.3)
	end
	lamp.light.Color = part.Color
	lamp.light.Brightness = 0
end

function Glow.start()
	for _ = 1, LIGHTS do
		local light = Instance.new("PointLight")
		light.Shadows = false
		table.insert(lamps, { light = light :: Light, spot = Instance.new("Attachment"), bright = 1, power = 0 })
	end
	local function add(thing: Instance)
		if glows(thing) then
			glowing[thing :: BasePart] = true
		end
	end
	workspace.DescendantAdded:Connect(add)
	workspace.DescendantRemoving:Connect(function(thing)
		if glowing[thing :: any] then
			glowing[thing :: any] = nil
			for _, lamp in lamps do
				if lamp.wanted == thing then
					lamp.wanted = nil
				end
				if lamp.on == thing then
					-- Taken off it, or the light would be destroyed along with it.
					lamp.on, lamp.power = nil, 0
					lamp.light, lamp.spot = lamp.light:Clone(), Instance.new("Attachment")
				end
			end
		end
	end)
	for _, thing in workspace:GetDescendants() do
		add(thing)
	end
	local waited = 0
	RunService.Heartbeat:Connect(function(dt)
		waited += dt
		if waited > SECONDS then
			waited = 0
			choose()
		end
		for _, lamp in lamps do
			if lamp.on ~= lamp.wanted then
				lamp.power = math.max(0, lamp.power - dt * FADE)
				if lamp.power == 0 then
					move(lamp)
				end
			elseif lamp.on and lamp.power < 1 then
				lamp.power = math.min(1, lamp.power + dt * FADE)
			else
				continue
			end
			lamp.light.Brightness = lamp.power * lamp.bright * Glow.strength
		end
	end)
end

return Glow
