-- Ingreso pasivo de los frascos y compras con Zzz (mejoras, frascos, mundos, vender).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Formulas = require(Shared.Formulas)
local Format = require(Shared.Format)

local DataService = require(script.Parent.DataService)
local PlotService = require(script.Parent.PlotService)

local EconomyService = {}

local notify: (Player, string, any?) -> () = function() end

local function spend(player: Player, cost: number, apply: (any) -> ()): boolean
	local data = DataService.get(player)
	if not data then
		return false
	end
	if data.Zzz < cost then
		notify(player, "notify.notEnough")
		return false
	end
	DataService.update(player, function(d)
		d.Zzz -= cost
		apply(d)
	end)
	return true
end

function EconomyService.addZzz(player: Player, amount: number)
	DataService.update(player, function(d)
		d.Zzz += amount
	end)
end

function EconomyService.upgradeBed(player: Player)
	local data = DataService.get(player)
	if not data or data.BedLevel >= GameConfig.Bed.MaxLevel then
		return false
	end
	local ok = spend(player, Formulas.bedUpgradeCost(data.BedLevel), function(d)
		d.BedLevel += 1
	end)
	if ok then
		notify(player, "notify.bedUpgraded", { level = data.BedLevel })
	end
	return ok
end

function EconomyService.buyJar(player: Player)
	local data = DataService.get(player)
	if not data or data.JarSlots >= GameConfig.Jars.MaxSlots then
		return false
	end
	local ok = spend(player, Formulas.jarCost(data.JarSlots), function(d)
		d.JarSlots += 1
	end)
	if ok then
		PlotService.refresh(player)
		notify(player, "notify.jarBought")
	end
	return ok
end

function EconomyService.unlockWorld(player: Player, worldId: any)
	if type(worldId) ~= "string" or not GameConfig.Progression.RequireUnlock then
		return false
	end
	local world, index = Formulas.getWorld(worldId)
	if not world or DataService.isUnlocked(player, worldId) then
		return false
	end
	-- Hay que desbloquear en orden
	local Worlds = require(Shared.Config.Worlds)
	if index > 1 and not DataService.isUnlocked(player, Worlds[index - 1].Id) then
		return false
	end
	local ok = spend(player, world.UnlockCost, function(d)
		table.insert(d.Unlocked, worldId)
	end)
	if ok then
		notify(player, "notify.worldUnlocked", { world = "world." .. worldId })
	end
	return ok
end

function EconomyService.sell(player: Player, jarIndex: number)
	local data = DataService.get(player)
	local jar = data and data.Jars[jarIndex]
	if not jar then
		return false
	end
	local value = Formulas.dreamZps(jar.Dream, jar.Rarity, jar.World) * GameConfig.Jars.SellSeconds
	DataService.update(player, function(d)
		table.remove(d.Jars, jarIndex)
		d.Zzz += value
	end)
	PlotService.refresh(player)
	notify(player, "notify.sold", { value = Format.number(value) })
	return true
end

-- Vender desde el inventario: sólo si estás dentro de tu cuarto
local function atHome(player: Player): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return root ~= nil and PlotService.isAtHome(player, root.Position)
end

function EconomyService.sellFromInventory(player: Player, jarIndex: any)
	if type(jarIndex) ~= "number" or not atHome(player) then
		notify(player, "notify.notHome")
		return false
	end
	return EconomyService.sell(player, math.floor(jarIndex))
end

function EconomyService.sellAll(player: Player)
	local data = DataService.get(player)
	if not data or #data.Jars == 0 then
		return false
	end
	if not atHome(player) then
		notify(player, "notify.notHome")
		return false
	end
	local total = 0
	for _, jar in data.Jars do
		total += Formulas.dreamZps(jar.Dream, jar.Rarity, jar.World) * GameConfig.Jars.SellSeconds
	end
	DataService.update(player, function(d)
		d.Jars = {}
		d.Zzz += total
	end)
	PlotService.refresh(player)
	notify(player, "notify.sold", { value = Format.number(total) })
	return true
end

function EconomyService.init(notifyFn)
	notify = notifyFn
	PlotService.onSell(EconomyService.sell)

	task.spawn(function()
		while true do
			task.wait(GameConfig.Income.TickSeconds)
			for _, player in Players:GetPlayers() do
				local income = DataService.income(player)
				if income > 0 then
					DataService.updateLight(player, function(d)
						d.Zzz += income * GameConfig.Income.TickSeconds
					end)
				end
			end
		end
	end)
end

return EconomyService
