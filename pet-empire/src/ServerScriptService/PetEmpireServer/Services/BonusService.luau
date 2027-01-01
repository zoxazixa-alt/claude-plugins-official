--!strict
-- BonusService: coin bonuses for playing with friends and for limited-time events.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PetEmpire = ReplicatedStorage:WaitForChild("PetEmpire")
local EventConfig = require(PetEmpire.Config.EventConfig)
local GameConfig = require(PetEmpire.Config.GameConfig)
local DataService = require(script.Parent.DataService)

local BonusService = {}

local friends: { [Player]: { [Player]: boolean } } = {}

local function updateSession(player: Player)
	local profile = DataService.Get(player)
	if not profile then
		return
	end
	local count = 0
	for _ in friends[player] or {} do
		count += 1
	end
	local session = profile.Session
	local bonus = math.min(GameConfig.MaxFriendBonus, count * GameConfig.FriendBonus)
	local event = EventConfig.Active(os.time())
	local multiplier = if event then event.CoinMultiplier else 1
	local name = if event then event.Name else nil
	if session.FriendBonus ~= bonus or session.EventMultiplier ~= multiplier or session.EventName ~= name then
		session.FriendBonus = bonus
		session.EventMultiplier = multiplier
		session.EventName = name
		session.EventEnds = if event then event.Ends else nil
		DataService.MarkChanged(player, "Session")
	end
end

-- Call once the player's data is ready. Checks friendships with everyone already here.
function BonusService.Add(player: Player)
	friends[player] = {}
	updateSession(player)
	for other in table.clone(friends) do
		if other ~= player then
			local ok, areFriends = pcall(player.IsFriendsWith, player, other.UserId)
			-- Either player may have left while Roblox was answering.
			if ok and areFriends and friends[player] and friends[other] then
				friends[player][other] = true
				friends[other][player] = true
				updateSession(other)
			end
		end
	end
	updateSession(player)
end

function BonusService.Remove(player: Player)
	friends[player] = nil
	for other, list in friends do
		if list[player] then
			list[player] = nil
			updateSession(other)
		end
	end
end

function BonusService.Start()
	task.spawn(function()
		while true do
			task.wait(15) -- notices when an event starts or ends
			for _, player in Players:GetPlayers() do
				updateSession(player)
			end
		end
	end)
end

return BonusService
