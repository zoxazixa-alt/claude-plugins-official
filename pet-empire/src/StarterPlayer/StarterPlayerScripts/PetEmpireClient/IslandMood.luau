--!strict
-- IslandMood: changes the time of day to suit the island this player is on.
-- Only this player's screen changes.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local IslandMood = {}

local MOODS: { [string]: { [string]: any } } = {
	Coral = { ClockTime = 15.5, Brightness = 2.7 },
	Starfall = { ClockTime = 20.5, Brightness = 1.6, Ambient = Color3.fromRGB(128, 116, 176), OutdoorAmbient = Color3.fromRGB(136, 122, 190) },
}

function IslandMood.Start()
	local player = Players.LocalPlayer
	-- Meadow uses whatever you set up in Studio's Lighting.
	local original = {
		ClockTime = Lighting.ClockTime,
		Brightness = Lighting.Brightness,
		Ambient = Lighting.Ambient,
		OutdoorAmbient = Lighting.OutdoorAmbient,
	}
	local function update()
		local goal = table.clone(original) :: { [string]: any }
		for key, value in MOODS[player:GetAttribute("Island") or "Meadow"] or {} do
			goal[key] = value
		end
		TweenService:Create(Lighting, TweenInfo.new(1.2), goal):Play()
	end
	player:GetAttributeChangedSignal("Island"):Connect(update)
	update()
end

return IslandMood
