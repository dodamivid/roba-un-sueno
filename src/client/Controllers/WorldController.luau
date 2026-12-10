-- Efectos locales del mundo: abrir puertas desbloqueadas, ocultar prompts ajenos, sueños arcoíris.
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("GameConfig"))
local Nest = GameConfig.Nest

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

-- ===== Nido de Etapa =====

-- Flotar (Bob) y girar (Spin): guardamos la pose original y la animamos localmente
local animated: { [Instance]: { Base: CFrame, Phase: number, Spin: boolean } } = {}

local function getPivot(instance: Instance): CFrame?
	if instance:IsA("Model") then
		return instance:GetPivot()
	elseif instance:IsA("BasePart") then
		return instance.CFrame
	end
	return nil
end

local function setPivot(instance: Instance, cf: CFrame)
	if instance:IsA("Model") then
		instance:PivotTo(cf)
	elseif instance:IsA("BasePart") then
		instance.CFrame = cf
	end
end

local function trackAnimated(instance: Instance, spin: boolean)
	local base = getPivot(instance)
	if not base or animated[instance] then
		return
	end
	animated[instance] = { Base = base, Phase = math.random() * math.pi * 2, Spin = spin }
end

local function untrack(instance: Instance)
	animated[instance] = nil
end

-- Velocidad recomendada en verde (te alcanza) o rojo (aún no)
local function updateSpeedChecks()
	local speed = player:GetAttribute("Speed") or 0
	for _, label in CollectionService:GetTagged("SpeedCheck") do
		if label:IsA("TextLabel") then
			local recommended = label:GetAttribute("RecommendedSpeed") or 0
			label.TextColor3 = if speed >= recommended then Nest.SafeColor else Nest.DangerColor
		end
	end
end

-- Mientras llevas un sueño de una etapa, la pesadilla dormida de esa etapa se oculta (ya te persigue)
local function updateIdleVisibility()
	local carryingWorld = nil
	local raw = player:GetAttribute("Carrying")
	if type(raw) == "string" and raw ~= "" then
		local ok, info = pcall(HttpService.JSONDecode, HttpService, raw)
		if ok then
			carryingWorld = info.World
		end
	end
	for _, model in CollectionService:GetTagged("Bob") do
		local worldId = model:GetAttribute("IdleWorldId")
		if worldId then
			local hidden = worldId == carryingWorld or worldId == player:GetAttribute("ChasedWorld")
			for _, d in model:GetDescendants() do
				if d:IsA("BasePart") then
					d.LocalTransparencyModifier = if hidden then 1 else 0
				elseif d:IsA("BillboardGui") then
					d.Enabled = not hidden
				end
			end
		end
	end
end

-- Parpadeo de luces (tubos fluorescentes, velas): apaga y prende rapidito de vez en cuando
local function blink(part: BasePart)
	if part:GetAttribute("Blinking") then
		return
	end
	part:SetAttribute("Blinking", true)
	local light = part:FindFirstChildWhichIsA("Light")
	local material = part.Material
	for _ = 1, math.random(1, 3) do
		part.Material = Enum.Material.SmoothPlastic
		if light then
			light.Enabled = false
		end
		task.wait(0.05 + math.random() * 0.08)
		part.Material = material
		if light then
			light.Enabled = true
		end
		task.wait(0.05 + math.random() * 0.1)
	end
	part:SetAttribute("Blinking", nil)
end

local function initFlicker()
	task.spawn(function()
		while true do
			task.wait(0.25)
			for _, part in CollectionService:GetTagged("Flicker") do
				if part:IsA("BasePart") and math.random() < 0.015 then
					task.spawn(blink, part)
				end
			end
		end
	end)
end

local function initNest()
	initFlicker()
	for _, tag in { "Bob", "Spin" } do
		local spin = tag == "Spin"
		for _, instance in CollectionService:GetTagged(tag) do
			trackAnimated(instance, spin)
		end
		CollectionService:GetInstanceAddedSignal(tag):Connect(function(instance)
			trackAnimated(instance, spin)
			if instance:GetAttribute("IdleWorldId") then
				updateIdleVisibility()
			end
		end)
		CollectionService:GetInstanceRemovedSignal(tag):Connect(untrack)
	end

	CollectionService:GetInstanceAddedSignal("SpeedCheck"):Connect(updateSpeedChecks)
	player:GetAttributeChangedSignal("Speed"):Connect(updateSpeedChecks)
	updateSpeedChecks()

	player:GetAttributeChangedSignal("Carrying"):Connect(updateIdleVisibility)
	player:GetAttributeChangedSignal("ChasedWorld"):Connect(updateIdleVisibility)
	updateIdleVisibility()

	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		for instance, info in animated do
			if not instance.Parent then
				animated[instance] = nil
				continue
			end
			local offset = math.sin(t * Nest.BobSpeed + info.Phase) * Nest.BobHeight
			local cf = info.Base * CFrame.new(0, offset, 0)
			if info.Spin then
				cf = CFrame.new(cf.Position) * CFrame.Angles(0, t * Nest.SpinSpeed, 0)
			end
			setPivot(instance, cf)
		end
	end)
end

function WorldController.init()
	initNest()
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
