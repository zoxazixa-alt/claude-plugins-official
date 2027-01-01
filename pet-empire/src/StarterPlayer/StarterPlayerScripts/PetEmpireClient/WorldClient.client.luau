--!strict
-- WorldClient: starts everything the player sees in the 3D world, and receives their data.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PetEmpire = ReplicatedStorage:WaitForChild("PetEmpire")
local ClientNet = require(PetEmpire:WaitForChild("Shared"):WaitForChild("ClientNet"))
local ClientState = require(PetEmpire.Shared.ClientState)
local PetFollower = require(script.Parent:WaitForChild("PetFollower"))
local PickupVisuals = require(script.Parent:WaitForChild("PickupVisuals"))
local DisplayProps = require(script.Parent:WaitForChild("DisplayProps"))
local IslandMood = require(script.Parent:WaitForChild("IslandMood"))

ClientNet.Event("StatePatch").OnClientEvent:Connect(ClientState.Apply)
ClientNet.Event("ClientReady"):FireServer() -- "I'm listening now, send my data"

PetFollower.Start()
PickupVisuals.Start()
DisplayProps.Start()
IslandMood.Start()
