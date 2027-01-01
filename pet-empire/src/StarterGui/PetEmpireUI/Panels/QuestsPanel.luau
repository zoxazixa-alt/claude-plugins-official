--!strict
-- QuestsPanel: today's three quests.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PetEmpire = ReplicatedStorage:WaitForChild("PetEmpire")
local DailyConfig = require(PetEmpire.Config.DailyConfig)
local ClientNet = require(PetEmpire.Shared.ClientNet)
local ClientState = require(PetEmpire.Shared.ClientState)
local Formulas = require(PetEmpire.Shared.Formulas)
local NumberFormat = require(PetEmpire.Shared.NumberFormat)
local UI = script.Parent.Parent
local Kit = require(UI.Kit)
local Windows = require(UI.Windows)

type Profile = Formulas.Profile

local QuestsPanel = {}

local function buildRow(parent: Instance, index: number)
	local questId: string? = nil
	local asking = false
	local title = Kit.Label({ Name = "QuestText", Position = UDim2.fromOffset(18, 10), Size = UDim2.new(1, -190, 0, 28), Font = Kit.TitleFont, TextSize = 21 })
	local reward = Kit.Label({ Name = "Reward", Position = UDim2.fromOffset(18, 38), Size = UDim2.new(1, -190, 0, 22), TextSize = 17, TextColor3 = Kit.InkSoft })
	local fill = Kit.New("Frame", { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = Kit.Green }, { Kit.Corner(11) })
	local amount = Kit.Label({ Name = "Amount", Size = UDim2.fromScale(1, 1), TextSize = 16, TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 2 })
	Kit.TextOutline(Kit.Ink, 1.5).Parent = amount
	local button = Kit.Button({
		Name = "Claim",
		Text = "",
		Color = Kit.Green,
		Size = UDim2.fromOffset(138, 56),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		TextSize = 20,
		OnClick = function()
			if asking or not questId then
				return
			end
			asking = true
			local result = ClientNet.Ask("ClaimQuest", questId)
			asking = false
			Kit.Toast(if result.Success then `+{NumberFormat.Short(result.Coins)} coins, +{result.Gems} gems` else result.Message)
		end,
	})
	local row = Kit.New("Frame", { Name = "Quest" .. index, LayoutOrder = index, Size = UDim2.new(1, -4, 0, 100), BackgroundColor3 = Kit.Card, Parent = parent }, {
		Kit.Corner(16),
		Kit.Outline(Kit.Line, 2),
		title,
		reward,
		Kit.New("Frame", { Name = "Bar", Position = UDim2.fromOffset(18, 66), Size = UDim2.new(1, -190, 0, 22), BackgroundColor3 = Kit.InkSoft }, { Kit.Corner(11), fill, amount }),
		button.Instance,
	})

	ClientState.Observe(function(profile: Profile)
		local entry = profile.Quests.List[index]
		local quest = entry and DailyConfig.Quests[entry.Id]
		row.Visible = quest ~= nil
		if not quest then
			return
		end
		questId = entry.Id
		title.Text = quest.Text
		reward.Text = `{NumberFormat.Short(Formulas.PickupsToCoins(quest.Reward.CoinPickups, profile))} coins and {quest.Reward.Gems} gems`
		amount.Text = `{entry.Progress}/{quest.Goal}`
		fill.Size = UDim2.fromScale(math.clamp(entry.Progress / quest.Goal, 0, 1), 1)
		button.SetText(if entry.Claimed then "Done" else "Collect")
		button.SetEnabled(not entry.Claimed and entry.Progress >= quest.Goal)
	end)
end

function QuestsPanel.Start()
	local window = Windows.Create("Quests", "Quests", Kit.Orange)
	local list = Kit.List(window.Content, 10)
	for index = 1, DailyConfig.QuestsPerDay do
		buildRow(list, index)
	end
	local timer = Kit.Label({ Name = "Timer", LayoutOrder = 100, Size = UDim2.new(1, -4, 0, 30), TextSize = 18, TextColor3 = Kit.InkSoft, TextXAlignment = Enum.TextXAlignment.Center, Parent = list })
	list.CanvasSize = UDim2.fromOffset(0, DailyConfig.QuestsPerDay * 110 + 42)
	window.OnOpen = function()
		timer.Text = `New quests in {NumberFormat.Duration(Formulas.SecondsPerDay - os.time() % Formulas.SecondsPerDay)}`
	end
end

return QuestsPanel
