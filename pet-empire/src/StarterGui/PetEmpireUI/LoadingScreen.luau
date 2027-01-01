--!strict
-- LoadingScreen: shown until the server has loaded the player's saved progress.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PetEmpire = ReplicatedStorage:WaitForChild("PetEmpire")
local ClientState = require(PetEmpire.Shared.ClientState)
local PropBuilder = require(PetEmpire.Shared.PropBuilder)
local Kit = require(script.Parent.Kit)

local LoadingScreen = {}

function LoadingScreen.Start()
	local message = Kit.Label({
		Name = "Message",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.5, 70),
		Size = UDim2.new(1, -40, 0, 60),
		Font = Kit.TitleFont,
		TextSize = 26,
		TextColor3 = Color3.new(1, 1, 1),
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.None,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = "Waking up your pets...",
	})
	local cover = Kit.New("Frame", {
		Name = "LoadingCover",
		Active = true,
		Position = UDim2.fromOffset(0, -100),
		Size = UDim2.new(1, 0, 1, 200),
		BackgroundColor3 = Kit.Ink,
		ZIndex = 60,
		Parent = Kit.Screen(),
	}, {
		Kit.Picture(PropBuilder.Egg("Meadow"), 8.4, { Name = "Picture", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0.5, 60), Size = UDim2.fromOffset(180, 190) }),
		message,
	})

	local done = false
	ClientState.Observe(function(profile)
		if not done then
			done = true
			cover:Destroy()
			if profile.Session.SavingOff then
				Kit.Toast("Saving is off in this Studio test.")
			end
		end
	end)
	task.delay(15, function()
		if not done then
			message.Text = "Still loading your saved progress. This can take a few minutes."
		end
	end)
end

return LoadingScreen
