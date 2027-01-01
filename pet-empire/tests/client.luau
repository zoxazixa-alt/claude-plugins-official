--!nolint
-- Interface tests: uses the real buttons. Run: lune run tests/client.luau <place file>
local H = require("./harness")
H.load(require("@lune/process").args[1])
local game = H.game
local passed = 0
local function check(name, condition, detail)
	if not condition then
		error(`FAILED: {name} ({tostring(detail)})`, 0)
	end
	passed += 1
	print("  ok  " .. name)
end
H.startServer()
local player, gui = H.addPlayer("Tester", H.roblox.Vector3.new(0, 3, 400))
local other = H.addPlayer("Friend", H.roblox.Vector3.new(10, 3, 0))
local screen = H.startClient(player, gui, 1280, 720)
H.step(2)
local PetEmpire = game:GetService("ReplicatedStorage").PetEmpire
local Data = H.server.require(game:GetService("ServerScriptService").PetEmpireServer.Services.DataService)
local data = Data.Get(player)
local function find(name, from)
	return assert((from or screen):FindFirstChild(name, true), "No UI element called " .. name)
end
local function click(item)
	H.signal(item, "Activated"):Fire()
	H.step(0.5)
end
local function setCoins(amount)
	data.Coins = amount
	Data.MarkChanged(player, "Coins", "Gems", "Pets", "Equipped")
	H.step(0.3)
end

print("Top bar")
check("coins show 0", find("Amount", find("TopBar").Balances.Coins).Text == "0")
setCoins(60)
check("the first goal shows progress", find("GoalText").Text == "Collect coins for a Meadow Egg: 60/100", find("GoalText").Text)
setCoins(12345)
check("coins update", find("Amount", find("TopBar").Balances.Coins).Text == "12.3K")
setCoins(60)

print("Windows")
for _, name in { "Pets", "Eggs", "Upgrades", "Islands", "Quests", "Daily", "Rebirth", "Settings" } do
	click(find(name .. "Button"))
	check(name .. " opens", find(name .. "Window").Visible)
	click(find("Close", find(name .. "Window")))
	check(name .. " closes", not find(name .. "Window").Visible and not find("Backdrop").Visible)
end
click(find("PetsButton"))
click(find("EggsButton"))
check("only one window is open at a time", find("EggsWindow").Visible and not find("PetsWindow").Visible)

print("Eggs")
local eggs = find("EggsWindow")
local EggConfig = H.server.require(PetEmpire.Config.EggConfig)
for id, egg in EggConfig do
	click(find(id .. "Tab", eggs))
	for _, reward in egg.Rewards do
		local text = find("Chance", find("Odds", eggs)[reward.PetId]).Text
		assert(text == reward.Chance .. "%", text)
	end
	check(egg.Name .. " shows its real odds before buying", true)
end
click(find("MeadowTab", eggs))
click(find("HatchOne", eggs))
check("too few coins explains why", find("Message").Text == "You need more coins.")
setCoins(1000)
click(find("HatchOne", eggs))
check("the hatching screen plays", screen:FindFirstChild("HatchOverlay") ~= nil)
click(find("HatchOne", eggs))
check("pressing again during the show doesn't hatch twice", data.Stats.Hatched == 1)
H.step(8)
check("the hatching screen closes by itself", screen:FindFirstChild("HatchOverlay") == nil)
click(find("HatchThree", eggs))
H.step(0.5)
local slots = 0
for _, item in find("HatchOverlay"):GetDescendants() do
	if item.Name:sub(1, 4) == "Slot" then
		slots += 1
	end
end
check("three eggs hatch side by side", slots == 3)
click(screen.HatchOverlay)
click(screen.HatchOverlay)
H.step(0.5)
check("tapping skips the show", screen:FindFirstChild("HatchOverlay") == nil)
check("the right price was paid", data.Coins == 600)

print("Pets")
click(find("PetsButton"))
local pets = find("PetsWindow")
local list = find("List", pets)
local function cardCount()
	local n = 0
	for _, item in list:GetChildren() do
		if item:IsA("TextButton") then n += 1 end
	end
	return n
end
check("every pet has a card", cardCount() == 5, cardCount())
check("summary is right", find("Summary", pets).Text == "Team 3/3   Pets 5/30", find("Summary", pets).Text)
local free
for uid in data.Pets do
	if not table.find(data.Equipped, uid) then free = uid end
end
click(list[free])
click(find("Release", find("Detail", pets)))
check("the first release press only asks", data.Pets[free] ~= nil)
H.step(4)
click(find("Release", find("Detail", pets)))
check("the question times out", data.Pets[free] ~= nil)
click(find("Release", find("Detail", pets)))
check("the second press releases", data.Pets[free] == nil and cardCount() == 4)
local onTeam = data.Equipped[1]
click(list[onTeam])
click(find("Equip", find("Detail", pets)))
check("take off works", not table.find(data.Equipped, onTeam))
click(find("Equip", find("Detail", pets)))
check("equip works", table.find(data.Equipped, onTeam) ~= nil)
click(find("EquipBest", pets))
check("equip best works", #data.Equipped == 3)
setCoins(100000)
local levels = data.Pets[onTeam].Level
click(find("LevelUp", find("Detail", pets)))
check("level up works", data.Pets[onTeam].Level == levels + 1)
for index = 1, 6 do
	data.Pets["x" .. index] = { Id = "Puddlepup", Level = 1 }
end
setCoins(100)
click(find("Select", pets))
click(list.x1)
click(list.x2)
click(list[data.Equipped[1]])
click(find("Release", find("Detail", pets)))
click(find("Release", find("Detail", pets)))
check("select mode releases only the chosen pets", not data.Pets.x1 and not data.Pets.x2 and data.Pets.x3 and #data.Equipped == 3)

print("Upgrades and settings")
data.Gems = 25
setCoins(75)
click(find("UpgradesButton"))
click(find("Buy", find("CoinPower", find("UpgradesWindow"))))
check("buying coin power works", data.Upgrades.CoinPower == 1 and data.Coins == 0)
click(find("Buy", find("EquipSlots", find("UpgradesWindow"))))
check("buying a team slot works", data.Upgrades.EquipSlots == 1 and data.Gems == 0)
click(find("SettingsButton"))
click(find("Switch", find("ReducedMotion", find("SettingsWindow"))))
check("settings reach the server", data.Settings.ReducedMotion == true)
click(find("Close", find("SettingsWindow")))

print("World")
local prompt = find("OpenPrompt", game:GetService("Workspace").Map.Meadow.Eggs.Blossom)
H.signal(game:GetService("ProximityPromptService"), "PromptTriggered"):Fire(prompt)
H.step(0.3)
check("using the Blossom stand opens the Blossom egg", find("EggsWindow").Visible and find("Odds"):FindFirstChild("Petalpaw") ~= nil)
click(find("Backdrop"))
player.Character.HumanoidRootPart.CFrame = H.roblox.CFrame.new(0, 3, 0)
H.step(3)
local following = game:GetService("Workspace").FollowingPets
check("my pets and my friend's pet are visible", #following:GetChildren() == 4, #following:GetChildren())
for _, pet in following:GetChildren() do
	local p = pet.PrimaryPart.Position
	assert(p.X == p.X and p.Y > 0.9 and p.Y < 3.5, tostring(p))
end
check("pets stand on the ground", true)
click(find("SettingsButton"))
click(find("Switch", find("ShowOtherPets", find("SettingsWindow"))))
check("hiding other players' pets works", #following:GetChildren() == 3)
H.removePlayer(other)
H.step(0.5)
check("a leaving player's pets are removed", #following:GetChildren() == 3)
click(find("Close", find("SettingsWindow")))
print("Stage 2 screens")
check("the loading screen is gone", screen:FindFirstChild("LoadingCover") == nil)
check("Daily shows a red dot", find("Ready", find("DailyButton")).Visible)
click(find("DailyButton"))
local gemsBefore = data.Gems
click(find("ClaimDaily"))
check("the daily reward can be collected", data.Gems == gemsBefore + 1 and not find("Ready", find("DailyButton")).Visible and find("State", find("Day1")).Text == "Collected")
data.Quests.List[1].Progress = 1e6
Data.MarkChanged(player, "Quests")
H.step(0.3)
check("Quests shows a red dot", find("Ready", find("QuestsButton")).Visible)
click(find("QuestsButton"))
click(find("Claim", find("Quest1")))
check("a quest reward can be collected", data.Quests.List[1].Claimed)
setCoins(300000)
click(find("EggsButton"))
click(find("ShellTab"))
click(find("HatchOne", find("EggsWindow")))
check("a locked egg leads to the Islands screen", find("IslandsWindow").Visible and not find("EggsWindow").Visible)
click(find("Go", find("Coral", find("IslandsWindow"))))
check("unlocking takes you there", data.Islands.Coral and player.Character.HumanoidRootPart.Position.X > 600)
click(find("IslandsButton"))
click(find("Go", find("Starfall", find("IslandsWindow"))))
check("too few coins for the next island", not data.Islands.Starfall)
data.Islands.Starfall = true
Data.MarkChanged(player, "Islands")
H.step(0.3)
click(find("Go", find("Starfall", find("IslandsWindow"))))
check("Starfall Summit turns to night", player.Character.HumanoidRootPart.Position.X < -600 and game:GetService("Lighting").ClockTime == 20.5)
click(find("IslandsButton"))
click(find("Go", find("Meadow", find("IslandsWindow"))))
check("and Meadow Island is daytime again", game:GetService("Lighting").ClockTime == 14)
setCoins(1e6)
click(find("RebirthButton"))
click(find("RebirthNow"))
check("rebirth asks first", data.Rebirths == 0)
click(find("RebirthNow"))
check("then does it", data.Rebirths == 1 and data.Coins == 0)
click(find("Close", find("RebirthWindow")))
data.Session.EventName, data.Session.EventMultiplier, data.Session.EventEnds = "Golden Weekend", 1.5, H.startTime + 90000
Data.MarkChanged(player, "Session")
H.step(0.3)
check("events are announced", find("Bonus", find("TopBar")).Visible and find("Bonus", find("TopBar")).Text:find("Golden Weekend") ~= nil)
local visuals, markers = game:GetService("Workspace").PickupVisuals, game:GetService("Workspace").Pickups
check("every pickup is drawn once", #visuals:GetChildren() == #markers:GetChildren() and #markers:GetChildren() > 50)
local before = #game:GetService("Workspace").Terrain:GetChildren()
player.Character.HumanoidRootPart.CFrame = H.roblox.CFrame.new((function()
	for _, marker in markers:GetChildren() do
		if marker.Position.Magnitude < 150 then return marker.Position end
	end
end)())
H.step(5)
check("coins collect and the +amount text cleans itself up", data.Stats.Collected > 0 and #game:GetService("Workspace").Terrain:GetChildren() == before)

print("Screen sizes")
local sizes = { { "phone, sideways", 812, 317 }, { "small phone, sideways", 640, 302 }, { "phone, upright", 375, 754 }, { "tablet", 1024, 710 }, { "desktop", 1920, 1022 } }
for _, size in sizes do
	local name, width, height = size[1], size[2], size[3]
	screen.AbsoluteSize = H.roblox.Vector2.new(width, height)
	H.signal(screen, "property:AbsoluteSize"):Fire()
	local scale = find("ScreenScale", find("PetsWindow")).Scale
	for _, window in { "Pets", "Eggs", "Upgrades", "Islands", "Quests", "Daily", "Rebirth", "Settings" } do
		local frame = find(window .. "Window")
		assert(frame.Size.X.Offset * scale <= width and frame.Size.Y.Offset * scale <= height, window)
	end
	assert(find("Close", find("PetsWindow")).Size.X.Offset * scale >= 32)
	assert(92 * scale >= 44, "menu buttons are too small to tap")
	check("windows fit: " .. name, true)
end
for _, line in H.output do
	assert(not line:find("WARN"), line)
end
print(`\n{passed} interface checks passed`)
