--!nolint
-- Saving tests: crashes, outages, two servers at once. Run: lune run tests/saving.luau <place file>
local H = require("./harness")
H.load(require("@lune/process").args[1])
local passed = 0
local function check(name, condition, detail)
	if not condition then
		error(`FAILED: {name} ({tostring(detail)})`, 0)
	end
	passed += 1
	print("  ok  " .. name)
end
local script = H.game:GetService("ServerScriptService").PetEmpireServer.Services.DataService
local function newServer()
	local data = H.newMachine().require(script)
	H.task.spawn(data.Start)
	H.step(0.5)
	return data
end
local function load(data, player)
	local state = { done = false }
	H.task.spawn(function()
		state.result = data.Load(player)
		state.done = true
	end)
	return state
end
local function release(data, player)
	H.task.spawn(data.Release, player)
end
local players = H.stores
local STORE = "PetEmpire_Players_v1"
local A = newServer()

print("Saving and loading")
local p1 = H.addPlayer("Ana", nil, 1)
load(A, p1)
H.step(1)
local ana = A.Get(p1)
check("a new player gets a fresh profile", ana and ana.Coins == 0 and ana.Pets.p1.Id == "Sproutling")
ana.Coins, ana.Gems, ana.Rebirths = 12345, 67, 3
ana.Pets.p2 = { Id = "Aurorix", Level = 4 }
ana.Equipped = { "p2", "p1" }
ana.Islands.Coral = true
ana.Upgrades.WalkSpeed = 5
ana.Daily = { LastDay = 20000, Streak = 6 }
ana.Quests = { Day = 20000, List = { { Id = "HatchSome", Progress = 2, Claimed = false } } }
ana.Settings.ReducedMotion = true
ana.NextPetNumber = 3
release(A, p1)
H.step(1)
local B = newServer()
load(B, p1)
H.step(1)
local again = B.Get(p1)
check("coins, gems and rebirths come back", again.Coins == 12345 and again.Gems == 67 and again.Rebirths == 3)
check("pets, levels and team come back", again.Pets.p2.Level == 4 and again.Equipped[1] == "p2" and #again.Equipped == 2)
check("islands and upgrades come back", again.Islands.Coral and again.Upgrades.WalkSpeed == 5)
check("quests, streak and settings come back", again.Quests.List[1].Progress == 2 and again.Daily.Streak == 6 and again.Settings.ReducedMotion)
check("temporary bonuses are never saved", H.stores[STORE].player_1.Data.Session == nil)

print("Two servers at once")
local ghost = load(A, p1)
H.step(20)
check("a second server waits while the first has the data", not ghost.done and A.Get(p1) == nil)
again.Coins = 99999
release(B, p1)
H.step(10)
check("then it loads the newest save", ghost.done and ghost.result and A.Get(p1).Coins == 99999)

print("Automatic saves")
A.Get(p1).Coins = 555
H.step(70)
check("progress is saved every minute", H.stores[STORE].player_1.Data.Coins == 555)
check("playing keeps the lock fresh", H.startTime + H.clock() - H.stores[STORE].player_1.Lock.Time < 70)

print("A server crash")
A.Get(p1).Coins = 700 -- lost: under a minute of progress
local C = newServer()
local p1b = H.addPlayer("AnaAgain", nil, 1) -- the same person, joining server C
local lockTime = H.stores[STORE].player_1.Lock.Time
H.stores[STORE].player_1.Lock = { Session = "dead-server", Time = lockTime }
local recovered = load(C, p1b)
H.step(60)
check("the lock of a crashed server is respected at first", not recovered.done)
H.step(150)
check("and then ignored, so the player gets in", recovered.done and recovered.result and C.Get(p1b).Coins == 555)

print("The old copy can't win")
H.step(70) -- server A still believes it has the player and tries to save
check("a server that lost its lock can't overwrite newer data", H.stores[STORE].player_1.Data.Coins == 555 and A.Get(p1) == nil)
check("its copy of the player is sent out", H.kicked.Ana ~= nil)
release(C, p1b)
H.step(1)

print("When Roblox has problems")
local p2 = H.addPlayer("Ben", nil, 2)
load(C, p2)
H.step(1)
C.Get(p2).Coins = 4000
release(C, p2)
H.step(1)
H.storeFails = true
local broken = load(C, p2)
H.step(30)
check("a failed load never starts an empty game", broken.done and broken.result == false and C.Get(p2) == nil)
check("the player is told their progress is safe", H.kicked.Ben and H.kicked.Ben:find("safe") ~= nil)
H.storeFails = false
p2 = H.addPlayer("Ben", nil, 2)
load(C, p2)
H.step(1)
check("their progress is still there afterwards", C.Get(p2).Coins == 4000)
C.Get(p2).Coins = 5000
H.storeFails = true
release(C, p2)
H.step(2)
H.storeFails = false
H.step(20)
check("a short outage while leaving is survived", H.stores[STORE].player_2.Data.Coins == 5000 and H.stores[STORE].player_2.Lock == nil)

print("Leaving and rejoining quickly")
p2 = H.addPlayer("Ben", nil, 2)
load(C, p2)
H.step(1)
C.Get(p2).Coins = 6000
release(C, p2)
local quick = load(C, p2) -- before the save has finished
H.step(3)
check("rejoining waits for the last save", quick.result and C.Get(p2).Coins == 6000)
release(C, p2)
H.step(1)
p2 = H.addPlayer("Ben", nil, 2)
load(C, p2)
H.removePlayer(p2) -- leaves before loading finishes
H.step(2)
check("leaving during loading doesn't leave a lock behind", H.stores[STORE].player_2.Lock == nil and H.stores[STORE].player_2.Data.Coins == 6000)

print("Server shutdown")
local many = {}
for index = 1, 30 do
	many[index] = H.addPlayer("Crowd" .. index, nil, 100 + index)
	load(C, many[index])
end
H.step(1)
for index, player in many do
	C.Get(player).Coins = index * 10
end
local finished = false
H.task.spawn(function()
	H.closers[#H.closers]()
	finished = true
end)
H.step(5)
local allSaved = finished
for index in many do
	local saved = H.stores[STORE]["player_" .. 100 + index]
	allSaved = allSaved and saved.Data.Coins == index * 10 and saved.Lock == nil
end
check("all 30 players are saved before the server closes", allSaved)

print("Old and damaged saves")
H.stores[STORE].player_50 = { Data = { Coins = 250, Pets = { p7 = { Id = "Fernfox", Level = 99 }, p9 = { Id = "RemovedPet", Level = 2 } }, Equipped = { "p7", "p7", "p9", "gone" }, Stats = { Hatched = 9 }, NextPetNumber = 3, Upgrades = { CoinPower = 9999, OldUpgrade = 2 }, Gems = "broken", Islands = { Atlantis = true } } }
local old = H.addPlayer("Old", nil, 50)
load(C, old)
H.step(1)
local o = C.Get(old)
check("missing parts are filled in", o.Coins == 250 and o.Stats.Hatched == 9 and o.Stats.Earned == 0 and o.Rebirths == 0 and o.Islands.Meadow)
check("impossible values are corrected", o.Pets.p7.Level == 10 and o.Upgrades.CoinPower == 40 and o.Upgrades.OldUpgrade == nil and o.Gems == 0 and o.Islands.Atlantis == nil)
check("the team is repaired", #o.Equipped == 1 and o.Equipped[1] == "p7")
check("removed pets are set aside, not deleted", o.Pets.p9 == nil and o.UnknownPets.p9.Id == "RemovedPet")
check("new pets can't reuse an old number", o.NextPetNumber == 10)
H.stores[STORE].player_51 = "nonsense"
local damaged = H.addPlayer("Damaged", nil, 51)
load(C, damaged)
H.step(1)
check("unreadable saves are never overwritten", H.stores[STORE].player_51 == "nonsense" and H.kicked.Damaged ~= nil)

print("Studio")
H.studio = true
H.storeFails = true
local S = newServer()
local dev = H.addPlayer("Dev", nil, 77)
load(S, dev)
H.step(1)
check("Studio without API access still plays, and says saving is off", S.Get(dev) ~= nil and S.Get(dev).Session.SavingOff and S.IsMemoryOnly())
H.storeFails = false
S = newServer()
load(S, dev)
H.step(1)
release(S, dev)
H.step(1)
check("Studio tests never touch real players' saves", H.stores.PetEmpire_Studio_v1.player_77 ~= nil and H.stores[STORE].player_77 == nil)
print(`\n{passed} saving checks passed`)
