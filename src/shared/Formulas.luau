-- Fórmulas compartidas por servidor y cliente (para que la UI muestre lo mismo que se cobra).
local Config = script.Parent.Config
local GameConfig = require(Config.GameConfig)
local Worlds = require(Config.Worlds)
local Dreams = require(Config.Dreams)

local Formulas = {}

function Formulas.bedGain(level: number, multiplier: number?): number
	local bed = GameConfig.Bed
	return bed.BaseGainPerTick * (1 + level * bed.GainPerLevel) * (multiplier or 1)
end

function Formulas.bedUpgradeCost(level: number): number
	local bed = GameConfig.Bed
	return math.floor(bed.UpgradeBaseCost * bed.UpgradeCostGrowth ^ level)
end

function Formulas.jarCost(currentSlots: number): number
	local jars = GameConfig.Jars
	local bought = currentSlots - jars.StartingSlots
	return math.floor(jars.SlotBaseCost * jars.SlotCostGrowth ^ bought)
end

function Formulas.walkSpeed(speedStat: number, bonus: number?): number
	local p = GameConfig.Player
	return math.min(p.BaseWalkSpeed + speedStat + (bonus or 0), p.MaxWalkSpeed)
end

function Formulas.getWorld(worldId: string)
	for index, world in Worlds do
		if world.Id == worldId then
			return world, index
		end
	end
	return nil, nil
end

function Formulas.getRarity(rarityId: string)
	for _, rarity in Dreams.Rarities do
		if rarity.Id == rarityId then
			return rarity
		end
	end
	return nil
end

-- Zzz por segundo de un sueño en frasco
function Formulas.dreamZps(dreamId: string, rarityId: string, worldId: string): number
	local dream = Dreams.Dreams[dreamId]
	local rarity = Formulas.getRarity(rarityId)
	local world = Formulas.getWorld(worldId)
	if not (dream and rarity and world) then
		return 0
	end
	return dream.BaseZps * rarity.Multiplier * world.Multiplier
end

function Formulas.rollRarity(rng: Random): string
	local total = 0
	for _, rarity in Dreams.Rarities do
		total += rarity.Weight
	end
	local roll = rng:NextNumber() * total
	for _, rarity in Dreams.Rarities do
		roll -= rarity.Weight
		if roll <= 0 then
			return rarity.Id
		end
	end
	return Dreams.Rarities[1].Id
end

return Formulas
