-- Herramientas del modo prueba (sólo IsDev):
--   * DebugSetFit: acomodar en vivo los modelos de la tienda (giro X/Y/Z, altura, tamaño).
--     Se guarda en workspace "DevFit_<nombre>" para esta sesión; en la Salida (Output) se imprime
--     la línea lista para pegar en GameConfig.ItemFit.Manual.
--   * DebugGrantAll: te da todos los pases y productos de la tienda para probarlos.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Products = require(ReplicatedStorage:WaitForChild("Shared").Config.Products)

local CosmeticService = require(script.Parent.CosmeticService)
local ItemVisualService = require(script.Parent.ItemVisualService)
local MonetizationService = require(script.Parent.MonetizationService)

local DevFitService = {}

DevFitService.Names = { "Feather", "Cloud", "Star", "KingSizeBed", "DreamCatcher", "WarmMilk", "SleepMask" }

local notify: (Player, string, any?) -> () = function() end

local function isDev(player: Player): boolean
	return player:GetAttribute("IsDev") == true
end

local function round(n: any, step: number): number
	n = tonumber(n) or 0
	return math.floor(n / step + 0.5) * step
end

function DevFitService.setFit(player: Player, arg): boolean
	if not isDev(player) or type(arg) ~= "table" or not table.find(DevFitService.Names, arg.Name) then
		return false
	end
	local key = "DevFit_" .. arg.Name
	if arg.Reset then
		workspace:SetAttribute(key, nil)
	else
		local rot = type(arg.Rot) == "table" and arg.Rot or {}
		local cfg = {
			Rot = { round(rot[1], 1) % 360, round(rot[2], 1) % 360, round(rot[3], 1) % 360 },
			Up = math.clamp(round(arg.Up, 0.05), -10, 10),
			Size = math.clamp(round(arg.Size, 0.05), 0.2, 40),
		}
		workspace:SetAttribute(key, HttpService:JSONEncode(cfg))
		print(string.format(
			"[🧩 Ajuste] %s = { Rot = { %d, %d, %d }, Up = %.2f, Size = %.2f },",
			arg.Name, cfg.Rot[1], cfg.Rot[2], cfg.Rot[3], cfg.Up, cfg.Size
		))
	end
	for _, p in Players:GetPlayers() do
		ItemVisualService.rebuild(p)
	end
	return true
end

function DevFitService.grantAll(player: Player): boolean
	if not isDev(player) then
		return false
	end
	for key in Products.GamePasses do
		MonetizationService.prompt(player, key)
	end
	MonetizationService.prompt(player, "WarmMilk")
	MonetizationService.prompt(player, "DreamCatcher")
	CosmeticService.applyVisuals(player)
	ItemVisualService.rebuild(player)
	notify(player, "notify.devTest")
	return true
end

function DevFitService.init(notifyFn)
	notify = notifyFn
end

return DevFitService
