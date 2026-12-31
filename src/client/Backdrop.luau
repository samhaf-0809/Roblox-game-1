--!strict
-- The sky, the light and the land around the lanes, matching the level in front
-- of this player. Other players have their own, so nobody has to agree.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Dressing = require(Shared:WaitForChild("Dressing"))
local Layout = require(Shared:WaitForChild("Layout"))
local Levels = require(Shared:WaitForChild("Levels"))
local Props = require(Shared:WaitForChild("Props"))
local Themes = require(Shared:WaitForChild("Themes"))
local Lane = require(script.Parent:WaitForChild("Lane"))
local Glow = require(script.Parent:WaitForChild("Glow"))
local Space = require(script.Parent:WaitForChild("Space"))
local Weather = require(script.Parent:WaitForChild("Weather"))

local Backdrop = {}

local STREET = Config.STREET_Z
local LEFT, RIGHT, MIDDLE = Layout.LEFT, Layout.RIGHT, Layout.MIDDLE

local land: Folder? = nil
local SUN = Color3.fromRGB(112, 80, 14) -- the slight yellow of sunlight
local plots: { { ground: BasePart } } = {} -- the land of each lane, seen while it is free
local shownEnds = ""
local WARM = Color3.fromRGB(255, 249, 232)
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

-- `far` is true for whoever is on the far side of the shared road, driving the other way.
local function light(theme: Themes.Theme, far: boolean)
	Lighting.ClockTime = theme.time
	-- In space the light comes from whatever hangs over the end of the road.
	Lighting.GeographicLatitude = if not theme.planets then 0 elseif far then 90 else -43
	Lighting.ColorShift_Top = theme.shine or SUN
	Lighting.Brightness = theme.sunlight or 2.4
	Lighting.ExposureCompensation = if theme.planets then 0.35 else 0
	Lighting.Ambient = theme.ambient
	Lighting.OutdoorAmbient = theme.ambient
	Lighting.EnvironmentDiffuseScale = 0.5
	Lighting.EnvironmentSpecularScale = 0.4
	Lighting.GlobalShadows = true
	local bloom = effect("BloomEffect")
	bloom.Intensity, bloom.Size, bloom.Threshold = 0.5, 24, 1.6
	local grade = effect("ColorCorrectionEffect")
	grade.Saturation, grade.Contrast, grade.TintColor = 0.16, 0.06, if theme.planets then Color3.new(1, 1, 1) else theme.tint or WARM
	effect("SunRaysEffect").Intensity = 0.06
	local sky = effect("Sky")
	sky.StarCount, sky.SunAngularSize, sky.MoonAngularSize = if theme.planets then 5000 else 3000, 11, if theme.planets then 0 else 11
	local clouds = effect("Clouds", workspace.Terrain)
	clouds.Cover, clouds.Density, clouds.Enabled = theme.clouds, if theme.smoke then 0.8 else 0.35, theme.clouds > 0
	clouds.Color = theme.smoke or Color3.new(1, 1, 1)
end

-- How far back the land of each lane goes: just past the road there. A free lane is as
-- long as the one this player is on.
local function ends(): { number }
	local mine = Levels.list[Lane.get("Level") or 1]
	local result = {}
	for index = 1, Config.LANES do
		local lane = workspace.Lanes:FindFirstChild(`Lane{index}`)
		local level = lane and lane:GetAttribute("Owner") and Levels.list[lane:GetAttribute("Level") or 0] or mine
		local _, back = Layout.ends(level.length)
		result[index] = back
	end
	return result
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

-- Where the shared road runs into the wall at x: a stone arch over the road and both
-- sidewalks, with nothing but black behind it.
local MOUTH = Config.STREET_ROAD / 2 + Config.SIDEWALK -- from the middle to either side
local SPRING, RISE = 10, 17 -- where the curve starts, and how much higher its top is
local RADIUS = (MOUTH ^ 2 + RISE ^ 2) / (2 * RISE)
local STRIPS, STONES = 20, 15
local STONE = Color3.fromRGB(206, 198, 186)

local function tunnel(x: number, theme: Themes.Theme)
	local wall = theme.wall
	local Concrete, Neon = Enum.Material.Concrete, Enum.Material.Neon
	local wide, centre = MOUTH * 2, SPRING + RISE - RADIUS -- the height the curve turns about
	local top = SPRING + RISE + 3

	-- The wall over the arch. The stones hide the steps along its lower edge.
	local strip = wide / STRIPS
	for i = 1, STRIPS do
		local z = -MOUTH + (i - 0.5) * strip
		local near = math.max(0, math.abs(z) - strip / 2)
		local low = centre + math.sqrt(RADIUS ^ 2 - near ^ 2) + 0.2
		Props.part("Wall", Vector3.new(3, top - low, strip), CFrame.new(x - 2.1, (top + low) / 2, MIDDLE + z), wall.color, wall.material)
	end
	Props.part("Wall", Vector3.new(14, 35 - top, wide), CFrame.new(x - 7.6, (35 + top) / 2, MIDDLE), wall.color, wall.material)
	if wall.top then
		Props.prop(Vector3.new(15.6, 4, wide + 0.8), CFrame.new(x - 7.6, 35.6, MIDDLE), wall.top, wall.topMaterial)
	end

	-- The stones: a post either side, then the curve, with a bigger one in the middle.
	for _, side in { -1, 1 } do
		Props.part("Wall", Vector3.new(4, SPRING, 4.4), CFrame.new(x - 1, SPRING / 2, MIDDLE + side * (MOUTH + 2)), STONE, Concrete)
		Props.part("Wall", Vector3.new(5, 1.6, 6), CFrame.new(x - 1, SPRING, MIDDLE + side * (MOUTH + 2)), STONE, Concrete)
	end
	local reach = math.asin(MOUTH / RADIUS)
	for i = 1, STONES do
		local key = i == (STONES + 1) / 2
		local angle = reach * (2 * (i - 0.5) / STONES - 1)
		local at = CFrame.new(x - 1, centre, MIDDLE) * CFrame.Angles(angle, 0, 0) * CFrame.new(0, RADIUS + (if key then 2.8 else 2), 0)
		local size = Vector3.new(if key then 5.4 else 4, if key then 6 else 4.4, (RADIUS + 4) * 2 * reach / STONES)
		Props.part("Wall", size, at, STONE:Lerp(BLACK, if i % 2 == 0 then 0.1 else 0), Concrete)
	end

	-- Neon ignores the light, so black neon stays black. The thin sheets make it fade in.
	Props.part("Wall", Vector3.new(1, top, wide), CFrame.new(x - 14, top / 2, MIDDLE), BLACK, Neon)
	for _, side in { -1, 1 } do
		Props.prop(Vector3.new(11, top, 0.4), CFrame.new(x - 8.5, top / 2, MIDDLE + side * (MOUTH - 0.1)), BLACK, Neon)
		Props.prop(Vector3.new(14, 1, Config.SIDEWALK), CFrame.new(x - 7, -0.15, MIDDLE + side * (MOUTH - Config.SIDEWALK / 2)), Color3.fromRGB(214, 206, 196), Enum.Material.Pavement)
	end
	Props.prop(Vector3.new(11, 0.4, wide), CFrame.new(x - 8.5, top - 0.2, MIDDLE), BLACK, Neon)
	Props.prop(Vector3.new(14, 1, Config.STREET_ROAD), CFrame.new(x - 7, -0.5, MIDDLE), Color3.fromRGB(92, 96, 110), Enum.Material.Asphalt)
	for i = 1, 5 do
		Props.prop(Vector3.new(0.1, top - 0.6, wide - 0.8), CFrame.new(x - 2.6 - i * 1.7, top / 2 - 0.3, MIDDLE), BLACK, Enum.Material.SmoothPlastic).Transparency = 0.5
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
	local x1, x2, front = LEFT - out, RIGHT + out, MIDDLE - MOUTH
	local backs = ends()
	shownEnds = table.concat(backs, " ")
	for number, side in Layout.sides do
		local count = Layout.COLUMNS
		local function back(column: number): number
			return backs[Layout.laneIn(number, column)]
		end
		Props.into(side, folder)
		ground(x1 - 20, LEFT, STREET, back(0))
		ground(RIGHT, x2 + 20, STREET, back(count - 1))
		rampart(Vector3.new(x1, 0, back(0) - past), Vector3.new(x1, 0, front), theme.wall, random)
		rampart(Vector3.new(x2, 0, front), Vector3.new(x2, 0, back(count - 1) - past), theme.wall, random)
		for column = 0, count - 1 do
			local from, to = LEFT + column * Config.LANE_SPACING, LEFT + (column + 1) * Config.LANE_SPACING
			local here = back(column)
			rampart(Vector3.new(if column == count - 1 then x2 + past else to, 0, here), Vector3.new(if column == 0 then x1 - past else from, 0, here), theme.wall, random)
			-- Where the next lane is longer or shorter, a wall down the side joins the two.
			local beside = if column < count - 1 then back(column + 1) else here
			if beside < here then
				rampart(Vector3.new(to, 0, beside - past), Vector3.new(to, 0, here), theme.wall, random)
			elseif beside > here then
				rampart(Vector3.new(to, 0, beside), Vector3.new(to, 0, here - past), theme.wall, random)
			end
		end
		tunnel(x1, theme)
	end
	if theme.dressing then
		Props.into(CFrame.new(0, 0.02, MIDDLE) * CFrame.Angles(0, -math.pi / 2, 0), folder)
		-- Turned that way, its Z runs along -X.
		Dressing.lay(theme.dressing, random, Config.STREET_ROAD, -x1, -x2)
	end
	table.clear(plots)
	for index = 1, Config.LANES do
		Props.into(Layout.base(index), folder)
		plots[index] = { ground = ground(Config.LANE_LEFT, Config.LANE_LEFT + Config.LANE_SPACING, STREET, backs[index]) }
	end
	showPlots()
	folder.Parent = workspace
end

local function refresh()
	local level = Levels.list[Lane.get("Level") or 1]
	local name = level.theme
	local far = Lane.isFar()
	local key = `{name} {if Themes[name].planets then far else false}`
	if key == shownTheme then
		-- Somebody else came, left or changed level, so the wall may have to move.
		if land and table.concat(ends(), " ") ~= shownEnds then
			build(Themes[name])
		end
		return
	end
	local first = shownTheme == ""
	shownTheme = key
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
		light(theme, far)
		Space.show(theme.planets, far)
		Weather.show(theme.weather)
		Glow.strength = theme.lamps or 0.4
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
			refresh()
		end)
		lane:GetAttributeChangedSignal("Level"):Connect(refresh)
	end
	refresh()
end

return Backdrop
