--!strict
-- UIClient: builds the interface and opens windows when players use things in the world.

local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

ReplicatedStorage:WaitForChild("PetEmpire"):WaitForChild("Shared"):WaitForChild("ClientState")

local gui = script.Parent :: ScreenGui
local Kit = require(gui:WaitForChild("Kit"))
local Windows = require(gui:WaitForChild("Windows"))
local Hud = require(gui:WaitForChild("Hud"))
local LoadingScreen = require(gui:WaitForChild("LoadingScreen"))
local Panels = gui:WaitForChild("Panels")

Kit.Start(gui)
LoadingScreen.Start()
Windows.Start()
Hud.Start()
for _, name in { "PetsPanel", "EggsPanel", "UpgradesPanel", "IslandsPanel", "QuestsPanel", "DailyPanel", "RebirthPanel", "SettingsPanel" } do
	require(Panels:WaitForChild(name)).Start()
end

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	local panel = prompt:GetAttribute("OpensPanel")
	if type(panel) == "string" and not Windows.IsOpen(panel) then
		Windows.Open(panel, prompt:GetAttribute("EggId"))
	end
end)
