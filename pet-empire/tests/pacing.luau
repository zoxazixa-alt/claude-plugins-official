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
local RUNS, LIMIT = 30, 4 * 3600
local marks = { "First egg", "First Blossom Egg", "First Sunburst Egg", "x10 multiplier", "x50 multiplier", "x100 multiplier", "First Legendary", "Coin Power 25" }
local times = {}
for _, mark in marks do times[mark] = {} end
for run = 1, RUNS do
	local p = { Coins = 0, Gems = 0, Pets = { a = { Id = G.StarterPetId, Level = 1 } }, Equipped = { "a" }, Upgrades = {} }
	local t, n, got = 0, 0, {}
	local function mark(name)
		if not got[name] then got[name] = true; table.insert(times[name], t) end
	end
	local pet = H.server.require(PE.Config.PetConfig)
	while t < LIMIT do
		t += 5
		p.Coins += 5 * 1.8 * ((1 - G.GemChance - G.CoinPileChance) * F.CoinReward(G.CoinValue, p) + G.CoinPileChance * F.CoinReward(G.CoinPileValue, p))
		p.Gems += 5 * 1.8 * G.GemChance
		local cost = F.UpgradeCost("EquipSlots", p.Upgrades.EquipSlots or 0)
		if cost and p.Gems >= cost then p.Gems -= cost; p.Upgrades.EquipSlots = (p.Upgrades.EquipSlots or 0) + 1 end
		for _ = 1, 20 do
			local power = F.UpgradeCost("CoinPower", p.Upgrades.CoinPower or 0)
			local best = if p.Coins >= Eggs.Sunburst.Price then "Sunburst" elseif p.Coins >= Eggs.Blossom.Price then "Blossom" elseif p.Coins >= 100 and n < 12 then "Meadow" else nil
			if power and p.Coins >= power and n > 0 and power < Eggs.Sunburst.Price * (1 + n / 20) then
				p.Coins -= power; p.Upgrades.CoinPower = (p.Upgrades.CoinPower or 0) + 1
				if p.Upgrades.CoinPower == 25 then mark("Coin Power 25") end
			elseif best then
				if best == "Blossom" and n > 40 then break end
				p.Coins -= Eggs[best].Price; n += 1
				local roll, sum, id = math.random() * 100, 0, nil
				for _, r in Eggs[best].Rewards do sum += r.Chance; if roll < sum then id = r.PetId break end end
				p.Pets["n" .. n] = { Id = id, Level = 1 }
				mark("First egg"); if best ~= "Meadow" then mark(`First {best} Egg`) end
				if pet[id].Rarity == "Legendary" then mark("First Legendary") end
			else break end
			local sorted = F.SortedPetIds(p.Pets)
			p.Equipped = table.move(sorted, 1, F.EquipSlots(p.Upgrades), 1, {})
			for index = 8, #sorted do p.Pets[sorted[index]] = nil end
		end
		local m = F.TotalMultiplier(p)
		if m >= 10 then mark("x10 multiplier") end
		if m >= 50 then mark("x50 multiplier") end
		if m >= 100 then mark("x100 multiplier") end
	end
end
for _, mark in marks do
	local list = times[mark]
	table.sort(list)
	print(`{mark}: typical {if #list > RUNS / 2 then string.format("%.1f min", list[RUNS // 2] / 60) else "over 4 h"}, reached by {#list * 100 // RUNS}%`)
end
