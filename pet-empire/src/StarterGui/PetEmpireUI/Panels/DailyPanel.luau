--!strict
-- DailyPanel: the seven-day login streak.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PetEmpire = ReplicatedStorage:WaitForChild("PetEmpire")
local DailyConfig = require(PetEmpire.Config.DailyConfig)
local ClientNet = require(PetEmpire.Shared.ClientNet)
local ClientState = require(PetEmpire.Shared.ClientState)
local Formulas = require(PetEmpire.Shared.Formulas)
local NumberFormat = require(PetEmpire.Shared.NumberFormat)
local PropBuilder = require(PetEmpire.Shared.PropBuilder)
local UI = script.Parent.Parent
local Kit = require(UI.Kit)
local Windows = require(UI.Windows)

type Profile = Formulas.Profile
type Card = { Frame: Frame, Outline: UIStroke, Coins: TextLabel, State: TextLabel }

local DAYS = #DailyConfig.Login

local DailyPanel = {}

local cards: { Card } = {}

local function buildCard(parent: Instance, day: number): Card
	local gems = DailyConfig.Login[day].Gems
	local outline = Kit.Outline(Kit.Line, 2)
	local coins = Kit.Label({ Name = "Coins", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 2, 1, -48), Size = UDim2.new(1, -4, 0, 20), TextSize = 17, TextXAlignment = Enum.TextXAlignment.Center })
	local state = Kit.Label({ Name = "State", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 2, 1, -5), Size = UDim2.new(1, -4, 0, 20), TextSize = 17, TextColor3 = Kit.Green:Lerp(Color3.new(), 0.3), TextXAlignment = Enum.TextXAlignment.Center })
	local frame = Kit.New("Frame", { Name = "Day" .. day, LayoutOrder = day, BackgroundColor3 = Kit.Card, Parent = parent }, {
		Kit.Corner(14),
		outline,
		Kit.Label({ Name = "DayText", Position = UDim2.fromOffset(0, 5), Size = UDim2.new(1, 0, 0, 24), Font = Kit.TitleFont, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Center, Text = "Day " .. day }),
		Kit.Picture(if day == DAYS then PropBuilder.GiftIcon() elseif day % 2 == 0 then PropBuilder.Gem() else PropBuilder.Coin(1), if day == DAYS then 7 else 5.8, { Name = "Picture", Position = UDim2.fromOffset(0, 28), Size = UDim2.new(1, 0, 1, -98) }),
		coins,
		Kit.Label({ Name = "Gems", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 2, 1, -27), Size = UDim2.new(1, -4, 0, 20), TextSize = 17, TextColor3 = Kit.Gem:Lerp(Color3.new(), 0.3), TextXAlignment = Enum.TextXAlignment.Center, Text = if gems == 1 then "1 gem" else gems .. " gems" }),
		state,
	})
	return { Frame = frame, Outline = outline, Coins = coins, State = state }
end

function DailyPanel.Start()
	local window = Windows.Create("Daily", "Daily", Kit.Pink)
	local asking = false
	local grid = Kit.New("UIGridLayout", { SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center, CellPadding = UDim2.fromOffset(10, 10) })
	local days = Kit.New("ScrollingFrame", {
		Name = "Days",
		Size = UDim2.new(1, 0, 1, -66),
		BackgroundTransparency = 1,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = Kit.InkSoft,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Parent = window.Content,
	}, { grid, Kit.Padding(4) })
	for day = 1, DAYS do
		cards[day] = buildCard(days, day)
	end
	local streakText = Kit.Label({ Name = "Streak", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 4, 1, 0), Size = UDim2.new(1, -240, 0, 54), TextSize = 18, TextColor3 = Kit.InkSoft, TextWrapped = true, Parent = window.Content })
	local claim = Kit.Button({
		Name = "ClaimDaily",
		Text = "Collect",
		Color = Kit.Green,
		Size = UDim2.fromOffset(220, 54),
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.fromScale(1, 1),
		Parent = window.Content,
		OnClick = function()
			if asking then
				return
			end
			asking = true
			local result = ClientNet.Ask("ClaimLogin")
			asking = false
			Kit.Toast(if result.Success then `+{NumberFormat.Short(result.Coins)} coins, +{result.Gems} gems` else result.Message)
		end,
	})

	local function refresh()
		local profile = ClientState.Get()
		if not profile then
			return
		end
		local today = Formulas.DayNumber(os.time())
		local ready = profile.Daily.LastDay < today
		local streak = if ready then Formulas.NextStreak(profile.Daily, today) else profile.Daily.Streak
		local current = (streak - 1) % DAYS + 1
		for day, card in cards do
			local collected = day < current or day == current and not ready
			card.Coins.Text = NumberFormat.Short(Formulas.PickupsToCoins(DailyConfig.Login[day].CoinPickups, profile)) .. " coins"
			card.State.Text = if collected then "Collected" elseif day == current then "Today" else ""
			card.Outline.Color = if day == current then Kit.Pink else Kit.Line
			card.Outline.Thickness = if day == current then 4 else 2
			card.Frame.BackgroundColor3 = if collected then Kit.Green:Lerp(Color3.new(1, 1, 1), 0.8) else Kit.Card
		end
		claim.SetEnabled(ready)
		claim.SetText(if ready then "Collect" else NumberFormat.Duration(Formulas.SecondsPerDay - os.time() % Formulas.SecondsPerDay))
		local counted = if ready then streak - 1 else streak
		streakText.Text = if counted > 0 then `Streak: {counted} {if counted == 1 then "day" else "days"}` else "Come back each day for bigger rewards."
	end

	window.OnLayout = function(width, height)
		local wide = width >= 640
		local columns = if wide then 4 else 3
		local rows = math.ceil(DAYS / columns)
		local cellHeight = math.clamp(math.floor((height - 66 - 8 - (rows - 1) * 10) / rows), 148, 215)
		grid.CellSize = UDim2.fromOffset(math.floor((width - 16 - (columns - 1) * 10) / columns), cellHeight)
		days.CanvasSize = UDim2.fromOffset(0, rows * (cellHeight + 10))
	end
	window.OnOpen = refresh
	Windows.Refresh("Daily")
	ClientState.Observe(refresh)
end

return DailyPanel
