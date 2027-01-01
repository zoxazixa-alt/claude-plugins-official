--!strict
-- PetService: giving, equipping, levelling and releasing pets.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PetEmpire = ReplicatedStorage:WaitForChild("PetEmpire")
local PetConfig = require(PetEmpire.Config.PetConfig)
local Formulas = require(PetEmpire.Shared.Formulas)
local DailyService = require(script.Parent.DailyService)
local DataService = require(script.Parent.DataService)
local RemoteService = require(script.Parent.RemoteService)

type Result = RemoteService.Result
type Profile = Formulas.Profile

local MAX_RELEASE = 200 -- most pets one request may release

local PetService = {}

local function fail(message: string): Result
	return { Success = false, Message = message }
end

-- Tells every player's game which pets to show behind this player.
function PetService.PublishTeam(player: Player)
	local profile = DataService.Get(player)
	if not profile then
		return
	end
	local petIds = {}
	for _, uid in profile.Equipped do
		table.insert(petIds, profile.Pets[uid].Id)
	end
	player:SetAttribute("EquippedPets", table.concat(petIds, ","))
end

local function teamChanged(player: Player)
	DataService.MarkChanged(player, "Equipped")
	PetService.PublishTeam(player)
end

function PetService.FreeSpace(profile: Profile): number
	return Formulas.PetStorage(profile.Upgrades) - Formulas.CountPets(profile.Pets)
end

-- Adds a pet, and equips it straight away when there is an empty team slot.
function PetService.Give(player: Player, petId: string): string
	local profile = assert(DataService.Get(player), "Player data is not loaded")
	assert(PetConfig[petId], "Unknown pet")
	local uid = "p" .. profile.NextPetNumber
	profile.NextPetNumber += 1
	profile.Pets[uid] = { Id = petId, Level = 1 }
	DataService.MarkChanged(player, "Pets")
	if #profile.Equipped < Formulas.EquipSlots(profile.Upgrades) then
		table.insert(profile.Equipped, uid)
		teamChanged(player)
	end
	return uid
end

local actions: { [string]: (Player, Profile, any) -> Result } = {}

function actions.Equip(player, profile, uid)
	if type(uid) ~= "string" or not profile.Pets[uid] then
		return fail("You don't own that pet.")
	end
	if table.find(profile.Equipped, uid) then
		return fail("That pet is already on your team.")
	end
	if #profile.Equipped >= Formulas.EquipSlots(profile.Upgrades) then
		return fail("Your team is full. Take a pet off first.")
	end
	table.insert(profile.Equipped, uid)
	teamChanged(player)
	return { Success = true }
end

function actions.Unequip(player, profile, uid)
	local position = if type(uid) == "string" then table.find(profile.Equipped, uid) else nil
	if not position then
		return fail("That pet isn't on your team.")
	end
	table.remove(profile.Equipped, position)
	teamChanged(player)
	return { Success = true }
end

function actions.EquipBest(player, profile)
	local sorted = Formulas.SortedPetIds(profile.Pets)
	local slots = math.min(#sorted, Formulas.EquipSlots(profile.Upgrades))
	profile.Equipped = table.move(sorted, 1, slots, 1, {})
	teamChanged(player)
	return { Success = true }
end

function actions.LevelUp(player, profile, uid)
	local pet = if type(uid) == "string" then profile.Pets[uid] else nil
	if not pet then
		return fail("You don't own that pet.")
	end
	local cost = Formulas.PetLevelCost(pet)
	if not cost then
		return fail("That pet is already at the top level.")
	end
	if not DataService.TrySpend(player, "Coins", cost) then
		return fail("You need more coins.")
	end
	pet.Level += 1
	DataService.MarkChanged(player, "Pets")
	DailyService.Record(player, "LevelUp", 1)
	return { Success = true }
end

-- Takes a list of pets. Either all of them are released or none are.
function actions.Release(player, profile, uids)
	if type(uids) ~= "table" then
		return fail("Choose at least one pet.")
	end
	local count = #uids
	if count < 1 or count > MAX_RELEASE then
		return fail("Choose at least one pet.")
	end
	for index = 1, count do
		local uid = uids[index]
		if type(uid) ~= "string" or not profile.Pets[uid] then
			return fail("You don't own one of those pets.")
		end
		if table.find(profile.Equipped, uid) then
			return fail("Take pets off your team before releasing them.")
		end
	end
	for index = 1, count do
		profile.Pets[uids[index]] = nil
	end
	DataService.MarkChanged(player, "Pets")
	return { Success = true }
end

function PetService.Start()
	RemoteService.Handle("PetAction", 8, 12, function(player, action, argument)
		local run = if type(action) == "string" then actions[action] else nil
		if not run then
			return fail("Unknown action.")
		end
		return run(player, DataService.Get(player) :: Profile, argument)
	end)
end

return PetService
