--!strict
-- The sky, the light and the land around the lanes, matching the level in front
-- of this player. Other players have their own, so nobody has to agree.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Layout = require(Shared:WaitForChild("Layout"))
local Levels = require(Shared:WaitForChild("Levels"))
local Props = require(Shared:WaitForChild("Props"))
local Themes = require(Shared:WaitForChild("Themes"))
local Lane = require(script.Parent:WaitForChild("Lane"))

local Backdrop = {}

local STREET, END = Config.STREET_Z, Config.END_Z
local LEFT, RIGHT, MIDDLE = Layout.LEFT, Layout.RIGHT, Layout.MIDDLE

local land: Folder? = nil
local plots: { { ground: BasePart } } = {} -- the land of each lane, seen while it is free
local shownTheme = ""
local change = 0

local function effect(class: string, parent: Instance?): any
	local home = parent or Lighting
	local old = home:FindFirstChildOfClass(class)
	if old then
		return old
	end
	local new = Instance.new(class :: any)
	new.Parent = home
	return new
end

local function light(theme: Themes.Theme)
	Lighting.ClockTime = theme.time
	Lighting.GeographicLatitude = 0
	Lighting.Brightness = 2.4
	Lighting.ExposureCompensation = 0
	Lighting.Ambient = theme.ambient
	Lighting.OutdoorAmbient = theme.ambient
	Lighting.EnvironmentDiffuseScale = 0.5
	Lighting.EnvironmentSpecularScale = 0.4
	Lighting.GlobalShadows = true
	local bloom = effect("BloomEffect")
	bloom.Intensity, bloom.Size, bloom.Threshold = 0.5, 24, 1.6
	local grade = effect("ColorCorrectionEffect")
	grade.Saturation, grade.Contrast, grade.TintColor = 0.16, 0.06, Color3.new(1, 1, 1)
	effect("SunRaysEffect").Intensity = 0.06
	local sky = effect("Sky")
	sky.StarCount, sky.SunAngularSize = 3000, 11
	local clouds = effect("Clouds", workspace.Terrain)
	clouds.Cover, clouds.Density, clouds.Enabled = theme.clouds, 0.35, theme.clouds > 0
end

-- What the air looks like once the change is over.
local function air(theme: Themes.Theme): { [string]: any }
	return { Density = theme.density, Color = theme.haze, Decay = theme.glow, Haze = theme.misty, Glare = theme.glare, Offset = 0.1, StartDistance = 0 }
end

local function showPlots()
	for index, plot in plots do
		local lane = workspace.Lanes:FindFirstChild(`Lane{index}`)
		local free = not (lane and lane:GetAttribute("Owner"))
		plot.ground.Transparency = if free then 0 else 1
	end
end

local BLACK = Color3.new(0, 0, 0)

-- A wall far too tall to jump, from one point to another, standing on the right of
-- that line. It is made of uneven blocks so it looks grown, and is solid so the
-- camera stays on this side.
local function rampart(from: Vector3, to: Vector3, wall: Themes.Wall, random: Random)
	local long = (to - from).Magnitude
	local count = math.ceil(long / 26)
	local start = CFrame.lookAt(from, to)
	for i = 1, count do
		local tall, back = 34 + random:NextNumber(-3, 4), random:NextNumber(0, 1.6)
		local at = start * CFrame.new(7 + back, 0, -(i - 0.5) * long / count)
		local shade = random:NextNumber(0, 0.12)
		Props.part("Wall", Vector3.new(14, tall + 1, long / count + 0.2), at * CFrame.new(0, tall / 2 - 0.5, 0), wall.color:Lerp(BLACK, shade), wall.material)
		if wall.top then
			-- Wider than the wall, so it hangs over like snow or turf.
			Props.prop(Vector3.new(15.6, 4, long / count + 0.8), at * CFrame.new(0, tall + 0.6, 0), wall.top:Lerp(BLACK, shade / 2), wall.topMaterial)
		end
	end
end

-- Where the shared road runs into the wall at x: a stone mouth with nothing but black in it.
local TUNNEL = 22 -- how high the mouth is
local function tunnel(x: number, theme: Themes.Theme)
	local wide, wall = Config.STREET_ROAD, theme.wall
	local over = 35 - TUNNEL
	Props.part("Wall", Vector3.new(14, over, wide), CFrame.new(x - 7.6, TUNNEL + over / 2, MIDDLE), wall.color, wall.material)
	if wall.top then
		Props.prop(Vector3.new(15.6, 4, wide + 0.8), CFrame.new(x - 7.6, 35.6, MIDDLE), wall.top, wall.topMaterial)
	end
	local stone = Color3.fromRGB(206, 198, 186)
	for _, side in { -1, 1 } do
		Props.part("Wall", Vector3.new(4, TUNNEL, 4), CFrame.new(x - 1, TUNNEL / 2, MIDDLE + side * (wide / 2 + 1)), stone, Enum.Material.Concrete)
	end
	Props.part("Wall", Vector3.new(5, 5, wide + 10), CFrame.new(x - 1, TUNNEL + 1.5, MIDDLE), stone, Enum.Material.Concrete)
	-- Neon ignores the light, so black neon stays black. The thin sheets make it fade in.
	Props.part("Wall", Vector3.new(1, TUNNEL, wide), CFrame.new(x - 12, TUNNEL / 2, MIDDLE), BLACK, Enum.Material.Neon)
	for _, side in { -1, 1 } do
		Props.prop(Vector3.new(9, TUNNEL, 0.4), CFrame.new(x - 7.5, TUNNEL / 2, MIDDLE + side * (wide / 2 - 0.3)), BLACK, Enum.Material.Neon)
	end
	Props.prop(Vector3.new(9, 0.4, wide), CFrame.new(x - 7.5, TUNNEL - 0.3, MIDDLE), BLACK, Enum.Material.Neon)
	Props.prop(Vector3.new(12, 1, wide), CFrame.new(x - 6, -0.5, MIDDLE), Color3.fromRGB(40, 42, 50), Enum.Material.Asphalt)
	for i = 1, 3 do
		Props.prop(Vector3.new(0.1, TUNNEL, wide), CFrame.new(x - 3 - i * 1.6, TUNNEL / 2, MIDDLE), BLACK, Enum.Material.SmoothPlastic).Transparency = 0.5
	end
end

local function build(theme: Themes.Theme)
	if land then
		land:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Backdrop"
	land = folder
	local color, material = theme.sea or theme.ground, theme.groundMaterial
	local function ground(x1: number, x2: number, z1: number, z2: number): Part
		return Props.prop(Vector3.new(x2 - x1, 6, z1 - z2), CFrame.new((x1 + x2) / 2, -3.2, (z1 + z2) / 2), color, material)
	end
	local random = Random.new(5)
	local out, past = Config.HILLS, 15 -- the walls go a little past each corner, so they close
	local x1, x2, front = LEFT - out, RIGHT + out, MIDDLE - Config.STREET_ROAD / 2
	for _, side in Layout.sides do
		Props.into(side, folder)
		ground(x1 - 20, LEFT, STREET, END)
		ground(RIGHT, x2 + 20, STREET, END)
		rampart(Vector3.new(x1, 0, END - past), Vector3.new(x1, 0, front), theme.wall, random)
		rampart(Vector3.new(x2, 0, front), Vector3.new(x2, 0, END - past), theme.wall, random)
		rampart(Vector3.new(x2 + past, 0, END), Vector3.new(x1 - past, 0, END), theme.wall, random)
		tunnel(x1, theme)
	end
	table.clear(plots)
	for index = 1, Config.LANES do
		Props.into(Layout.base(index), folder)
		plots[index] = { ground = ground(Config.LANE_LEFT, Config.LANE_LEFT + Config.LANE_SPACING, STREET, END) }
	end
	showPlots()
	folder.Parent = workspace
end

local function refresh()
	local level = Levels.list[Lane.get("Level") or 1]
	local name = level.theme
	if name == shownTheme then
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
		build(theme)
		light(theme)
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
	refresh()
end

return Backdrop
