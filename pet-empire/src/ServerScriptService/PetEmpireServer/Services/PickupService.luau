--!strict
-- PickupService: scatters coins and gems and decides who collects them.
--
-- There is no "I collected a coin" message from the player's game, so there is nothing
-- for an exploiter to fake. The server checks where each character really is.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local PetEmpire = ReplicatedStorage:WaitForChild("PetEmpire")
local GameConfig = require(PetEmpire.Config.GameConfig)
local Formulas = require(PetEmpire.Shared.Formulas)
local DataService = require(script.Parent.DataService)
local MapService = require(script.Parent.MapService)
local RemoteService = require(script.Parent.RemoteService)

type Mover = {
	Position: Vector3,
	Distance: number, -- how far the player may still move before it looks like teleporting
	BlockedUntil: number,
	Pickups: number, -- how many pickups are still allowed right now
}

local CHECK_INTERVAL = 0.1
local HOVER_HEIGHT = 2.2
local MAX_HEIGHT_GAP = 8
local SPEED_ALLOWANCE = 1.6 -- room for lag and jumping
local BURST_DISTANCE = 30
local TELEPORT_PAUSE = 1.5 -- seconds without pickups after a suspicious jump

local PickupService = {}

local random = Random.new()
local folder: Folder
local pickups: { [Part]: Vector3 } = {}
local pickupCount = 0
local movers: { [Player]: Mover } = {}

local function chooseKind(): string
	local roll = random:NextNumber()
	if roll < GameConfig.GemChance then
		return "Gem"
	elseif roll < GameConfig.GemChance + GameConfig.CoinPileChance then
		return "CoinPile"
	end
	return "Coin"
end

-- Finds open ground. Returns nil when the random spot is a tree, a building and so on.
local function findSpot(): Vector3?
	local area = MapService.CoinArea()
	local radius = (area:GetAttribute("Radius") :: number) * math.sqrt(random:NextNumber())
	local angle = random:NextNumber() * math.pi * 2
	local above = area.Position + Vector3.new(math.cos(angle) * radius, 60, math.sin(angle) * radius)
	local hit = Workspace:Raycast(above, Vector3.new(0, -120, 0))
	if hit and hit.Instance:GetAttribute("CoinGround") then
		return hit.Position + Vector3.new(0, HOVER_HEIGHT, 0)
	end
	return nil
end

local function spawnPickup()
	local position = findSpot()
	if not position then
		return
	end
	-- This part is only a marker. Each player's game draws the spinning coin on top of it.
	local part = Instance.new("Part")
	part.Name = "Pickup"
	part.Size = Vector3.new(1, 1, 1)
	part.Position = position
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part:SetAttribute("Kind", chooseKind())
	part.Parent = folder
	pickups[part] = position
	pickupCount += 1
end

local function collect(player: Player, profile: Formulas.Profile, part: Part, position: Vector3)
	local kind = part:GetAttribute("Kind") :: string
	local amount: number
	if kind == "Gem" then
		amount = GameConfig.GemValue
		DataService.AddCurrency(player, "Gems", amount)
	else
		local base = if kind == "CoinPile" then GameConfig.CoinPileValue else GameConfig.CoinValue
		amount = Formulas.CoinReward(base, profile)
		DataService.AddCurrency(player, "Coins", amount)
	end
	profile.Stats.Collected += 1
	DataService.MarkChanged(player, "Stats")
	pickups[part] = nil
	pickupCount -= 1
	part:Destroy()
	RemoteService.FireClient("PickupCollected", player, kind, amount, position)
end

-- Returns false while a player is moving faster than the game allows.
local function movementLooksNormal(mover: Mover, position: Vector3, walkSpeed: number, deltaTime: number): boolean
	local now = os.clock()
	local moved = ((position - mover.Position) * Vector3.new(1, 0, 1)).Magnitude
	mover.Position = position
	mover.Distance = math.min(BURST_DISTANCE, mover.Distance + walkSpeed * SPEED_ALLOWANCE * deltaTime) - moved
	if mover.Distance < 0 then
		mover.Distance = BURST_DISTANCE
		mover.BlockedUntil = now + TELEPORT_PAUSE
	end
	return now >= mover.BlockedUntil
end

local function checkPlayer(player: Player, deltaTime: number)
	local profile = DataService.Get(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not profile or not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then
		movers[player] = nil
		return
	end

	local here = root.Position
	local mover = movers[player]
	if not mover then
		mover = { Position = here, Distance = BURST_DISTANCE, BlockedUntil = 0, Pickups = 5 }
		movers[player] = mover
	end
	mover.Pickups = math.min(5, mover.Pickups + GameConfig.MaxPickupsPerSecond * deltaTime)
	if not movementLooksNormal(mover, here, Formulas.WalkSpeed(profile.Upgrades), deltaTime) then
		return
	end

	local radiusSquared = GameConfig.PickupRadius ^ 2
	for part, position in pickups do
		if mover.Pickups < 1 then
			break
		end
		local x, z = position.X - here.X, position.Z - here.Z
		if x * x + z * z <= radiusSquared and math.abs(position.Y - here.Y) <= MAX_HEIGHT_GAP then
			mover.Pickups -= 1
			collect(player, profile, part, position)
		end
	end
end

function PickupService.Forget(player: Player)
	movers[player] = nil
end

function PickupService.Start()
	folder = Instance.new("Folder")
	folder.Name = "Pickups"
	folder.Parent = Workspace

	local elapsed = 0
	RunService.Heartbeat:Connect(function(deltaTime)
		elapsed += deltaTime
		if elapsed < CHECK_INTERVAL then
			return
		end
		local step = math.min(elapsed, 1)
		elapsed = 0

		for _, player in Players:GetPlayers() do
			checkPlayer(player, step)
		end

		local target = math.min(
			GameConfig.MaxCoinCount,
			GameConfig.BaseCoinCount + GameConfig.CoinsPerPlayer * #Players:GetPlayers()
		)
		local attempts = math.ceil(GameConfig.CoinSpawnPerSecond * step)
		for _ = 1, math.min(attempts, target - pickupCount) do
			spawnPickup()
		end
	end)
end

return PickupService
