--!strict
-- EggRoller: picks a pet from an egg. Only the server's result is ever used.

local EggConfig = require(script.Parent.Parent.Config.EggConfig)

local EggRoller = {}

-- roll must be a number from 0 up to (but not including) 100.
function EggRoller.PickFromRoll(eggId: string, roll: number): string
	local rewards = EggConfig[eggId].Rewards
	local reached = 0
	for _, reward in rewards do
		reached += reward.Chance
		if roll < reached then
			return reward.PetId
		end
	end
	return rewards[1].PetId -- only reachable through rounding; gives the most common pet
end

function EggRoller.Roll(eggId: string, random: Random): string
	return EggRoller.PickFromRoll(eggId, random:NextNumber() * 100)
end

return table.freeze(EggRoller)
