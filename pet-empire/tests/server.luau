--!nolint
-- Server tests: economy, security and fairness. Run: lune run tests/server.luau <place file>
local H = require("./harness")
H.load(require("@lune/process").args[1])
local V3 = H.roblox.Vector3
local game = H.game
local passed = 0
local function check(name, condition, detail)
	if not condition then
		error(`FAILED: {name} {if detail ~= nil then "(" .. tostring(detail) .. ")" else ""}`, 0)
	end
	passed += 1
	print("  ok  " .. name)
end

H.startServer()
local PetEmpire = game:GetService("ReplicatedStorage").PetEmpire
local Services = game:GetService("ServerScriptService").PetEmpireServer.Services
local Data = H.server.require(Services.DataService)
local Pickups = H.server.require(Services.PickupService)
local Formulas = H.server.require(PetEmpire.Shared.Formulas)
local EggConfig = H.server.require(PetEmpire.Config.EggConfig)
local PetConfig = H.server.require(PetEmpire.Config.PetConfig)
local UpgradeConfig = H.server.require(PetEmpire.Config.UpgradeConfig)
local RarityConfig = H.server.require(PetEmpire.Config.RarityConfig)
local Roller = H.server.require(PetEmpire.Shared.EggRoller)
local Format = H.server.require(PetEmpire.Shared.NumberFormat)
local Builder = H.server.require(PetEmpire.Shared.PetModelBuilder)
local workspace = game:GetService("Workspace")

local far = V3.new(0, 3, 400) -- nowhere near any coins
local alice = H.addPlayer("Alice", far)
local bob = H.addPlayer("Bob", far)
local function ask(player, name, ...)
	return PetEmpire.Remotes[name].OnServerInvoke(player, ...)
end
local function slowAsk(...) -- waits first, so the rate limit isn't what is being tested
	H.step(1)
	return ask(...)
end
local a, b = Data.Get(alice), Data.Get(bob)

print("Configuration")
check("there are at least 15 pets", (function()
	local n = 0
	for _ in PetConfig do n += 1 end
	return n >= 15
end)())
local seen = {}
for id, pet in PetConfig do
	seen[pet.Rarity] = true
	assert(RarityConfig[pet.Rarity], id)
	local model = Builder.Build(id)
	assert(#model:GetDescendants() > 15, id)
end
for rarity in RarityConfig do
	check("a " .. rarity .. " pet exists", seen[rarity])
end
check("every pet model builds", true)

print("Number formatting")
for input, expected in { [0] = "0", [999] = "999", [1000] = "1K", [1234] = "1.23K", [1999999] = "1.99M", [999999] = "999K", [15000] = "15K", [1e15] = "1Qa", [100000] = "100K", [20000] = "20K" } do
	check(`{input} shows as {expected}`, Format.Short(input) == expected, Format.Short(input))
end
check("percentages keep their decimals", Format.Percent(0.2) == "0.2%" and Format.Percent(45) == "45%" and Format.Percent(5.5) == "5.5%")

print("New players")
check("data is separate for each player", a ~= b and a.Pets ~= b.Pets)
check("start with one equipped pet", Formulas.CountPets(a.Pets) == 1 and #a.Equipped == 1)
check("team is published for other players", alice:GetAttribute("EquippedPets") == "Sproutling")
check("walk speed is applied", alice.Character.Humanoid.WalkSpeed == 18)
check("leaderstats exist", alice:FindFirstChild("leaderstats") ~= nil)

print("Coin calculations")
check("one coin with the starter pet is 5 x 1.2 = 6", Formulas.CoinReward(5, a) == 6)
check("pet and upgrade multipliers combine", math.abs(Formulas.TotalMultiplier({ Pets = { x = { Id = "Honeyhog", Level = 1 }, y = { Id = "Cloverdrake", Level = 3 } }, Equipped = { "x", "y" }, Upgrades = { CoinPower = 5 } }) - (1 + 1.4 + 3 * 1.3) * 2) < 1e-9)
check("unequipped pets add nothing", Formulas.PetMultiplier({ x = { Id = "Aurorix", Level = 1 } }, {}) == 1)

print("Eggs")
check("hatching without money is refused", not slowAsk(alice, "HatchEgg", "Meadow", 1).Success)
check("refused hatch changes nothing", a.Coins == 0 and Formulas.CountPets(a.Pets) == 1)
a.Coins = 400
local result = slowAsk(alice, "HatchEgg", "Meadow", 1)
check("one egg costs exactly 100", result.Success and a.Coins == 300 and #result.PetIds == 1)
check("new pet fills an empty team slot", #a.Equipped == 2)
result = slowAsk(alice, "HatchEgg", "Meadow", 3)
check("three eggs cost exactly 300", result.Success and a.Coins == 0 and #result.PetIds == 3)
check("team stops at 3 pets", #a.Equipped == 3 and Formulas.CountPets(a.Pets) == 5)
check("hatch count is recorded", a.Stats.Hatched == 4)
a.Coins = 1e9
for _, count in { 0, -1, 2, 100, 0.5, 0 / 0, math.huge, "3", true } do
	assert(not slowAsk(alice, "HatchEgg", "Meadow", count).Success, tostring(count))
end
check("made-up egg amounts are refused", a.Coins == 1e9)
for _, id in { "Nope", 5, true, {} } do
	assert(not slowAsk(alice, "HatchEgg", id, 1).Success)
end
check("made-up egg names are refused", a.Coins == 1e9)
for index = 1, 24 do
	a.Pets["fill" .. index] = { Id = "Mossbun", Level = 1 }
end
check("no room for 3 means no charge", not slowAsk(alice, "HatchEgg", "Meadow", 3).Success and a.Coins == 1e9)
check("room for exactly 1 works", slowAsk(alice, "HatchEgg", "Meadow", 1).Success and Formulas.CountPets(a.Pets) == 30)
check("full storage is refused", not slowAsk(alice, "HatchEgg", "Meadow", 1).Success)

print("Egg odds (exact, by sweeping every possible roll)")
for id, egg in EggConfig do
	local tally, steps = {}, 100000
	for step = 0, steps - 1 do
		local pet = Roller.PickFromRoll(id, step * 100 / steps)
		tally[pet] = (tally[pet] or 0) + 1
	end
	for _, reward in egg.Rewards do
		local real = (tally[reward.PetId] or 0) * 100 / steps
		assert(math.abs(real - reward.Chance) < 0.003, `{reward.PetId}: {real}`)
	end
	check(egg.Name .. " gives exactly the odds it shows", true)
end

print("Pets")
local spare
for uid in a.Pets do
	if not table.find(a.Equipped, uid) and uid:sub(1, 4) == "fill" then
		spare = uid
	end
end
check("a full team refuses another pet", not slowAsk(alice, "PetAction", "Equip", spare).Success)
local first = a.Equipped[1]
check("take off", slowAsk(alice, "PetAction", "Unequip", first).Success and #a.Equipped == 2)
check("equip", slowAsk(alice, "PetAction", "Equip", spare).Success and #a.Equipped == 3)
slowAsk(alice, "PetAction", "Unequip", spare)
slowAsk(alice, "PetAction", "Equip", spare)
check("the same pet can't be equipped twice", not slowAsk(alice, "PetAction", "Equip", spare).Success)
check("equipped pets can't be released", not slowAsk(alice, "PetAction", "Release", { spare }).Success and a.Pets[spare])
check("one bad pet cancels the whole release", not slowAsk(alice, "PetAction", "Release", { first, "stolen" }).Success and a.Pets[first] ~= nil)
check("release works", slowAsk(alice, "PetAction", "Release", { first }).Success and a.Pets[first] == nil)
check("another player's pet can't be used", not slowAsk(bob, "PetAction", "Equip", spare).Success)
a.Pets.best = { Id = "Aurorix", Level = 1 }
check("equip best picks the strongest", slowAsk(alice, "PetAction", "EquipBest").Success and a.Equipped[1] == "best" and #a.Equipped == 3)
a.Coins = 30000
check("level up costs the shown price", slowAsk(alice, "PetAction", "LevelUp", "best").Success and a.Coins == 0 and a.Pets.best.Level == 2)
check("level up without money is refused", not slowAsk(alice, "PetAction", "LevelUp", "best").Success and a.Pets.best.Level == 2)
a.Pets.best.Level = 10
a.Coins = 1e12
check("levels stop at 10", not slowAsk(alice, "PetAction", "LevelUp", "best").Success and a.Coins == 1e12)
for _, call in { { nil }, { 5 }, { "Hack" }, { "Equip" }, { "Equip", {} }, { "Release", "best" }, { "Release", {} }, { "Release", { 1, 2 } }, { "LevelUp", 7 }, { "__index" } } do
	assert(not slowAsk(alice, "PetAction", call[1], call[2]).Success)
end
check("nonsense pet requests are refused", true)

print("Upgrades")
b.Coins = 75
check("coin power costs 75", slowAsk(bob, "BuyUpgrade", "CoinPower").Success and b.Coins == 0 and b.Upgrades.CoinPower == 1)
check("no money, no upgrade", not slowAsk(bob, "BuyUpgrade", "CoinPower").Success and b.Upgrades.CoinPower == 1)
b.Coins = 1e12
check("walk speed changes the character", slowAsk(bob, "BuyUpgrade", "WalkSpeed").Success and bob.Character.Humanoid.WalkSpeed == 19)
H.spawnCharacter(bob, far)
H.step(0.2)
check("walk speed survives respawning", bob.Character.Humanoid.WalkSpeed == 19)
check("team slots cost gems, not coins", not slowAsk(bob, "BuyUpgrade", "EquipSlots").Success)
b.Gems = 1000
slowAsk(bob, "BuyUpgrade", "EquipSlots")
slowAsk(bob, "BuyUpgrade", "EquipSlots")
check("two team upgrades cost 25 + 75 gems", b.Gems == 900 and Formulas.EquipSlots(b.Upgrades) == 5)
check("upgrades stop at their top level", not slowAsk(bob, "BuyUpgrade", "EquipSlots").Success and b.Gems == 900)
for id, upgrade in UpgradeConfig do
	for level = 1, upgrade.MaxLevel - 1 do
		assert(Formulas.UpgradeCost(id, level) > Formulas.UpgradeCost(id, level - 1))
	end
end
check("upgrade prices always rise", true)
check("made-up upgrades are refused", not slowAsk(bob, "BuyUpgrade", "Money").Success and not slowAsk(bob, "BuyUpgrade", {}).Success)

print("Settings")
check("a real setting changes", slowAsk(bob, "ChangeSetting", "ReducedMotion", true).Success and b.Settings.ReducedMotion == true)
check("made-up settings and values are refused", not slowAsk(bob, "ChangeSetting", "Admin", true).Success and not slowAsk(bob, "ChangeSetting", "ReducedMotion", "yes").Success and b.Settings.Admin == nil)

print("Rate limiting")
H.step(5)
local accepted = 0
for _ = 1, 100 do
	if ask(bob, "HatchEgg", "Nope", 1).Message ~= "Slow down a little!" then
		accepted += 1
	end
end
check("100 instant requests: only 3 get through", accepted == 3, accepted)
check("other players are not slowed down", ask(alice, "HatchEgg", "Nope", 1).Message ~= "Slow down a little!")

print("Collecting")
H.step(12)
local markers = workspace.Pickups
local target = 70 + 12 * 2
check(`the island fills with {target} pickups`, #markers:GetChildren() == target, #markers:GetChildren())
for _, marker in markers:GetChildren() do
	local p = marker.Position
	assert(math.sqrt(p.X ^ 2 + p.Z ^ 2) <= 93)
	assert(math.sqrt(p.X ^ 2 + p.Z ^ 2) > 22, "coin on the plaza")
end
check("pickups are only on open grass", true)
local carol = H.addPlayer("Carol", far)
local c = Data.Get(carol)
H.step(1)
check("standing far away earns nothing", c.Coins == 0)
-- A cheater who jumps from coin to coin every check.
for _ = 1, 60 do
	local list = markers:GetChildren()
	carol.Character.HumanoidRootPart.CFrame = H.roblox.CFrame.new(list[math.random(#list)].Position)
	H.step(0.1)
end
local cheated = c.Stats.Collected
-- An honest player who walks to the nearest coin at walking speed.
local dave = H.addPlayer("Dave", V3.new(0, 3, 30))
local d = Data.Get(dave)
H.step(1)
local function walk(player, seconds, speed)
	local root = player.Character.HumanoidRootPart
	for _ = 1, seconds * 30 do
		local best, bestDistance
		for _, marker in markers:GetChildren() do
			local distance = (marker.Position - root.Position).Magnitude
			if not best or distance < bestDistance then
				best, bestDistance = marker, distance
			end
		end
		if best then
			local direction = (best.Position - root.Position) * V3.new(1, 0, 1)
			if direction.Magnitude > 0.1 then
				root.CFrame = root.CFrame + direction.Unit * math.min(direction.Magnitude, speed / 30)
			end
		end
		H.step(1 / 30)
	end
end
walk(dave, 6, 18)
check(`6 seconds of walking collects more than teleporting ({d.Stats.Collected} against {cheated})`, d.Stats.Collected > cheated)
check("an honest walker is never blocked", d.Stats.Collected >= 6, d.Stats.Collected)
check("coins are paid with the multiplier", d.Coins % 6 == 0 and d.Coins >= 30, d.Coins)
H.step(3)
check("collected coins grow back", #markers:GetChildren() == 70 + 12 * 4, #markers:GetChildren())

print("Falling and leaving")
dave.Character.HumanoidRootPart.CFrame = H.roblox.CFrame.new(0, -90, 0)
H.step(1)
check("a falling player is put back", dave.Character.HumanoidRootPart.Position.Y > 0)
H.removePlayer(dave)
H.step(1)
check("leaving clears the player's data", Data.Get(dave) == nil)
check("requests after leaving are refused", not ask(dave, "HatchEgg", "Meadow", 1).Success)
check("everyone else keeps playing", Data.Get(alice) == a and #markers:GetChildren() > 0)

print("Money safety")
check("negative and broken amounts are impossible", not pcall(Data.AddCurrency, alice, "Coins", -5) and not pcall(Data.TrySpend, alice, "Coins", -5) and not pcall(Data.AddCurrency, alice, "Coins", 0 / 0) and not pcall(Data.AddCurrency, alice, "Coins", math.huge))
Data.AddCurrency(alice, "Coins", 1e300)
check("balances have a ceiling", a.Coins == 1e15)
for _, line in H.output do
	assert(not line:find("WARN"), line)
end
check("the server printed no warnings", true)
print(`\n{passed} server checks passed`)
