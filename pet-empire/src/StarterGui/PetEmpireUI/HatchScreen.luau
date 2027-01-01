--!strict
-- HatchScreen: the egg-hatching show. The pets were already chosen by the server;
-- this only reveals them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local PetEmpire = ReplicatedStorage:WaitForChild("PetEmpire")
local PetConfig = require(PetEmpire.Config.PetConfig)
local RarityConfig = require(PetEmpire.Config.RarityConfig)
local ClientState = require(PetEmpire.Shared.ClientState)
local NumberFormat = require(PetEmpire.Shared.NumberFormat)
local PetModelBuilder = require(PetEmpire.Shared.PetModelBuilder)
local PropBuilder = require(PetEmpire.Shared.PropBuilder)
local Kit = require(script.Parent.Kit)

type Slot = { Frame: Frame, Egg: ViewportFrame, EggModel: Model, Pet: ViewportFrame, PetModel: Model, Flash: Frame, Glow: Frame, Text: Frame }

local SHAKE_SECONDS = 1.7
local SHOW_SECONDS = 3.5

local HatchScreen = {}

local function reducedMotion(): boolean
	local profile = ClientState.Get()
	return profile ~= nil and profile.Settings.ReducedMotion == true
end

local function circle(name: string, size: number, color: Color3, transparency: number, zIndex: number): Frame
	return Kit.New("Frame", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(120, 130),
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = color,
		BackgroundTransparency = transparency,
		ZIndex = zIndex,
	}, { Kit.New("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
end

local function buildSlot(parent: Instance, order: number, eggId: string, petId: string): Slot
	local pet = PetConfig[petId]
	local color = RarityConfig[pet.Rarity].Color
	local eggModel, petModel = PropBuilder.Egg(eggId), PetModelBuilder.Build(petId)
	local egg = Kit.Picture(eggModel, 8.6, { Name = "Egg", Size = UDim2.fromOffset(240, 260), ZIndex = 3 })
	local picture = Kit.Picture(petModel, 10, { Name = "Pet", Size = UDim2.fromOffset(240, 260), ZIndex = 3, Visible = false })
	local glow = circle("Glow", 0, color, 0.35, 1)
	local flash = circle("Flash", 0, Color3.new(1, 1, 1), 0, 4)

	local nameLabel = Kit.Label({
		Name = "PetName",
		Size = UDim2.new(1, 0, 0, 36),
		Font = Kit.TitleFont,
		TextSize = 32,
		TextColor3 = Color3.new(1, 1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextTruncate = Enum.TextTruncate.None,
		Text = pet.Name,
	})
	Kit.TextOutline(Kit.Ink, 2.5).Parent = nameLabel
	local rarity = Kit.Label({
		Name = "Rarity",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 42),
		Size = UDim2.fromOffset(190, 34),
		BackgroundTransparency = 0,
		BackgroundColor3 = color:Lerp(Color3.new(), 0.18),
		TextColor3 = Color3.new(1, 1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = `{pet.Rarity}  +{NumberFormat.Decimal(pet.Power)}x`,
	})
	Kit.Corner(17).Parent = rarity
	local text = Kit.New("Frame", {
		Name = "Text",
		Position = UDim2.fromOffset(0, 262),
		Size = UDim2.fromOffset(240, 80),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 5,
	}, { nameLabel, rarity })

	local frame = Kit.New("Frame", {
		Name = "Slot" .. order,
		LayoutOrder = order,
		Size = UDim2.fromOffset(240, 345),
		BackgroundTransparency = 1,
		Parent = parent,
	}, { glow, egg, picture, flash, text })
	return { Frame = frame, Egg = egg, EggModel = eggModel, Pet = picture, PetModel = petModel, Flash = flash, Glow = glow, Text = text }
end

-- Plays the whole show and returns when the player has seen it.
function HatchScreen.Play(eggId: string, petIds: { string })
	local calm = reducedMotion()
	local tapped = false

	local overlay = Kit.New("TextButton", {
		Name = "HatchOverlay",
		Position = UDim2.fromOffset(0, -100),
		Size = UDim2.new(1, 0, 1, 200),
		BackgroundColor3 = Color3.fromRGB(30, 18, 72),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		ZIndex = 40,
		Parent = Kit.Screen(),
	})
	Kit.Tween(overlay, 0.2, { BackgroundTransparency = 0.18 })
	overlay.Activated:Connect(function()
		tapped = true
	end)

	local row = Kit.New("Frame", {
		Name = "Row",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(250 * #petIds, 345),
		BackgroundTransparency = 1,
		Parent = overlay,
	}, {
		Kit.New("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 10),
		}),
	})
	-- Three eggs must still fit side by side on a phone held upright.
	local screenSize = Kit.Screen().AbsoluteSize
	local fit = math.min((screenSize.X - 16) / (250 * #petIds), (screenSize.Y - 50) / 380, 1.2)
	Kit.New("UIScale", { Scale = fit, Parent = row })

	local hint = Kit.Label({
		Name = "Hint",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -112),
		Size = UDim2.fromOffset(300, 26),
		TextColor3 = Color3.new(1, 1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = "Tap to skip",
		Parent = overlay,
	})

	local slots: { Slot } = {}
	for index, petId in petIds do
		table.insert(slots, buildSlot(row, index, eggId, petId))
	end

	-- Waits, but stops early on a tap. update receives progress from 0 to 1.
	local function during(seconds: number, update: (progress: number, elapsed: number) -> ())
		local started = os.clock()
		tapped = false
		while not tapped do
			local elapsed = os.clock() - started
			if elapsed >= seconds then
				break
			end
			update(elapsed / seconds, elapsed)
			RunService.RenderStepped:Wait()
		end
	end

	if not calm then
		during(SHAKE_SECONDS, function(progress, elapsed)
			for index, slot in slots do
				local sway = math.sin(elapsed * 26 + index) * 0.28 * progress
				local squash = math.abs(math.sin(elapsed * 13)) * 0.2 * progress
				slot.EggModel:PivotTo(CFrame.new(0, squash, 0) * CFrame.Angles(0, elapsed * 0.8, sway))
			end
		end)
	end

	for _, slot in slots do
		slot.Egg.Visible = false
		slot.Pet.Visible = true
		slot.Text.Visible = true
		if calm then
			slot.Glow.Size = UDim2.fromOffset(200, 200)
		else
			slot.Flash.Size = UDim2.fromOffset(60, 60)
			Kit.Tween(slot.Flash, 0.4, { Size = UDim2.fromOffset(330, 330), BackgroundTransparency = 1 })
			Kit.Tween(slot.Glow, 0.5, { Size = UDim2.fromOffset(200, 200) }, Enum.EasingStyle.Back)
		end
	end
	hint.Text = "Tap to continue"

	task.wait(0.35) -- a quick double tap shouldn't hide the pet before it is seen
	during(SHOW_SECONDS, function(_, elapsed)
		if not calm then
			for _, slot in slots do
				slot.PetModel:PivotTo(CFrame.new(0, math.abs(math.sin(elapsed * 4)) * 0.3, 0) * CFrame.Angles(0, math.sin(elapsed * 1.6) * 0.6, 0))
			end
		end
	end)
	overlay:Destroy()
end

return HatchScreen
