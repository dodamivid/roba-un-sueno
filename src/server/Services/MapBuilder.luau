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
local SkyBuilder = require(script.Parent.SkyBuilder)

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

-- Decoración de un cuarto: alfombra, cabecera, burós con lámpara, libreros, mamparas y tira de luces
local function decoratePlot(model: Model, index: number, center: Vector3)
	local L = GameConfig.Lobby
	local size = Layout.PlotSize
	local color = L.RoomColors[(index - 1) % #L.RoomColors + 1]
	local soft = color:Lerp(Color3.new(1, 1, 1), 0.35)
	local deep = color:Lerp(Color3.new(0, 0, 0), 0.35)
	local bedZ = -size.Z / 2 + 7

	-- Alfombra redonda al centro
	part(model, { Name = "Rug", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.15, 16, 16), CFrame = CFrame.new(center + Vector3.new(0, 0.08, 2)) * CFrame.Angles(0, 0, math.rad(90)), Color = soft, Material = Enum.Material.Fabric, CanCollide = false })
	part(model, { Name = "RugInner", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.17, 10, 10), CFrame = CFrame.new(center + Vector3.new(0, 0.09, 2)) * CFrame.Angles(0, 0, math.rad(90)), Color = color, Material = Enum.Material.Fabric, CanCollide = false })

	-- Cabecera de la cama
	part(model, { Name = "Headboard", Size = Vector3.new(8.6, 4.5, 0.6), CFrame = CFrame.new(center + Vector3.new(0, 2.25, bedZ - 5.8)), Color = deep, Material = Enum.Material.Wood })
	part(model, { Name = "HeadboardTop", Shape = Enum.PartType.Cylinder, Size = Vector3.new(8.6, 1, 1), CFrame = CFrame.new(center + Vector3.new(0, 4.6, bedZ - 5.8)), Color = color, Material = Enum.Material.Wood, CanCollide = false })

	for _, side in { -1, 1 } do
		-- Buró con lamparita
		local standPos = center + Vector3.new(side * 5.8, 1.2, bedZ - 4)
		part(model, { Name = "Nightstand", Size = Vector3.new(2.4, 2.4, 2.4), CFrame = CFrame.new(standPos), Color = deep, Material = Enum.Material.Wood })
		part(model, { Name = "LampBase", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, 0.5, 0.5), CFrame = CFrame.new(standPos + Vector3.new(0, 1.8, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(240, 240, 240), CanCollide = false })
		local shade = part(model, { Name = "LampShade", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.4, CFrame = CFrame.new(standPos + Vector3.new(0, 2.8, 0)), Color = L.LampColor, Material = Enum.Material.Neon, CanCollide = false })
		local light = Instance.new("PointLight")
		light.Color = L.LampColor
		light.Range = 12
		light.Brightness = 1.2
		light.Parent = shade

		-- Librero con libros de colores
		local shelfPos = center + Vector3.new(side * 12, 3, -size.Z / 2 + 1)
		part(model, { Name = "Bookshelf", Size = Vector3.new(5, 6, 1.4), CFrame = CFrame.new(shelfPos), Color = Color3.fromRGB(120, 80, 55), Material = Enum.Material.Wood })
		for row = 0, 2 do
			for b = 0, 4 do
				local bookColor = L.RoomColors[(index + row + b) % #L.RoomColors + 1]
				part(model, { Name = "Book", Size = Vector3.new(0.7, 1.4, 0.4), CFrame = CFrame.new(shelfPos + Vector3.new(-1.8 + b * 0.9, -1.9 + row * 1.9, 0.75)), Color = bookColor, CanCollide = false })
			end
		end

		-- Mampara en el costado del cuarto (deja el frente abierto)
		part(model, { Name = "SideWall", Size = Vector3.new(0.6, 5, size.Z - 2), CFrame = CFrame.new(center + Vector3.new(side * (size.X / 2 - 0.3), 2.5, 0)), Color = soft, Material = Enum.Material.SmoothPlastic, Transparency = 0.1 })
		part(model, { Name = "SideWallTrim", Size = Vector3.new(0.8, 0.5, size.Z - 2), CFrame = CFrame.new(center + Vector3.new(side * (size.X / 2 - 0.3), 5.1, 0)), Color = color, Material = Enum.Material.Neon, CanCollide = false })

		-- Poste de la tira de luces
		part(model, { Name = "LightPole", Size = Vector3.new(0.4, 9, 0.4), CFrame = CFrame.new(center + Vector3.new(side * (size.X / 2 - 0.5), 4.5, size.Z / 2 - 0.5)), Color = deep, CanCollide = false })
	end

	-- Tira de foquitos de colores al frente del cuarto
	local span = size.X - 1
	local count = math.floor(span / 2.5)
	for i = 0, count do
		local x = -span / 2 + i * (span / count)
		local sag = math.sin((i / count) * math.pi) * 1.2
		local bulb = part(model, { Name = "StringBulb", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.7, CFrame = CFrame.new(center + Vector3.new(x, 8.8 - sag, size.Z / 2 - 0.5)), Color = L.LightColors[i % #L.LightColors + 1], Material = Enum.Material.Neon, CanCollide = false })
		if i % 4 == 0 then
			local light = Instance.new("PointLight")
			light.Color = bulb.Color
			light.Range = 9
			light.Brightness = 0.9
			light.Parent = bulb
		end
	end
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

	decoratePlot(model, index, center)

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
			local p = part(folder, props)
			p.CastShadow = false -- la decoración no proyecta sombra: rinde mucho mejor
			p.CanQuery = p.CanCollide
			p.CanTouch = false
			return p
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

-- Lobby: alfombra hacia las etapas, estrellitas en el piso, faroles y el título del juego flotando
local function decorateLobby(map: Instance, totalWidth: number, hallZ: number, frontZ: number)
	local L = GameConfig.Lobby
	local origin = Layout.Origin
	local rng = Random.new(42)
	local hallStart = Layout.PlotSize.Z / 2

	-- Alfombra con orillas doradas
	local carpetLen = frontZ - hallStart
	local carpetZ = hallStart + carpetLen / 2
	part(map, { Name = "Carpet", Size = Vector3.new(14, 0.12, carpetLen), CFrame = CFrame.new(origin + Vector3.new(0, 0.06, carpetZ)), Color = L.Carpet, Material = Enum.Material.Fabric, CanCollide = false })
	for _, side in { -1, 1 } do
		part(map, { Name = "CarpetTrim", Size = Vector3.new(0.6, 0.14, carpetLen), CFrame = CFrame.new(origin + Vector3.new(side * 7.3, 0.07, carpetZ)), Color = Color3.fromRGB(255, 210, 90), Material = Enum.Material.Neon, CanCollide = false })
	end

	-- Estrellitas brillando en el piso
	for i = 1, L.Stars do
		local x = rng:NextNumber(-totalWidth / 2 + 3, totalWidth / 2 - 3)
		if math.abs(x) < 9 then
			x += if x < 0 then -9 else 9
		end
		part(map, { Name = "FloorStar" .. i, Size = Vector3.new(0.8, 0.1, 0.8), CFrame = CFrame.new(origin + Vector3.new(x, 0.05, rng:NextNumber(hallStart + 2, frontZ - 2))) * CFrame.Angles(0, math.rad(45), 0), Color = L.LightColors[i % #L.LightColors + 1], Material = Enum.Material.Neon, CanCollide = false })
	end

	-- Faroles a lo largo del pasillo
	for x = -totalWidth / 2 + 12, totalWidth / 2 - 12, 24 do
		for _, z in { hallStart + 4, frontZ - 4 } do
			if math.abs(x) > Layout.PathWidth / 2 or z < frontZ - 5 then
				local base = origin + Vector3.new(x, 0, z)
				part(map, { Name = "LampPost", Size = Vector3.new(0.6, 8, 0.6), CFrame = CFrame.new(base + Vector3.new(0, 4, 0)), Color = Color3.fromRGB(40, 35, 70), CanCollide = true })
				local globe = part(map, { Name = "LampGlobe", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.8, CFrame = CFrame.new(base + Vector3.new(0, 8.6, 0)), Color = L.LampColor, Material = Enum.Material.Neon, CanCollide = false })
				local light = Instance.new("PointLight")
				light.Color = L.LampColor
				light.Range = 18
				light.Brightness = 1.3
				light.Parent = globe
			end
		end
	end

	-- Título del juego flotando sobre el pasillo
	local titleAnchor = part(map, { Name = "TitleAnchor", Size = Vector3.one, Transparency = 1, CanCollide = false, CFrame = CFrame.new(origin + Vector3.new(0, 17, hallZ)) })
	local title = sign(titleAnchor, 0, "game.title", nil, Color3.fromRGB(255, 220, 120), UDim2.fromScale(46, 8))
	title.Parent.MaxDistance = 160
end

-- Mercado de Sueños: puestos con toldo antes de la línea roja; su prompt abre la tienda en una pestaña
local function buildShopZone(map: Instance)
	local cfg = GameConfig.ShopZone
	if not cfg.Enabled then
		return
	end
	local origin = Layout.Origin
	local z = Formulas.stageLayout().SafeLineZ - cfg.DistanceBeforeSafeLine
	local folder = Instance.new("Folder")
	folder.Name = "ShopZone"
	folder.Parent = map

	for i, stall in cfg.Stalls do
		local pos = origin + Vector3.new(stall.X, 0, z)
		-- El frente (-Z local) mira hacia el camino central
		local root = CFrame.lookAt(pos, Vector3.new(origin.X, pos.Y, pos.Z))
		local function at(offset: Vector3)
			return root * CFrame.new(offset)
		end
		local deep = stall.Color:Lerp(Color3.new(0, 0, 0), 0.3)

		-- Mostrador
		local counter = part(folder, { Name = "Counter" .. i, Size = Vector3.new(9, 3.2, 3), CFrame = at(Vector3.new(0, 1.6, 0)), Color = cfg.Wood, Material = Enum.Material.Wood })
		part(folder, { Name = "CounterFront", Size = Vector3.new(9.2, 2.4, 0.3), CFrame = at(Vector3.new(0, 1.4, -1.6)), Color = stall.Color, Material = Enum.Material.SmoothPlastic, CanCollide = false })
		part(folder, { Name = "CounterTop", Size = Vector3.new(9.6, 0.35, 3.4), CFrame = at(Vector3.new(0, 3.35, 0)), Color = deep, Material = Enum.Material.Wood, CanCollide = false })

		-- Postes y toldo a rayas
		for _, px in { -4.4, 4.4 } do
			part(folder, { Name = "StallPole", Size = Vector3.new(0.5, 8, 0.5), CFrame = at(Vector3.new(px, 4, 1.2)), Color = cfg.Wood, Material = Enum.Material.Wood, CanCollide = false })
		end
		part(folder, { Name = "StallBack", Size = Vector3.new(9, 5, 0.4), CFrame = at(Vector3.new(0, 5.6, 1.4)), Color = deep, Material = Enum.Material.WoodPlanks, CanCollide = false })
		local stripes = 8
		for k = 0, stripes - 1 do
			local x = -4.5 + (k + 0.5) * (9 / stripes)
			part(folder, {
				Name = "Awning",
				Size = Vector3.new(9 / stripes + 0.02, 0.25, 4.6),
				CFrame = at(Vector3.new(x, 8.1, -0.6)) * CFrame.Angles(math.rad(18), 0, 0),
				Color = if k % 2 == 0 then stall.Color else cfg.AwningAlt,
				CanCollide = false,
			})
			-- Orilla con ondas
			part(folder, {
				Name = "AwningScallop",
				Shape = Enum.PartType.Ball,
				Size = Vector3.one * (9 / stripes),
				CFrame = at(Vector3.new(x, 7.3, -2.9)),
				Color = if k % 2 == 0 then stall.Color else cfg.AwningAlt,
				CanCollide = false,
			})
		end

		-- Vitrina: frascos con sueñitos de colores sobre el mostrador
		for k = -1, 1 do
			local jarPos = Vector3.new(k * 2.6, 4.5, 0)
			part(folder, { Name = "DisplayJar", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2, 1.5, 1.5), CFrame = at(jarPos) * CFrame.Angles(0, 0, math.rad(90)), Color = GameConfig.Colors.Jar, Material = Enum.Material.Glass, Transparency = 0.5, CanCollide = false })
			part(folder, { Name = "DisplayDream", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.9, CFrame = at(jarPos), Color = GameConfig.Lobby.RoomColors[(i + k) % #GameConfig.Lobby.RoomColors + 1], Material = Enum.Material.Neon, CanCollide = false })
		end

		-- Farolito cálido
		local lamp = part(folder, { Name = "StallLamp", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.2, CFrame = at(Vector3.new(0, 7.2, -0.4)), Color = cfg.LampColor, Material = Enum.Material.Neon, CanCollide = false })
		local light = Instance.new("PointLight")
		light.Color = cfg.LampColor
		light.Range = 16
		light.Brightness = 1.5
		light.Parent = lamp

		-- Letrero
		local signAnchor = part(folder, { Name = "StallSign", Size = Vector3.one, Transparency = 1, CanCollide = false, CFrame = at(Vector3.new(0, 10.5, 0)) })
		sign(signAnchor, 0, stall.SignKey, nil, Color3.new(1, 1, 1), UDim2.fromScale(14, 2.6))

		-- Prompt que abre la tienda (el cliente lee OpenShopTab)
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "ShopPrompt"
		prompt.ActionText = "Open shop"
		prompt.ObjectText = stall.SignKey
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt:SetAttribute("LocKey", "prompt.openShop")
		prompt:SetAttribute("LocKeyObject", stall.SignKey)
		prompt:SetAttribute("OpenShopTab", stall.Tab)
		prompt.Parent = counter
	end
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
		Color = GameConfig.Lobby.HallFloor,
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

	decorateLobby(map, totalWidth, hallZ, frontZ)
	buildShopZone(map)
	SkyBuilder.build(map)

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
