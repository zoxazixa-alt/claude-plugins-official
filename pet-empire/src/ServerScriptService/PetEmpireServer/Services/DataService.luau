--!strict
-- DataService: owns every player's data, and saves it with Roblox DataStores.
--
-- How progress is protected:
--   * Session lock. Only one server can hold a player's data at a time. A new server waits
--     until the old one has finished saving, so an old copy can never replace a new one.
--   * If loading fails, the player is asked to rejoin. They never play on empty data,
--     because saving that would wipe their real progress.
--   * Saves happen every minute, when a player leaves, and when a server shuts down.
--     Failed saves are tried again.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local PetEmpire = ReplicatedStorage:WaitForChild("PetEmpire")
local GameConfig = require(PetEmpire.Config.GameConfig)
local IslandConfig = require(PetEmpire.Config.IslandConfig)
local PetConfig = require(PetEmpire.Config.PetConfig)
local UpgradeConfig = require(PetEmpire.Config.UpgradeConfig)
local Formulas = require(PetEmpire.Shared.Formulas)

type Profile = Formulas.Profile
type Sender = (player: Player, patch: { [string]: any }) -> ()
type Saved = { Data: any, Lock: { Session: string, Time: number }? }

-- Studio uses its own store, so testing never touches real players' progress.
-- Changing these names makes everyone start again. Don't do that after launch.
local STORE_NAME = if RunService:IsStudio() then "PetEmpire_Studio_v1" else "PetEmpire_Players_v1"

local SEND_INTERVAL = 0.1
local AUTOSAVE_SECONDS = 60
local LOCK_SECONDS = 180 -- a crashed server's lock is ignored after this long
local LOAD_WAIT_SECONDS = 200 -- how long to wait for another server's lock
local LOCK_RETRY_SECONDS = 6
local SHUTDOWN_SECONDS = 27 -- Roblox allows 30

local DataService = {}

local store: any = nil
local memoryOnly = false -- true only in Studio when saving isn't switched on
local started = false

local profiles: { [Player]: Profile } = {}
local sessions: { [Player]: string } = {}
local nextSave: { [Player]: number } = {}
local dirty: { [Player]: { [string]: boolean } } = {}
local loading: { [Player]: boolean } = {}
local releasing: { [number]: number } = {} -- UserIds whose last save is still running
local send: Sender = function(_player, _patch) end

-- Building and checking profiles ---------------------------------------------------

local function newProfile(): Profile
	return {
		Coins = GameConfig.StartingCoins,
		Gems = GameConfig.StartingGems,
		Pets = { p1 = { Id = GameConfig.StarterPetId, Level = 1 } },
		Equipped = { "p1" },
		Upgrades = {},
		Settings = { ShowOtherPets = true, ReducedMotion = false },
		Stats = { Hatched = 0, Collected = 0, Earned = 0 },
		NextPetNumber = 2,
		Islands = { Meadow = true },
		Rebirths = 0,
		Daily = { LastDay = 0, Streak = 0 },
		Quests = { Day = 0, List = {} },
		Session = { FriendBonus = 0, EventMultiplier = 1, SavingOff = memoryOnly },
	}
end

local function wholeNumber(value: any, fallback: number, highest: number): number
	if type(value) ~= "number" or value ~= value then
		return fallback
	end
	return math.clamp(math.floor(value), 0, highest)
end

-- Turns whatever was saved into a complete, valid profile. This is also how players from
-- an older version of the game receive anything added since.
local function prepare(saved: any): Profile
	local profile = newProfile()
	if saved == nil then
		return profile
	end
	local target = profile :: any
	for key, default in target do
		if key ~= "Session" and type(saved[key]) == type(default) then
			target[key] = saved[key]
		end
	end
	for _, key in { "Settings", "Stats", "Daily" } do
		for name, default in newProfile()[key] :: any do
			if type(target[key][name]) ~= type(default) then
				target[key][name] = default
			end
		end
	end

	profile.Coins = wholeNumber(profile.Coins, 0, GameConfig.MaxCurrency)
	profile.Gems = wholeNumber(profile.Gems, 0, GameConfig.MaxCurrency)
	profile.Rebirths = wholeNumber(profile.Rebirths, 0, 1000)
	for id, level in profile.Upgrades do
		profile.Upgrades[id] = if UpgradeConfig[id] then wholeNumber(level, 0, UpgradeConfig[id].MaxLevel) else nil
	end
	profile.Islands.Meadow = true
	for id in profile.Islands do
		if not IslandConfig[id] then
			profile.Islands[id] = nil
		end
	end

	-- Pets removed from PetConfig are set aside, not deleted, in case they come back.
	local unknown = if type(saved.UnknownPets) == "table" then saved.UnknownPets else {}
	for uid, pet in unknown do
		if PetConfig[pet.Id] and not profile.Pets[uid] then
			profile.Pets[uid] = pet
			unknown[uid] = nil
		end
	end
	local highest = 1
	for uid, pet in profile.Pets do
		highest = math.max(highest, tonumber(string.match(uid, "^p(%d+)$")) or 1)
		if not PetConfig[pet.Id] then
			unknown[uid] = pet
			profile.Pets[uid] = nil
		else
			pet.Level = math.clamp(wholeNumber(pet.Level, 1, Formulas.MaxPetLevel), 1, Formulas.MaxPetLevel)
		end
	end
	if next(unknown) then
		target.UnknownPets = unknown
	end
	profile.NextPetNumber = math.max(profile.NextPetNumber, highest + 1)

	local equipped = {}
	for _, uid in profile.Equipped do
		if profile.Pets[uid] and not table.find(equipped, uid) and #equipped < Formulas.EquipSlots(profile.Upgrades) then
			table.insert(equipped, uid)
		end
	end
	profile.Equipped = equipped
	return profile
end

local function withoutSession(profile: Profile): any
	local copy = table.clone(profile) :: any
	copy.Session = nil
	return copy
end

-- Talking to the DataStore -----------------------------------------------------------

local function keyFor(userId: number): string
	return "player_" .. userId
end

-- Runs one UpdateAsync, trying again if Roblox has a problem. Returns false if it never worked.
local function update(userId: number, tries: number, transform: (saved: Saved?) -> Saved?): boolean
	for attempt = 1, tries do
		local ok, problem = pcall(function()
			store:UpdateAsync(keyFor(userId), transform)
		end)
		if ok then
			return true
		end
		warn(`[PetEmpire] DataStore problem for {userId} (try {attempt} of {tries}): {problem}`)
		if attempt < tries then
			task.wait(2 ^ (attempt - 1))
		end
	end
	return false
end

type LoadOutcome = "Loaded" | "Locked" | "Failed" | "Damaged"

local function tryLoad(userId: number, session: string): (LoadOutcome, any)
	local outcome: LoadOutcome, data = "Failed", nil
	local ok = update(userId, 4, function(saved)
		outcome, data = "Failed", nil
		if saved ~= nil and (type(saved) ~= "table" or type(saved.Data) ~= "table") then
			outcome = "Damaged" -- never write over something we can't read
			return nil
		end
		local lock = saved and saved.Lock
		if lock and lock.Session ~= session and os.time() - lock.Time < LOCK_SECONDS then
			outcome = "Locked"
			return nil -- returning nil leaves the saved data untouched
		end
		outcome = "Loaded"
		data = saved and saved.Data
		return { Data = data or withoutSession(newProfile()), Lock = { Session = session, Time = os.time() } }
	end)
	return if ok then outcome else "Failed", data
end

-- Writes only if this session still owns the data. Returns (worked, still ours).
local function write(userId: number, session: string, data: any, release: boolean, tries: number): (boolean, boolean)
	local ours = true
	local ok = update(userId, tries, function(saved)
		ours = saved ~= nil and saved.Lock ~= nil and saved.Lock.Session == session
		if not ours then
			return nil
		end
		return {
			Data = data or (saved :: Saved).Data,
			Lock = if release then nil else { Session = session, Time = os.time() },
		}
	end)
	return ok, ours
end

-- Loading and leaving ----------------------------------------------------------------

local function addProfile(player: Player, profile: Profile, session: string)
	profiles[player] = profile
	sessions[player] = session
	nextSave[player] = os.clock() + AUTOSAVE_SECONDS
	dirty[player] = {}
	for key in profile :: any do -- queue everything, in case the player's game was ready first
		DataService.MarkChanged(player, key)
	end
end

-- Waits until the player's data is ready. Returns false if they left or were asked to rejoin.
function DataService.Load(player: Player): boolean
	if profiles[player] or loading[player] then
		return false
	end
	loading[player] = true
	while not started or releasing[player.UserId] do
		task.wait(0.1)
	end

	local session = HttpService:GenerateGUID(false)
	local outcome: LoadOutcome, data = "Loaded", nil
	if not memoryOnly then
		local giveUp = os.clock() + LOAD_WAIT_SECONDS
		repeat
			outcome, data = tryLoad(player.UserId, session)
			if outcome == "Locked" then
				task.wait(LOCK_RETRY_SECONDS)
			end
		until outcome ~= "Locked" or os.clock() > giveUp or player.Parent ~= Players
	end
	loading[player] = nil

	if player.Parent ~= Players then
		if outcome == "Loaded" and not memoryOnly then
			write(player.UserId, session, nil, true, 3) -- left while loading: just unlock
		end
		return false
	end
	if outcome ~= "Loaded" then
		warn(`[PetEmpire] Could not load {player.Name}: {outcome}`)
		player:Kick(
			if outcome == "Locked"
				then "Your progress is still being saved by another server. Please rejoin in a few minutes."
				else "We couldn't load your progress, so we stopped to keep it safe. Please rejoin in a minute."
		)
		return false
	end
	addProfile(player, prepare(data), session)
	return true
end

local function saveNow(player: Player): boolean
	local profile, session = profiles[player], sessions[player]
	if not profile or memoryOnly then
		return profile ~= nil
	end
	nextSave[player] = os.clock() + AUTOSAVE_SECONDS
	local ok, ours = write(player.UserId, session, withoutSession(profile), false, 3)
	if ok and not ours and profiles[player] == profile then
		-- Another server took over. Stop here instead of letting the two copies compete.
		profiles[player] = nil
		dirty[player] = nil
		player:Kick("Your progress was opened on another server. Please rejoin.")
	end
	return ok and ours
end

-- Saves straight away. Returns true only when Roblox has stored it.
function DataService.Save(player: Player): boolean
	return saveNow(player)
end

-- Final save when a player leaves. Returns once it is finished.
function DataService.Release(player: Player)
	local profile, session = profiles[player], sessions[player]
	profiles[player] = nil
	sessions[player] = nil
	nextSave[player] = nil
	dirty[player] = nil
	if not profile or memoryOnly then
		return
	end
	local userId = player.UserId
	releasing[userId] = (releasing[userId] or 0) + 1
	local ok = write(userId, session, withoutSession(profile), true, 5)
	if not ok then
		warn(`[PetEmpire] Final save failed for {player.Name}. They keep their last automatic save.`)
	end
	local left = releasing[userId] - 1
	releasing[userId] = if left > 0 then left else nil
end

-- Reading and changing data ----------------------------------------------------------

function DataService.SetSender(sender: Sender)
	send = sender
end

function DataService.Get(player: Player): Profile?
	return profiles[player]
end

function DataService.All(): { [Player]: Profile }
	return table.clone(profiles)
end

function DataService.IsMemoryOnly(): boolean
	return memoryOnly
end

-- Call this after changing a profile, naming each part that changed.
function DataService.MarkChanged(player: Player, ...: string)
	local changes = dirty[player]
	if changes then
		for _, key in { ... } do
			changes[key] = true
		end
	end
end

-- Sends the changed parts to the player who owns them.
function DataService.Flush(player: Player)
	local profile, changes = profiles[player], dirty[player]
	if not profile or not changes or not next(changes) then
		return
	end
	local patch = {}
	for key in changes do
		patch[key] = (profile :: any)[key]
	end
	dirty[player] = {}
	send(player, patch)
end

function DataService.SendEverything(player: Player)
	local profile = profiles[player]
	if profile then
		for key in profile :: any do
			DataService.MarkChanged(player, key)
		end
		DataService.Flush(player)
	end
end

local function isCurrency(name: string): boolean
	return name == "Coins" or name == "Gems"
end

function DataService.AddCurrency(player: Player, currency: string, amount: number)
	assert(isCurrency(currency), "Unknown currency")
	assert(amount == amount and amount >= 0 and amount < math.huge, "Amount must be a normal positive number")
	local profile = profiles[player] :: any
	if profile then
		amount = math.floor(amount)
		profile[currency] = math.min(GameConfig.MaxCurrency, profile[currency] + amount)
		if currency == "Coins" then
			profile.Stats.Earned = math.min(GameConfig.MaxCurrency, profile.Stats.Earned + amount)
		end
		DataService.MarkChanged(player, currency)
	end
end

-- Takes the money only if the player can afford all of it.
function DataService.TrySpend(player: Player, currency: string, amount: number): boolean
	assert(isCurrency(currency), "Unknown currency")
	assert(amount == amount and amount >= 0 and amount < math.huge, "Amount must be a normal positive number")
	local profile = profiles[player] :: any
	if not profile or profile[currency] < amount then
		return false
	end
	profile[currency] -= amount
	DataService.MarkChanged(player, currency)
	return true
end

-- Starting and stopping ----------------------------------------------------------------

local function openStore()
	local ok, problem = pcall(function()
		store = DataStoreService:GetDataStore(STORE_NAME)
		if RunService:IsStudio() then
			store:GetAsync("connection_test") -- fails when Studio isn't allowed to use DataStores
		end
	end)
	if not ok then
		if RunService:IsStudio() then
			memoryOnly = true
			warn("[PetEmpire] Saving is OFF in this test. To turn it on: publish the game, then switch on File > Experience Settings > Security > Enable Studio Access to API Services.")
		else
			warn(`[PetEmpire] DataStores are not available: {problem}`)
		end
	end
end

local function saveEveryone()
	for player in DataService.All() do
		task.spawn(DataService.Release, player)
	end
	local deadline = os.clock() + SHUTDOWN_SECONDS
	while next(releasing) and os.clock() < deadline do
		task.wait(0.1)
	end
end

function DataService.Start()
	openStore()
	started = true
	game:BindToClose(saveEveryone)

	local elapsed = 0
	RunService.Heartbeat:Connect(function(deltaTime)
		elapsed += deltaTime
		if elapsed >= SEND_INTERVAL then
			elapsed = 0
			for player in profiles do
				DataService.Flush(player)
			end
		end
	end)

	task.spawn(function()
		while true do
			task.wait(5)
			for player in DataService.All() do
				if os.clock() >= (nextSave[player] or math.huge) then
					task.spawn(saveNow, player)
				end
			end
		end
	end)
end

return DataService
