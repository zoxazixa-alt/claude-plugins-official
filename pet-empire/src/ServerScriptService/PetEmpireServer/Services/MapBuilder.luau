--!strict
-- MapBuilder: builds every island out of Parts. MapScenery adds the trees, rocks and
-- other decorations that make each island different.
--
-- Parts with the attribute CoinGround = true are where coins may appear. Give your own
-- ground parts that attribute if you redesign the island.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PetEmpire = ReplicatedStorage:WaitForChild("PetEmpire")
local EggConfig = require(PetEmpire.Config.EggConfig)
local IslandConfig = require(PetEmpire.Config.IslandConfig)
local NumberFormat = require(PetEmpire.Shared.NumberFormat)
local PartKit = require(PetEmpire.Shared.PartKit)
local PropBuilder = require(PetEmpire.Shared.PropBuilder)
local MapScenery = require(script.Parent.MapScenery)

local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)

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

local function buildIslandBase(parent: Instance, theme: MapScenery.Theme)
	local ground = solid(PartKit.Cylinder(parent, "Ground", ISLAND_RADIUS * 2, 4, flat(0, -2, 0), theme.Ground))
	ground.Material = theme.GroundMaterial
	ground:SetAttribute("CoinGround", true)
	solid(PartKit.Cylinder(parent, "GroundEdge", ISLAND_RADIUS * 2 + 5, 4, flat(0, -3.2, 0), theme.Edge))

	local top = -5
	for index, layer in { { 208, 9 }, { 184, 11 }, { 148, 13 }, { 104, 14 }, { 62, 14 }, { 26, 14 } } do
		local diameter, height = layer[1], layer[2]
		local sway = if index % 2 == 0 then 4 else -3
		solid(PartKit.Cylinder(parent, "Rock", diameter, height, flat(sway, top - height / 2, -sway), if index % 2 == 0 then theme.RockDark else theme.Rock))
		top -= height - 0.5
	end

	-- Darker patches stop the ground looking like one flat colour.
	for _, patch in { { -62, 40, 38 }, { 50, 52, 30 }, { 70, -38, 34 }, { -70, -34, 28 }, { 8, 84, 22 }, { -22, -88, 24 } } do
		local part = PartKit.Cylinder(parent, "GroundPatch", patch[3], 0.2, flat(patch[1], 0, patch[2]), theme.Patch)
		part.Material = theme.GroundMaterial
	end
end

local function buildPaths(parent: Instance, theme: MapScenery.Theme, isStart: boolean)
	solid(PartKit.Cylinder(parent, "PlazaRim", 50, 0.5, flat(0, 0.1, 0), theme.StoneDark))
	solid(PartKit.Cylinder(parent, "Plaza", 46, 0.5, flat(0, 0.2, 0), theme.Stone))

	-- Stepping stones from the plaza to the eggs, the portal and the east side.
	for index = 0, 4 do
		solid(PartKit.Cylinder(parent, "PathStone", if index % 2 == 0 then 9 else 7.5, 0.5, flat(if index % 2 == 0 then 1 else -1.2, 0.05, -28 - index * 6.5), theme.Stone))
		solid(PartKit.Cylinder(parent, "PathStone", if index % 2 == 0 then 7.5 else 9, 0.5, flat(28 + index * 6.5, 0.05, if index % 2 == 0 then -1.2 else 1), theme.Stone))
		if index < 4 then
			solid(PartKit.Cylinder(parent, "PathStone", if index % 2 == 0 then 9 else 7.5, 0.5, flat(if index % 2 == 0 then -1 else 1.2, 0.05, 28 + index * 6.5), theme.Stone))
		end
	end

	solid(PartKit.Cylinder(parent, "SpawnDisc", 14, 0.5, flat(0, 0.35, 0), theme.Accent))

	-- Travellers arrive here. It faces the eggs.
	local arrival = PartKit.Block(parent, "Arrival", Vector3.new(4, 0.5, 4), flat(0, 0.35, 0), WHITE)
	arrival.Transparency = 1
	if not isStart then
		return -- Roblox would pick any SpawnLocation at random, so only the first island has one
	end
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

local function buildPedestal(parent: Instance, theme: MapScenery.Theme, position: Vector3, color: Color3): Part
	solid(PartKit.Cylinder(parent, "PedestalBase", 13, 1, CFrame.new(position + Vector3.new(0, 0.5, 0)), theme.StoneDark))
	solid(PartKit.Cylinder(parent, "PedestalStep", 10.5, 1, CFrame.new(position + Vector3.new(0, 1.4, 0)), theme.Stone))
	local top = solid(PartKit.Cylinder(parent, "PedestalTop", 8, 1, CFrame.new(position + Vector3.new(0, 2.3, 0)), color))
	return top
end

local function buildEggs(parent: Instance, theme: MapScenery.Theme, islandId: string)
	local folder = Instance.new("Folder")
	folder.Name = "Eggs"
	folder.Parent = parent

	local eggIds = {}
	for eggId, egg in EggConfig do
		if egg.Island == islandId then
			table.insert(eggIds, eggId)
		end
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
		local top = buildPedestal(stand, theme, position, egg.Spots)

		local model = PropBuilder.Egg(eggId)
		model.Name = "DisplayEgg" -- the player's game makes this one bob and turn
		PartKit.Place(model, 2.3, CFrame.new(position + Vector3.new(0, 7.2, 0)))
		model.Parent = stand
		addSign(top, 11.5, egg.Name, NumberFormat.Short(egg.Price) .. " coins", egg.Spots)
		addSparkles((model :: any).Shell, egg.Shell, 5)
		addPrompt(top, "Open", egg.Name, "Eggs", eggId)
	end
end

local function buildUpgradeShrine(parent: Instance, theme: MapScenery.Theme)
	local folder = Instance.new("Folder")
	folder.Name = "UpgradeShrine"
	folder.Parent = parent
	local position = Vector3.new(66, 0, 0)
	local top = buildPedestal(folder, theme, position, rgb(104, 216, 92))
	local arrow = PropBuilder.ArrowIcon()
	arrow.Name = "DisplayArrow"
	PartKit.Place(arrow, 2, CFrame.new(position + Vector3.new(0, 6.4, 0)) * CFrame.Angles(0, math.rad(90), 0))
	arrow.Parent = folder
	addSign(top, 10.5, "Upgrades", "Get stronger", rgb(60, 160, 60))
	addPrompt(top, "Open", "Upgrades", "Upgrades")
end

-- A glowing ring that opens the Islands screen.
local function buildPortal(parent: Instance, theme: MapScenery.Theme)
	local folder = Instance.new("Folder")
	folder.Name = "Portal"
	folder.Parent = parent
	local centre = Vector3.new(0, 9.5, 60)
	solid(PartKit.Cylinder(folder, "PortalBase", 20, 1, flat(0, 0.5, 60), theme.StoneDark))
	solid(PartKit.Cylinder(folder, "PortalStep", 16, 1, flat(0, 1.2, 60), theme.Stone))
	for index = 0, 19 do
		local angle = math.rad(index * 18)
		local stone = PartKit.Oval(folder, "PortalStone", Vector3.new(3.1, 2.3, 2.6), CFrame.new(centre + Vector3.new(math.cos(angle) * 7.4, math.sin(angle) * 7.4, 0)) * CFrame.Angles(0, 0, angle + math.rad(90)), if index % 2 == 0 then theme.Accent else theme.Stone)
		stone.CastShadow = true
	end
	local glow = PartKit.Cylinder(folder, "PortalGlow", 13.6, 0.4, CFrame.new(centre) * CFrame.Angles(math.rad(90), 0, 0), theme.Glow)
	glow.Material = Enum.Material.Neon
	glow.Transparency = 0.25
	local swirl = PartKit.Cylinder(folder, "PortalSwirl", 8, 0.6, CFrame.new(centre) * CFrame.Angles(math.rad(90), 0, 0), theme.Glow:Lerp(WHITE, 0.55))
	swirl.Material = Enum.Material.Neon
	swirl.Transparency = 0.25
	addSparkles(glow, theme.Glow, 14)
	addSign(glow, 11, "Islands", "Travel and unlock", theme.Glow)
	addPrompt(glow, "Travel", "Islands", "Islands")
end

-- LeaderboardService fills in the rows.
local function buildLeaderboard(parent: Instance, id: string, title: string, x: number, color: Color3)
	local position = Vector3.new(x, 8, -31)
	local folder = Instance.new("Folder")
	folder.Name = "Leaderboard" .. id
	folder.Parent = parent
	local face = CFrame.lookAt(position, Vector3.new(0, 8, 0))
	local board = solid(PartKit.Block(folder, "Board", Vector3.new(15, 12, 0.8), face, rgb(50, 40, 92)))
	solid(PartKit.Block(folder, "Frame", Vector3.new(16.4, 13.4, 0.7), face * flat(0, 0, 0.3), color))
	for _, side in { -1, 1 } do
		solid(PartKit.Cylinder(folder, "Post", 1, 9, face * flat(6 * side, -5, 0.9), color:Lerp(Color3.new(), 0.3)))
	end

	local gui = Instance.new("SurfaceGui")
	gui.Name = "Display"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = board
	local function label(name: string, parentItem: Instance, size: UDim2, where: UDim2, text: string, textSize: number, textColor: Color3, alignment: Enum.TextXAlignment)
		local item = Instance.new("TextLabel")
		item.Name = name
		item.BackgroundTransparency = 1
		item.Size = size
		item.Position = where
		item.Font = Enum.Font.FredokaOne
		item.Text = text
		item.TextSize = textSize
		item.TextColor3 = textColor
		item.TextXAlignment = alignment
		item.TextTruncate = Enum.TextTruncate.AtEnd
		item.Parent = parentItem
	end
	label("Title", gui, UDim2.new(1, 0, 0, 74), UDim2.fromOffset(0, 4), title, 48, color:Lerp(WHITE, 0.35), Enum.TextXAlignment.Center)
	for index = 1, 8 do
		local row = Instance.new("Frame")
		row.Name = "Row" .. index
		row.Size = UDim2.new(1, -32, 0, 44)
		row.Position = UDim2.fromOffset(16, 80 + (index - 1) * 49)
		row.BackgroundColor3 = rgb(84, 72, 138)
		row.BackgroundTransparency = if index % 2 == 0 then 0.6 else 0.25
		row.BorderSizePixel = 0
		row.Parent = gui
		label("PlayerName", row, UDim2.new(0.7, -12, 1, 0), UDim2.fromOffset(12, 0), index .. ".", 30, WHITE, Enum.TextXAlignment.Left)
		label("Score", row, UDim2.new(0.3, -12, 1, 0), UDim2.fromScale(0.7, 0), "", 30, rgb(255, 224, 112), Enum.TextXAlignment.Right)
	end
end

function MapBuilder.BuildIsland(islandId: string): Model
	local theme = MapScenery.Themes[islandId] or MapScenery.Themes.Meadow
	local isStart = islandId == "Meadow"
	local island = Instance.new("Model")
	island.Name = islandId

	buildIslandBase(island, theme)
	buildPaths(island, theme, isStart)
	buildEggs(island, theme, islandId)
	buildPortal(island, theme)
	if isStart then
		buildUpgradeShrine(island, theme)
		buildLeaderboard(island, "Earned", "Most coins earned", -36, rgb(250, 172, 28))
		buildLeaderboard(island, "Rebirths", "Most rebirths", 36, rgb(236, 92, 148))
	end
	theme.Decorate(island)

	-- Invisible marker: coins appear within Radius studs of it.
	local area = PartKit.Block(island, "CoinArea", Vector3.new(1, 1, 1), CFrame.new(), WHITE)
	area.Transparency = 1
	area:SetAttribute("Radius", COIN_RADIUS)

	-- Everything above is built around (0, 0, 0). Move it to where the island belongs.
	local offset = IslandConfig[islandId].Position
	for _, item in island:GetDescendants() do
		if item:IsA("BasePart") then
			item.CFrame += offset
		end
	end
	return island
end

function MapBuilder.BuildMap(): Model
	local map = Instance.new("Model")
	map.Name = "Map"
	for islandId in IslandConfig do
		MapBuilder.BuildIsland(islandId).Parent = map
	end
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
