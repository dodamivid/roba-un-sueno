-- Herramientas de prueba: fijar velocidad y darse Zzz. Sólo para devs (ver GameConfig.Debug).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)

local DataService = require(script.Parent.DataService)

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

function DebugService.init()
	DataService.Loaded:Connect(function(player)
		player:SetAttribute("IsDev", DebugService.isDev(player))
	end)
end

return DebugService
