--!strict
-- MapBuilder: builds the starting island out of Parts.
--
-- Parts with the attribute CoinGround = true are where coins may appear. Give your own
-- ground parts that attribute if you redesign the island.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PetEmpire = ReplicatedStorage:WaitForChild("PetEmpire")
local EggConfig = require(PetEmpire.Config.EggConfig)
local NumberFormat = require(PetEmpire.Shared.NumberFormat)
local PartKit = require(PetEmpire.Shared.PartKit)
local PropBuilder = require(PetEmpire.Shared.PropBuilder)

local rgb = Color3.fromRGB
local GRASS = rgb(126, 211, 92)
local GRASS_EDGE = rgb(92, 184, 78)
local GRASS_DARK = rgb(112, 198, 84)
local DIRT = rgb(176, 124, 84)
local DIRT_DARK = rgb(140, 96, 72)
local STONE = rgb(236, 226, 206)
local STONE_DARK = rgb(206, 190, 166)
local TRUNK = rgb(150, 100, 66)
local WHITE = Color3.new(1, 1, 1)
local LEAF_COLORS = { rgb(86, 186, 84), rgb(112, 204, 88), rgb(64, 166, 92), rgb(255, 170, 196) }
local FLOWER_COLORS = { rgb(255, 120, 150), rgb(255, 214, 84), rgb(255, 255, 255), rgb(168, 132, 250) }

local ISLAND_RADIUS = 110
local COIN_RADIUS = 92

local MapBuilder = {}

local function flat(x: number, y: number, z: number): CFrame
	return CFrame.new(x, y, z)
end

local function solid(part: Part): Part
	part.CanCollide = true
	part.CanQuery = true
	part.CastShadow = true
	return part
end

local function buildIslandBase(parent: Instance)
	local grass = solid(PartKit.Cylinder(parent, "Grass", ISLAND_RADIUS * 2, 4, flat(0, -2, 0), GRASS))
	grass.Material = Enum.Material.Grass
	grass:SetAttribute("CoinGround", true)
	solid(PartKit.Cylinder(parent, "GrassEdge", ISLAND_RADIUS * 2 + 5, 4, flat(0, -3.2, 0), GRASS_EDGE))

	local layers = { { 208, 9, DIRT }, { 184, 11, DIRT_DARK }, { 148, 13, DIRT }, { 104, 14, DIRT_DARK }, { 62, 14, DIRT }, { 26, 14, DIRT_DARK } }
	local top = -5
	for index, layer in layers do
		local diameter, height, color = layer[1] :: number, layer[2] :: number, layer[3] :: Color3
		local sway = if index % 2 == 0 then 4 else -3
		solid(PartKit.Cylinder(parent, "Rock", diameter, height, flat(sway, top - height / 2, -sway), color))
		top -= height - 0.5
	end

	-- Darker patches stop the grass looking like one flat colour.
	for _, patch in { { -62, 40, 38 }, { 50, 52, 30 }, { 70, -38, 34 }, { -70, -34, 28 }, { 8, 78, 26 }, { -22, -88, 24 } } do
		local part = PartKit.Cylinder(parent, "GrassPatch", patch[3], 0.2, flat(patch[1], 0, patch[2]), GRASS_DARK)
		part.Material = Enum.Material.Grass
	end
end

local function buildPaths(parent: Instance)
	solid(PartKit.Cylinder(parent, "PlazaRim", 50, 0.5, flat(0, 0.1, 0), STONE_DARK))
	solid(PartKit.Cylinder(parent, "Plaza", 46, 0.5, flat(0, 0.2, 0), STONE))

	-- Stepping stones from the plaza to the eggs and to the upgrade shrine.
	for index = 0, 4 do
		solid(PartKit.Cylinder(parent, "PathStone", if index % 2 == 0 then 9 else 7.5, 0.5, flat(if index % 2 == 0 then 1 else -1.2, 0.05, -28 - index * 6.5), STONE))
		solid(PartKit.Cylinder(parent, "PathStone", if index % 2 == 0 then 7.5 else 9, 0.5, flat(28 + index * 6.5, 0.05, if index % 2 == 0 then -1.2 else 1), STONE))
	end

	solid(PartKit.Cylinder(parent, "SpawnDisc", 14, 0.5, flat(0, 0.35, 0), rgb(255, 214, 92)))
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Size = Vector3.new(9, 0.5, 9)
	spawn.CFrame = flat(0, 0.35, 0) -- upright and facing the eggs, so players arrive looking at them
	spawn.Transparency = 1
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Parent = parent
end

local function addSign(parent: BasePart, height: number, title: string, detail: string, color: Color3)
	local sign = Instance.new("BillboardGui")
	sign.Name = "Sign"
	sign.Size = UDim2.fromScale(13, 4.4)
	sign.StudsOffsetWorldSpace = Vector3.new(0, height, 0)
	sign.MaxDistance = 130
	sign.LightInfluence = 0
	sign.Parent = parent
	for index, text in { title, detail } do
		local label = Instance.new("TextLabel")
		label.Name = if index == 1 then "Title" else "Detail"
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, if index == 1 then 0.56 else 0.44)
		label.Position = UDim2.fromScale(0, if index == 1 then 0 else 0.56)
		label.Font = Enum.Font.FredokaOne
		label.Text = text
		label.TextScaled = true
		label.TextColor3 = if index == 1 then WHITE else rgb(255, 224, 112)
		local stroke = Instance.new("UIStroke")
		stroke.Color = color:Lerp(Color3.new(), 0.62)
		stroke.Thickness = 2.5
		stroke.Parent = label
		label.Parent = sign
	end
end

local function addPrompt(parent: BasePart, action: string, object: string, panel: string, eggId: string?)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "OpenPrompt"
	prompt.ActionText = action
	prompt.ObjectText = object
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("OpensPanel", panel)
	if eggId then
		prompt:SetAttribute("EggId", eggId)
	end
	prompt.Parent = parent
end

local function addSparkles(parent: BasePart, color: Color3, rate: number)
	local sparkles = Instance.new("ParticleEmitter")
	sparkles.Name = "Sparkles"
	sparkles.Color = ColorSequence.new(color:Lerp(WHITE, 0.4))
	sparkles.LightEmission = 0.7
	sparkles.Lifetime = NumberRange.new(1.2, 2)
	sparkles.Rate = rate
	sparkles.Speed = NumberRange.new(1, 3)
	sparkles.SpreadAngle = Vector2.new(180, 180)
	sparkles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.3, 0.55),
		NumberSequenceKeypoint.new(1, 0),
	})
	sparkles.Parent = parent
end

local function buildPedestal(parent: Instance, position: Vector3, color: Color3): Part
	solid(PartKit.Cylinder(parent, "PedestalBase", 13, 1, CFrame.new(position + Vector3.new(0, 0.5, 0)), STONE_DARK))
	solid(PartKit.Cylinder(parent, "PedestalStep", 10.5, 1, CFrame.new(position + Vector3.new(0, 1.4, 0)), STONE))
	local top = solid(PartKit.Cylinder(parent, "PedestalTop", 8, 1, CFrame.new(position + Vector3.new(0, 2.3, 0)), color))
	return top
end

local function buildEggs(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Eggs"
	folder.Parent = parent

	local eggIds = {}
	for eggId in EggConfig do
		table.insert(eggIds, eggId)
	end
	table.sort(eggIds, function(a, b)
		return EggConfig[a].Order < EggConfig[b].Order
	end)

	for index, eggId in eggIds do
		local egg = EggConfig[eggId]
		local column = index - (#eggIds + 1) / 2
		local stand = Instance.new("Folder")
		stand.Name = eggId
		stand.Parent = folder
		local position = Vector3.new(column * 27, 0, -66 + math.abs(column) * 9)
		local top = buildPedestal(stand, position, egg.Spots)

		local model = PropBuilder.Egg(eggId)
		model.Name = "DisplayEgg" -- the player's game makes this one bob and turn
		PartKit.Place(model, 2.3, CFrame.new(position + Vector3.new(0, 7.2, 0)))
		model.Parent = stand
		addSign(top, 11.5, egg.Name, NumberFormat.Short(egg.Price) .. " coins", egg.Spots)
		addSparkles((model :: any).Shell, egg.Shell, 5)
		addPrompt(top, "Open", egg.Name, "Eggs", eggId)
	end
end

local function buildUpgradeShrine(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "UpgradeShrine"
	folder.Parent = parent
	local position = Vector3.new(66, 0, 0)
	local top = buildPedestal(folder, position, rgb(104, 216, 92))
	local arrow = PropBuilder.ArrowIcon()
	arrow.Name = "DisplayArrow"
	PartKit.Place(arrow, 2, CFrame.new(position + Vector3.new(0, 6.4, 0)) * CFrame.Angles(0, math.rad(90), 0))
	arrow.Parent = folder
	addSign(top, 10.5, "Upgrades", "Get stronger", rgb(60, 160, 60))
	addPrompt(top, "Open", "Upgrades", "Upgrades")
end

local function buildPond(parent: Instance)
	local centre = Vector3.new(-62, 0, 6)
	solid(PartKit.Cylinder(parent, "PondBed", 37, 0.6, CFrame.new(centre + Vector3.new(0, 0, 0)), rgb(240, 222, 166)))
	local water = solid(PartKit.Cylinder(parent, "PondWater", 31, 0.6, CFrame.new(centre + Vector3.new(0, 0.1, 0)), rgb(92, 204, 244)))
	water.Material = Enum.Material.Glass
	water.Transparency = 0.15
	for index = 0, 10 do
		local angle = math.rad(index * 33)
		local size = 2.6 + (index * 7 % 5) * 0.45
		solid(PartKit.Oval(parent, "PondStone", Vector3.new(size * 1.3, size, size), CFrame.new(centre + Vector3.new(math.cos(angle) * 17.4, 0.3, math.sin(angle) * 17.4)), if index % 2 == 0 then STONE else STONE_DARK))
	end
	for _, pad in { { -5, 4, 4.4 }, { 6, -3, 3.6 }, { 1, 8, 3 } } do
		PartKit.Cylinder(parent, "LilyPad", pad[3], 0.2, CFrame.new(centre + Vector3.new(pad[1], 0.48, pad[2])), rgb(84, 180, 92))
		PartKit.Oval(parent, "LilyFlower", Vector3.new(1.1, 0.8, 1.1), CFrame.new(centre + Vector3.new(pad[1], 0.85, pad[2])), rgb(255, 170, 204))
	end
end

local function buildTree(parent: Instance, position: Vector3, scale: number, color: Color3)
	local folder = Instance.new("Folder")
	folder.Name = "Tree"
	folder.Parent = parent
	local origin = CFrame.new(position)
	solid(PartKit.Cylinder(folder, "Trunk", 2.2 * scale, 8 * scale, origin * flat(0, 4 * scale, 0), TRUNK))
	local puffs = { { 0, 10, 0, 9 }, { 2.9, 8.4, 1.4, 6.4 }, { -2.8, 8.8, -1, 6.6 }, { 0.4, 12.8, -0.4, 6.2 } }
	for index, puff in puffs do
		local size = puff[4] * scale
		local leaves = PartKit.Oval(
			folder,
			"Leaves",
			Vector3.new(size, size * 0.86, size),
			origin * flat(puff[1] * scale, puff[2] * scale, puff[3] * scale),
			color:Lerp(WHITE, if index == 4 then 0.14 else (index - 1) * 0.03)
		)
		leaves.CastShadow = true
		leaves.CanQuery = true
	end
end

local function farFromPlaces(x: number, z: number, gap: number): boolean
	local places = { { 0, 0, 30 }, { -27, -57, 13 }, { 0, -66, 13 }, { 27, -57, 13 }, { 66, 0, 13 }, { -62, 6, 23 }, { 0, -42, 14 }, { 42, 0, 14 } }
	for _, place in places do
		if (Vector2.new(x, z) - Vector2.new(place[1], place[2])).Magnitude < place[3] + gap then
			return false
		end
	end
	return true
end

local function buildNature(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Nature"
	folder.Parent = parent
	local random = Random.new(2027) -- a fixed seed, so the island always looks the same

	for index = 0, 21 do
		local angle = math.rad(index * 360 / 22 + random:NextNumber(-5, 5))
		local distance = random:NextNumber(96, 104)
		buildTree(folder, Vector3.new(math.cos(angle) * distance, 0, math.sin(angle) * distance), random:NextNumber(0.9, 1.35), LEAF_COLORS[random:NextInteger(1, #LEAF_COLORS)])
	end
	for _, spot in { { -38, 48 }, { 46, 46 }, { 62, -44 }, { -62, -44 }, { 4, 70 } } do
		buildTree(folder, Vector3.new(spot[1], 0, spot[2]), random:NextNumber(1, 1.3), LEAF_COLORS[random:NextInteger(1, #LEAF_COLORS)])
	end

	local placed = 0
	while placed < 46 do
		local angle, distance = random:NextNumber(0, math.pi * 2), random:NextNumber(30, 100)
		local x, z = math.cos(angle) * distance, math.sin(angle) * distance
		if farFromPlaces(x, z, 1) then
			placed += 1
			if placed % 6 == 0 then
				local size = random:NextNumber(2.4, 4.6)
				solid(PartKit.Oval(folder, "Boulder", Vector3.new(size * 1.3, size, size * 1.1), CFrame.new(x, size * 0.22, z) * CFrame.Angles(0, angle, 0), rgb(196, 200, 212)))
			elseif placed % 6 == 1 then
				PartKit.Cylinder(folder, "MushroomStem", 0.8, 1.5, flat(x, 0.75, z), rgb(255, 244, 226))
				PartKit.Oval(folder, "MushroomCap", Vector3.new(2.4, 1.5, 2.4), flat(x, 1.7, z), rgb(244, 96, 92))
			else
				PartKit.Cylinder(folder, "FlowerStem", 0.2, 1.3, flat(x, 0.65, z), GRASS_EDGE)
				PartKit.Oval(folder, "FlowerHead", Vector3.new(1.15, 0.6, 1.15), flat(x, 1.4, z), FLOWER_COLORS[random:NextInteger(1, #FLOWER_COLORS)])
				PartKit.Oval(folder, "FlowerCentre", Vector3.new(0.5, 0.4, 0.5), flat(x, 1.64, z), rgb(255, 196, 60))
			end
		end
	end

	-- Lamp posts around the plaza.
	for index = 0, 5 do
		local angle = math.rad(index * 60 + 30)
		local x, z = math.cos(angle) * 23.6, math.sin(angle) * 23.6
		solid(PartKit.Cylinder(folder, "LampPost", 0.7, 7, flat(x, 3.5, z), rgb(112, 92, 132)))
		local bulb = PartKit.Oval(folder, "LampBulb", Vector3.new(2, 2, 2), flat(x, 7.6, z), rgb(255, 232, 158))
		bulb.Material = Enum.Material.Neon
	end
end

local function buildSkyScenery(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "SkyScenery"
	folder.Parent = parent
	local random = Random.new(77)

	for index = 0, 13 do
		local angle = math.rad(index * 360 / 14 + random:NextNumber(-8, 8))
		local distance = random:NextNumber(190, 320)
		local centre = Vector3.new(math.cos(angle) * distance, random:NextNumber(-40, 60), math.sin(angle) * distance)
		local size = random:NextNumber(26, 46)
		for puff = -1, 1 do
			local cloud = PartKit.Oval(folder, "Cloud", Vector3.new(size, size * 0.5, size * 0.7) * (1 - math.abs(puff) * 0.3), CFrame.new(centre) * CFrame.Angles(0, -angle, 0) * flat(0, -math.abs(puff) * size * 0.06, puff * size * 0.55), WHITE)
			cloud.Transparency = 0.12
		end
	end

	for _, spot in { { 165, 18, -90, 30 }, { -170, -6, -70, 38 }, { -120, 30, 150, 26 }, { 140, -14, 130, 34 } } do
		local x, y, z, size = spot[1], spot[2], spot[3], spot[4]
		PartKit.Cylinder(folder, "TinyIsland", size, 4, flat(x, y, z), GRASS)
		PartKit.Cylinder(folder, "TinyIslandRock", size * 0.8, 6, flat(x, y - 5, z), DIRT)
		PartKit.Cylinder(folder, "TinyIslandRock", size * 0.4, 7, flat(x, y - 11, z), DIRT_DARK)
		buildTree(folder, Vector3.new(x, y + 2, z), size / 24, LEAF_COLORS[random:NextInteger(1, #LEAF_COLORS)])
	end
end

function MapBuilder.BuildMap(): Model
	local map = Instance.new("Model")
	map.Name = "Map"
	local island = Instance.new("Model")
	island.Name = "MeadowIsland"
	island.Parent = map

	buildIslandBase(island)
	buildPaths(island)
	buildEggs(island)
	buildUpgradeShrine(island)
	buildPond(island)
	buildNature(island)
	buildSkyScenery(map)

	-- Invisible marker: coins appear within Radius studs of it.
	local area = PartKit.Block(island, "CoinArea", Vector3.new(1, 1, 1), CFrame.new(), WHITE)
	area.Transparency = 1
	area:SetAttribute("Radius", COIN_RADIUS)
	return map
end

function MapBuilder.SetUpLighting(lighting: Lighting)
	lighting.ClockTime = 14
	lighting.GeographicLatitude = 30
	lighting.Brightness = 2.4
	lighting.Ambient = rgb(120, 124, 150)
	lighting.OutdoorAmbient = rgb(150, 158, 184)
	lighting.ColorShift_Top = rgb(255, 244, 214)
	lighting.EnvironmentDiffuseScale = 0.6
	lighting.EnvironmentSpecularScale = 0.4
	lighting.GlobalShadows = true

	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.24
	atmosphere.Offset = 0.1
	atmosphere.Color = rgb(206, 232, 255)
	atmosphere.Decay = rgb(140, 190, 240)
	atmosphere.Haze = 1
	atmosphere.Parent = lighting

	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.35
	bloom.Size = 20
	bloom.Threshold = 1.6
	bloom.Parent = lighting

	local color = Instance.new("ColorCorrectionEffect")
	color.Saturation = 0.14
	color.Contrast = 0.05
	color.Parent = lighting
end

return MapBuilder
