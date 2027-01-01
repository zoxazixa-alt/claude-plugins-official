--!strict
-- Hud: the balances and goal at the top, and the menu buttons on the left.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PetEmpire = ReplicatedStorage:WaitForChild("PetEmpire")
local DailyConfig = require(PetEmpire.Config.DailyConfig)
local EggConfig = require(PetEmpire.Config.EggConfig)
local ClientState = require(PetEmpire.Shared.ClientState)
local Formulas = require(PetEmpire.Shared.Formulas)
local NumberFormat = require(PetEmpire.Shared.NumberFormat)
local PetModelBuilder = require(PetEmpire.Shared.PetModelBuilder)
local PropBuilder = require(PetEmpire.Shared.PropBuilder)
local Kit = require(script.Parent.Kit)
local Windows = require(script.Parent.Windows)

type Profile = Formulas.Profile

local Hud = {}

local function balancePill(parent: Instance, order: number, currency: string, icon: Model, iconDistance: number, color: Color3)
	local amount = Kit.Label({
		Name = "Amount",
		Position = UDim2.fromOffset(52, 0),
		Size = UDim2.new(1, -62, 1, 0),
		Font = Kit.TitleFont,
		TextSize = 27,
		TextColor3 = Color3.new(1, 1, 1),
		Text = "0",
	})
	Kit.TextOutline(Kit.Ink, 2).Parent = amount
	local pop = Kit.New("UIScale", { Scale = 1 })
	Kit.New("Frame", {
		Name = currency,
		LayoutOrder = order,
		Size = UDim2.fromOffset(if currency == "Coins" then 190 else 138, 46),
		BackgroundColor3 = color,
		Parent = parent,
	}, {
		Kit.Corner(23),
		Kit.Outline(Kit.Ink, 3),
		Kit.Picture(icon, iconDistance, { Name = "Icon", Position = UDim2.fromOffset(2, -4), Size = UDim2.fromOffset(52, 52) }),
		amount,
		pop,
	})

	local shown = 0
	ClientState.Observe(function(profile)
		local value = (profile :: any)[currency] :: number
		if value > shown then
			pop.Scale = 1.09
			Kit.Tween(pop, 0.2, { Scale = 1 })
		end
		shown = value
		amount.Text = NumberFormat.Short(value)
	end)
end

-- Goals guide new players through the first half hour. The first unfinished one is shown.
type Goal = { Text: string, Have: (Profile) -> number, Need: number }

local goals: { Goal } = {
	{ Text = "Collect coins for a Meadow Egg", Need = EggConfig.Meadow.Price, Have = function(profile)
		return if profile.Stats.Hatched > 0 then EggConfig.Meadow.Price else profile.Coins
	end },
	{ Text = "Hatch your first egg", Need = 1, Have = function(profile)
		return profile.Stats.Hatched
	end },
	{ Text = "Buy a Coin Power upgrade", Need = 1, Have = function(profile)
		return profile.Upgrades.CoinPower or 0
	end },
	{ Text = "Hatch 5 eggs", Need = 5, Have = function(profile)
		return profile.Stats.Hatched
	end },
	{ Text = "Reach a x5 coin multiplier", Need = 5, Have = function(profile)
		return Formulas.TotalMultiplier(profile)
	end },
	{ Text = "Unlock Coral Lagoon", Need = 1, Have = function(profile)
		return if profile.Islands.Coral then 1 else 0
	end },
	{ Text = "Hatch 25 eggs", Need = 25, Have = function(profile)
		return profile.Stats.Hatched
	end },
	{ Text = "Reach a x25 coin multiplier", Need = 25, Have = function(profile)
		return Formulas.TotalMultiplier(profile)
	end },
	{ Text = "Add a fourth pet to your team", Need = 1, Have = function(profile)
		return profile.Upgrades.EquipSlots or 0
	end },
	{ Text = "Rebirth for the first time", Need = 1, Have = function(profile)
		return profile.Rebirths
	end },
	{ Text = "Reach a x100 coin multiplier", Need = 100, Have = function(profile)
		return Formulas.TotalMultiplier(profile)
	end },
	{ Text = "Unlock Starfall Summit", Need = 1, Have = function(profile)
		return if profile.Islands.Starfall then 1 else 0
	end },
	{ Text = "Rebirth 5 times", Need = 5, Have = function(profile)
		return profile.Rebirths
	end },
	{ Text = "Reach a x10,000 coin multiplier", Need = 10000, Have = function(profile)
		return Formulas.TotalMultiplier(profile)
	end },
}

local function goalBar(parent: Instance)
	local fill = Kit.New("Frame", { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = Kit.Green }, { Kit.Corner(15) })
	local text = Kit.Label({
		Name = "GoalText",
		Size = UDim2.new(1, -20, 1, 0),
		Position = UDim2.fromOffset(10, 0),
		TextSize = 18,
		TextColor3 = Color3.new(1, 1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 2,
	})
	Kit.TextOutline(Kit.Ink, 1.5).Parent = text
	local bar = Kit.New("Frame", {
		Name = "Goal",
		LayoutOrder = 3,
		Size = UDim2.fromOffset(350, 30),
		BackgroundColor3 = Kit.InkSoft,
		Parent = parent,
	}, { Kit.Corner(15), Kit.Outline(Kit.Ink, 3), fill, text })

	local current = 1 -- goals never go backwards, for example after taking a pet off
	ClientState.Observe(function(profile)
		local before = current
		while goals[current] and goals[current].Have(profile) >= goals[current].Need do
			current += 1
		end
		if current > before and before > 1 then
			Kit.Toast("Goal complete!", Kit.Green:Lerp(Color3.new(), 0.25))
		end
		local goal = goals[current]
		bar.Visible = goal ~= nil
		if goal then
			local have = goal.Have(profile)
			text.Text = if goal.Need == 1 then goal.Text else `{goal.Text}: {NumberFormat.Short(have)}/{NumberFormat.Short(goal.Need)}`
			Kit.Tween(fill, 0.2, { Size = UDim2.fromScale(math.clamp(have / goal.Need, 0, 1), 1) })
		end
	end)
end

-- A line under the goal while an event or friend bonus is active.
local function bonusLine(parent: Instance)
	local label = Kit.Label({
		Name = "Bonus",
		LayoutOrder = 4,
		Size = UDim2.fromOffset(420, 22),
		TextSize = 18,
		TextColor3 = Color3.fromRGB(255, 232, 130),
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
		Parent = parent,
	})
	Kit.TextOutline(Kit.Ink, 2).Parent = label
	local function update()
		local profile = ClientState.Get()
		if not profile then
			return
		end
		local session = profile.Session
		local parts = {}
		if session.EventName and session.EventEnds then
			table.insert(parts, `{session.EventName}: x{NumberFormat.Decimal(session.EventMultiplier)} coins, {NumberFormat.Duration(session.EventEnds - os.time())} left`)
		end
		if session.FriendBonus > 0 then
			table.insert(parts, `Friends +{math.floor(session.FriendBonus * 100 + 0.5)}%`)
		end
		label.Text = table.concat(parts, "   ")
		label.Visible = #parts > 0
	end
	ClientState.Observe(update)
	task.spawn(function()
		while true do
			task.wait(30)
			update()
		end
	end)
end

-- Something is waiting to be collected.
local function loginReady(profile: Profile): boolean
	return profile.Daily.LastDay < Formulas.DayNumber(os.time())
end

local function questReady(profile: Profile): boolean
	for _, entry in profile.Quests.List do
		local quest = DailyConfig.Quests[entry.Id]
		if quest and not entry.Claimed and entry.Progress >= quest.Goal then
			return true
		end
	end
	return false
end

local function rebirthReady(profile: Profile): boolean
	return profile.Coins >= Formulas.RebirthCost(profile.Rebirths)
end

local function menuButton(parent: Instance, order: number, name: string, color: Color3, icon: Model, distance: number, ready: ((Profile) -> boolean)?)
	local button = Kit.Button({
		Name = name .. "Button",
		Text = name,
		Color = color,
		Size = UDim2.fromOffset(92, 92),
		LayoutOrder = order,
		TextSize = 19,
		Parent = parent,
		OnClick = function()
			Windows.Open(name)
		end,
	})
	local label = button.Face:FindFirstChild("Label") :: TextLabel
	label.Size = UDim2.new(1, 0, 0, 26)
	label.Position = UDim2.new(0, 0, 1, -28)
	Kit.Picture(icon, distance, {
		Name = "Icon",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 0),
		Size = UDim2.fromOffset(66, 64),
		Parent = button.Face,
	})
	if ready then
		local dot = Kit.New("Frame", {
			Name = "Ready",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, -8, 0, 8),
			Size = UDim2.fromOffset(24, 24),
			BackgroundColor3 = Kit.Red,
			Visible = false,
			ZIndex = 5,
			Parent = button.Instance,
		}, {
			Kit.Corner(12),
			Kit.Outline(Color3.new(1, 1, 1), 2),
			Kit.Label({ Name = "Mark", Size = UDim2.fromScale(1, 1), Font = Kit.TitleFont, TextSize = 18, Text = "!", TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Center }),
		})
		ClientState.Observe(function(profile)
			dot.Visible = (ready :: (Profile) -> boolean)(profile)
		end)
	end
end

local function menuGrid(name: string, anchorX: number, offset: number): Frame
	local menu = Kit.New("Frame", {
		Name = name,
		AnchorPoint = Vector2.new(anchorX, 0.5),
		Position = UDim2.new(anchorX, offset, 0.5, -14),
		Size = UDim2.fromOffset(194, 194),
		BackgroundTransparency = 1,
		Parent = Kit.Screen(),
	}, {
		Kit.New("UIGridLayout", {
			CellSize = UDim2.fromOffset(92, 92),
			CellPadding = UDim2.fromOffset(10, 10),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	Kit.AutoScale(menu)
	return menu
end

function Hud.Start()
	local top = Kit.New("Frame", {
		Name = "TopBar",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.fromOffset(360, 92),
		BackgroundTransparency = 1,
		Parent = Kit.Screen(),
	}, {
		Kit.New("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			Padding = UDim.new(0, 12),
		}),
	})
	Kit.AutoScale(top)
	local pills = Kit.New("Frame", {
		Name = "Balances",
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, 46),
		BackgroundTransparency = 1,
		Parent = top,
	}, {
		Kit.New("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			Padding = UDim.new(0, 14),
		}),
	})
	balancePill(pills, 1, "Coins", PropBuilder.Coin(1), 5.4, Kit.Gold)
	balancePill(pills, 2, "Gems", PropBuilder.Gem(), 5.2, Kit.Gem)
	goalBar(top)
	bonusLine(top)

	local left = menuGrid("MenuLeft", 0, 12)
	menuButton(left, 1, "Pets", Kit.Blue, PetModelBuilder.Build("Fernfox"), 9)
	menuButton(left, 2, "Eggs", Kit.Gold, PropBuilder.Egg("Blossom"), 8)
	menuButton(left, 3, "Upgrades", Kit.Purple, PropBuilder.ArrowIcon(), 7)
	menuButton(left, 4, "Islands", Kit.Teal, PropBuilder.IslandIcon(), 8)
	local right = menuGrid("MenuRight", 1, -12)
	menuButton(right, 1, "Quests", Kit.Orange, PropBuilder.QuestIcon(), 6.8, questReady)
	menuButton(right, 2, "Daily", Kit.Pink, PropBuilder.GiftIcon(), 7.4, loginReady)
	menuButton(right, 3, "Rebirth", Kit.Purple, PropBuilder.StarIcon(), 7.6, rebirthReady)
	menuButton(right, 4, "Settings", Kit.InkSoft, PropBuilder.GearIcon(), 6.6)
end

return Hud
