--!strict
-- EggService: sells eggs and decides what hatches.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PetEmpire = ReplicatedStorage:WaitForChild("PetEmpire")
local EggConfig = require(PetEmpire.Config.EggConfig)
local PetConfig = require(PetEmpire.Config.PetConfig)
local IslandConfig = require(PetEmpire.Config.IslandConfig)
local EggRoller = require(PetEmpire.Shared.EggRoller)
local Formulas = require(PetEmpire.Shared.Formulas)
local DailyService = require(script.Parent.DailyService)
local DataService = require(script.Parent.DataService)
local PetService = require(script.Parent.PetService)
local RemoteService = require(script.Parent.RemoteService)

local ALLOWED_COUNTS = { [1] = true, [3] = true }

local EggService = {}

local random = Random.new()

-- Stops the server if someone edits the odds and they no longer add up.
local function checkOdds()
	for eggId, egg in EggConfig do
		assert(IslandConfig[egg.Island], `EggConfig.{eggId} is on unknown island {egg.Island}`)
		local total = 0
		for _, reward in egg.Rewards do
			assert(PetConfig[reward.PetId], `EggConfig.{eggId} contains unknown pet {reward.PetId}`)
			assert(reward.Chance > 0, `EggConfig.{eggId}: {reward.PetId} needs a chance above 0`)
			total += reward.Chance
		end
		assert(math.abs(total - 100) < 1e-6, `EggConfig.{eggId} chances add up to {total}, not 100`)
	end
end

local function hatch(player: Player, eggId: any, count: any): RemoteService.Result
	local egg = if type(eggId) == "string" then EggConfig[eggId] else nil
	if not egg then
		return { Success = false, Message = "That egg doesn't exist." }
	end
	if type(count) ~= "number" or not ALLOWED_COUNTS[count] then
		return { Success = false, Message = "You can hatch 1 or 3 eggs." }
	end
	local profile = DataService.Get(player) :: Formulas.Profile
	if not profile.Islands[egg.Island] then
		return { Success = false, Message = `Unlock {IslandConfig[egg.Island].Name} to hatch this egg.` }
	end
	if PetService.FreeSpace(profile) < count then
		return { Success = false, Message = "Your pet storage is full. Release pets or upgrade it." }
	end
	if not DataService.TrySpend(player, "Coins", egg.Price * count) then
		return { Success = false, Message = "You need more coins." }
	end

	local petIds = {}
	for _ = 1, count do
		local petId = EggRoller.Roll(eggId, random)
		PetService.Give(player, petId)
		table.insert(petIds, petId)
	end
	profile.Stats.Hatched += count
	DataService.MarkChanged(player, "Stats")
	DailyService.Record(player, "Hatch", count)
	return { Success = true, PetIds = petIds }
end

function EggService.Start()
	checkOdds()
	RemoteService.Handle("HatchEgg", 1.5, 3, hatch)
end

return EggService
