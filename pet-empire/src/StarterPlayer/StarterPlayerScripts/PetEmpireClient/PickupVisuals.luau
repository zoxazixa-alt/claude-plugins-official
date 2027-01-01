--!strict
-- PickupVisuals: draws spinning coins and gems on the server's markers, and the
-- "+5" that floats up when you collect one.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local PetEmpire = ReplicatedStorage:WaitForChild("PetEmpire")
local ClientNet = require(PetEmpire.Shared.ClientNet)
local NumberFormat = require(PetEmpire.Shared.NumberFormat)
local PartKit = require(PetEmpire.Shared.PartKit)
local PropBuilder = require(PetEmpire.Shared.PropBuilder)

type Visual = { Model: Model, Root: BasePart, Position: Vector3, Phase: number }

local VIEW_DISTANCE = 170
local COIN_COLOR = Color3.fromRGB(255, 216, 72)
local GEM_COLOR = Color3.fromRGB(124, 228, 255)

local PickupVisuals = {}

local visuals: { [Instance]: Visual } = {}
local visualFolder: Folder
local random = Random.new()

local function build(kind: any): Model
	if kind == "Gem" then
		return PropBuilder.Gem()
	elseif kind == "CoinPile" then
		return PropBuilder.CoinPile()
	end
	return PropBuilder.Coin(1)
end

local function addVisual(marker: Instance)
	if not marker:IsA("BasePart") then
		return
	end
	local model = build(marker:GetAttribute("Kind"))
	local root = model.PrimaryPart :: BasePart
	PartKit.WeldToRoot(model, root)
	root.CFrame = CFrame.new(marker.Position)
	model.Parent = visualFolder
	visuals[marker] = { Model = model, Root = root, Position = marker.Position, Phase = random:NextNumber(0, 6) }
end

local function removeVisual(marker: Instance)
	local visual = visuals[marker]
	if visual then
		visuals[marker] = nil
		visual.Model:Destroy()
	end
end

local function update()
	local now = os.clock()
	local eye = Workspace.CurrentCamera.CFrame.Position
	for _, visual in visuals do
		if (visual.Position - eye).Magnitude < VIEW_DISTANCE then
			local beat = now + visual.Phase
			local bob = Vector3.new(0, math.sin(beat * 2.4) * 0.3, 0)
			visual.Root.CFrame = CFrame.new(visual.Position + bob) * CFrame.Angles(0, beat * 2.6, 0)
		end
	end
end

local function showReward(kind: string, amount: number, position: Vector3)
	local color = if kind == "Gem" then GEM_COLOR else COIN_COLOR
	local anchor = Instance.new("Attachment")
	anchor.Name = "RewardText"
	anchor.Position = position
	anchor.Parent = Workspace.Terrain

	local board = Instance.new("BillboardGui")
	board.Size = UDim2.fromScale(7, 2.2)
	board.StudsOffsetWorldSpace = Vector3.new(random:NextNumber(-1, 1), 1.5, 0)
	board.LightInfluence = 0
	board.AlwaysOnTop = true
	board.Adornee = anchor
	board.Parent = anchor

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = color
	label.Text = "+" .. NumberFormat.Short(amount) .. (if kind == "Gem" then " gem" else "")
	label.Parent = board
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = color:Lerp(Color3.new(), 0.72)
	stroke.Parent = label

	local info = TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(board, info, { StudsOffsetWorldSpace = board.StudsOffsetWorldSpace + Vector3.new(0, 4, 0) }):Play()
	local fade = TweenInfo.new(0.3, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 0.5)
	TweenService:Create(label, fade, { TextTransparency = 1 }):Play()
	TweenService:Create(stroke, fade, { Transparency = 1 }):Play()
	Debris:AddItem(anchor, 1)
end

function PickupVisuals.Start()
	visualFolder = Instance.new("Folder")
	visualFolder.Name = "PickupVisuals"
	visualFolder.Parent = Workspace

	local markers = Workspace:WaitForChild("Pickups")
	markers.ChildAdded:Connect(addVisual)
	markers.ChildRemoved:Connect(removeVisual)
	for _, marker in markers:GetChildren() do
		addVisual(marker)
	end
	ClientNet.Event("PickupCollected").OnClientEvent:Connect(showReward)
	RunService.RenderStepped:Connect(update)
end

return PickupVisuals
