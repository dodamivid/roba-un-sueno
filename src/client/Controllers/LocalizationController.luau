-- Idioma del jugador y traducción automática de todo lo que tenga el Attribute "LocKey".
local HttpService = game:GetService("HttpService")
local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Localization = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Localization"))

local player = Players.LocalPlayer

local LocalizationController = {}

local changedEvent = Instance.new("BindableEvent")
LocalizationController.Changed = changedEvent.Event

local lang = Localization.resolveLanguage(player.LocaleId ~= "" and player.LocaleId or LocalizationService.RobloxLocaleId)
local tracked: { [Instance]: boolean } = {}

local function decode(json: any)
	if type(json) ~= "string" or json == "" then
		return nil
	end
	local ok, result = pcall(HttpService.JSONDecode, HttpService, json)
	return if ok then result else nil
end

function LocalizationController.language(): string
	return lang
end

-- Traduce una llave. Si un argumento también es una llave conocida (ej. "dream.GalaxyCat"), se traduce.
function LocalizationController.t(key: string, args: { [string]: any }?): string
	local resolved = nil
	if args then
		resolved = {}
		for name, value in args do
			if type(value) == "string" then
				local translated = Localization.get(lang, value)
				resolved[name] = translated
			else
				resolved[name] = value
			end
		end
	end
	return Localization.get(lang, key, resolved)
end

local function apply(instance: Instance)
	local t = LocalizationController.t
	if instance:IsA("ProximityPrompt") then
		local key = instance:GetAttribute("LocKey")
		if key then
			instance.ActionText = t(key, decode(instance:GetAttribute("LocArgs")))
		end
		local objectKey = instance:GetAttribute("LocKeyObject")
		if objectKey then
			instance.ObjectText = t(objectKey, decode(instance:GetAttribute("LocArgsObject")))
		end
	elseif instance:IsA("TextLabel") or instance:IsA("TextButton") then
		local key = instance:GetAttribute("LocKey")
		if key then
			instance.Text = t(key, decode(instance:GetAttribute("LocArgs")))
		end
	end
end

local function track(instance: Instance)
	if tracked[instance] then
		return
	end
	if not (instance:IsA("ProximityPrompt") or instance:IsA("TextLabel") or instance:IsA("TextButton")) then
		return
	end
	if instance:GetAttribute("LocKey") == nil and instance:GetAttribute("LocKeyObject") == nil then
		return
	end
	tracked[instance] = true
	apply(instance)
	instance.AttributeChanged:Connect(function()
		apply(instance)
	end)
	instance.Destroying:Connect(function()
		tracked[instance] = nil
	end)
end

function LocalizationController.setLanguage(newLang: string)
	if newLang == lang then
		return
	end
	lang = newLang
	for instance in tracked do
		apply(instance)
	end
	changedEvent:Fire(lang)
end

function LocalizationController.toggle()
	local list = Localization.languages()
	local index = table.find(list, lang) or 0
	LocalizationController.setLanguage(list[index % #list + 1])
end

function LocalizationController.init()
	for _, d in workspace:GetDescendants() do
		track(d)
	end
	workspace.DescendantAdded:Connect(track)
end

return LocalizationController
