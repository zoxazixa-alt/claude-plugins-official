--!strict
-- IslandsPanel: unlock new islands and travel between them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PetEmpire = ReplicatedStorage:WaitForChild("PetEmpire")
local EggConfig = require(PetEmpire.Config.EggConfig)
local IslandConfig = require(PetEmpire.Config.IslandConfig)
local ClientNet = require(PetEmpire.Shared.ClientNet)
local ClientState = require(PetEmpire.Shared.ClientState)
local NumberFormat = require(PetEmpire.Shared.NumberFormat)
local PropBuilder = require(PetEmpire.Shared.PropBuilder)
local UI = script.Parent.Parent
local Kit = require(UI.Kit)
local Windows = require(UI.Windows)

local localPlayer = game:GetService("Players").LocalPlayer

local IslandsPanel = {}

local function buildRow(parent: Instance, islandId: string)
	local island = IslandConfig[islandId]
	local asking = false
	local button: Kit.Button
	button = Kit.Button({
		Name = "Go",
		Text = "",
		Color = Kit.Green,
		Size = UDim2.fromOffset(150, 58),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		TextSize = 20,
		OnClick = function()
			local profile = ClientState.Get()
			if asking or not profile then
				return
			end
			asking = true
			local unlocked = profile.Islands[islandId]
			local result = ClientNet.Ask("IslandAction", if unlocked then "Travel" else "Unlock", islandId)
			asking = false
			if result.Success then
				Windows.Close()
				Kit.Toast(if unlocked then `Welcome to {island.Name}!` else `{island.Name} unlocked!`, island.Color:Lerp(Color3.new(), 0.3))
			else
				Kit.Toast(result.Message)
			end
		end,
	})

	local eggId = "Meadow"
	for id, egg in EggConfig do
		if egg.Island == islandId and (EggConfig[eggId].Island ~= islandId or egg.Order > EggConfig[eggId].Order) then
			eggId = id
		end
	end
	Kit.New("Frame", { Name = islandId, LayoutOrder = island.Order, Size = UDim2.new(1, -4, 0, 112), BackgroundColor3 = Kit.Card, Parent = parent }, {
		Kit.Corner(16),
		Kit.Outline(island.Color, 3),
		Kit.New("Frame", { Name = "IconBack", Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(86, 92), BackgroundColor3 = island.Color:Lerp(Color3.new(1, 1, 1), 0.5) }, {
			Kit.Corner(14),
			Kit.Picture(PropBuilder.Egg(eggId), 8.2, { Name = "Icon", Size = UDim2.fromScale(1, 1) }),
		}),
		Kit.Label({ Name = "IslandName", Position = UDim2.fromOffset(110, 10), Size = UDim2.new(1, -280, 0, 28), Font = Kit.TitleFont, TextSize = 23, Text = island.Name }),
		Kit.Label({ Name = "Detail", Position = UDim2.fromOffset(110, 38), Size = UDim2.new(1, -280, 0, 40), TextSize = 17, TextColor3 = Kit.InkSoft, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Text = island.Detail }),
		Kit.Label({ Name = "Bonus", Position = UDim2.fromOffset(110, 80), Size = UDim2.new(1, -280, 0, 22), TextSize = 18, TextColor3 = island.Color:Lerp(Color3.new(), 0.4), Text = `Coins worth x{island.CoinMultiplier}` }),
		button.Instance,
	})

	local function refresh()
		local profile = ClientState.Get()
		if not profile then
			return
		end
		local here = (localPlayer:GetAttribute("Island") or "Meadow") == islandId
		if profile.Islands[islandId] then
			button.SetText(if here then "Go to start" else "Travel")
			button.SetColor(Kit.Green)
			button.SetEnabled(true)
		else
			button.SetText(`{NumberFormat.Short(island.Price)} coins`)
			button.SetColor(Kit.Gold)
			button.SetEnabled(profile.Coins >= island.Price)
		end
	end
	ClientState.Observe(refresh)
	localPlayer:GetAttributeChangedSignal("Island"):Connect(refresh)
end

function IslandsPanel.Start()
	local window = Windows.Create("Islands", "Islands", Kit.Teal)
	local count = 0
	local list = Kit.List(window.Content, 10)
	for islandId in IslandConfig do
		buildRow(list, islandId)
		count += 1
	end
	list.CanvasSize = UDim2.fromOffset(0, count * 122 + 2)
end

return IslandsPanel
