--!strict
-- The sky, the light and the land around the lanes, matching the level in front
-- of this player. Other players have their own, so nobody has to agree.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Levels = require(Shared:WaitForChild("Levels"))
local Props = require(Shared:WaitForChild("Props"))
local Themes = require(Shared:WaitForChild("Themes"))
local Lane = require(script.Parent:WaitForChild("Lane"))
local Land = require(script.Parent:WaitForChild("Land"))

local Backdrop = {}

local STREET, END = Config.STREET_Z, Config.END_Z
local LEFT, RIGHT = Config.LANE_LEFT, Config.LANE_LEFT + Config.LANES * Config.LANE_SPACING
local FAR = 700 -- how much land there is past the hills' feet

local land: Folder? = nil
local plots: { { ground: BasePart } } = {} -- the land of each lane, seen while it is free
local embers: Part? = nil
local shownTheme, shownMiddle = "", 0
local change = 0

local function effect(class: string): any
	local old = Lighting:FindFirstChildOfClass(class)
	if old then
		return old
	end
	local new = Instance.new(class :: any)
	new.Parent = Lighting
	return new
end

local function light(theme: Themes.Theme)
	local look: Themes.Look = theme.look or {}
	Lighting.ClockTime = theme.time
	Lighting.GeographicLatitude = look.latitude or 0
	Lighting.Brightness = look.brightness or 2.4
	Lighting.ExposureCompensation = look.exposure or 0
	Lighting.Ambient = theme.ambient
	Lighting.OutdoorAmbient = look.outdoor or theme.ambient
	Lighting.EnvironmentDiffuseScale = look.diffuse or 0.5
	Lighting.EnvironmentSpecularScale = look.shine or 0.4
	Lighting.GlobalShadows = true
	local bloom = effect("BloomEffect")
	bloom.Intensity, bloom.Size, bloom.Threshold = look.bloom or 0.5, 24, 1.6
	local grade = effect("ColorCorrectionEffect")
	grade.Saturation, grade.Contrast, grade.TintColor = look.saturation or 0.16, look.contrast or 0.06, look.tint or Color3.new(1, 1, 1)
	effect("SunRaysEffect").Intensity = look.rays or 0.06
	local sky = effect("Sky")
	sky.StarCount, sky.SunAngularSize = look.stars or 3000, look.sun or 11
	local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds")
	if look.clouds then
		local made = clouds or Instance.new("Clouds")
		made.Color, made.Cover, made.Density = look.clouds.color, look.clouds.cover, look.clouds.density
		made.Parent = workspace.Terrain
	elseif clouds then
		clouds:Destroy()
	end
end

-- What the air looks like once the change is over.
local function air(theme: Themes.Theme): { [string]: any }
	local look: Themes.Look = theme.look or {}
	return {
		Density = theme.density, Color = theme.haze, Decay = look.decay or theme.haze, Haze = look.hazy or 1.4,
		Glare = look.glare or 0.2, Offset = look.offset or 0.1, StartDistance = look.clearFor or 0,
	}
end

local function showPlots()
	for index, plot in plots do
		local lane = workspace.Lanes:FindFirstChild(`Lane{index}`)
		local free = not (lane and lane:GetAttribute("Owner"))
		plot.ground.Transparency = if free then 0 else 1
	end
end

-- A wall of grass far too tall to jump, from one corner to another. It is made of
-- uneven blocks so it looks grown, and is solid so the camera stays on this side.
local function hedge(x1: number, z1: number, x2: number, z2: number, color: Color3, random: Random)
	local from, to = Vector3.new(x1, 0, z1), Vector3.new(x2, 0, z2)
	-- A little past each corner, so they close.
	local past = (to - from).Unit * 15
	from -= past
	to += past
	local long = (to - from).Magnitude
	local count = math.ceil(long / 26)
	local start = CFrame.lookAt(from, to)
	for i = 1, count do
		local tall, back = 34 + random:NextNumber(-3, 4), random:NextNumber(0, 1.6)
		local at = start * CFrame.new(7 + back, 0, -(i - 0.5) * long / count)
		local shade = color:Lerp(Color3.new(0, 0, 0), random:NextNumber(0.16, 0.28))
		Props.part("Hedge", Vector3.new(14, tall + 1, long / count + 0.2), at * CFrame.new(0, tall / 2 - 0.5, 0), shade, Enum.Material.LeafyGrass)
	end
end

local function build(theme: Themes.Theme, name: string)
	if land then
		land:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Backdrop"
	land = folder
	Props.into(CFrame.identity, folder)
	local color, material = theme.sea or theme.ground, theme.groundMaterial
	local function ground(x1: number, x2: number, z1: number, z2: number): Part
		-- A part can only be 2048 studs long.
		local across = math.ceil((x2 - x1) / 2000)
		local size = (x2 - x1) / across
		local made
		for i = 1, across do
			made = Props.prop(Vector3.new(size, 6, z1 - z2), CFrame.new(x1 + (i - 0.5) * size, -3.2, (z1 + z2) / 2), color, material)
		end
		return made
	end
	-- Where there are mountains (see Land.luau) the floor only has to reach their feet.
	local peaks = Land.has(name)
	local far = if peaks then 90 elseif theme.hedge then Config.HILLS + 20 else FAR
	ground(LEFT - far, RIGHT + far, STREET + (if peaks then 110 elseif theme.hedge then 80 else FAR), STREET)
	ground(LEFT - far, LEFT, STREET, END)
	ground(RIGHT, RIGHT + far, STREET, END)
	ground(LEFT - far, RIGHT + far, END, END - (if peaks then 260 elseif theme.hedge then 20 else FAR))
	table.clear(plots)
	local random = Random.new(5)
	for index = 1, Config.LANES do
		local x = LEFT + (index - 1) * Config.LANE_SPACING
		plots[index] = { ground = ground(x, x + Config.LANE_SPACING, STREET, END) }
	end
	if peaks then
		showPlots()
		folder.Parent = workspace
		return
	end
	local out, back = Config.HILLS, STREET + Config.HILLS + 26
	if theme.hedge then
		local x1, x2, z1, z2 = LEFT - out, RIGHT + out, back, END
		hedge(x1, z2, x1, z1, theme.ground, random)
		hedge(x1, z1, x2, z1, theme.ground, random)
		hedge(x2, z1, x2, z2, theme.ground, random)
		hedge(x2, z2, x1, z2, theme.ground, random)
		showPlots()
		folder.Parent = workspace
		return
	end
	local row = theme.street or { "lamp", "tree", "bush" }
	for index = 0, (RIGHT - LEFT) // 24 do
		Props.build[row[index % #row + 1]](CFrame.new(LEFT + index * 24, 0, STREET + 59 + random:NextNumber(0, 6)), random)
	end
	-- A garden wall where the map ends.
	for _, x in { LEFT - out, RIGHT + out } do
		Props.prop(Vector3.new(2, 7, back - END), CFrame.new(x, 3, (back + END) / 2), theme.edge, Enum.Material.Brick)
	end
	Props.prop(Vector3.new(RIGHT - LEFT + out * 2 + 2, 7, 2), CFrame.new((LEFT + RIGHT) / 2, 3, back), theme.edge, Enum.Material.Brick)
	for _, piece in folder:GetDescendants() do
		if piece:IsA("BasePart") then
			piece.CastShadow = false -- too far away to be worth it
		end
	end
	showPlots()
	folder.Parent = workspace
end

-- Sparks drifting past the camera.
local function drift(on: boolean)
	if not on then
		if embers then
			embers:Destroy()
			embers = nil
		end
		return
	end
	if embers then
		return
	end
	local box = Instance.new("Part")
	box.Name = "Embers"
	box.Size = Vector3.new(150, 40, 150)
	box.Transparency = 1
	box.Anchored, box.CanCollide, box.CanQuery, box.CanTouch = true, false, false, false
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/fire_sparks_main.dds"
	emitter.Color = ColorSequence.new(Color3.fromRGB(255, 190, 90), Color3.fromRGB(255, 80, 20))
	emitter.LightEmission, emitter.LightInfluence = 1, 0
	emitter.Size = NumberSequence.new(0.7, 0)
	emitter.Lifetime = NumberRange.new(4, 7)
	emitter.Speed = NumberRange.new(2, 6)
	emitter.SpreadAngle = Vector2.new(40, 40)
	emitter.Acceleration = Vector3.new(1.5, 1, 0)
	emitter.Rate = 24
	emitter.Parent = box
	box.Parent = workspace
	embers = box
end

-- Brings the terrain in line with what every lane has on it.
local function sculpt()
	local levels = {}
	for index = 1, Config.LANES do
		local lane = workspace.Lanes:FindFirstChild(`Lane{index}`)
		levels[index] = if lane and lane:GetAttribute("Owner") then lane:GetAttribute("Level") or 0 else 0
	end
	task.spawn(Land.show, shownTheme, levels, shownMiddle)
end

local function refresh()
	local level = Levels.list[Lane.get("Level") or 1]
	local name, middle = level.theme, Lane.middle()
	shownMiddle = middle
	if name == shownTheme then
		sculpt()
		return
	end
	local first = shownTheme == ""
	shownTheme = name
	change += 1
	local mine = change
	local theme = Themes[name]
	local haze = effect("Atmosphere")
	task.spawn(function()
		if not first then
			-- The mist closes in, everything swaps behind it, and it lifts again.
			TweenService:Create(haze, TweenInfo.new(0.5, Enum.EasingStyle.Sine), { Density = 0.95, Haze = 10, StartDistance = 0, Offset = 0, Color = theme.haze, Decay = theme.haze }):Play()
			task.wait(0.55)
		end
		if change ~= mine then
			return
		end
		build(theme, name)
		sculpt()
		light(theme)
		drift(name == "lava")
		local wanted = air(theme)
		if first then
			for key, value in wanted do
				haze[key] = value
			end
		else
			TweenService:Create(haze, TweenInfo.new(1.1, Enum.EasingStyle.Sine), wanted):Play()
		end
	end)
end

function Backdrop.start()
	Lane.changed:Connect(refresh)
	for _, lane in workspace:WaitForChild("Lanes"):GetChildren() do
		lane:GetAttributeChangedSignal("Owner"):Connect(function()
			showPlots()
			sculpt()
		end)
		lane:GetAttributeChangedSignal("Level"):Connect(sculpt)
	end
	RunService.RenderStepped:Connect(function()
		if embers then
			embers.CFrame = CFrame.new(workspace.CurrentCamera.CFrame.Position + workspace.CurrentCamera.CFrame.LookVector * 40)
		end
	end)
	refresh()
end

return Backdrop
