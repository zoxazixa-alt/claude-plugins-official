--!strict
-- UpgradesPanel: spend coins and gems to get stronger.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PetEmpire = ReplicatedStorage:WaitForChild("PetEmpire")
local UpgradeConfig = require(PetEmpire.Config.UpgradeConfig)
local ClientNet = require(PetEmpire.Shared.ClientNet)
local ClientState = require(PetEmpire.Shared.ClientState)
local Formulas = require(PetEmpire.Shared.Formulas)
local NumberFormat = require(PetEmpire.Shared.NumberFormat)
local PetModelBuilder = require(PetEmpire.Shared.PetModelBuilder)
local PropBuilder = require(PetEmpire.Shared.PropBuilder)
local UI = script.Parent.Parent
local Kit = require(UI.Kit)
local Windows = require(UI.Windows)

-- What each upgrade shows: its picture, and the effect at a given level.
local DISPLAY: { [string]: { Icon: () -> Model, Distance: number, Effect: (level: number) -> string } } = {
	CoinPower = { Distance = 5.6, Icon = function()
		return PropBuilder.Coin(1)
	end, Effect = function(level)
		return `x{NumberFormat.Decimal(Formulas.CoinPowerMultiplier({ CoinPower = level }))} coins`
	end },
	WalkSpeed = { Distance = 7.4, Icon = PropBuilder.ArrowIcon, Effect = function(level)
		return `{Formulas.WalkSpeed({ WalkSpeed = level })} speed`
	end },
	PetStorage = { Distance = 10, Icon = function()
		return PetModelBuilder.Build("Mossbun")
	end, Effect = function(level)
		return `{Formulas.PetStorage({ PetStorage = level })} pets`
	end },
	EquipSlots = { Distance = 10, Icon = function()
		return PetModelBuilder.Build("Lilystag")
	end, Effect = function(level)
		return `{Formulas.EquipSlots({ EquipSlots = level })} pets`
	end },
}

local UpgradesPanel = {}

local function buildRow(parent: Instance, id: string)
	local upgrade, display = UpgradeConfig[id], DISPLAY[id]
	local asking = false
	local level = Kit.Label({ Name = "Level", Position = UDim2.fromOffset(100, 38), Size = UDim2.new(1, -250, 0, 20), TextSize = 17, TextColor3 = Kit.InkSoft })
	local effect = Kit.Label({ Name = "Effect", Position = UDim2.fromOffset(100, 59), Size = UDim2.new(1, -250, 0, 22), TextSize = 19, TextColor3 = upgrade.Color:Lerp(Color3.new(), 0.42) })
	local button = Kit.Button({
		Name = "Buy",
		Text = "",
		Color = if upgrade.Currency == "Gems" then Kit.Gem else Kit.Green,
		Size = UDim2.fromOffset(138, 56),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		TextSize = 20,
		OnClick = function()
			if asking then
				return
			end
			asking = true
			local result = ClientNet.Ask("BuyUpgrade", id)
			asking = false
			if not result.Success then
				Kit.Toast(result.Message)
			end
		end,
	})
	Kit.New("Frame", {
		Name = id,
		LayoutOrder = upgrade.Order,
		Size = UDim2.new(1, -4, 0, 92),
		BackgroundColor3 = Kit.Card,
		Parent = parent,
	}, {
		Kit.Corner(16),
		Kit.Outline(Kit.Line, 2),
		Kit.New("Frame", { Name = "IconBack", Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(76, 72), BackgroundColor3 = upgrade.Color:Lerp(Color3.new(1, 1, 1), 0.66) }, {
			Kit.Corner(14),
			Kit.Picture(display.Icon(), display.Distance, { Name = "Icon", Size = UDim2.fromScale(1, 1) }),
		}),
		Kit.Label({ Name = "UpgradeName", Position = UDim2.fromOffset(100, 10), Size = UDim2.new(1, -250, 0, 28), Font = Kit.TitleFont, TextSize = 24, Text = upgrade.Name }),
		level,
		effect,
		button.Instance,
	})

	ClientState.Observe(function(profile)
		local current = profile.Upgrades[id] or 0
		local cost = Formulas.UpgradeCost(id, current)
		level.Text = `Level {current} of {upgrade.MaxLevel}`
		if cost then
			effect.Text = `{display.Effect(current)} → {display.Effect(current + 1)}`
			button.SetText(`{NumberFormat.Short(cost)} {string.lower(upgrade.Currency)}`)
			button.SetEnabled((profile :: any)[upgrade.Currency] >= cost)
		else
			effect.Text = display.Effect(current)
			button.SetText("Top level")
			button.SetEnabled(false)
		end
	end)
end

function UpgradesPanel.Start()
	local window = Windows.Create("Upgrades", "Upgrades", Kit.Purple)
	local list = Kit.New("ScrollingFrame", {
		Name = "List",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = Kit.InkSoft,
		CanvasSize = UDim2.new(),
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Parent = window.Content,
	}, {
		Kit.New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 10) }),
		Kit.Padding(4),
	})
	local count = 0
	for id in UpgradeConfig do
		buildRow(list, id)
		count += 1
	end
	list.CanvasSize = UDim2.fromOffset(0, count * 102 + 2)
end

return UpgradesPanel
