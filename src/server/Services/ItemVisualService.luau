-- Lo que compras en la tienda se ve en el mundo:
--   * Cama King Size (pase): cama dorada con dosel en tu cuarto
--   * Atrapasueños (cargas > 0): cuelga arriba de tu cama
--   * Leche Tibia (bonus activo): taza humeante en tu buró
--   * Antifaz (pase): lo traes puesto mientras duermes
-- Si existe ReplicatedStorage.Assets.Items.<Nombre> se usa ese modelo (se escala solo);
-- si no, se arma uno con piezas.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DataService = require(script.Parent.DataService)
local PlotService = require(script.Parent.PlotService)
local ModelFit = require(script.Parent.ModelFit)
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared").Config.GameConfig)
local CosmeticService = require(script.Parent.CosmeticService)

local ItemVisualService = {}

local GOLD = Color3.fromRGB(255, 205, 80)

local function piece(parent: Instance, props): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if props.Shape then
		p.Shape = props.Shape
	end
	p.Size = props.Size
	for k, v in props do
		if k ~= "Shape" and k ~= "Size" and k ~= "CFrame" then
			(p :: any)[k] = v
		end
	end
	p.CFrame = props.CFrame
	p.Parent = parent
	return p
end

-- Modelo de Assets.Items.<name>: escalado (lado más largo = `size`), girado según
-- GameConfig.ItemFit[name] y colocado por su caja en `at` (centro o base).
local function override(name: string, size: number, at: CFrame, anchor: string?): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local items = assets and assets:FindFirstChild("Items")
	local source = items and items:FindFirstChild(name)
	if not source then
		return nil
	end
	local clone = source:Clone()
	local model: Model
	if clone:IsA("Model") then
		model = clone
	else
		model = Instance.new("Model")
		clone.Parent = model
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CastShadow = false
		end
	end
	local manual = ModelFit.manualFor(name)
	if manual then
		ModelFit.manual(model, at, manual, size, anchor)
	else
		ModelFit.fit(model, at, size, GameConfig.ItemFit[name], anchor)
	end
	return model
end

local function holder(plotModel: Instance, name: string): Model
	local old = plotModel:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = plotModel
	return m
end

local function clearItem(plotModel: Instance, name: string)
	local old = plotModel:FindFirstChild(name)
	if old then
		old:Destroy()
	end
end

-- ===== Cama King Size =====
local BED_PARTS = { "BedFrame", "Bed", "Headboard", "HeadboardTop" }

-- Oculta (o muestra) la cama normal cuando la King Size la reemplaza
local function setNormalBedVisible(plot, visible: boolean)
	for _, d in plot.Model:GetDescendants() do
		if d:IsA("BasePart") and table.find(BED_PARTS, d.Name) then
			if d:GetAttribute("OrigTransparency") == nil then
				d:SetAttribute("OrigTransparency", d.Transparency)
			end
			d.Transparency = if visible then d:GetAttribute("OrigTransparency") else 1
		end
	end
	if visible then
		plot.Bed:SetAttribute("SurfaceY", nil)
	end
end

local function buildKingBed(plot)
	local bedModel = plot.Bed.Parent
	local frame = bedModel:FindFirstChild("BedFrame") :: BasePart?
	local base = (frame and frame.CFrame or plot.Bed.CFrame)
	local floorY = plot.Center.Y
	local m = holder(plot.Model, "ItemKingBed")
	local at = CFrame.new(base.Position.X, floorY, base.Position.Z) * (base - base.Position)
	local custom = override("KingSizeBed", 17, at, "bottom")
	if custom then
		custom.Parent = m
		for _, d in custom:GetDescendants() do
			if d:IsA("BasePart") then
				d.CanQuery = true
				d.CanCollide = true -- sólida: ya no la atraviesas
				if d:IsA("MeshPart") then
					pcall(function()
						d.CollisionFidelity = Enum.CollisionFidelity.PreciseConvexDecomposition
					end)
				end
			end
		end
		setNormalBedVisible(plot, false)
		-- altura del colchón del modelo: rayo hacia abajo desde poco arriba de la cama
		-- (empieza bajo para no pegar con un posible techo del dosel)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { custom }
		local from = Vector3.new(plot.Bed.Position.X, floorY + 7, plot.Bed.Position.Z)
		local hit = workspace:Raycast(from, Vector3.new(0, -10, 0), params)
		plot.Bed:SetAttribute("SurfaceY", if hit then hit.Position.Y else floorY + 3)
		return
	end
	-- dosel dorado: 4 postes, techo de tela y corona
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			piece(m, { Name = "Post", Shape = Enum.PartType.Cylinder, Size = Vector3.new(9, 0.5, 0.5), CFrame = base * CFrame.new(sx * 4.2, 4.5, sz * 5.6) * CFrame.Angles(0, 0, math.rad(90)), Color = GOLD, Material = Enum.Material.Metal })
			piece(m, { Name = "Knob", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.9, CFrame = base * CFrame.new(sx * 4.2, 9.1, sz * 5.6), Color = GOLD, Material = Enum.Material.Neon })
		end
	end
	piece(m, { Name = "Canopy", Size = Vector3.new(8.8, 0.3, 11.6), CFrame = base * CFrame.new(0, 9, 0), Color = Color3.fromRGB(150, 60, 160), Material = Enum.Material.Fabric })
	for _, side in { -1, 1 } do
		local curtain = piece(m, { Name = "Curtain", Size = Vector3.new(0.15, 7, 11.4), CFrame = base * CFrame.new(side * 4.35, 5.4, 0), Color = Color3.fromRGB(190, 90, 200), Material = Enum.Material.Fabric })
		curtain.Transparency = 0.45
	end
	local crown = piece(m, { Name = "Crown", Size = Vector3.new(2.2, 1.2, 0.4), CFrame = base * CFrame.new(0, 10, -5.6), Color = GOLD, Material = Enum.Material.Neon })
	local sparkles = Instance.new("Sparkles")
	sparkles.SparkleColor = GOLD
	sparkles.Parent = crown
end

-- ===== Atrapasueños =====
local function buildDreamCatcher(plot)
	local headboard = plot.Model:FindFirstChild("Headboard", true) :: BasePart?
	local at = if headboard then headboard.CFrame * CFrame.new(0, 6.5, 0.3) else plot.Bed.CFrame * CFrame.new(0, 8, -5)
	if plot.Model:FindFirstChild("ItemKingBed") then
		at += Vector3.new(0, 2, 0) -- la King Size es más alta
	end
	local m = holder(plot.Model, "ItemDreamCatcher")
	local custom = override("DreamCatcher", 3.8, at)
	if custom then
		custom.Parent = m
		return
	end
	local ring = piece(m, { Name = "Ring", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 2.8, 2.8), CFrame = at * CFrame.Angles(0, math.rad(90), 0), Color = Color3.fromRGB(200, 140, 255), Material = Enum.Material.Neon })
	ring.Transparency = 0.1
	piece(m, { Name = "Web", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, 2.4, 2.4), CFrame = at * CFrame.Angles(0, math.rad(90), 0), Color = Color3.fromRGB(40, 25, 70), Material = Enum.Material.SmoothPlastic })
	piece(m, { Name = "Gem", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.5, CFrame = at * CFrame.new(0, 0, 0.1), Color = Color3.fromRGB(120, 230, 255), Material = Enum.Material.Neon })
	for i, x in { -0.8, 0, 0.8 } do
		piece(m, { Name = "String", Size = Vector3.new(0.06, 1.4, 0.06), CFrame = at * CFrame.new(x, -2, 0), Color = Color3.fromRGB(230, 220, 255), Material = Enum.Material.SmoothPlastic })
		piece(m, { Name = "Feather", Size = Vector3.new(0.4, 0.9, 0.1), CFrame = at * CFrame.new(x, -3 - (i % 2) * 0.3, 0), Color = Color3.fromRGB(255, 180, 230), Material = Enum.Material.Neon })
	end
end

-- ===== Leche Tibia =====
local function buildMilk(plot)
	local stand: BasePart? = nil
	for _, d in plot.Model:GetDescendants() do
		if d.Name == "Nightstand" and d:IsA("BasePart") and d.Position.X > plot.Center.X then
			stand = d
		end
	end
	local top = if stand then CFrame.new(stand.Position + Vector3.new(-0.6, stand.Size.Y / 2, 0.5)) else plot.Bed.CFrame * CFrame.new(5, 1, -3)
	local m = holder(plot.Model, "ItemWarmMilk")
	local custom = override("WarmMilk", 1.4, top, "bottom")
	if custom then
		custom.Parent = m
	else
		piece(m, { Name = "Mug", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 0.8, 0.8), CFrame = top * CFrame.new(0, 0.5, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(120, 170, 255), Material = Enum.Material.SmoothPlastic })
		piece(m, { Name = "Milk", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.05, 0.7, 0.7), CFrame = top * CFrame.new(0, 0.97, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(255, 250, 240), Material = Enum.Material.SmoothPlastic })
		piece(m, { Name = "Handle", Size = Vector3.new(0.15, 0.6, 0.15), CFrame = top * CFrame.new(0.5, 0.5, 0), Color = Color3.fromRGB(120, 170, 255), Material = Enum.Material.SmoothPlastic })
	end
	local steamAt = piece(m, { Name = "SteamPoint", Size = Vector3.one * 0.2, CFrame = top * CFrame.new(0, 1.2, 0), Transparency = 1 })
	local steam = Instance.new("ParticleEmitter")
	steam.Texture = "rbxasset://textures/particles/smoke_main.dds"
	steam.Color = ColorSequence.new(Color3.new(1, 1, 1))
	steam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1) })
	steam.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0.9) })
	steam.Lifetime = NumberRange.new(1, 1.6)
	steam.Rate = 6
	steam.Speed = NumberRange.new(1, 1.5)
	steam.SpreadAngle = Vector2.new(10, 10)
	steam.Parent = steamAt
end

-- ===== Antifaz en la cabeza (sólo dormido) =====
local function setMask(player: Player, on: boolean)
	local character = player.Character
	local head = character and character:FindFirstChild("Head") :: BasePart?
	if not head then
		return
	end
	local old = character:FindFirstChild("ItemSleepMask")
	if old and on then
		return -- ya lo trae puesto
	end
	if old then
		old:Destroy()
	end
	if not on then
		return
	end
	-- a la altura de los ojos (un poco arriba del centro de la cabeza) y al frente
	local at = head.CFrame * CFrame.new(0, 0.32, -0.62)
	local m = override("SleepMask", 1.35, at)
	if not m then
		m = Instance.new("Model")
		piece(m, { Name = "Mask", Size = Vector3.new(1.3, 0.45, 0.15), CFrame = at, Color = Color3.fromRGB(255, 150, 200), Material = Enum.Material.Fabric })
		piece(m, { Name = "Band", Size = Vector3.new(1.25, 0.15, 1.15), CFrame = head.CFrame * CFrame.new(0, 0.15, 0), Color = Color3.fromRGB(255, 190, 220), Material = Enum.Material.Fabric })
		for _, x in { -0.3, 0.3 } do
			piece(m, { Name = "Eye", Size = Vector3.new(0.3, 0.05, 0.05), CFrame = at * CFrame.new(x, -0.02, -0.08), Color = Color3.fromRGB(40, 20, 40), Material = Enum.Material.SmoothPlastic })
		end
	end
	m.Name = "ItemSleepMask"
	-- pegado a la cabeza (se mueve con ella)
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = false
			p.Massless = true
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = head
			weld.Part1 = p
			weld.Parent = p
		end
	end
	m.Parent = character
end

-- ===== Actualizar todo =====
function ItemVisualService.refresh(player: Player)
	local plot = PlotService.getPlot(player)
	local data = DataService.get(player)
	if not (plot and data) then
		return
	end
	if DataService.hasPass(player, "KingSizeBed") then
		if not plot.Model:FindFirstChild("ItemKingBed") then
			buildKingBed(plot)
			CosmeticService.refreshPillow(player) -- la almohada se acomoda sobre la cama nueva
			clearItem(plot.Model, "ItemDreamCatcher") -- se vuelve a colgar más arriba
		end
	elseif plot.Model:FindFirstChild("ItemKingBed") then
		clearItem(plot.Model, "ItemKingBed")
		setNormalBedVisible(plot, true)
		CosmeticService.refreshPillow(player)
	end
	if (data.Shields or 0) > 0 then
		if not plot.Model:FindFirstChild("ItemDreamCatcher") then
			buildDreamCatcher(plot)
		end
	else
		clearItem(plot.Model, "ItemDreamCatcher")
	end
	if DataService.speedBonus(player) > 0 then
		if not plot.Model:FindFirstChild("ItemWarmMilk") then
			buildMilk(plot)
		end
	else
		clearItem(plot.Model, "ItemWarmMilk")
	end
	setMask(player, player:GetAttribute("Sleeping") == true and DataService.hasPass(player, "SleepMask"))
end

-- Rehace todo (lo usa la herramienta 🧩 al cambiar un ajuste)
function ItemVisualService.rebuild(player: Player)
	local plot = PlotService.getPlot(player)
	if plot then
		for _, name in { "ItemKingBed", "ItemDreamCatcher", "ItemWarmMilk" } do
			clearItem(plot.Model, name)
		end
		setNormalBedVisible(plot, true)
	end
	local mask = player.Character and player.Character:FindFirstChild("ItemSleepMask")
	if mask then
		mask:Destroy()
	end
	ItemVisualService.refresh(player)
	CosmeticService.refreshPillow(player)
end

local function clearPlot(plotModel: Instance?)
	if not plotModel then
		return
	end
	for _, name in { "ItemKingBed", "ItemDreamCatcher", "ItemWarmMilk" } do
		clearItem(plotModel, name)
	end
end

local function resetPlot(plot)
	if plot then
		clearPlot(plot.Model)
		setNormalBedVisible(plot, true)
	end
end

function ItemVisualService.init()
	local watched = { Passes = true, Shields = true, BoostEnds = true, Sleeping = true }
	local function hook(player: Player)
		player.AttributeChanged:Connect(function(name)
			if watched[name] then
				ItemVisualService.refresh(player)
			end
		end)
	end
	Players.PlayerAdded:Connect(hook)
	for _, player in Players:GetPlayers() do
		hook(player)
	end
	DataService.Loaded:Connect(function(player)
		task.delay(1.2, function()
			if player.Parent then
				ItemVisualService.refresh(player)
			end
		end)
	end)
	-- la leche se acaba sola: revisar cada pocos segundos
	task.spawn(function()
		while true do
			task.wait(3)
			for _, player in Players:GetPlayers() do
				ItemVisualService.refresh(player)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		resetPlot(PlotService.getPlot(player))
	end)
end

return ItemVisualService
