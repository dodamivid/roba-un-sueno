-- Punto de entrada del servidor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)

local Services = script.Parent:WaitForChild("Services")
local MapBuilder = require(Services.MapBuilder)
local DataService = require(Services.DataService)
local PlotService = require(Services.PlotService)
local NestService = require(Services.NestService)
local BedService = require(Services.BedService)
local StealService = require(Services.StealService)
local EconomyService = require(Services.EconomyService)
local MonetizationService = require(Services.MonetizationService)
local DebugService = require(Services.DebugService)
local ObstacleService = require(Services.ObstacleService)
local RebirthService = require(Services.RebirthService)
local BonusService = require(Services.BonusService)
local CosmeticService = require(Services.CosmeticService)
local ItemVisualService = require(Services.ItemVisualService)
local DevFitService = require(Services.DevFitService)

local requestRemote = Remotes.get("Request") :: RemoteFunction
local notifyRemote = Remotes.get("Notify") :: RemoteEvent

local effectRemote = Remotes.get("Effect") :: RemoteEvent

local function notify(player: Player, key: string, args: any?)
	notifyRemote:FireClient(player, key, args)
end

local function effect(player: Player, name: string, data: any?)
	effectRemote:FireClient(player, name, data)
end

local map = MapBuilder.build()
workspace:SetAttribute("SafeLineZ", map.SafeLineZ) -- el cliente lo usa para la música

PlotService.init(map, notify)
NestService.init(map) -- antes de StealService: define dónde duerme cada pesadilla
BedService.init(map)
StealService.init(map, notify, effect)
EconomyService.init(notify)
MonetizationService.init(notify)
DebugService.init(notify)
ObstacleService.init()
RebirthService.init(map, notify)
BonusService.init(notify)
CosmeticService.init(notify)
ItemVisualService.init()
DevFitService.init(notify)
DataService.init() -- al final, para que los demás ya escuchen DataService.Loaded

-- Acciones que el cliente puede pedir
local handlers = {
	UpgradeBed = EconomyService.upgradeBed,
	BuyJar = EconomyService.buyJar,
	UnlockWorld = EconomyService.unlockWorld,
	Purchase = MonetizationService.prompt,
	Wake = BedService.wake,
	SellDream = EconomyService.sellFromInventory,
	SellAll = EconomyService.sellAll,
	Rebirth = RebirthService.rebirth,
	BuyCosmetic = CosmeticService.buy,
	EquipCosmetic = CosmeticService.equip,
	DebugSetSpeed = DebugService.setSpeed,
	DebugAddZzz = DebugService.addZzz,
	DebugRotateNightmare = DebugService.rotateNightmare,
	DebugSetNightmareYaw = DebugService.setNightmareYaw,
	DebugSetFit = DevFitService.setFit,
	DebugGrantAll = DevFitService.grantAll,
}

local lastRequest: { [Player]: number } = {}
local MIN_INTERVAL = 0.15

requestRemote.OnServerInvoke = function(player: Player, action: any, arg: any)
	local now = os.clock()
	if lastRequest[player] and now - lastRequest[player] < MIN_INTERVAL then
		return false
	end
	lastRequest[player] = now
	local handler = type(action) == "string" and handlers[action]
	if not handler or not DataService.get(player) then
		return false
	end
	local ok, result = pcall(handler, player, arg)
	if not ok then
		warn("[Request]", action, result)
		return false
	end
	return result == true
end

game:GetService("Players").PlayerRemoving:Connect(function(player)
	lastRequest[player] = nil
end)
