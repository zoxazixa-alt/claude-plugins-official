--!strict
-- RebirthPanel: explains what a rebirth costs, resets and gives.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PetEmpire = ReplicatedStorage:WaitForChild("PetEmpire")
local GameConfig = require(PetEmpire.Config.GameConfig)
local ClientNet = require(PetEmpire.Shared.ClientNet)
local ClientState = require(PetEmpire.Shared.ClientState)
local Formulas = require(PetEmpire.Shared.Formulas)
local NumberFormat = require(PetEmpire.Shared.NumberFormat)
local UI = script.Parent.Parent
local Kit = require(UI.Kit)
local Windows = require(UI.Windows)

local CONFIRM_SECONDS = 4

local RebirthPanel = {}

local function infoCard(parent: Instance, order: number, title: string, color: Color3): TextLabel
	local text = Kit.Label({ Name = "Text", Position = UDim2.fromOffset(16, 40), Size = UDim2.new(1, -32, 1, -46), TextSize = 19, TextColor3 = Kit.Ink, TextWrapped = true, TextTruncate = Enum.TextTruncate.None, TextYAlignment = Enum.TextYAlignment.Top })
	Kit.New("Frame", { Name = title, LayoutOrder = order, Size = UDim2.new(1, -4, 0, 92), BackgroundColor3 = Kit.Card, Parent = parent }, {
		Kit.Corner(16),
		Kit.Outline(color, 3),
		Kit.Label({ Name = "Title", Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -32, 0, 26), Font = Kit.TitleFont, TextSize = 22, TextColor3 = color:Lerp(Color3.new(), 0.3), Text = title }),
		text,
	})
	return text
end

function RebirthPanel.Start()
	local window = Windows.Create("Rebirth", "Rebirth", Kit.Purple)
	local list = Kit.List(window.Content, 10)
	list.Size = UDim2.new(1, 0, 1, -66)
	list.CanvasSize = UDim2.fromOffset(0, 3 * 102 + 2)
	local gain = infoCard(list, 1, "You get", Kit.Green)
	infoCard(list, 2, "You start again with", Kit.Red).Text = "0 coins and Coin Power level 0."
	infoCard(list, 3, "You keep", Kit.Blue).Text = "All pets and their levels, gems, islands, and every other upgrade."

	local confirmUntil, asking = 0, false
	local button: Kit.Button
	local refresh: () -> ()
	local count = Kit.Label({ Name = "Count", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 4, 1, 0), Size = UDim2.new(1, -290, 0, 54), TextSize = 18, TextColor3 = Kit.InkSoft, TextWrapped = true, Parent = window.Content })
	button = Kit.Button({
		Name = "RebirthNow",
		Text = "",
		Color = Kit.Purple,
		Size = UDim2.fromOffset(270, 54),
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.fromScale(1, 1),
		Parent = window.Content,
		OnClick = function()
			local profile = ClientState.Get()
			if asking or not profile then
				return
			end
			if profile.Coins >= Formulas.RebirthCost(profile.Rebirths) and os.clock() >= confirmUntil then
				confirmUntil = os.clock() + CONFIRM_SECONDS -- the first press only asks
				refresh()
				task.delay(CONFIRM_SECONDS + 0.05, refresh)
				return
			end
			confirmUntil = 0
			asking = true
			local result = ClientNet.Ask("Rebirth")
			asking = false
			Kit.Toast(if result.Success then "Reborn! Your coins are worth more forever." else result.Message)
			refresh()
		end,
	})

	function refresh()
		local profile = ClientState.Get()
		if not profile then
			return
		end
		local now, after = Formulas.RebirthMultiplier(profile.Rebirths), Formulas.RebirthMultiplier(profile.Rebirths + 1)
		local cost = Formulas.RebirthCost(profile.Rebirths)
		gain.Text = `Coin bonus x{NumberFormat.Decimal(now)} → x{NumberFormat.Decimal(after)}, forever, and {GameConfig.RebirthGems} gems.`
		count.Text = `Rebirths: {profile.Rebirths}`
		button.SetEnabled(profile.Coins >= cost)
		button.SetText(if os.clock() < confirmUntil then "Sure? Tap again" else `Rebirth: {NumberFormat.Short(cost)} coins`)
	end
	window.OnOpen = function()
		confirmUntil = 0
		refresh()
	end
	ClientState.Observe(refresh)
end

return RebirthPanel
