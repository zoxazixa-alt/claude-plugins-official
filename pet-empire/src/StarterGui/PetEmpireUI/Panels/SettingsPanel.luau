--!strict
-- SettingsPanel: on/off choices that the server remembers.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PetEmpire = ReplicatedStorage:WaitForChild("PetEmpire")
local ClientNet = require(PetEmpire.Shared.ClientNet)
local ClientState = require(PetEmpire.Shared.ClientState)
local UI = script.Parent.Parent
local Kit = require(UI.Kit)
local Windows = require(UI.Windows)

local OPTIONS = {
	{ Id = "ShowOtherPets", Title = "Show other players' pets", Detail = "Turn off to help older phones run faster." },
	{ Id = "ReducedMotion", Title = "Less movement", Detail = "Skips egg shaking and flashes when hatching." },
}

local SettingsPanel = {}

function SettingsPanel.Start()
	local window = Windows.Create("Settings", "Settings", Kit.InkSoft)
	Kit.New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 10), Parent = window.Content })
	for index, option in OPTIONS do
		local switch = Kit.Button({
			Name = "Switch",
			Text = "",
			Color = Kit.Green,
			Size = UDim2.fromOffset(92, 52),
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -14, 0.5, 0),
			OnClick = function()
				local profile = ClientState.Get()
				if profile then
					local result = ClientNet.Ask("ChangeSetting", option.Id, not profile.Settings[option.Id])
					if not result.Success then
						Kit.Toast(result.Message)
					end
				end
			end,
		})
		Kit.New("Frame", { Name = option.Id, LayoutOrder = index, Size = UDim2.new(1, 0, 0, 84), BackgroundColor3 = Kit.Card, Parent = window.Content }, {
			Kit.Corner(16),
			Kit.Outline(Kit.Line, 2),
			Kit.Label({ Name = "Title", Position = UDim2.fromOffset(18, 14), Size = UDim2.new(1, -140, 0, 28), Font = Kit.TitleFont, TextSize = 22, Text = option.Title }),
			Kit.Label({ Name = "Detail", Position = UDim2.fromOffset(18, 44), Size = UDim2.new(1, -140, 0, 22), TextSize = 17, TextColor3 = Kit.InkSoft, Text = option.Detail }),
			switch.Instance,
		})
		ClientState.Observe(function(profile)
			local on = profile.Settings[option.Id] == true
			switch.SetText(if on then "On" else "Off")
			switch.SetColor(if on then Kit.Green else Kit.Disabled)
		end)
	end
end

return SettingsPanel
