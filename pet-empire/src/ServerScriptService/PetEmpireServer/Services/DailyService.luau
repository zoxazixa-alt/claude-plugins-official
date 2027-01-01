--!strict
-- DailyService: the daily login reward and three daily quests.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PetEmpire = ReplicatedStorage:WaitForChild("PetEmpire")
local DailyConfig = require(PetEmpire.Config.DailyConfig)
local Formulas = require(PetEmpire.Shared.Formulas)
local DataService = require(script.Parent.DataService)
local RemoteService = require(script.Parent.RemoteService)

type Result = RemoteService.Result
type Profile = Formulas.Profile

local DailyService = {}

local function today(): number
	return Formulas.DayNumber(os.time())
end

local function pay(player: Player, profile: Profile, reward: DailyConfig.Reward): Result
	local coins = Formulas.PickupsToCoins(reward.CoinPickups, profile)
	DataService.AddCurrency(player, "Coins", coins)
	DataService.AddCurrency(player, "Gems", reward.Gems)
	return { Success = true, Coins = coins, Gems = reward.Gems }
end

-- Login reward -----------------------------------------------------------------------

local function claimLogin(player: Player): Result
	local profile = DataService.Get(player) :: Profile
	local day = today()
	if profile.Daily.LastDay >= day then
		return { Success = false, Message = "Come back tomorrow for your next reward." }
	end
	profile.Daily.Streak = Formulas.NextStreak(profile.Daily, day)
	profile.Daily.LastDay = day
	DataService.MarkChanged(player, "Daily")
	return pay(player, profile, DailyConfig.Login[(profile.Daily.Streak - 1) % #DailyConfig.Login + 1])
end

-- Quests -----------------------------------------------------------------------------

-- Picks today's quests. Each player gets their own mix, with no two of the same kind.
local function chooseQuests(player: Player, day: number): { { Id: string, Progress: number, Claimed: boolean } }
	local ids = {}
	for id in DailyConfig.Quests do
		table.insert(ids, id)
	end
	table.sort(ids)
	local random = Random.new(day * 7919 + player.UserId % 1000003)
	local list, kinds = {}, {}
	while #ids > 0 and #list < DailyConfig.QuestsPerDay do
		local id = table.remove(ids, random:NextInteger(1, #ids)) :: string
		local kind = DailyConfig.Quests[id].Kind
		if not kinds[kind] then
			kinds[kind] = true
			table.insert(list, { Id = id, Progress = 0, Claimed = false })
		end
	end
	return list
end

-- Starts a new set of quests when the day changes. Finished quests are paid, not lost.
function DailyService.Refresh(player: Player)
	local profile = DataService.Get(player)
	local day = today()
	if not profile or profile.Quests.Day >= day then
		return
	end
	for _, entry in profile.Quests.List do
		local quest = DailyConfig.Quests[entry.Id]
		if quest and not entry.Claimed and entry.Progress >= quest.Goal then
			pay(player, profile, quest.Reward)
		end
	end
	profile.Quests = { Day = day, List = chooseQuests(player, day) }
	DataService.MarkChanged(player, "Quests")
end

-- Other services call this when something a quest might count has happened.
function DailyService.Record(player: Player, kind: string, amount: number)
	local profile = DataService.Get(player)
	if not profile then
		return
	end
	for _, entry in profile.Quests.List do
		local quest = DailyConfig.Quests[entry.Id]
		if quest and quest.Kind == kind and entry.Progress < quest.Goal then
			entry.Progress = math.min(quest.Goal, entry.Progress + amount)
			DataService.MarkChanged(player, "Quests")
		end
	end
end

local function claimQuest(player: Player, questId: any): Result
	local profile = DataService.Get(player) :: Profile
	for _, entry in profile.Quests.List do
		local quest = DailyConfig.Quests[entry.Id]
		if quest and entry.Id == questId then
			if entry.Claimed then
				return { Success = false, Message = "You already collected this reward." }
			elseif entry.Progress < quest.Goal then
				return { Success = false, Message = "This quest isn't finished yet." }
			end
			entry.Claimed = true
			DataService.MarkChanged(player, "Quests")
			return pay(player, profile, quest.Reward)
		end
	end
	return { Success = false, Message = "That isn't one of today's quests." }
end

function DailyService.Start()
	RemoteService.Handle("ClaimLogin", 1, 2, claimLogin)
	RemoteService.Handle("ClaimQuest", 2, 4, claimQuest)
	task.spawn(function()
		while true do
			task.wait(10)
			for player in DataService.All() do
				DailyService.Refresh(player)
			end
		end
	end)
end

return DailyService
