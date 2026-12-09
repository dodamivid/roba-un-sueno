-- Genera todo el mapa por código a partir de la configuración.
-- Cuartos (plots) en fila sobre X, pasillo, y mundos uno tras otro hacia +Z.
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Worlds = require(Shared.Config.Worlds)
local Products = require(Shared.Config.Products)
local Format = require(Shared.Format)
local Formulas = require(Shared.Formulas)

local BiomeBuilder = require(script.Parent.BiomeBuilder)

local MapBuilder = {}

local Layout = GameConfig.Layout
local Colors = GameConfig.Colors

local function part(parent: Instance, props): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	-- Shape y Size primero, CFrame al final para que nada se recorra
	if props.Shape then
		p.Shape = props.Shape
	end
	if props.Size then
		p.Size = props.Size
	end
	for key, value in props do
		if key ~= "Shape" and key ~= "Size" and key ~= "CFrame" then
			(p :: any)[key] = value
		end
	end
	if props.CFrame then
		p.CFrame = props.CFrame
	end
	p.Parent = parent
	return p
end

local function sign(adornee: BasePart, offsetY: number, key: string, args, color: Color3, size: UDim2?)
	local gui = Instance.new("BillboardGui")
	-- Tamaño en studs (escala) para que se haga chico con la distancia y no se enciman
	gui.Size = size or UDim2.fromScale(22, 3.5)
	gui.StudsOffset = Vector3.new(0, offsetY, 0)
	gui.MaxDistance = GameConfig.Labels.Sign
	gui.LightInfluence = 0
	local text = Instance.new("TextLabel")
	text.Name = "Text"
	text.BackgroundTransparency = 1
	text.Size = UDim2.fromScale(1, 1)
	text.Font = Enum.Font.FredokaOne
	text.TextScaled = true
	text.TextColor3 = color
	text.TextStrokeTransparency = 0.2
	text.Text = key
	text:SetAttribute("LocKey", key)
	if args then
		text:SetAttribute("LocArgs", HttpService:JSONEncode(args))
	end
	text.Parent = gui
	gui.Adornee = adornee
	gui.Parent = adornee
	return text
end

local function maxJarSlots(): number
	local extra = 0
	for _, pass in Products.GamePasses do
		if pass.Kind == "ExtraJarSlots" then
			extra = math.max(extra, pass.Value)
		end
	end
	return GameConfig.Jars.MaxSlots + extra
end

local function applyLighting()
	local L = GameConfig.Lighting
	Lighting.ClockTime = L.ClockTime
	Lighting.Brightness = L.Brightness
	Lighting.Ambient = L.Ambient
	Lighting.OutdoorAmbient = L.OutdoorAmbient
	Lighting.FogColor = L.FogColor
	Lighting.FogEnd = L.FogEnd
end

local function buildPlot(parent: Instance, index: number, center: Vector3)
	local size = Layout.PlotSize
	local model = Instance.new("Model")
	model.Name = "Plot" .. index
	model.Parent = parent

	local floor = part(model, {
		Name = "Floor",
		Size = size,
		CFrame = CFrame.new(center - Vector3.new(0, size.Y / 2, 0)),
		Color = Colors.Plot,
	})
	model.PrimaryPart = floor

	-- Cama al fondo del cuarto (lado -Z)
	local bedCenter = center + Vector3.new(0, 0, -size.Z / 2 + 7)
	local frame = part(model, {
		Name = "BedFrame",
		Size = Vector3.new(8, 1.5, 11),
		CFrame = CFrame.new(bedCenter + Vector3.new(0, 0.75, 0)),
		Color = Color3.fromRGB(90, 60, 50),
		Material = Enum.Material.Wood,
	})
	local mattress = part(model, {
		Name = "Bed",
		Size = Vector3.new(7.5, 1, 10.5),
		CFrame = frame.CFrame * CFrame.new(0, 1.25, 0),
		Color = Colors.Bed,
		Material = Enum.Material.Fabric,
	})
	part(model, {
		Name = "Pillow",
		Size = Vector3.new(5, 0.8, 2.2),
		CFrame = mattress.CFrame * CFrame.new(0, 0.9, -3.8),
		Color = Colors.Pillow,
		Material = Enum.Material.Fabric,
	})

	-- Posiciones de frascos: dos filas en los costados del cuarto
	local slots = maxJarSlots()
	local perSide = math.ceil(slots / 2)
	local usableZ = size.Z - 8
	local jarSpots = {}
	local jarParts = {}
	for i = 1, slots do
		local side = if i % 2 == 1 then -1 else 1
		local row = math.ceil(i / 2)
		local z = -usableZ / 2 + (row - 0.5) * (usableZ / perSide)
		local pos = center + Vector3.new(side * (size.X / 2 - 4), 0, z)
		local base = part(model, {
			Name = "JarBase" .. i,
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(1, 4.5, 4.5),
			CFrame = CFrame.new(pos + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = Color3.fromRGB(70, 60, 110),
		})
		local glass = part(model, {
			Name = "Jar" .. i,
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(6, 4.2, 4.2),
			CFrame = CFrame.new(pos + Vector3.new(0, 4, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = Colors.Jar,
			Material = Enum.Material.Glass,
			Transparency = 0.6,
			CanCollide = false,
		})
		jarParts[i] = { Base = base, Glass = glass }
		jarSpots[i] = CFrame.new(pos + Vector3.new(0, 4, 0))
	end

	local signPart = part(model, {
		Name = "SignAnchor",
		Size = Vector3.one,
		Transparency = 1,
		CanCollide = false,
		CFrame = CFrame.new(center + Vector3.new(0, 12, size.Z / 2)),
	})
	local signText = sign(signPart, 0, "plot.free", nil, Color3.fromRGB(220, 210, 255))

	return {
		Index = index,
		Model = model,
		Floor = floor,
		Bed = mattress,
		Center = center,
		JarSpots = jarSpots,
		JarParts = jarParts,
		Sign = signText,
	}
end

local function buildWorld(parent: Instance, index: number, world, zStart: number)
	local origin = Layout.Origin
	local width = Layout.PathWidth
	local folder = Instance.new("Folder")
	folder.Name = "World_" .. world.Id
	folder.Parent = parent

	local zCenter = zStart + world.Length / 2
	local floor = part(folder, {
		Name = "Floor",
		Size = Vector3.new(width, 1, world.Length),
		CFrame = CFrame.new(origin + Vector3.new(0, -0.5, zCenter)),
		Color = world.Theme.Floor,
	})

	-- Paredes laterales
	for _, side in { -1, 1 } do
		part(folder, {
			Name = "Wall",
			Size = Vector3.new(2, Layout.WallHeight, world.Length),
			CFrame = CFrame.new(origin + Vector3.new(side * (width / 2 + 1), Layout.WallHeight / 2, zCenter)),
			Color = Colors.Wall,
			Transparency = 0.3,
		})
	end

	local requireUnlock = GameConfig.Progression.RequireUnlock
	local gate
	if requireUnlock then
		-- Puerta (bloquea si el mundo no está desbloqueado; el cliente la abre)
		gate = part(folder, {
			Name = "Gate",
			Size = Vector3.new(width, Layout.WallHeight, Layout.GateThickness),
			CFrame = CFrame.new(origin + Vector3.new(0, Layout.WallHeight / 2, zStart)),
			Color = Colors.Gate,
			Material = Enum.Material.ForceField,
			Transparency = 0.2,
		})
		gate:SetAttribute("WorldId", world.Id)
		gate:AddTag("WorldGate")
	else
		-- Arco decorativo con el nombre de la etapa (no bloquea)
		gate = part(folder, {
			Name = "StageArch",
			Size = Vector3.new(width, 2, Layout.GateThickness),
			CFrame = CFrame.new(origin + Vector3.new(0, Layout.WallHeight - 1, zStart)),
			Color = world.Theme.Props[1],
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
	end
	sign(gate, 4, "ui.stageSign", { n = index, world = "world." .. world.Id }, Color3.new(1, 1, 1), UDim2.fromScale(40, 5))
	if requireUnlock and world.UnlockCost > 0 then
		local costText = sign(gate, Layout.WallHeight / 2 - 1, "ui.cost", { cost = Format.number(world.UnlockCost) }, Color3.fromRGB(255, 230, 120))
		costText.Name = "CostText"
		costText:SetAttribute("HideWhenUnlocked", world.Id)
	end

	-- Zonas que la decoración debe respetar: el nido y la vista hacia el panel
	local NestCfg = GameConfig.Nest
	local nestZ = Formulas.stageLayout().Stages[index].NestZ
	local panelX = NestCfg.PanelOffset.X
	local panelZ = nestZ + NestCfg.PanelOffset.Z
	local function blocked(x: number, z: number, s: number): boolean
		local pad = s / 2
		if Vector2.new(x, z - nestZ).Magnitude < NestCfg.NestClearRadius + pad then
			return true
		end
		if NestCfg.PanelClearRadius > 0 and math.abs(x - panelX) < NestCfg.PanelClearRadius + pad and z > panelZ - NestCfg.PanelClearDepth and z < panelZ + NestCfg.PanelClearRadius then
			return true
		end
		return false
	end

	-- Nido de sueños (la base lleva el prompt de robar; el bioma lo decora)
	local nestPos = origin + Vector3.new(0, Layout.NestSize.Y / 2, nestZ)
	local nest = part(folder, {
		Name = "Nest",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(Layout.NestSize.Y, Layout.NestSize.X, Layout.NestSize.Z),
		CFrame = CFrame.new(nestPos) * CFrame.Angles(0, 0, math.rad(90)),
		Color = world.Theme.Props[2] or Colors.Nest,
		Material = Enum.Material.Fabric,
	})
	nest:SetAttribute("WorldId", world.Id)

	-- Decoración del bioma según world.Theme.Style (ver BiomeBuilder)
	BiomeBuilder.build({
		Folder = folder,
		World = world,
		Index = index,
		Origin = origin,
		ZStart = zStart,
		Length = world.Length,
		Width = width,
		Rng = Random.new(index * 1000 + 7),
		Blocked = blocked,
		Part = function(props)
			return part(folder, props)
		end,
		Nest = nest,
		NestPosition = nestPos,
		Floor = floor,
	})

	return {
		Config = world,
		Index = index,
		Folder = folder,
		Nest = nest,
		NestPosition = nestPos,
		ZStart = zStart,
		ZEnd = zStart + world.Length,
		Gate = gate,
	}
end

function MapBuilder.build()
	applyLighting()

	local old = workspace:FindFirstChild("Map")
	if old then
		old:Destroy()
	end
	local map = Instance.new("Folder")
	map.Name = "Map"
	map.Parent = workspace

	local origin = Layout.Origin
	local plotSize = Layout.PlotSize
	local totalWidth = Layout.PlotCount * plotSize.X + (Layout.PlotCount - 1) * Layout.PlotSpacing

	-- Cuartos
	local plotsFolder = Instance.new("Folder")
	plotsFolder.Name = "Plots"
	plotsFolder.Parent = map
	local plots = {}
	for i = 1, Layout.PlotCount do
		local x = -totalWidth / 2 + plotSize.X / 2 + (i - 1) * (plotSize.X + Layout.PlotSpacing)
		plots[i] = buildPlot(plotsFolder, i, origin + Vector3.new(x, 0, 0))
	end

	-- Pasillo
	local hallZ = plotSize.Z / 2 + Layout.HallDepth / 2
	part(map, {
		Name = "Hall",
		Size = Vector3.new(totalWidth, 1, Layout.HallDepth),
		CFrame = CFrame.new(origin + Vector3.new(0, -0.5, hallZ)),
		Color = Colors.Hall,
	})
	-- Piso entre cuartos y pared trasera
	part(map, {
		Name = "PlotGround",
		Size = Vector3.new(totalWidth, 1, plotSize.Z),
		CFrame = CFrame.new(origin + Vector3.new(0, -0.6, 0)),
		Color = Colors.Hall,
	})
	part(map, {
		Name = "BackWall",
		Size = Vector3.new(totalWidth + 4, Layout.WallHeight, 2),
		CFrame = CFrame.new(origin + Vector3.new(0, Layout.WallHeight / 2, -plotSize.Z / 2 - 1)),
		Color = Colors.Wall,
	})
	for _, side in { -1, 1 } do
		part(map, {
			Name = "SideWall",
			Size = Vector3.new(2, Layout.WallHeight, plotSize.Z + Layout.HallDepth),
			CFrame = CFrame.new(origin + Vector3.new(side * (totalWidth / 2 + 1), Layout.WallHeight / 2, (Layout.HallDepth) / 2)),
			Color = Colors.Wall,
		})
	end
	-- Paredes frontales del pasillo (dejan el hueco del camino a los mundos)
	local frontZ = plotSize.Z / 2 + Layout.HallDepth
	local gapHalf = Layout.PathWidth / 2
	local segment = totalWidth / 2 - gapHalf
	if segment > 0 then
		for _, side in { -1, 1 } do
			part(map, {
				Name = "FrontWall",
				Size = Vector3.new(segment, Layout.WallHeight, 2),
				CFrame = CFrame.new(origin + Vector3.new(side * (gapHalf + segment / 2), Layout.WallHeight / 2, frontZ)),
				Color = Colors.Wall,
			})
		end
	end

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Size = Vector3.new(10, 1, 10)
	spawn.CFrame = CFrame.new(origin + Vector3.new(0, -0.4, hallZ))
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Duration = 0
	spawn.Parent = map

	-- Mundos
	local worldsFolder = Instance.new("Folder")
	worldsFolder.Name = "Worlds"
	worldsFolder.Parent = map
	local worlds = {}
	local stageLayout = Formulas.stageLayout()
	local z = frontZ
	for i, world in Worlds do
		z = stageLayout.Stages[i].ZStart
		worlds[i] = buildWorld(worldsFolder, i, world, z)
		z = stageLayout.Stages[i].ZEnd
	end
	part(map, {
		Name = "EndWall",
		Size = Vector3.new(Layout.PathWidth + 4, Layout.WallHeight, 2),
		CFrame = CFrame.new(origin + Vector3.new(0, Layout.WallHeight / 2, z + 1)),
		Color = Colors.Wall,
	})

	-- Línea roja: zona segura antes de la etapa 1
	local safeLineZ = nil
	local safe = GameConfig.SafeLine
	if safe.Enabled then
		safeLineZ = origin.Z + stageLayout.SafeLineZ
		local line = part(map, {
			Name = "SafeLine",
			Size = Vector3.new(Layout.PathWidth, 0.2, safe.Width),
			CFrame = CFrame.new(origin.X, origin.Y + 0.1, safeLineZ),
			Color = safe.Color,
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
		sign(line, 6, "ui.safeZone", nil, safe.Color, UDim2.fromScale(26, 3.5))
	end

	return { Plots = plots, Worlds = worlds, Folder = map, SafeLineZ = safeLineZ }
end

return MapBuilder
