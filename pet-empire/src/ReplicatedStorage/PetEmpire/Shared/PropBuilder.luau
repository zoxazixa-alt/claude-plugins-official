--!strict
-- PropBuilder: eggs, coins, gems and the 3D icons used on buttons.

local EggConfig = require(script.Parent.Parent.Config.EggConfig)
local PartKit = require(script.Parent.PartKit)

local PropBuilder = {}

local GOLD = Color3.fromRGB(255, 200, 48)
local GOLD_DARK = Color3.fromRGB(236, 152, 24)
local GEM = Color3.fromRGB(84, 214, 255)
local WHITE = Color3.new(1, 1, 1)

local function newModel(name: string): (Model, Part)
	local model = Instance.new("Model")
	model.Name = name
	local root = PartKit.Block(model, "Root", Vector3.new(0.5, 0.5, 0.5), CFrame.new(), WHITE)
	root.Transparency = 1
	model.PrimaryPart = root
	return model, root
end

-- An egg 3.4 studs tall, centred on its Root.
function PropBuilder.Egg(eggId: string): Model
	local egg = EggConfig[eggId]
	local model = newModel(eggId .. "Egg")
	PartKit.Oval(model, "Shell", Vector3.new(2.6, 2.8, 2.6), CFrame.new(0, -0.3, 0), egg.Shell)
	PartKit.Oval(model, "ShellTop", Vector3.new(2.3, 3.2, 2.3), CFrame.new(0, 0.1, 0), egg.Shell)

	-- Spots sit on the shell, facing outwards.
	local spots = {
		{ 0, 10, 0.75 }, { 62, -18, 0.6 }, { 125, 22, 0.7 }, { 185, -8, 0.8 }, { 245, 26, 0.55 },
		{ 300, -16, 0.72 }, { 30, 48, 0.5 }, { 155, -36, 0.55 }, { 335, -42, 0.55 }, { 275, 55, 0.45 },
	}
	for _, spot in spots do
		local yaw, pitch, size = math.rad(spot[1]), math.rad(spot[2]), spot[3]
		local direction = Vector3.new(math.cos(pitch) * math.sin(yaw), math.sin(pitch), -math.cos(pitch) * math.cos(yaw))
		local point = Vector3.new(direction.X * 1.24, direction.Y * 1.5 - 0.1, direction.Z * 1.24)
		PartKit.Oval(model, "Spot", Vector3.new(size, size, 0.22), CFrame.lookAt(point, point + direction), egg.Spots)
	end
	return model
end

-- Coins and gems are built facing -Z so they can spin around the Y axis.
function PropBuilder.Coin(scale: number): Model
	local model = newModel("Coin")
	local facing = CFrame.Angles(math.rad(90), 0, 0)
	PartKit.Cylinder(model, "Rim", 2.2 * scale, 0.36 * scale, facing, GOLD_DARK)
	PartKit.Cylinder(model, "Face", 1.8 * scale, 0.46 * scale, facing, GOLD)
	PartKit.Block(model, "Mark", Vector3.new(0.68, 0.68, 0.56) * scale, CFrame.Angles(0, 0, math.rad(45)), Color3.fromRGB(255, 236, 150))
	return model
end

function PropBuilder.CoinPile(): Model
	local model = newModel("CoinPile")
	for index, offset in { Vector3.new(0, -0.6, 0), Vector3.new(0.12, -0.2, 0.08), Vector3.new(-0.1, 0.2, -0.06), Vector3.new(0.06, 0.6, 0.04) } do
		PartKit.Cylinder(model, "Coin", 2.3, 0.36, CFrame.new(offset), if index % 2 == 0 then GOLD else GOLD_DARK)
	end
	PartKit.Cylinder(model, "TopFace", 1.7, 0.1, CFrame.new(0.06, 0.8, 0.04), Color3.fromRGB(255, 236, 150))
	return model
end

function PropBuilder.Gem(): Model
	local model = newModel("Gem")
	local tilt = CFrame.Angles(math.rad(45), 0, math.rad(35.26))
	PartKit.Block(model, "Crystal", Vector3.new(1.25, 1.25, 1.25), tilt, GEM)
	PartKit.Block(model, "CrystalCore", Vector3.new(1, 1, 1), CFrame.Angles(0, math.rad(30), 0) * tilt * CFrame.new(0.12, 0.12, 0.12), Color3.fromRGB(190, 244, 255))
	return model
end

-- 3D icon for the Upgrades button: a chunky upward arrow.
function PropBuilder.ArrowIcon(): Model
	local model = newModel("ArrowIcon")
	local green = Color3.fromRGB(104, 216, 92)
	PartKit.Block(model, "Shaft", Vector3.new(0.95, 1.7, 0.7), CFrame.new(0, -0.65, 0), green)
	PartKit.Block(model, "HeadLeft", Vector3.new(0.85, 1.9, 0.7), CFrame.new(-0.52, 0.5, 0) * CFrame.Angles(0, 0, math.rad(-45)), green)
	PartKit.Block(model, "HeadRight", Vector3.new(0.85, 1.9, 0.7), CFrame.new(0.52, 0.5, 0) * CFrame.Angles(0, 0, math.rad(45)), green)
	return model
end

-- 3D icon for the Islands button: a tiny floating island.
function PropBuilder.IslandIcon(): Model
	local model = newModel("IslandIcon")
	PartKit.Oval(model, "Rock", Vector3.new(2, 1.9, 2), CFrame.new(0, -0.85, 0), Color3.fromRGB(176, 124, 84))
	PartKit.Cylinder(model, "Grass", 2.7, 0.5, CFrame.new(0, -0.35, 0), Color3.fromRGB(126, 211, 92))
	PartKit.Cylinder(model, "Trunk", 0.3, 0.9, CFrame.new(0.2, 0.3, 0), Color3.fromRGB(150, 100, 66))
	PartKit.Oval(model, "Leaves", Vector3.new(1.5, 1.3, 1.5), CFrame.new(0.2, 1.1, 0), Color3.fromRGB(64, 166, 92))
	PartKit.Oval(model, "Bush", Vector3.new(0.7, 0.6, 0.7), CFrame.new(-0.75, 0, -0.4), Color3.fromRGB(255, 170, 196))
	return model
end

-- 3D icon for the Quests button: a page with ticks.
function PropBuilder.QuestIcon(): Model
	local model = newModel("QuestIcon")
	PartKit.Block(model, "Back", Vector3.new(2.1, 2.7, 0.24), CFrame.new(), Color3.fromRGB(196, 130, 72))
	PartKit.Block(model, "Page", Vector3.new(1.75, 2.3, 0.3), CFrame.new(0, -0.05, -0.04), Color3.fromRGB(255, 250, 236))
	PartKit.Block(model, "Clip", Vector3.new(0.8, 0.4, 0.42), CFrame.new(0, 1.25, 0), Color3.fromRGB(206, 216, 232))
	for index = 0, 2 do
		PartKit.Oval(model, "Tick", Vector3.new(0.36, 0.36, 0.2), CFrame.new(0.55, 0.6 - index * 0.65, -0.2), Color3.fromRGB(64, 190, 92))
		PartKit.Block(model, "Line", Vector3.new(0.85, 0.16, 0.1), CFrame.new(-0.2, 0.6 - index * 0.65, -0.2), Color3.fromRGB(150, 140, 180))
	end
	return model
end

-- 3D icon for the Daily button: a present.
function PropBuilder.GiftIcon(): Model
	local model = newModel("GiftIcon")
	local red, gold = Color3.fromRGB(236, 84, 104), Color3.fromRGB(255, 214, 92)
	PartKit.Block(model, "Box", Vector3.new(2, 1.5, 2), CFrame.new(0, -0.5, 0), red)
	PartKit.Block(model, "Lid", Vector3.new(2.3, 0.5, 2.3), CFrame.new(0, 0.4, 0), red:Lerp(WHITE, 0.16))
	PartKit.Block(model, "RibbonAcross", Vector3.new(2.36, 2, 0.5), CFrame.new(0, -0.24, 0), gold)
	PartKit.Block(model, "RibbonAlong", Vector3.new(0.5, 2, 2.36), CFrame.new(0, -0.24, 0), gold)
	for _, side in { -1, 1 } do
		PartKit.Oval(model, "Bow", Vector3.new(1.05, 0.6, 0.5), CFrame.new(0.45 * side, 0.95, 0) * CFrame.Angles(0, 0, math.rad(28 * side)), gold)
	end
	return model
end

-- 3D icon for the Rebirth button: a shining star.
function PropBuilder.StarIcon(): Model
	local model = newModel("StarIcon")
	for index = 0, 4 do
		local spin = CFrame.Angles(0, 0, math.rad(index * 72))
		PartKit.Oval(model, "Point", Vector3.new(0.95, 2, 0.7), spin * CFrame.new(0, 0.7, 0), GOLD)
		PartKit.Oval(model, "Shine", Vector3.new(0.4, 1.2, 0.3), spin * CFrame.new(0, 0.62, -0.28), Color3.fromRGB(255, 240, 170))
	end
	return model
end

-- 3D icon for the Settings button: a cog.
function PropBuilder.GearIcon(): Model
	local model = newModel("GearIcon")
	local steel = Color3.fromRGB(206, 216, 232)
	local facing = CFrame.Angles(math.rad(90), 0, 0)
	PartKit.Cylinder(model, "Wheel", 2.1, 0.6, facing, steel)
	PartKit.Cylinder(model, "Hole", 0.9, 0.72, facing, Color3.fromRGB(92, 106, 134))
	for index = 0, 7 do
		PartKit.Block(model, "Tooth", Vector3.new(0.52, 0.6, 0.6), CFrame.Angles(0, 0, math.rad(index * 45)) * CFrame.new(0, 1.2, 0), steel)
	end
	return model
end

return table.freeze(PropBuilder)
