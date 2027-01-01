--!strict
-- PetFollower: shows equipped pets hopping along behind every player.
-- Pets are drawn by each player's own game, which keeps them smooth and the server fast.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local PetEmpire = ReplicatedStorage:WaitForChild("PetEmpire")
local PetConfig = require(PetEmpire.Config.PetConfig)
local ClientState = require(PetEmpire.Shared.ClientState)
local PetModelBuilder = require(PetEmpire.Shared.PetModelBuilder)

type Wing = { Weld: Weld, Rest: CFrame, Side: number }
type Follower = {
	Model: Model,
	Root: BasePart,
	Wings: { Wing },
	Position: Vector3?,
	Facing: Vector3,
	Phase: number,
}

local VIEW_DISTANCE = 160
local SPACING = 4.2
local ROW_DISTANCE = 5.5
local SNAP_DISTANCE = 60

local PetFollower = {}

local localPlayer = Players.LocalPlayer
local folder: Folder
local teams: { [Player]: { Follower } } = {}

local function createFollower(petId: string, index: number): Follower
	local model = PetModelBuilder.BuildForWorld(petId)
	local wings = {}
	for _, item in model:GetDescendants() do
		if item:IsA("Weld") and item.Part1 then
			local name = item.Part1.Name
			if name == "WingLeft" or name == "WingRight" then
				table.insert(wings, { Weld = item, Rest = item.C0, Side = if name == "WingLeft" then -1 else 1 })
			end
		end
	end
	return {
		Model = model,
		Root = model.PrimaryPart :: BasePart,
		Wings = wings,
		Position = nil,
		Facing = Vector3.new(0, 0, -1),
		Phase = index * 0.9,
	}
end

local function removeTeam(player: Player)
	for _, follower in teams[player] or {} do
		follower.Model:Destroy()
	end
	teams[player] = nil
end

local function rebuildTeam(player: Player)
	removeTeam(player)
	local team = {}
	local ids = player:GetAttribute("EquippedPets")
	if type(ids) == "string" and ids ~= "" then
		for index, petId in string.split(ids, ",") do
			if PetConfig[petId] then
				table.insert(team, createFollower(petId, index))
			end
		end
	end
	teams[player] = team
end

local function watchPlayer(player: Player)
	rebuildTeam(player)
	player:GetAttributeChangedSignal("EquippedPets"):Connect(function()
		rebuildTeam(player)
	end)
end

local function groundHeight(root: BasePart, humanoid: Humanoid): number
	local legs = if humanoid.RigType == Enum.HumanoidRigType.R6 then 2 else humanoid.HipHeight
	return root.Position.Y - root.Size.Y / 2 - legs
end

local function hideTeam(team: { Follower })
	for _, follower in team do
		follower.Model.Parent = nil
		follower.Position = nil
	end
end

local function updateTeam(team: { Follower }, root: BasePart, humanoid: Humanoid, now: number, deltaTime: number)
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	look = if look.Magnitude > 0.01 then look.Unit else Vector3.new(0, 0, -1)
	local floor = Vector3.new(root.Position.X, groundHeight(root, humanoid), root.Position.Z)
	local behind = CFrame.lookAt(floor, floor + look)
	local follow = 1 - math.exp(-7 * deltaTime)

	for index, follower in team do
		local column = index - (#team + 1) / 2
		local target = (behind * CFrame.new(column * SPACING, 0, ROW_DISTANCE - math.abs(column) * 0.8)).Position
		local previous = follower.Position
		if not previous or (previous - target).Magnitude > SNAP_DISTANCE then
			previous = target
		end
		local position = (previous :: Vector3):Lerp(target, follow)
		follower.Position = position

		-- Face the way the pet is travelling, or the way the player faces when standing still.
		local travel = (target - position) * Vector3.new(1, 0, 1)
		local walking = travel.Magnitude > 0.6
		local facing = follower.Facing:Lerp(if walking then travel.Unit else look, follow)
		if facing.Magnitude > 0.05 then
			follower.Facing = facing.Unit
		end

		local beat = now + follower.Phase
		local hop = if walking then math.abs(math.sin(beat * 9)) * 0.9 else math.sin(beat * 2.2) * 0.1 + 0.1
		local lean = if walking then math.sin(beat * 9) * 0.12 else 0
		local centre = position + Vector3.new(0, PetModelBuilder.FootOffset + hop, 0)
		follower.Root.CFrame = CFrame.lookAt(centre, centre + follower.Facing) * CFrame.Angles(0, 0, lean)

		local flap = math.sin(beat * (if walking then 20 else 7)) * 0.3
		for _, wing in follower.Wings do
			wing.Weld.C0 = CFrame.Angles(0, 0, flap * wing.Side) * wing.Rest
		end
		if follower.Model.Parent ~= folder then
			follower.Model.Parent = folder
		end
	end
end

local function update(deltaTime: number)
	local now = os.clock()
	local camera = Workspace.CurrentCamera
	local profile = ClientState.Get()
	local showOthers = not profile or profile.Settings.ShowOtherPets ~= false

	for player, team in teams do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local visible = (player == localPlayer or showOthers)
			and root ~= nil
			and root:IsA("BasePart")
			and humanoid ~= nil
			and (root.Position - camera.CFrame.Position).Magnitude < VIEW_DISTANCE
		if visible then
			updateTeam(team, root :: BasePart, humanoid :: Humanoid, now, deltaTime)
		else
			hideTeam(team)
		end
	end
end

function PetFollower.Start()
	folder = Instance.new("Folder")
	folder.Name = "FollowingPets"
	folder.Parent = Workspace

	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
	Players.PlayerAdded:Connect(watchPlayer)
	Players.PlayerRemoving:Connect(removeTeam)
	RunService.RenderStepped:Connect(update)
end

return PetFollower
