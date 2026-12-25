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
local Scenes = require(script.Parent:WaitForChild("Scenes"))

local Backdrop = {}

local STREET, END = Config.STREET_Z, Config.END_Z
local LEFT, RIGHT = Config.LANE_LEFT, Config.LANE_LEFT + Config.LANES * Config.LANE_SPACING
local FAR = 700 -- how much land there is past the hills' feet

local land: Folder? = nil
local plots: { { ground: BasePart, props: Folder } } = {} -- the land of each lane, seen while it is free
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
	Lighting.EnvironmentSpecularScale = 0.4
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
		plot.props.Parent = if free then land else nil
	end
end

local function build(theme: Themes.Theme, name: string, middle: number)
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
	ground(LEFT - FAR, RIGHT + FAR, STREET + FAR, STREET)
	ground(LEFT - FAR, LEFT, STREET, END)
	ground(RIGHT, RIGHT + FAR, STREET, END)
	ground(LEFT - FAR, RIGHT + FAR, END, END - FAR)
	for _, plot in plots do
		plot.props:Destroy() -- a taken lane's are not in the folder
	end
	table.clear(plots)
	local random = Random.new(5)
	for index = 1, Config.LANES do
		local x = LEFT + (index - 1) * Config.LANE_SPACING
		plots[index] = { ground = ground(x, x + Config.LANE_SPACING, STREET, END), props = Instance.new("Folder") }
		if theme.wild then
			Props.into(CFrame.identity, plots[index].props)
			for z = -20, END + 40, -75 do
				local kind = theme.wild[random:NextInteger(1, #theme.wild)]
				Props.build[kind](CFrame.new(x + random:NextNumber(25, Config.LANE_SPACING - 25), 0, z - random:NextNumber(0, 40)), random)
			end
			Props.into(CFrame.identity, folder)
		end
	end
	local row = theme.street or { "lamp", "tree", "bush" }
	for index = 0, (RIGHT - LEFT) // 24 do
		Props.build[row[index % #row + 1]](CFrame.new(LEFT + index * 24, 0, STREET + 52 + random:NextNumber(0, 6)), random)
	end
	if Scenes[name] then
		Scenes[name](middle)
	end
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

local function refresh()
	local level = Levels.list[Lane.get("Level") or 1]
	local name, middle = level.theme, Lane.middle()
	-- Only a level with its own scenery cares which road it is seen from.
	if name == shownTheme and (middle == shownMiddle or not Scenes[name]) then
		return
	end
	local first = shownTheme == ""
	shownTheme, shownMiddle = name, middle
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
		build(theme, name, middle)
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
		lane:GetAttributeChangedSignal("Owner"):Connect(showPlots)
	end
	RunService.RenderStepped:Connect(function()
		if embers then
			embers.CFrame = CFrame.new(workspace.CurrentCamera.CFrame.Position + workspace.CurrentCamera.CFrame.LookVector * 40)
		end
	end)
	refresh()
end

return Backdrop
