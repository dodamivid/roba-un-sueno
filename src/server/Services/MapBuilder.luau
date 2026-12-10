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
	if L.GlobalShadows ~= nil then
		Lighting.GlobalShadows = L.GlobalShadows
	end
	if L.ShadowSoftness then
		Lighting.ShadowSoftness = L.ShadowSoftness
	end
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
		-- Detalles del frasco: borde de metal, tapa con moño, etiqueta y aro de luz en la base.
		-- Extras guarda su transparencia original para apagarlos si el frasco no está activo.
		local function vertical(y: number, h: number, d: number): CFrame
			return CFrame.new(pos + Vector3.new(0, y, 0)) * CFrame.Angles(0, 0, math.rad(90))
		end
		local lidColor = Color3.fromRGB(255, 200, 120)
		local extras = {
			part(model, { Name = "JarRim", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.45, 4.6, 4.6), CFrame = vertical(7.1, 0.45, 4.6), Color = Color3.fromRGB(225, 225, 245), Material = Enum.Material.Metal, CanCollide = false }),
			part(model, { Name = "JarLid", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.7, 4.4, 4.4), CFrame = vertical(7.65, 0.7, 4.4), Color = lidColor, Material = Enum.Material.Wood, CanCollide = false }),
			part(model, { Name = "JarLidTop", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 3.2, 3.2), CFrame = vertical(8.1, 0.3, 3.2), Color = lidColor:Lerp(Color3.new(1, 1, 1), 0.3), Material = Enum.Material.Wood, CanCollide = false }),
			part(model, { Name = "JarKnob", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.9, CFrame = CFrame.new(pos + Vector3.new(0, 8.55, 0)), Color = Color3.fromRGB(255, 230, 120), Material = Enum.Material.Neon, CanCollide = false }),
			part(model, { Name = "JarRibbon", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.35, 4.32, 4.32), CFrame = vertical(6.6, 0.35, 4.32), Color = Color3.fromRGB(255, 120, 180), Material = Enum.Material.Fabric, CanCollide = false }),
			part(model, { Name = "JarBow", Size = Vector3.new(0.3, 0.8, 1.4), CFrame = CFrame.new(pos + Vector3.new(-side * 2.2, 6.6, 0)) * CFrame.Angles(math.rad(45), 0, 0), Color = Color3.fromRGB(255, 120, 180), Material = Enum.Material.Fabric, CanCollide = false }),
			part(model, { Name = "JarBow", Size = Vector3.new(0.3, 0.8, 1.4), CFrame = CFrame.new(pos + Vector3.new(-side * 2.2, 6.6, 0)) * CFrame.Angles(math.rad(-45), 0, 0), Color = Color3.fromRGB(255, 120, 180), Material = Enum.Material.Fabric, CanCollide = false }),
			part(model, { Name = "JarLabel", Size = Vector3.new(0.12, 1.3, 2), CFrame = CFrame.new(pos + Vector3.new(-side * 2.12, 2.4, 0)), Color = Color3.fromRGB(255, 245, 220), Material = Enum.Material.SmoothPlastic, CanCollide = false }),
			part(model, { Name = "JarLabelStar", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.5, CFrame = CFrame.new(pos + Vector3.new(-side * 2.2, 2.4, 0)), Color = Color3.fromRGB(255, 200, 80), Material = Enum.Material.Neon, CanCollide = false }),
			part(model, { Name = "JarShine", Size = Vector3.new(0.1, 3.6, 0.35), CFrame = CFrame.new(pos + Vector3.new(-side * 1.6, 4.4, -1.4)) * CFrame.Angles(0, math.rad(side * 40), 0), Color = Color3.new(1, 1, 1), Material = Enum.Material.Neon, Transparency = 0.55, CanCollide = false }),
		}
		local glow = part(model, { Name = "JarGlow", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 4.8, 4.8), CFrame = vertical(1.15, 0.3, 4.8), Color = Color3.fromRGB(150, 200, 255), Material = Enum.Material.Neon, Transparency = 0.35, CanCollide = false })
		table.insert(extras, glow)
		for _, e in extras do
			e:SetAttribute("BaseTransparency", e.Transparency)
		end
		jarParts[i] = { Base = base, Glass = glass, Extras = extras, Glow = glow }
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

-- Obstáculos del carril central: charcos (frenan), vallas (saltar) y barredoras (te avientan).
-- Los colores salen del tema de la etapa. Las barredoras las mueve el cliente (ObstacleController).
local function buildObstacles(folder: Instance, index: number, world, origin: Vector3, zStart: number, nestZ: number, zones)
	local cfg = GameConfig.Obstacles
	if not (cfg and cfg.Enabled) then
		return
	end
	local count = cfg.PerStage[index] or cfg.PerStage[#cfg.PerStage] or 0
	if count <= 0 then
		return
	end
	local rng = Random.new(index * 7919 + 3)
	local lane = cfg.LaneHalfWidth
	local props = world.Theme.Props
	local accent = props[1] or Color3.new(1, 1, 1)
	local second = props[2] or accent
	local third = props[3] or second

	local group = Instance.new("Folder")
	group.Name = "Obstacles"
	group.Parent = folder

	local available = {}
	local total = 0
	for name, t in cfg.Types do
		if index >= (t.MinStage or 1) then
			table.insert(available, { Name = name, Weight = t.Weight })
			total += t.Weight
		end
	end
	table.sort(available, function(a, b)
		return a.Name < b.Name
	end)

	local function rollType(previous: string?): string
		for _ = 1, 4 do
			local roll = rng:NextNumber() * total
			for _, t in available do
				roll -= t.Weight
				if roll <= 0 then
					if t.Name ~= previous then
						return t.Name
					end
					break
				end
			end
		end
		return available[1].Name
	end

	local function addZone(cx: number, cz: number, hx: number, hz: number)
		table.insert(zones, { MinX = cx - hx, MaxX = cx + hx, MinZ = cz - hz, MaxZ = cz + hz })
	end

	local first = zStart + cfg.StartPadding
	local last = nestZ - GameConfig.Nest.NestClearRadius - cfg.EndPadding
	local step = (last - first) / count
	local previous = nil
	local progress = (index - 1) / math.max(#Worlds - 1, 1)

	for i = 1, count do
		local z = first + step * (i - 0.5) + rng:NextNumber(-step * 0.2, step * 0.2)
		local kind = rollType(previous)
		previous = kind
		if kind == "Puddle" then
			local d = cfg.Puddle.Diameter
			local x = rng:NextNumber(-lane + d / 2, lane - d / 2)
			local puddle = part(group, {
				Name = "Puddle",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.2, d, d),
				CFrame = CFrame.new(origin + Vector3.new(x, 0.12, z)) * CFrame.Angles(0, 0, math.rad(90)),
				Color = third:Lerp(Color3.new(0, 0, 0), 0.25),
				Material = Enum.Material.Glass,
				Transparency = 0.15,
				Reflectance = 0.2,
				CanCollide = false,
			})
			part(group, {
				Name = "PuddleRim",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.1, d + 1.2, d + 1.2),
				CFrame = CFrame.new(origin + Vector3.new(x, 0.05, z)) * CFrame.Angles(0, 0, math.rad(90)),
				Color = third,
				Material = Enum.Material.Neon,
				Transparency = 0.4,
				CanCollide = false,
			})
			puddle:SetAttribute("SlowMult", cfg.Puddle.SlowMult)
			puddle:SetAttribute("Radius", d / 2)
			puddle:AddTag("Puddle")
			addZone(x, z, d / 2 + 1, d / 2 + 1)
		elseif kind == "Hurdle" then
			local h = cfg.Hurdle
			local x = rng:NextNumber(-lane + h.Length / 2 - 4, lane - h.Length / 2 + 4)
			part(group, {
				Name = "Hurdle",
				Size = Vector3.new(h.Length, h.Height, h.Thickness),
				CFrame = CFrame.new(origin + Vector3.new(x, h.Height / 2, z)),
				Color = accent,
				Material = Enum.Material.SmoothPlastic,
			})
			-- franja brillante arriba para que se lea desde lejos
			part(group, {
				Name = "HurdleStripe",
				Size = Vector3.new(h.Length + 0.1, 0.35, h.Thickness + 0.1),
				CFrame = CFrame.new(origin + Vector3.new(x, h.Height - 0.2, z)),
				Color = Color3.new(1, 1, 1):Lerp(accent, 0.3),
				Material = Enum.Material.Neon,
				CanCollide = false,
			})
			addZone(x, z, h.Length / 2 + 1, h.Thickness / 2 + 2)
		else
			local sw = cfg.Sweeper
			local amp = lane - sw.Length / 2
			local period = sw.PeriodFirst + (sw.PeriodLast - sw.PeriodFirst) * progress
			local phase = rng:NextNumber(0, math.pi * 2)
			local function moving(p: BasePart, offsetX: number, hits: boolean)
				p:SetAttribute("BaseX", origin.X)
				p:SetAttribute("OffsetX", offsetX)
				p:SetAttribute("Amp", amp)
				p:SetAttribute("Period", period)
				p:SetAttribute("Phase", phase)
				p:SetAttribute("Hits", hits)
				p:AddTag("Sweeper")
			end
			local bar = part(group, {
				Name = "SweeperBar",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(sw.Length, sw.Thickness, sw.Thickness),
				CFrame = CFrame.new(origin + Vector3.new(0, sw.Y, z)),
				Color = second,
				Material = Enum.Material.SmoothPlastic,
				CanCollide = false,
			})
			moving(bar, 0, true)
			for _, side in { -1, 1 } do
				local cap = part(group, {
					Name = "SweeperCap",
					Shape = Enum.PartType.Ball,
					Size = Vector3.one * (sw.Thickness + 0.8),
					CFrame = CFrame.new(origin + Vector3.new(side * sw.Length / 2, sw.Y, z)),
					Color = accent,
					Material = Enum.Material.Neon,
					CanCollide = false,
				})
				moving(cap, side * sw.Length / 2, false)
				-- postes fijos a los lados del recorrido
				part(group, {
					Name = "SweeperPost",
					Size = Vector3.new(1.2, 5, 1.2),
					CFrame = CFrame.new(origin + Vector3.new(side * (lane + 1.5), 2.5, z)),
					Color = second:Lerp(Color3.new(0, 0, 0), 0.3),
					Material = Enum.Material.Metal,
				})
				part(group, {
					Name = "SweeperLamp",
					Shape = Enum.PartType.Ball,
					Size = Vector3.one * 1.4,
					CFrame = CFrame.new(origin + Vector3.new(side * (lane + 1.5), 5.4, z)),
					Color = accent,
					Material = Enum.Material.Neon,
					CanCollide = false,
				}):AddTag("Flicker")
			end
			addZone(0, z, lane + 3, sw.Thickness / 2 + 2)
		end
	end
	for _, p in group:GetDescendants() do
		if p:IsA("BasePart") then
			p.CastShadow = false
			p.CanTouch = false
			p.CanQuery = p.CanCollide
		end
	end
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
			Transparency = 1, -- sin barra visible: sólo sostiene el letrero
		})
	end
	-- Sólo la entrada de la Etapa 1 lleva letrero flotante: los demás quedaban detrás de la
	-- pesadilla de la etapa anterior y confundían. La etapa actual se muestra en el HUD.
	if index == 1 then
		sign(gate, 4, "ui.stageSign", { n = index, world = "world." .. world.Id }, Color3.new(1, 1, 1), UDim2.fromScale(40, 5))
	end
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
	local obstacleZones = {}
	local function blocked(x: number, z: number, s: number): boolean
		local pad = s / 2
		for _, r in obstacleZones do
			if x + pad > r.MinX and x - pad < r.MaxX and z + pad > r.MinZ and z - pad < r.MaxZ then
				return true
			end
		end
		if Vector2.new(x, z - nestZ).Magnitude < NestCfg.NestClearRadius + pad then
			return true
		end
		if NestCfg.PanelClearRadius > 0 and math.abs(x - panelX) < NestCfg.PanelClearRadius + pad and z > panelZ - NestCfg.PanelClearDepth and z < panelZ + NestCfg.PanelClearRadius then
			return true
		end
		return false
	end

	buildObstacles(folder, index, world, origin, zStart, nestZ, obstacleZones)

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

end

-- Mercado de Sueños: puestos grandes y llamativos antes de la línea roja.
-- Su prompt abre la tienda en una pestaña; arriba flota la imagen de un producto destacado.
local function buildShopZone(map: Instance)
	local cfg = GameConfig.ShopZone
	if not cfg.Enabled then
		return
	end
	local origin = Layout.Origin
	local z = Formulas.stageLayout().SafeLineZ - cfg.DistanceBeforeSafeLine
	local S = cfg.Scale or 1
	local folder = Instance.new("Folder")
	folder.Name = "ShopZone"
	folder.Parent = map

	local function featureImage(key: string?): number
		if not key then
			return 0
		end
		local item = Products.GamePasses[key] or Products.DevProducts[key] or Products.UpgradeIcons[key]
		return item and item.Image or 0
	end

	for i, stall in cfg.Stalls do
		local pos = origin + Vector3.new(stall.X, 0, z)
		-- El frente (-Z local) mira hacia el camino central
		local root = CFrame.lookAt(pos, Vector3.new(origin.X, pos.Y, pos.Z))
		local function at(x: number, y: number, zz: number)
			return root * CFrame.new(x * S, y * S, zz * S)
		end
		local function v(x: number, y: number, zz: number)
			return Vector3.new(x * S, y * S, zz * S)
		end
		local deep = stall.Color:Lerp(Color3.new(0, 0, 0), 0.3)
		local bright = stall.Color:Lerp(Color3.new(1, 1, 1), 0.3)

		-- Tarima
		part(folder, { Name = "StallFloor", Size = v(12, 0.4, 7), CFrame = at(0, 0.2, 0.5), Color = deep, Material = Enum.Material.WoodPlanks })
		-- Mostrador con frente de color y franja neón
		local counter = part(folder, { Name = "Counter" .. i, Size = v(10, 3.2, 3), CFrame = at(0, 2, 0), Color = cfg.Wood, Material = Enum.Material.Wood })
		part(folder, { Name = "CounterFront", Size = v(10.2, 2.4, 0.3), CFrame = at(0, 1.8, -1.6), Color = stall.Color, CanCollide = false })
		part(folder, { Name = "CounterNeon", Size = v(10.4, 0.25, 0.35), CFrame = at(0, 3.05, -1.62), Color = bright, Material = Enum.Material.Neon, CanCollide = false })
		part(folder, { Name = "CounterTop", Size = v(10.6, 0.35, 3.4), CFrame = at(0, 3.75, 0), Color = deep, Material = Enum.Material.Wood, CanCollide = false })

		-- Postes con espiral de color y pared trasera
		for _, px in { -4.9, 4.9 } do
			part(folder, { Name = "StallPole", Size = v(0.6, 9, 0.6), CFrame = at(px, 4.7, 1.3), Color = cfg.Wood, Material = Enum.Material.Wood, CanCollide = false })
			for k = 0, 4 do
				part(folder, { Name = "PoleStripe", Shape = Enum.PartType.Cylinder, Size = v(0.3, 0.75, 0.75), CFrame = at(px, 1.5 + k * 1.8, 1.3) * CFrame.Angles(0, 0, math.rad(90)), Color = bright, Material = Enum.Material.Neon, CanCollide = false })
			end
		end
		part(folder, { Name = "StallBack", Size = v(10, 5.5, 0.4), CFrame = at(0, 6.5, 1.5), Color = deep, Material = Enum.Material.WoodPlanks, CanCollide = false })

		-- Toldo a rayas con orilla de ondas
		local stripes = 9
		for k = 0, stripes - 1 do
			local x = -5 + (k + 0.5) * (10 / stripes)
			local col = if k % 2 == 0 then stall.Color else cfg.AwningAlt
			part(folder, { Name = "Awning", Size = v(10 / stripes + 0.02, 0.25, 5), CFrame = at(x, 9.2, -0.6) * CFrame.Angles(math.rad(18), 0, 0), Color = col, CanCollide = false })
			part(folder, { Name = "AwningScallop", Shape = Enum.PartType.Ball, Size = v(10 / stripes, 10 / stripes, 10 / stripes), CFrame = at(x, 8.35, -3.1), Color = col, CanCollide = false })
		end

		-- Foquitos colgando del toldo
		for k = 0, 8 do
			local x = -4.6 + k * 1.15
			local bulb = part(folder, { Name = "StallBulb", Shape = Enum.PartType.Ball, Size = v(0.5, 0.5, 0.5), CFrame = at(x, 7.6 - math.sin(k / 8 * math.pi) * 0.5, -3.2), Color = GameConfig.Lobby.LightColors[k % #GameConfig.Lobby.LightColors + 1], Material = Enum.Material.Neon, CanCollide = false })
			if k % 3 == 0 then
				local l = Instance.new("PointLight")
				l.Color = bulb.Color
				l.Range = 10
				l.Brightness = 1
				l.Parent = bulb
			end
		end

		-- Vitrina: frascos con sueñitos brillando
		for k = -1, 1 do
			local jar = at(k * 2.8, 4.9, 0)
			part(folder, { Name = "DisplayJar", Shape = Enum.PartType.Cylinder, Size = v(2, 1.5, 1.5), CFrame = jar * CFrame.Angles(0, 0, math.rad(90)), Color = GameConfig.Colors.Jar, Material = Enum.Material.Glass, Transparency = 0.5, CanCollide = false })
			part(folder, { Name = "DisplayDream", Shape = Enum.PartType.Ball, Size = v(0.9, 0.9, 0.9), CFrame = jar, Color = GameConfig.Lobby.RoomColors[(i + k) % #GameConfig.Lobby.RoomColors + 1], Material = Enum.Material.Neon, CanCollide = false })
		end

		-- Luz cálida y brillitos
		local lamp = part(folder, { Name = "StallLamp", Shape = Enum.PartType.Ball, Size = v(1.2, 1.2, 1.2), CFrame = at(0, 8.4, -0.4), Color = cfg.LampColor, Material = Enum.Material.Neon, CanCollide = false })
		local light = Instance.new("PointLight")
		light.Color = stall.Color
		light.Range = 22
		light.Brightness = 2
		light.Parent = lamp
		local sparkles = Instance.new("ParticleEmitter")
		sparkles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		sparkles.Color = ColorSequence.new(bright)
		sparkles.LightEmission = 1
		sparkles.Size = NumberSequence.new(0.6, 0)
		sparkles.Lifetime = NumberRange.new(1, 2)
		sparkles.Rate = 6
		sparkles.Speed = NumberRange.new(0.5, 1.5)
		sparkles.SpreadAngle = Vector2.new(180, 180)
		sparkles.Parent = lamp

		-- Letrero grande
		local signAnchor = part(folder, { Name = "StallSign", Size = Vector3.one, Transparency = 1, CanCollide = false, CFrame = at(0, 12.2, 0) })
		sign(signAnchor, 0, stall.SignKey, nil, Color3.new(1, 1, 1), UDim2.fromScale(16 * S, 3 * S))

		-- Producto destacado flotando arriba (imagen), sube y baja suave (cliente: tag Bob)
		local image = featureImage(stall.Feature)
		if image ~= 0 then
			local holder = part(folder, { Name = "FeatureHolder", Size = Vector3.one, Transparency = 1, CanCollide = false, CFrame = at(0, 15.5, 0) })
			holder:AddTag("Bob")
			local gui = Instance.new("BillboardGui")
			gui.Size = UDim2.fromScale(6 * S, 6 * S)
			gui.LightInfluence = 0
			gui.MaxDistance = 140
			local img = Instance.new("ImageLabel")
			img.BackgroundTransparency = 1
			img.Size = UDim2.fromScale(1, 1)
			img.Image = "rbxassetid://" .. image
			img.ScaleType = Enum.ScaleType.Fit
			img.Parent = gui
			gui.Adornee = holder
			gui.Parent = holder
		end

		-- Prompt que abre la tienda (el cliente lee OpenShopTab)
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "ShopPrompt"
		prompt.ActionText = "Open shop"
		prompt.ObjectText = stall.SignKey
		prompt.MaxActivationDistance = 12
		prompt.RequiresLineOfSight = false
		prompt:SetAttribute("LocKey", "prompt.openShop")
		prompt:SetAttribute("LocKeyObject", stall.SignKey)
		prompt:SetAttribute("OpenShopTab", stall.Tab)
		prompt.Parent = counter
	end
end

-- Portal de entrada a los sueños sobre el camino, justo antes de la línea roja
local function buildDreamPortal(map: Instance)
	local origin = Layout.Origin
	local z = Formulas.stageLayout().SafeLineZ - 3
	local half = Layout.PathWidth / 2 - 4
	local folder = Instance.new("Folder")
	folder.Name = "DreamPortal"
	folder.Parent = map
	local colors = GameConfig.Lobby.LightColors
	-- Columnas
	for _, side in { -1, 1 } do
		part(folder, { Name = "PortalPillar", Shape = Enum.PartType.Cylinder, Size = Vector3.new(18, 3.2, 3.2), CFrame = CFrame.new(origin + Vector3.new(side * half, 9, z)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(90, 70, 160), Material = Enum.Material.Marble })
		part(folder, { Name = "PortalOrb", Shape = Enum.PartType.Ball, Size = Vector3.one * 3.4, CFrame = CFrame.new(origin + Vector3.new(side * half, 19, z)), Color = colors[1], Material = Enum.Material.Neon, CanCollide = false })
	end
	-- Arco de estrellas (semicírculo de bolitas neón de colores)
	local segments = 24
	for k = 0, segments do
		local a = k / segments * math.pi
		local p = origin + Vector3.new(math.cos(a) * half, 18 + math.sin(a) * 9, z)
		part(folder, { Name = "PortalArc", Shape = Enum.PartType.Ball, Size = Vector3.one * 2, CFrame = CFrame.new(p), Color = colors[k % #colors + 1], Material = Enum.Material.Neon, CanCollide = false })
	end
	local glow = part(folder, { Name = "PortalGlow", Size = Vector3.new(1, 1, 1), Transparency = 1, CanCollide = false, CFrame = CFrame.new(origin + Vector3.new(0, 22, z)) })
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(200, 150, 255)
	light.Range = 40
	light.Brightness = 2
	light.Parent = glow
	sign(glow, 4, "game.title", nil, Color3.fromRGB(255, 220, 120), UDim2.fromScale(40, 7))
end

-- Más vida en el lobby: luna gigante, burbujas de sueño flotando, macetas con flores que brillan y bancas
local function decorateLobbyExtras(map: Instance, totalWidth: number, hallZ: number, frontZ: number)
	local origin = Layout.Origin
	local rng = Random.new(77)
	local L = GameConfig.Lobby
	local folder = Instance.new("Folder")
	folder.Name = "LobbyExtras"
	folder.Parent = map

	-- Luna gigante con cráteres detrás de los cuartos
	local moonPos = origin + Vector3.new(-totalWidth * 0.25, 70, -60)
	part(folder, { Name = "Moon", Shape = Enum.PartType.Ball, Size = Vector3.one * 50, CFrame = CFrame.new(moonPos), Color = Color3.fromRGB(255, 245, 210), Material = Enum.Material.Neon, CanCollide = false })
	for k = 1, 6 do
		local dir = Vector3.new(rng:NextNumber(-0.6, 0.6), rng:NextNumber(-0.6, 0.6), 1).Unit
		part(folder, { Name = "MoonCrater", Shape = Enum.PartType.Ball, Size = Vector3.one * rng:NextNumber(6, 11), CFrame = CFrame.new(moonPos + dir * 22), Color = Color3.fromRGB(235, 220, 180), Material = Enum.Material.SmoothPlastic, CanCollide = false })
	end

	-- Burbujas de sueño flotando sobre el pasillo (suben y bajan en el cliente)
	for k = 1, 22 do
		local x = rng:NextNumber(-totalWidth / 2 + 6, totalWidth / 2 - 6)
		local bubble = part(folder, { Name = "DreamBubble" .. k, Shape = Enum.PartType.Ball, Size = Vector3.one * rng:NextNumber(1.5, 3.5), CFrame = CFrame.new(origin + Vector3.new(x, rng:NextNumber(10, 20), rng:NextNumber(Layout.PlotSize.Z / 2 + 4, frontZ - 8))), Color = L.LightColors[k % #L.LightColors + 1], Material = Enum.Material.Glass, Transparency = 0.45, CanCollide = false })
		bubble:AddTag("Bob")
	end

	-- Macetas con flores que brillan frente a cada cuarto y bancas
	local plotFront = Layout.PlotSize.Z / 2 + 2
	local plotStep = Layout.PlotSize.X + Layout.PlotSpacing
	for i = 0, Layout.PlotCount - 2 do
		local x = -totalWidth / 2 + Layout.PlotSize.X + Layout.PlotSpacing / 2 + i * plotStep
		local base = origin + Vector3.new(x, 0, plotFront)
		part(folder, { Name = "Planter", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2, 4, 4), CFrame = CFrame.new(base + Vector3.new(0, 1, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(150, 90, 70), Material = Enum.Material.Brick })
		for f = 1, 5 do
			local a = f / 5 * math.pi * 2
			local stem = base + Vector3.new(math.cos(a) * 1, 2.6, math.sin(a) * 1)
			part(folder, { Name = "Flower", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.9, CFrame = CFrame.new(stem), Color = L.LightColors[f % #L.LightColors + 1], Material = Enum.Material.Neon, CanCollide = false })
		end
		part(folder, { Name = "Leaves", Shape = Enum.PartType.Ball, Size = Vector3.one * 2.8, CFrame = CFrame.new(base + Vector3.new(0, 2.2, 0)), Color = Color3.fromRGB(90, 180, 100), Material = Enum.Material.Grass, CanCollide = false })
	end
	for _, side in { -1, 1 } do
		for k = 0, 1 do
			local base = origin + Vector3.new(side * (12 + k * 10), 0, hallZ - 2)
			part(folder, { Name = "BenchSeat", Size = Vector3.new(5, 0.4, 1.6), CFrame = CFrame.new(base + Vector3.new(0, 1.4, 0)), Color = Color3.fromRGB(130, 90, 60), Material = Enum.Material.WoodPlanks })
			part(folder, { Name = "BenchBack", Size = Vector3.new(5, 1.4, 0.3), CFrame = CFrame.new(base + Vector3.new(0, 2.3, side * 0.7)), Color = Color3.fromRGB(130, 90, 60), Material = Enum.Material.WoodPlanks, CanCollide = false })
			for _, lx in { -2.2, 2.2 } do
				part(folder, { Name = "BenchLeg", Size = Vector3.new(0.3, 1.3, 1.4), CFrame = CFrame.new(base + Vector3.new(lx, 0.65, 0)), Color = Color3.fromRGB(50, 45, 60), Material = Enum.Material.Metal, CanCollide = false })
			end
		end
	end
end

function MapBuilder.build()
	applyLighting()

	-- La plantilla de Studio trae una Baseplate (piso gris de cuadros, 2048x2048) cuya cara de arriba
	-- queda justo a la altura de nuestro piso: se "pelean" y parpadea al mover la cámara
	-- (lobby y etapas 1-4, que es lo que alcanza a cubrir). El mapa ya trae su propio piso.
	-- También quitamos el SpawnLocation de la plantilla: usamos el nuestro.
	for _, name in { "Baseplate", "SpawnLocation" } do
		local leftover = workspace:FindFirstChild(name)
		if leftover and leftover:IsA("BasePart") then
			leftover:Destroy()
		end
	end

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
	buildDreamPortal(map)
	decorateLobbyExtras(map, totalWidth, hallZ, frontZ)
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

	-- ===== Anti-parpadeo del piso =====
	-- 1) Piezas delgadas a ras de piso (alfombras, líneas, charcos, juntas...):
	--    si su cara de arriba o de abajo coincide con el piso, Roblox no sabe cuál dibujar y
	--    "pelean" al mover la cámara. Las subimos y a cada una le damos una altura distinta
	--    (milímetros) para que tampoco peleen entre ellas.
	local floorY = origin.Y
	local layer = 0
	for _, p in map:GetDescendants() do
		if p:IsA("BasePart") and p.Name ~= "Floor" and p.Name ~= "Hall" and p.Name ~= "PlotGround" then
			local ext = p.ExtentsSize
			local bottom = p.Position.Y - ext.Y / 2
			local top = p.Position.Y + ext.Y / 2
			if ext.Y < 1.5 and bottom > floorY - 1.5 and top < floorY + 1.5 then
				layer += 1
				local jitter = (layer % 12) * 0.004
				local lift = 0
				if top <= floorY + 0.015 then
					lift = (floorY + 0.03) - top -- estaba metida en el piso
				elseif math.abs(bottom - floorY) < 0.015 then
					lift = 0.03
				end
				if lift + jitter > 0 then
					p.CFrame += Vector3.new(0, lift + jitter, 0)
				end
			end
		end
	end

	-- 2) Presupuesto de luces: el motor sólo dibuja algunas luces cerca de la cámara y al
	--    moverte las va cambiando (el piso se ilumina y apaga). Dejamos una cada LightSpacing studs.
	local spacing = GameConfig.Lighting.LightSpacing or 0
	if spacing > 0 then
		local lights = {}
		for _, l in map:GetDescendants() do
			if l:IsA("PointLight") or l:IsA("SpotLight") or l:IsA("SurfaceLight") then
				local holder = l.Parent
				if holder and holder:IsA("BasePart") then
					table.insert(lights, { Light = l, Pos = holder.Position, Score = l.Range * l.Brightness })
				end
			end
		end
		table.sort(lights, function(a, b)
			return a.Score > b.Score
		end)
		local kept = {}
		for _, entry in lights do
			local ok = true
			for _, pos in kept do
				if (pos - entry.Pos).Magnitude < spacing then
					ok = false
					break
				end
			end
			if ok then
				table.insert(kept, entry.Pos)
				entry.Light.Shadows = false
			else
				entry.Light:Destroy()
			end
		end
	end

	return { Plots = plots, Worlds = worlds, Folder = map, SafeLineZ = safeLineZ }
end

return MapBuilder
