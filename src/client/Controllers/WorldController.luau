-- Efectos locales del mundo: abrir puertas desbloqueadas, ocultar prompts ajenos, sueños arcoíris.
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer

local WorldController = {}

local function unlockedSet()
	local set = {}
	local raw = player:GetAttribute("Unlocked")
	if type(raw) == "string" and raw ~= "" then
		local ok, list = pcall(HttpService.JSONDecode, HttpService, raw)
		if ok then
			for _, id in list do
				set[id] = true
			end
		end
	end
	return set
end

local function updateGate(gate: BasePart, set)
	local open = set[gate:GetAttribute("WorldId")] == true
	gate.CanCollide = not open
	gate.Transparency = if open then 0.9 else 0.2
	for _, d in gate:GetDescendants() do
		if d:IsA("TextLabel") and d:GetAttribute("HideWhenUnlocked") then
			d.Visible = not open
		end
	end
end

local function updateAllGates()
	local set = unlockedSet()
	for _, gate in CollectionService:GetTagged("WorldGate") do
		updateGate(gate, set)
	end
end

-- Prompts de cama/frascos: sólo el dueño los ve
local function ownerOf(prompt: ProximityPrompt): number?
	if prompt:GetAttribute("OwnerFromParent") and prompt.Parent then
		return prompt.Parent:GetAttribute("OwnerUserId")
	end
	return prompt:GetAttribute("OwnerUserId")
end

local function updatePrompt(prompt: ProximityPrompt)
	local owner = ownerOf(prompt)
	local enabled = owner == player.UserId
	-- Ya dormido no tiene caso mostrar "Dormir"
	if prompt.Name == "SleepPrompt" and player:GetAttribute("Sleeping") then
		enabled = false
	end
	prompt.Enabled = enabled
end

local function trackPrompt(instance: Instance)
	if not instance:IsA("ProximityPrompt") then
		return
	end
	if instance:GetAttribute("OwnerUserId") == nil and not instance:GetAttribute("OwnerFromParent") then
		return
	end
	updatePrompt(instance)
	instance.AttributeChanged:Connect(function()
		updatePrompt(instance)
	end)
	if instance.Name == "SleepPrompt" then
		player:GetAttributeChangedSignal("Sleeping"):Connect(function()
			updatePrompt(instance)
		end)
	end
	if instance:GetAttribute("OwnerFromParent") and instance.Parent then
		instance.Parent:GetAttributeChangedSignal("OwnerUserId"):Connect(function()
			updatePrompt(instance)
		end)
	end
end

-- Sueños Lúcidos cambian de color
local rainbow: { [Model]: boolean } = {}
local function trackRainbow(instance: Instance)
	if instance:IsA("Model") and instance:GetAttribute("Rainbow") then
		rainbow[instance] = true
		instance.Destroying:Connect(function()
			rainbow[instance] = nil
		end)
	end
end

function WorldController.init()
	player:GetAttributeChangedSignal("Unlocked"):Connect(updateAllGates)
	CollectionService:GetInstanceAddedSignal("WorldGate"):Connect(function()
		updateAllGates()
	end)
	updateAllGates()

	for _, d in workspace:GetDescendants() do
		trackPrompt(d)
		trackRainbow(d)
	end
	workspace.DescendantAdded:Connect(function(d)
		trackPrompt(d)
		trackRainbow(d)
	end)

	RunService.RenderStepped:Connect(function()
		local hue = (os.clock() * 0.25) % 1
		for model in rainbow do
			local primary = model.PrimaryPart
			if primary and primary.Parent then
				primary.Color = Color3.fromHSV(hue, 0.7, 1)
			else
				rainbow[model] = nil
			end
		end
	end)
end

return WorldController
