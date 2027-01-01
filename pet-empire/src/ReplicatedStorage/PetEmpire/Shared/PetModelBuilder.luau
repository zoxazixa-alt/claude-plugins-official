--!strict
-- PetModelBuilder: builds each pet's 3D model from its Look in PetConfig.
--
-- Every model faces -Z, is centred on an invisible part called "Root", and stands
-- with its feet PetModelBuilder.FootOffset studs below the Root.
--
-- CUSTOM MODELS: put a Model named after the pet id (for example "Fernfox") in
-- ReplicatedStorage > PetEmpire > CustomPets and set its PrimaryPart. It is used instead.

local PetConfig = require(script.Parent.Parent.Config.PetConfig)
local PartKit = require(script.Parent.PartKit)

local PetModelBuilder = {}

PetModelBuilder.FootOffset = 1.45

local EYE = Color3.fromRGB(38, 32, 46)
local WHITE = Color3.new(1, 1, 1)
local BLUSH = Color3.fromRGB(255, 146, 158)
local GOLD = Color3.fromRGB(255, 205, 70)
local LEAF = Color3.fromRGB(96, 190, 84)

local function at(x: number, y: number, z: number): CFrame
	return CFrame.new(x, y, z)
end

local function turn(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

local function buildBody(model: Model, look: PetConfig.Look)
	PartKit.Oval(model, "Body", Vector3.new(1.6, 1.5, 1.8), at(0, -0.6, 0.4), look.Body)
	PartKit.Oval(model, "Belly", Vector3.new(1.2, 1.15, 1), at(0, -0.65, -0.15), look.Belly)
	PartKit.Oval(model, "Head", Vector3.new(2.3, 2.05, 2), at(0, 0.5, -0.2), look.Body)

	for _, side in { -1, 1 } do
		PartKit.Oval(model, "FrontFoot", Vector3.new(0.6, 0.5, 0.75), at(0.45 * side, -1.2, -0.3), look.Body)
		PartKit.Oval(model, "BackFoot", Vector3.new(0.65, 0.5, 0.8), at(0.5 * side, -1.2, 0.85), look.Body)

		PartKit.Oval(model, "Eye", Vector3.new(0.42, 0.56, 0.24), at(0.5 * side, 0.52, -1.1) * turn(0, -22 * side, 0), EYE)
		PartKit.Oval(model, "EyeShine", Vector3.new(0.17, 0.2, 0.12), at(0.5 * side - 0.05, 0.66, -1.21), WHITE)
		PartKit.Oval(model, "Cheek", Vector3.new(0.34, 0.2, 0.14), at(0.76 * side, 0.18, -0.96) * turn(0, -38 * side, 0), BLUSH)
	end
end

local ears: { [string]: (Model, PetConfig.Look) -> () } = {}

function ears.None() end

function ears.Round(model, look)
	for _, side in { -1, 1 } do
		PartKit.Oval(model, "Ear", Vector3.new(0.8, 0.8, 0.45), at(0.8 * side, 1.35, -0.1), look.Body)
		PartKit.Oval(model, "InnerEar", Vector3.new(0.48, 0.48, 0.3), at(0.8 * side, 1.33, -0.24), look.Belly)
	end
end

function ears.Pointed(model, look)
	for _, side in { -1, 1 } do
		PartKit.Oval(model, "Ear", Vector3.new(0.68, 1.25, 0.4), at(0.72 * side, 1.45, -0.1) * turn(0, 0, -20 * side), look.Body)
		PartKit.Oval(model, "InnerEar", Vector3.new(0.38, 0.85, 0.3), at(0.72 * side, 1.42, -0.2) * turn(0, 0, -20 * side), look.Accent)
	end
end

function ears.Long(model, look)
	for _, side in { -1, 1 } do
		PartKit.Oval(model, "Ear", Vector3.new(0.56, 1.9, 0.4), at(0.5 * side, 1.95, 0) * turn(-8, 0, -10 * side), look.Body)
		PartKit.Oval(model, "InnerEar", Vector3.new(0.3, 1.4, 0.3), at(0.5 * side, 1.92, -0.12) * turn(-8, 0, -10 * side), look.Accent)
	end
end

function ears.Tuft(model, look)
	for _, side in { -1, 1 } do
		PartKit.Oval(model, "Ear", Vector3.new(0.22, 0.95, 0.22), at(0.55 * side, 1.65, -0.2) * turn(0, 0, -28 * side), look.Belly)
		PartKit.Oval(model, "EarTip", Vector3.new(0.42, 0.42, 0.42), at(0.8 * side, 2.08, -0.2), look.Accent)
	end
end

local tails: { [string]: (Model, PetConfig.Look) -> () } = {}

function tails.None() end

function tails.Puff(model, look)
	PartKit.Oval(model, "Tail", Vector3.new(0.8, 0.8, 0.8), at(0, -0.4, 1.4), look.Belly)
end

function tails.Long(model, look)
	PartKit.Oval(model, "Tail", Vector3.new(0.4, 0.4, 1.2), at(0, -0.3, 1.6) * turn(-35, 0, 0), look.Body)
	PartKit.Oval(model, "TailTip", Vector3.new(0.52, 0.52, 0.7), at(0, 0.2, 2) * turn(-60, 0, 0), look.Accent)
end

function tails.Leaf(model, look)
	PartKit.Oval(model, "Tail", Vector3.new(0.8, 0.8, 1.7), at(0, -0.05, 1.65) * turn(-45, 0, 0), look.Body)
	PartKit.Oval(model, "TailTip", Vector3.new(0.6, 0.6, 0.95), at(0, 0.5, 2.1) * turn(-60, 0, 0), look.Accent)
end

function tails.Flame(model, look)
	PartKit.Oval(model, "Tail", Vector3.new(0.45, 0.45, 1.1), at(0, -0.3, 1.5) * turn(-35, 0, 0), look.Body)
	PartKit.Oval(model, "GlowTailOuter", Vector3.new(0.85, 1.15, 0.85), at(0, 0.3, 2), look.Accent)
	PartKit.Oval(model, "GlowTailInner", Vector3.new(0.48, 0.7, 0.92), at(0, 0.2, 2.02), GOLD)
end

function tails.Fish(model, look)
	PartKit.Oval(model, "Tail", Vector3.new(0.6, 0.6, 1.2), at(0, -0.35, 1.5) * turn(-20, 0, 0), look.Body)
	for _, side in { -1, 1 } do
		PartKit.Oval(model, "TailTip", Vector3.new(0.9, 0.16, 0.55), at(0.38 * side, -0.05, 2.1) * turn(-20, 32 * side, 0), look.Accent)
	end
end

local extras: { [string]: (Model, PetConfig.Look) -> () } = {}

function extras.Snout(model, look)
	PartKit.Oval(model, "Snout", Vector3.new(0.85, 0.58, 0.5), at(0, 0.12, -1.12), look.Belly)
	PartKit.Oval(model, "Nose", Vector3.new(0.3, 0.2, 0.18), at(0, 0.27, -1.36), EYE)
end

function extras.Beak(model, look)
	PartKit.Oval(model, "Beak", Vector3.new(0.4, 0.34, 0.65), at(0, 0.2, -1.25) * turn(-15, 0, 0), look.Accent)
end

function extras.Sprout(model, look)
	PartKit.Cylinder(model, "Stem", 0.14, 0.65, at(0, 1.75, -0.1), look.Accent)
	for _, side in { -1, 1 } do
		PartKit.Oval(model, "Leaf", Vector3.new(0.85, 0.16, 0.46), at(0.38 * side, 2.12, -0.1) * turn(0, 0, 24 * side), LEAF)
	end
end

function extras.Wings(model, look)
	for _, side in { -1, 1 } do
		local name = if side == -1 then "WingLeft" else "WingRight"
		PartKit.Oval(model, name, Vector3.new(1.5, 0.95, 0.16), at(1.25 * side, 0, 0.75) * turn(0, -25 * side, 28 * side), look.Accent)
		PartKit.Oval(model, name, Vector3.new(0.95, 0.65, 0.18), at(1.05 * side, -0.5, 0.75) * turn(0, -25 * side, -10 * side), look.Belly)
	end
end

function extras.Horn(model, look)
	for index, width in { 0.44, 0.34, 0.24, 0.14 } do
		PartKit.Oval(model, "GlowHorn", Vector3.new(width, 0.42, width), at(0, 1.35 + index * 0.24, -0.5 - index * 0.07) * turn(-16, 0, 0), look.Accent)
	end
end

function extras.Antlers(model, look)
	for _, side in { -1, 1 } do
		PartKit.Oval(model, "GlowAntler", Vector3.new(0.2, 1.15, 0.2), at(0.52 * side, 1.95, 0) * turn(0, 0, -20 * side), look.Accent)
		PartKit.Oval(model, "GlowAntler", Vector3.new(0.17, 0.7, 0.17), at(0.9 * side, 2.1, 0) * turn(0, 0, -62 * side), look.Accent)
		PartKit.Oval(model, "GlowAntler", Vector3.new(0.15, 0.52, 0.15), at(0.5 * side, 2.25, -0.06) * turn(0, 0, 28 * side), look.Accent)
	end
end

function extras.Shell(model, look)
	PartKit.Oval(model, "Shell", Vector3.new(2.9, 2.5, 2.3), at(0, 0.05, 1), Color3.fromRGB(74, 128, 140))
	for index = 0, 5 do
		local spin = turn(0, index * 60, 0)
		PartKit.Oval(model, "GlowSpot", Vector3.new(0.42, 0.2, 0.42), at(0, 0.05, 1) * spin * at(0, 0.72, 0.9) * turn(42, 0, 0), look.Accent)
	end
	PartKit.Oval(model, "GlowSpot", Vector3.new(0.6, 0.3, 0.6), at(0, 1.24, 1), look.Accent)
end

function extras.Petals(model, look)
	for index = 0, 4 do
		local angle = math.rad(index * 72)
		PartKit.Oval(
			model,
			"Petal",
			Vector3.new(0.42, 0.42, 0.18),
			at(0.72 + math.cos(angle) * 0.27, 1.2 + math.sin(angle) * 0.27, -0.72) * turn(0, -25, 0),
			look.Accent
		)
	end
	PartKit.Oval(model, "PetalCentre", Vector3.new(0.3, 0.3, 0.26), at(0.72, 1.2, -0.78), GOLD)
end

function extras.Mane(model, look)
	for index = 0, 11 do
		local angle = math.rad(index * 30)
		PartKit.Oval(
			model,
			"GlowMane",
			Vector3.new(0.75, 1.05, 0.6),
			at(math.cos(angle) * 1.15, 0.5 + math.sin(angle) * 1.05, 0.15) * CFrame.Angles(0, 0, angle - math.rad(90)),
			if index % 2 == 0 then look.Accent else GOLD
		)
	end
end

function extras.Spikes(model, look)
	for row = 0, 2 do
		for column = -2, 2 do
			local tilt = turn(25 + row * 30, 0, 0) * turn(0, 0, -column * 24)
			PartKit.Oval(model, "Spike", Vector3.new(0.3, 0.85, 0.3), at(0, -0.1, 0.4) * tilt * at(0, 1, 0), look.Accent)
		end
	end
end

function extras.Halo(model, look)
	for index = 0, 11 do
		local angle = math.rad(index * 30)
		PartKit.Oval(model, "GlowHalo", Vector3.new(0.46, 0.16, 0.24), at(math.cos(angle) * 0.85, 2.75, math.sin(angle) * 0.85) * CFrame.Angles(0, -angle + math.rad(90), 0), look.Accent)
	end
end

function extras.Fin(model, look)
	for index, height in { 0.7, 1, 0.75 } do
		PartKit.Oval(model, "GlowFin", Vector3.new(0.18, height, 0.6), at(0, 1.35 + height * 0.25 - index * 0.14, -0.45 + index * 0.38) * turn(24, 0, 0), look.Accent)
	end
end

function extras.Bubbles(model)
	local blue = Color3.fromRGB(206, 244, 255)
	for _, spot in { { 1.3, 0.9, 0.2, 0.5 }, { -1.35, 0.3, 0.5, 0.4 }, { 1.1, 1.7, 0.1, 0.34 }, { -0.9, 1.7, 0.3, 0.44 } } do
		local bubble = PartKit.Oval(model, "Bubble", Vector3.one * spot[4], at(spot[1], spot[2], spot[3]), blue)
		bubble.Transparency = 0.35
	end
end

function extras.Coral(model, look)
	for index, lean in { -34, -12, 14, 36 } do
		local base = at(0, 1.35, 0.1) * turn(10, 0, lean)
		PartKit.Oval(model, "CoralBranch", Vector3.new(0.24, 0.95, 0.24), base * at(0, 0.45, 0), look.Accent)
		PartKit.Oval(model, "CoralTip", Vector3.new(0.34, 0.34, 0.34), base * at(0, 0.92, 0), if index % 2 == 0 then GOLD else look.Belly)
	end
end

function extras.Tentacles(model, look)
	for index = 0, 5 do
		local spin = at(0, -0.8, 0.45) * turn(0, 30 + index * 60, 0)
		PartKit.Oval(model, "Tentacle", Vector3.new(0.4, 0.36, 1.1), spin * at(0, -0.3, 1) * turn(12, 0, 0), look.Body)
		PartKit.Oval(model, "TentacleTip", Vector3.new(0.36, 0.36, 0.42), spin * at(0, -0.28, 1.5), look.Accent)
	end
end

function extras.Crystals(model, look)
	for index, lean in { -42, 0, 42 } do
		local size = if index == 2 then 1.35 else 1
		PartKit.Block(model, "GlowCrystal", Vector3.new(0.34, size, 0.34), at(0, -0.1, 0.95) * turn(32, 0, lean) * at(0, 1 + size * 0.2, 0) * turn(0, 45, 0), if index == 2 then look.Accent else look.Accent:Lerp(WHITE, 0.3))
	end
end

function extras.Star(model)
	for index = 0, 4 do
		PartKit.Oval(model, "GlowStar", Vector3.new(0.2, 0.5, 0.16), at(-0.74, 1.25, -0.72) * turn(0, 25, 0) * turn(0, 0, index * 72) * at(0, 0.2, 0), GOLD)
	end
end

function extras.Crown(model)
	PartKit.Cylinder(model, "Crown", 0.95, 0.3, at(0, 1.6, -0.15), GOLD)
	for index = 0, 4 do
		local angle = math.rad(index * 72 - 90)
		PartKit.Oval(model, "CrownPoint", Vector3.new(0.24, 0.5, 0.24), at(math.cos(angle) * 0.38, 1.85, -0.15 + math.sin(angle) * 0.38), GOLD)
	end
end

local function buildFromParts(petId: string): Model
	local look = PetConfig[petId].Look
	local model = Instance.new("Model")
	model.Name = petId

	local root = PartKit.Block(model, "Root", Vector3.new(1, 1, 1), CFrame.new(), WHITE)
	root.Transparency = 1
	model.PrimaryPart = root

	buildBody(model, look)
	ears[look.Ears](model, look)
	tails[look.Tail](model, look)
	for _, extra in look.Extra do
		extras[extra](model, look)
	end

	if look.Glow then
		for _, part in model:GetChildren() do
			if part:IsA("BasePart") and string.sub(part.Name, 1, 4) == "Glow" then
				part.Material = Enum.Material.Neon
			end
		end
	end
	return model
end

local function cloneCustomModel(petId: string): Model?
	local folder = script.Parent.Parent:FindFirstChild("CustomPets")
	local custom = folder and folder:FindFirstChild(petId)
	if not custom then
		return nil
	end
	if not custom:IsA("Model") or not custom.PrimaryPart then
		warn(`[PetEmpire] CustomPets.{petId} must be a Model with a PrimaryPart. Using the built-in pet instead.`)
		return nil
	end
	local model = custom:Clone()
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = true
			item.CanCollide = false
			item.CanTouch = false
			item.CanQuery = false
		end
	end
	return model
end

-- For menus and the hatching screen.
function PetModelBuilder.Build(petId: string): Model
	return cloneCustomModel(petId) or buildFromParts(petId)
end

-- For pets that follow players: the parts are joined so only the Root has to move.
function PetModelBuilder.BuildForWorld(petId: string): Model
	local model = PetModelBuilder.Build(petId)
	PartKit.WeldToRoot(model, model.PrimaryPart :: BasePart)
	return model
end

return table.freeze(PetModelBuilder)
