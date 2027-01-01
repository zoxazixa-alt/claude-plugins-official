--!nolint
-- Estimates how long progress takes, to help with balancing.
-- Assumes 1.8 pickups a second and a player who always buys the best thing they can afford.
-- Run: lune run tests/pacing.luau <place file>
local H = require("./harness")
H.load(require("@lune/process").args[1])
local PE = H.game:GetService("ReplicatedStorage").PetEmpire
local F = H.server.require(PE.Shared.Formulas)
local Eggs = H.server.require(PE.Config.EggConfig)
local G = H.server.require(PE.Config.GameConfig)
local Islands = H.server.require(PE.Config.IslandConfig)
local PC = H.server.require(PE.Config.PetConfig)
local RUNS, LIMIT = 6, 30 * 3600
local EGGS = { "Meadow", "Blossom", "Sunburst", "Shell", "Tide", "Moon", "Nova" }
local order, times = {}, {}
for run = 1, RUNS do
	local p = { Coins = 0, Gems = 0, Pets = { a = { Id = G.StarterPetId, Level = 1 } }, Equipped = { "a" }, Upgrades = {}, Rebirths = 0, Islands = { Meadow = true }, Session = { FriendBonus = 0, EventMultiplier = 1 } }
	local t, n, got = 0, 0, {}
	local function mark(name)
		if not got[name] then
			got[name] = true
			if not times[name] then times[name] = {}; table.insert(order, name) end
			table.insert(times[name], t)
		end
	end
	while t < LIMIT do
		local tick = if t < 3600 then 5 else 60
		t += tick
		local island = F.BestIslandMultiplier(p.Islands)
		local income = 1.8 * ((1 - G.GemChance - G.CoinPileChance) * F.CoinReward(G.CoinValue * island, p) + G.CoinPileChance * F.CoinReward(G.CoinPileValue * island, p))
		p.Coins += tick * income
		p.Gems += tick * 1.8 * G.GemChance
		local slot = F.UpgradeCost("EquipSlots", p.Upgrades.EquipSlots or 0)
		if slot and p.Gems >= slot then p.Gems -= slot; p.Upgrades.EquipSlots = (p.Upgrades.EquipSlots or 0) + 1 end
		for id, island in Islands do
			if not p.Islands[id] and p.Coins >= island.Price and (id == "Coral" or p.Islands.Coral) then
				p.Coins -= island.Price; p.Islands[id] = true; mark("Unlock " .. island.Name)
			end
		end
		-- Save up for the next island or rebirth when it is less than 10 minutes away.
		local nextPrice = if not p.Islands.Coral then Islands.Coral.Price elseif not p.Islands.Starfall then Islands.Starfall.Price else math.huge
		local rebirth = F.RebirthCost(p.Rebirths)
		if p.Islands.Coral and p.Coins >= rebirth then
			p.Coins = 0; p.Upgrades.CoinPower = nil; p.Rebirths += 1; p.Gems += G.RebirthGems
			if p.Rebirths == 1 or p.Rebirths % 5 == 0 then mark("Rebirth " .. p.Rebirths) end
		end
		local saving = (nextPrice - p.Coins) / income < 600 or (p.Islands.Coral and (rebirth - p.Coins) / income < 600)
		for _ = 1, 8 do
			local power = F.UpgradeCost("CoinPower", p.Upgrades.CoinPower or 0)
			if power and p.Coins >= power and n > 0 and power < income * 60 then
				p.Coins -= power; p.Upgrades.CoinPower = (p.Upgrades.CoinPower or 0) + 1
				continue
			end
			if saving then break end
			local best
			for _, id in EGGS do if p.Islands[Eggs[id].Island] and p.Coins >= Eggs[id].Price then best = id end end
			if not best or (best == "Meadow" and n > 12) then break end
			p.Coins -= Eggs[best].Price; n += 1; mark("First " .. Eggs[best].Name)
			local roll, sum = math.random() * 100, 0
			for _, r in Eggs[best].Rewards do
				sum += r.Chance
				if roll < sum then
					p.Pets["n" .. n] = { Id = r.PetId, Level = 1 }
					mark("First " .. PC[r.PetId].Rarity)
					break
				end
			end
			local sorted = F.SortedPetIds(p.Pets)
			p.Equipped = table.move(sorted, 1, F.EquipSlots(p.Upgrades), 1, {})
			for index = 8, #sorted do p.Pets[sorted[index]] = nil end
		end
	end
end
for _, name in order do
	local list = times[name]
	table.sort(list)
	print(string.format("%-28s typical %7.1f min   reached by %d of %d", name, list[(#list + 1) // 2] / 60, #list, RUNS))
end
