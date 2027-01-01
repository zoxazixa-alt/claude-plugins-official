--!strict
-- EggsPanel: choose an egg, see its exact odds, and hatch.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PetEmpire = ReplicatedStorage:WaitForChild("PetEmpire")
local EggConfig = require(PetEmpire.Config.EggConfig)
local IslandConfig = require(PetEmpire.Config.IslandConfig)
local PetConfig = require(PetEmpire.Config.PetConfig)
local RarityConfig = require(PetEmpire.Config.RarityConfig)
local ClientNet = require(PetEmpire.Shared.ClientNet)
local ClientState = require(PetEmpire.Shared.ClientState)
local Formulas = require(PetEmpire.Shared.Formulas)
local NumberFormat = require(PetEmpire.Shared.NumberFormat)
local PetModelBuilder = require(PetEmpire.Shared.PetModelBuilder)
local PropBuilder = require(PetEmpire.Shared.PropBuilder)
local UI = script.Parent.Parent
local HatchScreen = require(UI.HatchScreen)
local Kit = require(UI.Kit)
local Windows = require(UI.Windows)

local EggsPanel = {}

local selected = "Meadow"
local busy = false
local tabs: { [string]: { Frame: TextButton, Outline: UIStroke, Price: TextLabel } } = {}
local oddsList: ScrollingFrame
local tabWidth = 208
local hatchOne: Kit.Button
local hatchThree: Kit.Button
local storage: TextLabel

local function oddsCard(petId: string, chance: number, order: number)
	local pet = PetConfig[petId]
	local color = RarityConfig[pet.Rarity].Color
	local chanceLabel = Kit.Label({
		Name = "Chance",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, 0),
		Size = UDim2.new(1, 0, 0, 36),
		BackgroundTransparency = 0,
		BackgroundColor3 = color:Lerp(Color3.new(), 0.16),
		Font = Kit.TitleFont,
		TextSize = 22,
		TextColor3 = Color3.new(1, 1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = NumberFormat.Percent(chance),
	})
	Kit.Corner(12).Parent = chanceLabel
	Kit.New("Frame", { Name = petId, LayoutOrder = order, BackgroundColor3 = Kit.Card, Parent = oddsList }, {
		Kit.Corner(14),
		Kit.Outline(color, 3),
		Kit.Picture(PetModelBuilder.Build(petId), 10.5, { Name = "Picture", Size = UDim2.new(1, 0, 1, -80), Position = UDim2.fromOffset(0, 2) }),
		Kit.Label({ Name = "PetName", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 2, 1, -58), Size = UDim2.new(1, -4, 0, 22), TextSize = 19, TextXAlignment = Enum.TextXAlignment.Center, Text = pet.Name }),
		Kit.Label({ Name = "Rarity", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 2, 1, -38), Size = UDim2.new(1, -4, 0, 20), TextSize = 17, TextColor3 = color:Lerp(Color3.new(), 0.25), TextXAlignment = Enum.TextXAlignment.Center, Text = pet.Rarity }),
		chanceLabel,
	})
end

local function refreshButtons(profile: Formulas.Profile)
	local price = EggConfig[selected].Price
	local free = Formulas.PetStorage(profile.Upgrades) - Formulas.CountPets(profile.Pets)
	local unlocked = profile.Islands[EggConfig[selected].Island] == true
	for id, tab in tabs do
		tab.Price.Text = if profile.Islands[EggConfig[id].Island] then NumberFormat.Short(EggConfig[id].Price) .. " coins" else "Locked"
	end
	hatchOne.SetText(if unlocked then `Hatch 1: {NumberFormat.Short(price)}` else `Unlock {IslandConfig[EggConfig[selected].Island].Name}`)
	hatchThree.SetText(`Hatch 3: {NumberFormat.Short(price * 3)}`)
	hatchThree.SetColor(Kit.Purple)
	hatchOne.SetColor(if unlocked then Kit.Green else Kit.Teal)
	hatchOne.SetEnabled(not unlocked or not busy and profile.Coins >= price and free >= 1)
	hatchThree.SetEnabled(unlocked and not busy and profile.Coins >= price * 3 and free >= 3)
	storage.Text = `Storage {Formulas.CountPets(profile.Pets)}/{Formulas.PetStorage(profile.Upgrades)}`
end

local function choose(eggId: string)
	selected = eggId
	for id, tab in tabs do
		local active = id == eggId
		tab.Outline.Color = if active then EggConfig[id].Spots else Kit.Line
		tab.Outline.Thickness = if active then 4 else 2
		tab.Frame.BackgroundColor3 = if active then EggConfig[id].Shell:Lerp(Color3.new(1, 1, 1), 0.6) else Kit.Card
	end
	for _, item in oddsList:GetChildren() do
		if item:IsA("Frame") then
			item:Destroy()
		end
	end
	for index, reward in EggConfig[eggId].Rewards do
		oddsCard(reward.PetId, reward.Chance, index)
	end
	local profile = ClientState.Get()
	if profile then
		refreshButtons(profile)
	end
end

local function hatch(count: number)
	if busy then
		return
	end
	local owned = ClientState.Get()
	if owned and not owned.Islands[EggConfig[selected].Island] then
		Windows.Open("Islands", EggConfig[selected].Island)
		return
	end
	busy = true
	local eggId = selected
	local result = ClientNet.Ask("HatchEgg", eggId, count)
	if result.Success then
		HatchScreen.Play(eggId, result.PetIds)
	else
		Kit.Toast(result.Message)
	end
	busy = false
	local profile = ClientState.Get()
	if profile then
		refreshButtons(profile)
	end
end

local function buildTabs(parent: Instance)
	local ids = {}
	for eggId in EggConfig do
		table.insert(ids, eggId)
	end
	table.sort(ids, function(a, b)
		return EggConfig[a].Order < EggConfig[b].Order
	end)
	for index, eggId in ids do
		local egg = EggConfig[eggId]
		local outline = Kit.Outline(Kit.Line, 2)
		local price = Kit.Label({ Name = "Price", Position = UDim2.new(0, 54, 0.5, 1), Size = UDim2.new(1, -58, 0, 22), TextSize = 18, TextColor3 = Kit.InkSoft, Text = "" })
		local tab = Kit.New("TextButton", {
			Name = eggId .. "Tab",
			AutoButtonColor = false,
			Text = "",
			BackgroundColor3 = Kit.Card,
			Position = UDim2.fromOffset((index - 1) * tabWidth + 4, 4),
			Size = UDim2.fromOffset(tabWidth - 8, 62),
			Parent = parent,
		}, {
			Kit.Corner(14),
			outline,
			Kit.Picture(PropBuilder.Egg(eggId), 8.4, { Name = "Picture", Size = UDim2.fromOffset(52, 56), Position = UDim2.new(0, 2, 0.5, -28) }),
			Kit.Label({ Name = "EggName", Position = UDim2.new(0, 54, 0.5, -24), Size = UDim2.new(1, -58, 0, 24), Font = Kit.TitleFont, TextSize = 19, Text = egg.Name }),
			price,
		})
		tabs[eggId] = { Frame = tab, Outline = outline, Price = price }
		tab.Activated:Connect(function()
			choose(eggId)
		end)
	end
end

function EggsPanel.Start()
	local window = Windows.Create("Eggs", "Eggs", Kit.Gold)
	local tabBar = Kit.New("ScrollingFrame", {
		Name = "Tabs",
		Size = UDim2.new(1, 0, 0, 78),
		BackgroundTransparency = 1,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = Kit.InkSoft,
		ScrollingDirection = Enum.ScrollingDirection.X,
		Parent = window.Content,
	})
	buildTabs(tabBar)
	local tabCount = 0
	for _ in tabs do
		tabCount += 1
	end
	tabBar.CanvasSize = UDim2.fromOffset(tabCount * tabWidth, 0)

	local grid = Kit.New("UIGridLayout", { SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center, CellPadding = UDim2.fromOffset(10, 10) })
	oddsList = Kit.New("ScrollingFrame", {
		Name = "Odds",
		Position = UDim2.fromOffset(0, 82),
		Size = UDim2.new(1, 0, 1, -146),
		BackgroundTransparency = 1,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = Kit.InkSoft,
		CanvasSize = UDim2.new(),
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Parent = window.Content,
	}, { grid, Kit.Padding(4) })

	storage = Kit.Label({ Name = "Storage", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromOffset(150, 54), TextColor3 = Kit.InkSoft, TextSize = 18, Parent = window.Content })
	hatchOne = Kit.Button({ Name = "HatchOne", Text = "Hatch 1", Color = Kit.Green, Size = UDim2.fromOffset(210, 54), AnchorPoint = Vector2.new(1, 1), Parent = window.Content, OnClick = function()
		hatch(1)
	end })
	hatchThree = Kit.Button({ Name = "HatchThree", Text = "Hatch 3", Color = Kit.Purple, Size = UDim2.fromOffset(210, 54), AnchorPoint = Vector2.new(1, 1), Parent = window.Content, OnClick = function()
		hatch(3)
	end })

	window.OnLayout = function(width, height)
		local wide = width >= 640
		local columns = if wide then 5 else 3
		local cellWidth = math.floor((width - 14 - (columns - 1) * 10) / columns)
		local cellHeight = if wide then math.clamp(height - 146 - 10, 150, 330) else 190
		grid.CellSize = UDim2.fromOffset(cellWidth, cellHeight)
		local rows = math.ceil(5 / columns)
		oddsList.CanvasSize = UDim2.fromOffset(0, rows * (cellHeight + 10))

		local buttonWidth = if wide then 220 else math.floor((width - 10) / 2)
		hatchOne.Instance.Size = UDim2.fromOffset(buttonWidth, 54)
		hatchThree.Instance.Size = UDim2.fromOffset(buttonWidth, 54)
		hatchThree.Instance.Position = UDim2.fromScale(1, 1)
		hatchOne.Instance.Position = UDim2.new(1, -buttonWidth - 10, 1, 0)
		storage.Visible = wide
	end
	window.OnOpen = function(detail)
		choose(if type(detail) == "string" and EggConfig[detail] then detail else selected)
		local position = (EggConfig[selected].Order - 1) * tabWidth
		tabBar.CanvasPosition = Vector2.new(math.max(0, position - tabWidth), 0)
	end
	Windows.Refresh("Eggs")
	ClientState.Observe(refreshButtons)
end

return EggsPanel
