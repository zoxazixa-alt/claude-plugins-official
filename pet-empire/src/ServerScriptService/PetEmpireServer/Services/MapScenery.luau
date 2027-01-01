--!strict
-- MapScenery: the colours and decorations that give each island its own look.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PetEmpire = ReplicatedStorage:WaitForChild("PetEmpire")
local PartKit = require(PetEmpire.Shared.PartKit)

export type Theme = {
	Ground: Color3,
	GroundMaterial: Enum.Material,
	Edge: Color3,
	Patch: Color3,
	Rock: Color3,
	RockDark: Color3,
	Stone: Color3,
	StoneDark: Color3,
	Accent: Color3,
	Glow: Color3,
	Decorate: (island: Instance) -> (),
}

local rgb = Color3.fromRGB
local GRASS = rgb(126, 211, 92)
local GRASS_EDGE = rgb(92, 184, 78)
local DIRT = rgb(176, 124, 84)
local DIRT_DARK = rgb(140, 96, 72)
local STONE = rgb(236, 226, 206)
local STONE_DARK = rgb(206, 190, 166)
local TRUNK = rgb(150, 100, 66)
local WHITE = Color3.new(1, 1, 1)
local LEAF_COLORS = { rgb(86, 186, 84), rgb(112, 204, 88), rgb(64, 166, 92), rgb(255, 170, 196) }
local FLOWER_COLORS = { rgb(255, 120, 150), rgb(255, 214, 84), rgb(255, 255, 255), rgb(168, 132, 250) }

local function flat(x: number, y: number, z: number): CFrame
	return CFrame.new(x, y, z)
end

local function solid(part: Part): Part
	part.CanCollide = true
	part.CanQuery = true
	part.CastShadow = true
	return part
end

local function newFolder(parent: Instance, name: string): Folder
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent
	return folder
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

-- Keeps decorations away from the plaza, paths, eggs, portal and boards.
local function farFromPlaces(x: number, z: number, gap: number): boolean
	local places = { { 0, 0, 30 }, { -27, -57, 13 }, { 0, -66, 13 }, { 27, -57, 13 }, { 66, 0, 13 }, { -62, 6, 23 }, { 0, -42, 14 }, { 42, 0, 14 }, { 0, 50, 20 }, { -36, -31, 11 }, { 36, -31, 11 } }
	for _, place in places do
		if (Vector2.new(x, z) - Vector2.new(place[1], place[2])).Magnitude < place[3] + gap then
			return false
		end
	end
	return true
end

-- Calls place() for a number of random open spots.
local function scatter(random: Random, count: number, place: (index: number, x: number, z: number, angle: number) -> ())
	local placed = 0
	while placed < count do
		local angle, distance = random:NextNumber(0, math.pi * 2), random:NextNumber(30, 100)
		local x, z = math.cos(angle) * distance, math.sin(angle) * distance
		if farFromPlaces(x, z, 1) then
			placed += 1
			place(placed, x, z, angle)
		end
	end
end

local function buildLamps(parent: Instance, post: Color3, light: Color3)
	for index = 0, 5 do
		local angle = math.rad(index * 60 + 30)
		if index ~= 1 and index ~= 4 then -- the paths to the eggs and the portal stay clear
			local x, z = math.cos(angle) * 23.6, math.sin(angle) * 23.6
			solid(PartKit.Cylinder(parent, "LampPost", 0.7, 7, flat(x, 3.5, z), post))
			local bulb = PartKit.Oval(parent, "LampBulb", Vector3.new(2, 2, 2), flat(x, 7.6, z), light)
			bulb.Material = Enum.Material.Neon
		end
	end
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

local function buildSky(parent: Instance)
	local folder = newFolder(parent, "SkyScenery")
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

local function decorateMeadow(parent: Instance)
	local folder = newFolder(parent, "Nature")
	buildPond(folder)
	buildSky(parent)
	local random = Random.new(2027) -- a fixed seed, so the island always looks the same

	for index = 0, 21 do
		local angle = math.rad(index * 360 / 22 + random:NextNumber(-5, 5))
		local distance = random:NextNumber(96, 104)
		buildTree(folder, Vector3.new(math.cos(angle) * distance, 0, math.sin(angle) * distance), random:NextNumber(0.9, 1.35), LEAF_COLORS[random:NextInteger(1, #LEAF_COLORS)])
	end
	for _, spot in { { -38, 48 }, { 46, 46 }, { 62, -44 }, { -62, -44 } } do
		buildTree(folder, Vector3.new(spot[1], 0, spot[2]), random:NextNumber(1, 1.3), LEAF_COLORS[random:NextInteger(1, #LEAF_COLORS)])
	end

	scatter(random, 46, function(placed, x, z, angle)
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
	end)
	buildLamps(folder, rgb(112, 92, 132), rgb(255, 232, 158))
end

-- Coral Lagoon ---------------------------------------------------------------------

local CORAL_COLORS = { rgb(255, 112, 120), rgb(255, 160, 92), rgb(216, 112, 226), rgb(255, 206, 92) }

local function buildPalm(parent: Instance, x: number, z: number, scale: number, lean: number)
	local folder = newFolder(parent, "PalmTree")
	local top = flat(x, 0, z) * CFrame.Angles(0, lean, 0)
	for index = 1, 5 do
		top *= CFrame.Angles(0, 0, math.rad(-5))
		solid(PartKit.Cylinder(folder, "Trunk", (2.1 - index * 0.16) * scale, 3 * scale, top * flat(0, 1.4 * scale, 0), if index % 2 == 0 then rgb(196, 146, 96) else rgb(176, 126, 82)))
		top *= flat(0, 2.7 * scale, 0)
	end
	for index = 0, 6 do
		local leaf = top * CFrame.Angles(0, math.rad(index * 360 / 7), 0) * CFrame.Angles(math.rad(-18), 0, 0)
		PartKit.Oval(folder, "PalmLeaf", Vector3.new(2, 0.5, 6) * scale, leaf * flat(0, 0.2, -2.8 * scale), rgb(74, 184, 96)).CastShadow = true
		PartKit.Oval(folder, "PalmTip", Vector3.new(1.5, 0.45, 4) * scale, leaf * flat(0, -0.9 * scale, -6.2 * scale) * CFrame.Angles(math.rad(-26), 0, 0), rgb(104, 206, 104)).CastShadow = true
	end
	for index = 0, 2 do
		PartKit.Oval(folder, "Coconut", Vector3.one * 1.2 * scale, top * CFrame.Angles(0, math.rad(index * 120), 0) * flat(0, -0.5 * scale, -0.9 * scale), rgb(122, 82, 56))
	end
end

local function buildCoral(parent: Instance, x: number, z: number, scale: number, color: Color3)
	local folder = newFolder(parent, "Coral")
	for index, branch in { { 0, 0, 5 }, { 24, 40, 4 }, { -26, 10, 4.2 }, { 20, 170, 3.4 }, { -20, 120, 3.6 } } do
		local base = flat(x, 0, z) * CFrame.Angles(0, math.rad(branch[2]), 0) * CFrame.Angles(0, 0, math.rad(branch[1]))
		local height = branch[3] * scale
		PartKit.Oval(folder, "CoralBranch", Vector3.new(1.1 * scale, height, 1.1 * scale), base * flat(0, height * 0.45, 0), color).CastShadow = true
		PartKit.Oval(folder, "CoralTip", Vector3.one * 1.3 * scale, base * flat(0, height * 0.9, 0), color:Lerp(WHITE, if index % 2 == 0 then 0.45 else 0.25))
	end
end

local function decorateCoral(parent: Instance)
	local folder = newFolder(parent, "Nature")
	buildSky(parent)
	local random = Random.new(404)

	-- A ring of shallow water around the beach, and a lagoon on the west side.
	local sea = PartKit.Cylinder(parent, "Sea", 330, 2, flat(0, -5.4, 0), rgb(64, 196, 228))
	sea.Material = Enum.Material.Glass
	sea.Transparency = 0.25
	PartKit.Cylinder(parent, "SeaFoam", 240, 0.3, flat(0, -4.5, 0), rgb(226, 252, 255)).Transparency = 0.3
	solid(PartKit.Cylinder(folder, "LagoonEdge", 42, 0.6, flat(-62, 0, 6), rgb(255, 244, 214)))
	local lagoon = solid(PartKit.Cylinder(folder, "Lagoon", 36, 0.6, flat(-62, 0.1, 6), rgb(64, 214, 222)))
	lagoon.Material = Enum.Material.Glass
	lagoon.Transparency = 0.15
	for index = 0, 6 do
		local angle = math.rad(index * 51)
		buildCoral(folder, -62 + math.cos(angle) * 20, 6 + math.sin(angle) * 20, random:NextNumber(0.7, 1.1), CORAL_COLORS[index % #CORAL_COLORS + 1])
	end

	for index = 0, 17 do
		local angle = math.rad(index * 20 + random:NextNumber(-5, 5))
		local distance = random:NextNumber(92, 103)
		buildPalm(folder, math.cos(angle) * distance, math.sin(angle) * distance, random:NextNumber(0.9, 1.3), random:NextNumber(0, 6))
	end
	for _, spot in { { 46, 46 }, { -40, 54 }, { 66, -40 }, { 70, 10 } } do
		buildPalm(folder, spot[1], spot[2], 1.2, spot[1])
	end

	-- Two beach umbrellas with towels.
	for index, spot in { { 44, 26 }, { 48, -14 } } do
		local x, z = spot[1], spot[2]
		solid(PartKit.Cylinder(folder, "UmbrellaPole", 0.5, 9, flat(x, 4.5, z), WHITE))
		for stripe = 0, 7 do
			PartKit.Oval(folder, "UmbrellaTop", Vector3.new(3.8, 0.9, 6.4), flat(x, 8.8, z) * CFrame.Angles(0, math.rad(stripe * 45), 0) * CFrame.Angles(math.rad(-16), 0, 0) * flat(0, 0, -2.9), if stripe % 2 == 0 then CORAL_COLORS[index] else WHITE).CastShadow = true
		end
		PartKit.Block(folder, "Towel", Vector3.new(4, 0.15, 8), flat(x + 5, 0.08, z), rgb(92, 190, 236))
	end

	scatter(random, 40, function(index, x, z, angle)
		local kind = index % 4
		if kind == 0 then
			buildCoral(folder, x, z, random:NextNumber(0.5, 0.9), CORAL_COLORS[random:NextInteger(1, #CORAL_COLORS)])
		elseif kind == 1 then
			for arm = 0, 4 do -- starfish
				PartKit.Oval(folder, "Starfish", Vector3.new(0.7, 0.35, 1.7), flat(x, 0.15, z) * CFrame.Angles(0, angle + math.rad(arm * 72), 0) * flat(0, 0, -0.7), rgb(255, 138, 92))
			end
		elseif kind == 2 then
			local size = random:NextNumber(2, 4)
			solid(PartKit.Oval(folder, "Boulder", Vector3.new(size * 1.4, size, size * 1.1), flat(x, size * 0.2, z) * CFrame.Angles(0, angle, 0), rgb(222, 206, 186)))
		else
			PartKit.Oval(folder, "Shell", Vector3.new(1.5, 0.7, 1.2), flat(x, 0.3, z) * CFrame.Angles(0, angle, 0), rgb(255, 222, 226))
			PartKit.Oval(folder, "Pearl", Vector3.one * 0.5, flat(x, 0.65, z), WHITE)
		end
	end)
	buildLamps(folder, rgb(176, 126, 82), rgb(255, 224, 146))
end

-- Starfall Summit --------------------------------------------------------------------

local CRYSTAL_COLORS = { rgb(150, 108, 255), rgb(96, 206, 255), rgb(255, 120, 220) }

local function buildCrystals(parent: Instance, x: number, z: number, scale: number, color: Color3)
	local folder = newFolder(parent, "Crystals")
	for index, shard in { { 0, 0, 9, 2.4 }, { 20, 20, 6.4, 1.8 }, { 24, 140, 5.6, 1.7 }, { 22, 255, 6.8, 1.9 } } do
		local height, width = shard[3] * scale, shard[4] * scale
		local base = flat(x, 0, z) * CFrame.Angles(0, math.rad(shard[2]), 0) * CFrame.Angles(math.rad(shard[1]), 0, 0)
		local crystal = solid(PartKit.Block(folder, "Crystal", Vector3.new(width, height, width), base * flat(0, height * 0.38, 0) * CFrame.Angles(0, math.rad(index * 20), 0), color:Lerp(WHITE, (index - 1) * 0.1)))
		crystal.Material = Enum.Material.Neon
		crystal.Transparency = 0.15
		PartKit.Block(folder, "CrystalTip", Vector3.one * width * 0.71, base * flat(0, height * 0.88, 0) * CFrame.Angles(0, math.rad(index * 20), 0) * CFrame.Angles(math.rad(45), 0, math.rad(45)), color:Lerp(WHITE, 0.4)).Material = Enum.Material.Neon
	end
end

local function decorateStarfall(parent: Instance)
	local folder = newFolder(parent, "Nature")
	local sky = newFolder(parent, "SkyScenery")
	local random = Random.new(909)
	local nightLeaves = { rgb(112, 92, 208), rgb(84, 112, 206), rgb(186, 112, 214) }

	for index = 0, 19 do
		local angle = math.rad(index * 18 + random:NextNumber(-4, 4))
		local distance = random:NextNumber(94, 103)
		local x, z = math.cos(angle) * distance, math.sin(angle) * distance
		if index % 2 == 0 then
			buildCrystals(folder, x, z, random:NextNumber(1, 1.9), CRYSTAL_COLORS[index // 2 % #CRYSTAL_COLORS + 1])
		else
			buildTree(folder, Vector3.new(x, 0, z), random:NextNumber(0.9, 1.3), nightLeaves[random:NextInteger(1, #nightLeaves)])
		end
	end

	-- A moonlit pool with a fallen star in the middle.
	solid(PartKit.Cylinder(folder, "PoolEdge", 40, 0.6, flat(-62, 0, 6), rgb(168, 156, 220)))
	local pool = solid(PartKit.Cylinder(folder, "Pool", 34, 0.6, flat(-62, 0.1, 6), rgb(70, 88, 196)))
	pool.Material = Enum.Material.Glass
	for index = 0, 4 do
		local point = PartKit.Oval(folder, "FallenStar", Vector3.new(3.2, 9, 2.6), flat(-62, 8, 6) * CFrame.Angles(0, math.rad(90), math.rad(12 + index * 72)) * flat(0, 3.4, 0), rgb(255, 224, 120))
		point.Material = Enum.Material.Neon
	end

	scatter(random, 38, function(index, x, z, angle)
		local kind = index % 4
		if kind == 0 then
			buildCrystals(folder, x, z, random:NextNumber(0.3, 0.6), CRYSTAL_COLORS[random:NextInteger(1, #CRYSTAL_COLORS)])
		elseif kind == 1 then
			PartKit.Cylinder(folder, "GlowStem", 0.6, 2.4, flat(x, 1.2, z), rgb(226, 216, 255))
			PartKit.Oval(folder, "GlowCap", Vector3.new(3, 1.7, 3), flat(x, 2.6, z), CRYSTAL_COLORS[random:NextInteger(1, #CRYSTAL_COLORS)]).Material = Enum.Material.Neon
		elseif kind == 2 then
			local size = random:NextNumber(2.4, 4.6)
			solid(PartKit.Oval(folder, "MoonRock", Vector3.new(size * 1.3, size, size), flat(x, size * 0.2, z) * CFrame.Angles(0, angle, 0), rgb(132, 124, 178)))
		else
			PartKit.Cylinder(folder, "FlowerStem", 0.2, 1.4, flat(x, 0.7, z), rgb(70, 76, 150))
			PartKit.Oval(folder, "StarFlower", Vector3.new(1.1, 0.6, 1.1), flat(x, 1.5, z), rgb(255, 232, 150)).Material = Enum.Material.Neon
		end
	end)
	buildLamps(folder, rgb(70, 60, 120), rgb(190, 170, 255))

	-- The moon, and stars floating around the peak.
	PartKit.Oval(sky, "Moon", Vector3.one * 70, flat(-120, 120, -250), rgb(255, 246, 214)).Material = Enum.Material.Neon
	for _ = 1, 40 do
		local angle, distance = random:NextNumber(0, math.pi * 2), random:NextNumber(140, 300)
		PartKit.Oval(sky, "Star", Vector3.one * random:NextNumber(1, 2.6), flat(math.cos(angle) * distance, random:NextNumber(-30, 130), math.sin(angle) * distance), rgb(255, 244, 206)).Material = Enum.Material.Neon
	end
end

local MapScenery = {}

MapScenery.Themes = {
	Meadow = {
		Ground = GRASS,
		GroundMaterial = Enum.Material.Grass,
		Edge = GRASS_EDGE,
		Patch = rgb(112, 198, 84),
		Rock = DIRT,
		RockDark = DIRT_DARK,
		Stone = STONE,
		StoneDark = STONE_DARK,
		Accent = rgb(255, 214, 92),
		Glow = rgb(96, 196, 255),
		Decorate = decorateMeadow,
	},
	Coral = {
		Ground = rgb(250, 226, 168),
		GroundMaterial = Enum.Material.Sand,
		Edge = rgb(236, 202, 138),
		Patch = rgb(243, 214, 150),
		Rock = rgb(226, 170, 128),
		RockDark = rgb(198, 134, 112),
		Stone = rgb(255, 250, 238),
		StoneDark = rgb(150, 214, 214),
		Accent = rgb(255, 128, 112),
		Glow = rgb(64, 222, 226),
		Decorate = decorateCoral,
	},
	Starfall = {
		Ground = rgb(112, 98, 184),
		GroundMaterial = Enum.Material.Grass,
		Edge = rgb(86, 72, 156),
		Patch = rgb(100, 86, 170),
		Rock = rgb(92, 82, 142),
		RockDark = rgb(68, 60, 116),
		Stone = rgb(206, 200, 240),
		StoneDark = rgb(150, 140, 206),
		Accent = rgb(255, 216, 112),
		Glow = rgb(190, 116, 255),
		Decorate = decorateStarfall,
	},
} :: { [string]: Theme }

return MapScenery
