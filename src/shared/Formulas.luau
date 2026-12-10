-- Fórmulas compartidas por servidor y cliente (para que la UI muestre lo mismo que se cobra).
local Config = script.Parent.Config
local GameConfig = require(Config.GameConfig)
local Worlds = require(Config.Worlds)
local Dreams = require(Config.Dreams)
local Nightmares = require(Config.Nightmares)

local Formulas = {}

function Formulas.bedGain(level: number, multiplier: number?): number
	local bed = GameConfig.Bed
	return bed.BaseGainPerTick * (1 + level * bed.GainPerLevel) * (multiplier or 1)
end

-- Sueño profundo: multiplicador según los segundos que llevas dormido
function Formulas.deepSleepMultiplier(seconds: number, hasMask: boolean): number
	local d = GameConfig.DeepSleep
	local max = if hasMask then d.MaskMaxMult else d.MaxMult
	local ramp = if hasMask then d.MaskRampSeconds else d.RampSeconds
	local t = math.clamp(seconds / math.max(ramp, 0.01), 0, 1)
	return 1 + (max - 1) * t
end

-- Velocidad necesaria para el siguiente renacer
function Formulas.rebirthCost(rebirths: number): number
	local r = GameConfig.Rebirth
	return math.min(r.BaseSpeed + rebirths * r.SpeedPerRebirth, r.MaxSpeed)
end

-- Multiplicador de velocidad al dormir por renacimientos
function Formulas.rebirthMultiplier(rebirths: number): number
	return 1 + (rebirths or 0) * GameConfig.Rebirth.BonusPerRebirth
end

-- Título según renacimientos
function Formulas.rebirthTitle(rebirths: number)
	local best = GameConfig.Rebirth.Titles[1]
	for _, t in GameConfig.Rebirth.Titles do
		if (rebirths or 0) >= t.Min then
			best = t
		end
	end
	return best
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

-- Posiciones Z (relativas a Layout.Origin) de la línea roja, cada etapa y su nido.
-- MapBuilder y la UI usan esto para que todo cuadre con la misma fuente.
function Formulas.stageLayout()
	local layout = GameConfig.Layout
	local frontZ = layout.PlotSize.Z / 2 + layout.HallDepth
	local result = {
		FrontZ = frontZ,
		SafeLineZ = frontZ - GameConfig.SafeLine.OffsetFromStage1,
		Stages = {},
	}
	local z = frontZ
	for i, world in Worlds do
		result.Stages[i] = {
			ZStart = z,
			ZEnd = z + world.Length,
			NestZ = z + world.Length - layout.NestOffsetFromEnd,
		}
		z += world.Length
	end
	return result
end

-- Velocidad (stat "Speed", no WalkSpeed) recomendada para escapar de una etapa hasta la línea roja.
-- La pesadilla atrapa cuando NightmareSpeed*(t - WakeDelay) >= v*t - alcance;
-- escapar requiere v > D*Vn / (D + Vn*WakeDelay - alcance).
function Formulas.recommendedSpeed(worldIndex: number): number
	local world = Worlds[worldIndex]
	if not world then
		return 0
	end
	local stage = Formulas.stageLayout()
	local nightmare = Nightmares[world.NightmareId]
	local halfWidth = if nightmare then nightmare.Size.X / 2 else 4
	local reach = GameConfig.Chase.CatchRadius + halfWidth
	local distance = stage.Stages[worldIndex].NestZ - stage.SafeLineZ
	local vn = world.NightmareSpeed
	-- La aceleración inicial equivale a despertar un poco más tarde: RampSeconds*(1-RampStart)/2
	local chase = GameConfig.Chase
	local rampLag = (chase.RampSeconds or 0) * (1 - (chase.RampStart or 1)) / 2
	local denominator = distance + vn * (world.WakeDelay + rampLag) - reach
	local minWalk = if denominator > 0 then distance * vn / denominator else vn
	local needed = minWalk * GameConfig.Nest.RecommendedMargin - GameConfig.Player.BaseWalkSpeed
	return math.max(0, math.ceil(needed))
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
