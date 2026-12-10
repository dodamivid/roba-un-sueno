-- Herramientas de prueba: fijar velocidad y darse Zzz. Sólo para devs (ver GameConfig.Debug).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)

local DataService = require(script.Parent.DataService)
local NestService = require(script.Parent.NestService)
local AssetFactory = require(Shared.AssetFactory)
local Worlds = require(Shared.Config.Worlds)

local notify: (Player, string, any?) -> () = function() end

local DebugService = {}

function DebugService.isDev(player: Player): boolean
	local cfg = GameConfig.Debug
	if not cfg.Enabled then
		return false
	end
	if RunService:IsStudio() then
		return true
	end
	if game.CreatorType == Enum.CreatorType.User and game.CreatorId == player.UserId then
		return true
	end
	return table.find(cfg.AllowedUserIds, player.UserId) ~= nil
end

function DebugService.setSpeed(player: Player, value: any)
	if not DebugService.isDev(player) or type(value) ~= "number" or value ~= value then
		return false
	end
	DataService.update(player, function(d)
		d.Speed = math.clamp(value, 0, 1000)
	end)
	return true
end

function DebugService.addZzz(player: Player)
	if not DebugService.isDev(player) then
		return false
	end
	DataService.update(player, function(d)
		d.Zzz += GameConfig.Debug.ZzzButtonAmount
	end)
	return true
end

-- Gira 90° la pesadilla de una etapa (en vivo) y avisa el valor para dejarlo fijo en la config
function DebugService.rotateNightmare(player: Player, index: any)
	if not DebugService.isDev(player) or type(index) ~= "number" then
		return false
	end
	local world = Worlds[index]
	if not world then
		return false
	end
	local id = world.NightmareId
	local yaw = (AssetFactory.currentYaw(id) + 90) % 360
	if yaw > 180 then
		yaw -= 360
	end
	AssetFactory.YawOverrides[id] = yaw
	workspace:SetAttribute("DevYaw_" .. id, yaw) -- el panel 🛠 lo muestra en el botón
	NestService.rebuildIdle(index)
	notify(player, "notify.devYaw", { id = id, yaw = yaw })
	return true
end

-- Fija un ángulo exacto (grados) a la pesadilla de una etapa: payload = { index = n, yaw = grados }
function DebugService.setNightmareYaw(player: Player, payload: any)
	if not DebugService.isDev(player) or type(payload) ~= "table" then
		return false
	end
	local index, yaw = tonumber(payload.index), tonumber(payload.yaw)
	local world = index and Worlds[index]
	if not (world and yaw) or yaw ~= yaw then
		return false
	end
	yaw = ((yaw + 180) % 360) - 180
	local id = world.NightmareId
	AssetFactory.YawOverrides[id] = yaw
	workspace:SetAttribute("DevYaw_" .. id, yaw)
	NestService.rebuildIdle(index)
	notify(player, "notify.devYaw", { id = id, yaw = yaw })
	return true
end

function DebugService.init(notifyFn)
	notify = notifyFn or notify
	DataService.Loaded:Connect(function(player)
		player:SetAttribute("IsDev", DebugService.isDev(player))
	end)
end

return DebugService
