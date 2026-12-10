-- Crea los modelos de sueños y pesadillas.
-- Si pones un Model en ReplicatedStorage.Assets.Dreams.<Id> o .Nightmares.<Id>, se usa ese.
-- Textos: cualquier instancia con el Attribute "LocKey" se traduce en el cliente.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Dreams = require(Shared.Config.Dreams)
local Nightmares = require(Shared.Config.Nightmares)
local Formulas = require(Shared.Formulas)
local GameConfig = require(Shared.Config.GameConfig)

local AssetFactory = {}

-- Giros temporales puestos desde el panel 🛠 (sólo en esta sesión; para dejarlos fijos van en la config)
AssetFactory.YawOverrides = {} :: { [string]: number }

function AssetFactory.currentYaw(nightmareId: string): number
	local def = Nightmares[nightmareId]
	return AssetFactory.YawOverrides[nightmareId] or (def and def.Yaw) or GameConfig.CustomModelYaw.Nightmares or 0
end

-- Modelo personalizado (p. ej. generado con /generate del Assistant de Studio):
-- pon un Model o MeshPart en ReplicatedStorage.Assets.<Dreams|Nightmares>.<Id>.
-- Se escala solo para caber en targetSize, se envuelve en una hitbox invisible de ese tamaño
-- (así la persecución no cambia) y todo queda soldado. Attribute opcional en el asset:
--   YawOffset (grados) si el modelo no mira hacia el frente (-Z).
local function findOverride(category: string, id: string, targetSize: Vector3, configYaw: number?): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local folder = assets and assets:FindFirstChild(category)
	local source = folder and folder:FindFirstChild(id)
	if not source or not (source:IsA("Model") or source:IsA("BasePart")) then
		return nil
	end

	local model: Model
	if source:IsA("BasePart") then
		model = Instance.new("Model")
		source:Clone().Parent = model
	else
		model = source:Clone()
	end
	model.WorldPivot = CFrame.new(model:GetBoundingBox().Position)

	-- Girar si hace falta y escalar para caber en la caja objetivo
	-- Prioridad: Attribute YawOffset del modelo > Yaw de la config del bicho > giro general
	local yaw = source:GetAttribute("YawOffset")
	if type(yaw) ~= "number" then
		yaw = configYaw or GameConfig.CustomModelYaw[category] or 0
	end
	if yaw ~= 0 then
		model:PivotTo(model:GetPivot() * CFrame.Angles(0, math.rad(yaw), 0))
	end
	local _, size = model:GetBoundingBox()
	local factor = math.min(targetSize.X / size.X, targetSize.Y / size.Y, targetSize.Z / size.Z)
	if factor > 0 and factor ~= math.huge then
		model:ScaleTo(model:GetScale() * factor)
	end

	-- Hitbox invisible centrada en el modelo; se vuelve el PrimaryPart y luego todo se lleva al origen
	local box = model:GetBoundingBox()
	local hitbox = Instance.new("Part")
	hitbox.Name = "Hitbox"
	hitbox.Size = targetSize
	hitbox.CFrame = CFrame.new(box.Position)
	hitbox.Transparency = 1
	hitbox.Anchored = true
	hitbox.CanCollide = false
	hitbox.CanQuery = false
	hitbox.CanTouch = false
	hitbox.Parent = model
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d ~= hitbox then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			local w = Instance.new("WeldConstraint")
			w.Part0 = hitbox
			w.Part1 = d
			w.Parent = d
		end
	end
	model.PrimaryPart = hitbox
	model:PivotTo(CFrame.identity)
	return model
end

local function part(props): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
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
	return p
end

local function weld(a: BasePart, b: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = a
end

function AssetFactory.label(adornee: BasePart, offsetY: number, lines: { { key: string, color: Color3, size: number? } }, maxDistance: number?)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = UDim2.fromOffset(220, 26 * #lines)
	gui.StudsOffset = Vector3.new(0, offsetY, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = maxDistance or GameConfig.Labels.Dream
	gui.LightInfluence = 0
	local layout = Instance.new("UIListLayout")
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = gui
	for i, line in lines do
		local text = Instance.new("TextLabel")
		text.Name = "Line" .. i
		text.LayoutOrder = i
		text.BackgroundTransparency = 1
		text.Size = UDim2.new(1, 0, 0, 26)
		text.Font = Enum.Font.FredokaOne
		text.TextScaled = true
		text.TextColor3 = line.color
		text.TextStrokeTransparency = 0.3
		text.Text = line.key
		text:SetAttribute("LocKey", line.key)
		text.Parent = gui
	end
	gui.Adornee = adornee
	gui.Parent = adornee
	return gui
end

-- ===== Sueños con diseño propio =====
-- Cada builder regresa un Model con PrimaryPart = el cuerpo principal (el que se pinta arcoíris si es Lúcido).
-- Diseñados a tamaño 3; se escalan con def.Size. Frente = -Z.

local DREAM_BUILDERS = {}

local BALL, BLOCK, CYL = Enum.PartType.Ball, Enum.PartType.Block, Enum.PartType.Cylinder
local INK = Color3.fromRGB(30, 20, 40)
local BLUSH = Color3.fromRGB(255, 140, 170)

-- Crea un "kit" para armar piezas soldadas al cuerpo
local function dreamKit(def)
	local model = Instance.new("Model")
	local s = (def and def.Size or 3) / 3
	local kit = { Model = model, S = s, Root = nil :: BasePart? }
	function kit.add(name: string, shape: Enum.PartType, size: Vector3, offset: Vector3, color: Color3, props)
		local p = {
			Name = name,
			Shape = shape,
			Size = size * s,
			CFrame = CFrame.new(offset * s),
			Color = color,
			Material = Enum.Material.SmoothPlastic,
		}
		for k, v in props or {} do
			p[k] = v
		end
		local piece = part(p)
		piece.Parent = model
		if kit.Root then
			weld(kit.Root, piece)
		else
			kit.Root = piece
			model.PrimaryPart = piece
		end
		return piece
	end
	-- Ojitos brillantes: bola negra + brillo blanco
	function kit.eyes(y: number, z: number, spread: number, size: number)
		for _, side in { -1, 1 } do
			kit.add("Eye", BALL, Vector3.one * size, Vector3.new(side * spread, y, z), INK)
			kit.add("EyeShine", BALL, Vector3.one * size * 0.35, Vector3.new(side * spread + size * 0.15, y + size * 0.18, z - size * 0.38), Color3.new(1, 1, 1), {
				Material = Enum.Material.Neon,
			})
		end
	end
	-- Chapitas rosas
	function kit.blush(y: number, z: number, spread: number, x: number?)
		for _, side in { -1, 1 } do
			local pos = Vector3.new((x or 0) + side * spread, y, z)
			kit.add("Blush", CYL, Vector3.new(0.08, 0.45, 0.45), pos, BLUSH, {
				CFrame = CFrame.new(pos * s) * CFrame.Angles(0, math.rad(90), 0),
				Transparency = 0.2,
			})
		end
	end
	return kit
end

-- Nube Dentona: nube esponjosa con sonrisota llena de dientes
function DREAM_BUILDERS.ToothyCloud(def)
	local kit = dreamKit(def)
	local white = def.Color
	kit.add("Body", BALL, Vector3.one * 2.4, Vector3.new(0, 0, 0), white)
	kit.add("PuffL", BALL, Vector3.one * 1.8, Vector3.new(-1.35, -0.25, 0.1), white)
	kit.add("PuffR", BALL, Vector3.one * 1.8, Vector3.new(1.35, -0.25, 0.1), white)
	kit.add("PuffTop", BALL, Vector3.one * 1.7, Vector3.new(0.5, 1.0, 0.15), white)
	kit.add("PuffTop2", BALL, Vector3.one * 1.3, Vector3.new(-0.6, 0.85, 0.2), white)
	kit.add("PuffBack", BALL, Vector3.one * 1.6, Vector3.new(0, 0.2, 0.9), white)
	kit.eyes(0.45, -1.02, 0.45, 0.42)
	kit.blush(0.05, -1.1, 0.85)
	-- Boca abierta con fila de dientes
	kit.add("Mouth", BLOCK, Vector3.new(1.3, 0.45, 0.1), Vector3.new(0, -0.3, -1.12), INK)
	for i = -2, 2 do
		local up = i % 2 == 0
		kit.add("Tooth", BLOCK, Vector3.new(0.2, 0.2, 0.12), Vector3.new(i * 0.25, if up then -0.15 else -0.45, -1.16), Color3.new(1, 1, 1), {
			CFrame = CFrame.new(Vector3.new(i * 0.25, if up then -0.15 else -0.45, -1.16) * kit.S) * CFrame.Angles(0, 0, math.rad(45)),
		})
	end
	return kit.Model
end

-- Conejo de Gomita: conejito translúcido de gomita con orejas largas
function DREAM_BUILDERS.GummyBunny(def)
	local kit = dreamKit(def)
	local gummy = def.Color
	local props = { Material = Enum.Material.Glass, Transparency = 0.2 }
	kit.add("Body", BALL, Vector3.one * 2.0, Vector3.new(0, -0.5, 0), gummy, props)
	kit.add("Head", BALL, Vector3.one * 1.7, Vector3.new(0, 0.95, -0.1), gummy, props)
	for _, side in { -1, 1 } do
		local earPos = Vector3.new(side * 0.4, 2.15, 0)
		kit.add("Ear", CYL, Vector3.new(1.5, 0.5, 0.5), earPos, gummy, {
			Material = Enum.Material.Glass,
			Transparency = 0.2,
			CFrame = CFrame.new(earPos * kit.S) * CFrame.Angles(0, 0, math.rad(90 - side * 12)),
		})
		kit.add("EarTip", BALL, Vector3.one * 0.5, earPos + Vector3.new(side * 0.15, 0.75, 0), gummy, props)
		kit.add("Foot", BALL, Vector3.one * 0.7, Vector3.new(side * 0.55, -1.35, -0.35), gummy, props)
		kit.add("Hand", BALL, Vector3.one * 0.5, Vector3.new(side * 0.75, -0.25, -0.65), gummy, props)
	end
	kit.eyes(1.1, -0.85, 0.35, 0.3)
	kit.blush(0.8, -0.85, 0.6)
	kit.add("Nose", BALL, Vector3.one * 0.22, Vector3.new(0, 0.85, -0.95), Color3.fromRGB(255, 80, 120))
	kit.add("Tail", BALL, Vector3.one * 0.6, Vector3.new(0, -0.6, 1.0), Color3.new(1, 1, 1), props)
	-- Azuquitas pegadas (brillitos)
	for i = 1, 6 do
		local a = i * 1.1
		kit.add("Sugar", BLOCK, Vector3.one * 0.12, Vector3.new(math.cos(a) * 0.9, -0.5 + math.sin(a * 2) * 0.5, math.sin(a) * 0.9), Color3.new(1, 1, 1), {
			Material = Enum.Material.Neon,
		})
	end
	return kit.Model
end

-- Luna de Gelatina: luna creciente de gelatina, dormilona, con estrellitas
function DREAM_BUILDERS.JellyMoon(def)
	local kit = dreamKit(def)
	local jelly = def.Color
	local props = { Material = Enum.Material.Glass, Transparency = 0.25 }
	-- Arco de círculo (radio R) abierto hacia +X: bola grande al centro (la cara) y puntas más chicas
	local R = 1.0
	local function onArc(deg: number)
		local rad = math.rad(deg)
		return Vector3.new(math.cos(rad) * R, math.sin(rad) * R, 0)
	end
	local face = onArc(180)
	kit.add("Body", BALL, Vector3.one * 1.9, face, jelly, props)
	for i, seg in { { 140, 1.55 }, { 220, 1.55 }, { 105, 1.15 }, { 255, 1.15 }, { 75, 0.75 }, { 285, 0.75 } } do
		kit.add("Crescent" .. i, BALL, Vector3.one * seg[2], onArc(seg[1]), jelly, props)
	end
	-- Ojitos cerrados (dormida), chapitas y sonrisita
	for _, side in { -1, 1 } do
		local eyePos = face + Vector3.new(side * 0.35, 0.2, -0.9)
		kit.add("SleepyEye", BLOCK, Vector3.new(0.38, 0.08, 0.08), eyePos, INK, {
			CFrame = CFrame.new(eyePos * kit.S) * CFrame.Angles(0, 0, math.rad(side * -10)),
		})
	end
	kit.blush(face.Y - 0.1, face.Z - 0.86, 0.62, face.X)
	kit.add("Smile", BLOCK, Vector3.new(0.3, 0.07, 0.07), face + Vector3.new(0, -0.3, -0.92), INK)
	-- Gorrito de dormir: bolita blanca en la punta de arriba
	kit.add("NightcapPom", BALL, Vector3.one * 0.45, onArc(75) + Vector3.new(0.1, 0.5, 0), Color3.new(1, 1, 1))
	-- Estrellitas dentro del hueco de la luna
	for i, offset in { Vector3.new(0.75, 0.5, -0.1), Vector3.new(0.95, -0.35, 0), Vector3.new(0.45, -0.05, -0.2) } do
		kit.add("Star" .. i, BLOCK, Vector3.new(0.28, 0.28, 0.1), offset, Color3.fromRGB(255, 255, 200), {
			Material = Enum.Material.Neon,
			CFrame = CFrame.new(offset * kit.S) * CFrame.Angles(0, 0, math.rad(45)),
		})
	end
	return kit.Model
end

-- ===== Sueños de la Etapa 2 (Islas Flotantes) =====

-- Pez Mariposa: pececito con alas de mariposa de colores
function DREAM_BUILDERS.ButterFish(def)
	local kit = dreamKit(def)
	local body = def.Color
	kit.add("Body", BALL, Vector3.one * 1.9, Vector3.new(0, 0, -0.2), body)
	kit.add("Rear", BALL, Vector3.one * 1.3, Vector3.new(0, 0, 0.75), body)
	kit.add("Belly", BALL, Vector3.one * 1.3, Vector3.new(0, -0.35, -0.45), Color3.fromRGB(220, 250, 255))
	-- Aleta de cola (dos placas en V)
	for _, side in { -1, 1 } do
		local pos = Vector3.new(0, side * 0.35, 1.55)
		kit.add("TailFin", BLOCK, Vector3.new(0.1, 0.9, 0.8), pos, Color3.fromRGB(255, 160, 220), {
			CFrame = CFrame.new(pos * kit.S) * CFrame.Angles(math.rad(side * 30), 0, 0),
		})
	end
	-- Alas de mariposa (discos de canto hacia los lados)
	local wingColors = { Color3.fromRGB(255, 120, 200), Color3.fromRGB(255, 190, 90), Color3.fromRGB(180, 120, 255) }
	for _, side in { -1, 1 } do
		kit.add("UpperWing", CYL, Vector3.new(0.08, 1.7, 1.7), Vector3.new(side * 0.95, 0.75, 0.1), wingColors[1], {
			CFrame = CFrame.new(Vector3.new(side * 0.95, 0.75, 0.1) * kit.S) * CFrame.Angles(0, 0, math.rad(side * -35)),
			Transparency = 0.1,
		})
		kit.add("WingSpot", CYL, Vector3.new(0.1, 0.6, 0.6), Vector3.new(side * 1.05, 0.95, 0.1), wingColors[2], {
			CFrame = CFrame.new(Vector3.new(side * 1.05, 0.95, 0.1) * kit.S) * CFrame.Angles(0, 0, math.rad(side * -35)),
			Material = Enum.Material.Neon,
		})
		kit.add("LowerWing", CYL, Vector3.new(0.08, 1.1, 1.1), Vector3.new(side * 0.85, -0.25, 0.45), wingColors[3], {
			CFrame = CFrame.new(Vector3.new(side * 0.85, -0.25, 0.45) * kit.S) * CFrame.Angles(0, 0, math.rad(side * 25)),
			Transparency = 0.1,
		})
	end
	kit.eyes(0.25, -1.0, 0.38, 0.34)
	kit.blush(-0.1, -1.0, 0.62)
	kit.add("Mouth", BALL, Vector3.one * 0.22, Vector3.new(0, -0.2, -1.12), INK)
	return kit.Model
end

-- Cometa Dormilón: bolita de luz calientita con cola brillante, medio dormida
function DREAM_BUILDERS.SleepyComet(def)
	local kit = dreamKit(def)
	kit.add("Body", BALL, Vector3.one * 1.9, Vector3.new(0, 0, 0), def.Color)
	-- Cola: bolitas que se achican, de naranja a blanco, cada vez más transparentes
	local tail = {
		{ 1.5, Color3.fromRGB(255, 170, 80), 0.1 },
		{ 1.2, Color3.fromRGB(255, 210, 110), 0.25 },
		{ 0.95, Color3.fromRGB(255, 235, 160), 0.4 },
		{ 0.7, Color3.fromRGB(255, 250, 220), 0.55 },
		{ 0.5, Color3.fromRGB(255, 255, 255), 0.7 },
	}
	for i, t in tail do
		kit.add("Tail" .. i, BALL, Vector3.one * t[1], Vector3.new(math.sin(i * 0.6) * 0.25, 0.25 * i, 0.75 * i + 0.3), t[2], {
			Material = Enum.Material.Neon,
			Transparency = t[3],
		})
	end
	-- Ojitos dormidos y bostezo
	for _, side in { -1, 1 } do
		local pos = Vector3.new(side * 0.35, 0.2, -0.9)
		kit.add("SleepyEye", BLOCK, Vector3.new(0.36, 0.08, 0.08), pos, INK, {
			CFrame = CFrame.new(pos * kit.S) * CFrame.Angles(0, 0, math.rad(side * -12)),
		})
	end
	kit.blush(-0.05, -0.85, 0.6)
	kit.add("Yawn", BALL, Vector3.one * 0.32, Vector3.new(0, -0.32, -0.88), INK)
	-- Chispitas alrededor
	for i, off in { Vector3.new(1.2, 0.6, -0.2), Vector3.new(-1.1, -0.4, 0.2), Vector3.new(0.9, -0.9, 0.4) } do
		kit.add("Spark" .. i, BLOCK, Vector3.new(0.22, 0.22, 0.1), off, Color3.fromRGB(255, 240, 150), {
			Material = Enum.Material.Neon,
			CFrame = CFrame.new(off * kit.S) * CFrame.Angles(0, 0, math.rad(45)),
		})
	end
	return kit.Model
end

-- Ballena Nube: ballenita esponjosa que echa un chorrito de nubes
function DREAM_BUILDERS.CloudWhale(def)
	local kit = dreamKit(def)
	local body = def.Color
	local belly = Color3.fromRGB(235, 245, 255)
	kit.add("Body", BALL, Vector3.one * 2.4, Vector3.new(0, 0, -0.2), body)
	kit.add("Rear", BALL, Vector3.one * 1.8, Vector3.new(0, 0.1, 1.15), body)
	kit.add("TailBase", BALL, Vector3.one * 1.0, Vector3.new(0, 0.35, 2.05), body)
	kit.add("Belly", BALL, Vector3.one * 1.9, Vector3.new(0, -0.45, -0.35), belly)
	-- Aletas de cola y laterales
	for _, side in { -1, 1 } do
		local fluke = Vector3.new(side * 0.55, 0.55, 2.55)
		kit.add("Fluke", BLOCK, Vector3.new(1.0, 0.15, 0.6), fluke, body, {
			CFrame = CFrame.new(fluke * kit.S) * CFrame.Angles(0, math.rad(side * -25), math.rad(side * 15)),
		})
		local fin = Vector3.new(side * 1.2, -0.55, -0.1)
		kit.add("Flipper", BLOCK, Vector3.new(0.9, 0.15, 0.5), fin, body, {
			CFrame = CFrame.new(fin * kit.S) * CFrame.Angles(0, 0, math.rad(side * -30)),
		})
	end
	kit.eyes(0.3, -1.25, 0.55, 0.32)
	kit.blush(-0.1, -1.25, 0.85)
	kit.add("Smile", BLOCK, Vector3.new(0.5, 0.07, 0.07), Vector3.new(0, -0.25, -1.32), INK)
	-- Chorrito de nubes
	for i = 1, 3 do
		kit.add("Spout" .. i, BALL, Vector3.one * (0.25 + i * 0.05), Vector3.new(0, 1.2 + i * 0.3, -0.3), Color3.new(1, 1, 1))
	end
	for i, off in { Vector3.new(0, 2.4, -0.3), Vector3.new(-0.4, 2.2, -0.2), Vector3.new(0.4, 2.25, -0.4) } do
		kit.add("SpoutCloud" .. i, BALL, Vector3.one * 0.6, off, Color3.new(1, 1, 1))
	end
	return kit.Model
end

function AssetFactory.makeDream(dreamId: string, rarityId: string, hideRarity: boolean?): Model
	local def = Dreams.Dreams[dreamId]
	local rarity = Formulas.getRarity(rarityId) or Dreams.Rarities[1]
	local model = findOverride("Dreams", dreamId, Vector3.one * (def and def.Size or 3), def and def.Yaw)

	if not model and def and DREAM_BUILDERS[dreamId] then
		model = DREAM_BUILDERS[dreamId](def)
		if rarity.Rainbow then
			(model.PrimaryPart :: BasePart).Material = Enum.Material.Neon
		end
	end

	if not model then
		model = Instance.new("Model")
		local size = def and def.Size or 3
		local body = part({
			Name = "Body",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * size,
			Color = def and def.Color or Color3.new(1, 1, 1),
			Material = if rarity.Rainbow then Enum.Material.Neon else Enum.Material.SmoothPlastic,
		})
		body.Parent = model
		model.PrimaryPart = body
		for _, side in { -1, 1 } do
			local eye = part({
				Name = "Eye",
				Shape = Enum.PartType.Ball,
				Size = Vector3.one * size * 0.22,
				Color = Color3.new(0.05, 0.05, 0.1),
				CFrame = body.CFrame * CFrame.new(side * size * 0.2, size * 0.12, -size * 0.42),
			})
			eye.Parent = model
			weld(body, eye)
		end
	end

	local primary = model.PrimaryPart :: BasePart
	local light = Instance.new("PointLight")
	light.Color = rarity.Color
	light.Range = 10
	light.Brightness = 2
	light.Parent = primary

	local lines = { { key = "dream." .. dreamId, color = Color3.new(1, 1, 1) } }
	if not hideRarity then
		table.insert(lines, { key = "rarity." .. rarity.Id, color = rarity.Color })
	end
	AssetFactory.label(primary, 3, lines, GameConfig.Labels.Dream)

	model.Name = "Dream_" .. dreamId
	model:SetAttribute("DreamId", dreamId)
	model:SetAttribute("Rarity", rarity.Id)
	if rarity.Rainbow then
		model:SetAttribute("Rainbow", true) -- el cliente lo anima
	end
	return model
end

-- ===== Pesadillas con diseño propio =====
-- Cada builder recibe la definición y regresa un Model cuyo PrimaryPart es una caja invisible
-- del tamaño de config (así el alcance de atrapada no cambia con el diseño). Frente = -Z.

local NIGHTMARE_BUILDERS = {}

function NIGHTMARE_BUILDERS.StitchedTeddy(def)
	local model = Instance.new("Model")
	local size = def.Size
	local hitbox = part({ Name = "Hitbox", Size = size, Transparency = 1 })
	hitbox.Parent = model
	model.PrimaryPart = hitbox
	local base = hitbox.CFrame

	local fur = def.Color
	local light = Color3.fromRGB(215, 175, 135)
	local dark = Color3.fromRGB(40, 25, 20)
	local s = size.Y / 10 -- escala respecto al diseño original de 10 de alto

	local function add(name: string, shape: Enum.PartType, partSize: Vector3, offset: Vector3, color: Color3, props)
		local p = {
			Name = name,
			Shape = shape,
			Size = partSize * s,
			CFrame = base * CFrame.new(offset * s),
			Color = color,
			Material = Enum.Material.Fabric,
		}
		for k, v in props or {} do
			p[k] = v
		end
		local piece = part(p)
		piece.Parent = model
		weld(hitbox, piece)
		return piece
	end
	local BALL, BLOCK, CYL = Enum.PartType.Ball, Enum.PartType.Block, Enum.PartType.Cylinder

	-- Cuerpo
	for _, x in { -1.8, 1.8 } do
		add("Leg", BALL, Vector3.one * 3.2, Vector3.new(x, -3.6, 0), fur)
		add("Paw", BALL, Vector3.one * 1.6, Vector3.new(x, -4.3, -1.2), light)
	end
	add("Torso", BALL, Vector3.one * 6.5, Vector3.new(0, -1.2, 0), fur)
	add("Belly", BALL, Vector3.one * 3.8, Vector3.new(0, -1.3, -1.9), light)
	for _, x in { -3.4, 3.4 } do
		add("Arm", BALL, Vector3.one * 3, Vector3.new(x, -0.4, -0.3), fur)
	end

	-- Cabeza
	add("Head", BALL, Vector3.one * 5.6, Vector3.new(0, 3.1, 0), fur)
	for _, x in { -2.1, 2.1 } do
		add("Ear", BALL, Vector3.one * 2.2, Vector3.new(x, 5.4, 0.2), fur)
		add("InnerEar", BALL, Vector3.one * 1.2, Vector3.new(x, 5.4, -0.5), light)
	end
	add("Snout", BALL, Vector3.one * 2.4, Vector3.new(0, 2.4, -2.3), light)
	add("Nose", BALL, Vector3.one * 0.9, Vector3.new(0, 2.8, -3.4), dark, { Material = Enum.Material.SmoothPlastic })

	-- Ojos: uno de botón cosido y otro brillante (el creepy)
	add("ButtonEye", CYL, Vector3.new(0.35, 1.3, 1.3), Vector3.new(-1.1, 3.7, -2.45), dark, {
		Material = Enum.Material.SmoothPlastic,
		CFrame = base * CFrame.new(Vector3.new(-1.1, 3.7, -2.45) * s) * CFrame.Angles(0, math.rad(90), 0),
	})
	add("GlowEye", BALL, Vector3.one * 1.1, Vector3.new(1.1, 3.7, -2.35), def.EyeColor, { Material = Enum.Material.Neon })

	-- Costuras
	local stitches = {
		{ Vector3.new(0.4, 4.6, -1.9), 35 },
		{ Vector3.new(0.9, 4.4, -2.0), -35 },
		{ Vector3.new(-0.6, -0.6, -3.15), 20 },
		{ Vector3.new(-0.1, -1.1, -3.25), -20 },
		{ Vector3.new(0.4, -1.6, -3.2), 20 },
	}
	for i, st in stitches do
		add("Stitch" .. i, BLOCK, Vector3.new(0.18, 0.18, 1.2), st[1], dark, {
			Material = Enum.Material.SmoothPlastic,
			CFrame = base * CFrame.new(st[1] * s) * CFrame.Angles(0, math.rad(90), math.rad(st[2])),
		})
	end

	-- Boca cosida
	add("Mouth", BLOCK, Vector3.new(1.4, 0.15, 0.15), Vector3.new(0, 1.8, -2.9), dark, { Material = Enum.Material.SmoothPlastic })

	return model
end

-- Kit genérico para pesadillas: hitbox invisible + piezas soldadas (diseño a escala "Height" de referencia)
local function nightmareKit(def, designHeight: number)
	local model = Instance.new("Model")
	local hitbox = part({ Name = "Hitbox", Size = def.Size, Transparency = 1 })
	hitbox.Parent = model
	model.PrimaryPart = hitbox
	local s = def.Size.Y / designHeight
	local kit = { Model = model, S = s }
	function kit.add(name: string, shape: Enum.PartType, size: Vector3, offset: Vector3, color: Color3, props, rotation: CFrame?)
		local p = {
			Name = name,
			Shape = shape,
			Size = size * s,
			CFrame = CFrame.new(offset * s) * (rotation or CFrame.identity),
			Color = color,
			Material = Enum.Material.SmoothPlastic,
		}
		for k, v in props or {} do
			p[k] = v
		end
		local piece = part(p)
		piece.Parent = model
		weld(hitbox, piece)
		return piece
	end
	return kit
end

-- Cuervo de Tormenta: cuervo gordo con alas abiertas, ojos eléctricos y su nubecita con rayos
function NIGHTMARE_BUILDERS.StormCrow(def)
	local kit = nightmareKit(def, 7)
	local add = kit.add
	local BALL, BLOCK, CYL = Enum.PartType.Ball, Enum.PartType.Block, Enum.PartType.Cylinder
	local feathers = def.Color
	local sheen = Color3.fromRGB(70, 80, 120)
	local beak = Color3.fromRGB(255, 200, 60)
	local legs = Color3.fromRGB(240, 150, 50)

	-- Cuerpo y cabeza
	add("Body", BALL, Vector3.one * 5.4, Vector3.new(0, -0.6, 0.3), feathers)
	add("Chest", BALL, Vector3.one * 3.6, Vector3.new(0, -0.8, -1.4), sheen)
	add("Head", BALL, Vector3.one * 3.6, Vector3.new(0, 1.7, -1.9), feathers)
	-- Pico (dos partes)
	add("BeakTop", BLOCK, Vector3.new(1.1, 0.55, 1.8), Vector3.new(0, 1.55, -4.0), beak)
	add("BeakBottom", BLOCK, Vector3.new(0.8, 0.35, 1.3), Vector3.new(0, 1.1, -3.75), Color3.fromRGB(230, 170, 40))
	-- Ojos eléctricos y cejas enojadas
	for _, side in { -1, 1 } do
		add("Eye", BALL, Vector3.one * 0.85, Vector3.new(side * 0.85, 2.15, -3.45), def.EyeColor, { Material = Enum.Material.Neon })
		add("Brow", BLOCK, Vector3.new(1.1, 0.22, 0.25), Vector3.new(side * 0.8, 2.75, -3.45), Color3.fromRGB(20, 20, 30), nil,
			CFrame.Angles(0, 0, math.rad(side * 22)))
	end
	-- Alas abiertas con plumas en la punta
	for _, side in { -1, 1 } do
		add("Wing", BLOCK, Vector3.new(4.2, 0.45, 3.0), Vector3.new(side * 3.9, 0.4, 0.4), feathers, nil, CFrame.Angles(0, 0, math.rad(side * 18)))
		for f = 1, 3 do
			add("WingFeather", BLOCK, Vector3.new(1.6, 0.35, 0.8), Vector3.new(side * (5.6 + f * 0.25), 0.95 + f * 0.1, -0.6 + f * 0.75), sheen, nil,
				CFrame.Angles(0, math.rad(side * -10 * f), math.rad(side * 24)))
		end
	end
	-- Cola en abanico
	for i = -1, 1 do
		add("Tail", BLOCK, Vector3.new(0.9, 0.3, 2.4), Vector3.new(i * 0.8, -0.5, 3.5), feathers, nil, CFrame.Angles(math.rad(-20), math.rad(i * 18), 0))
	end
	-- Patas
	for _, side in { -1, 1 } do
		add("Leg", CYL, Vector3.new(1.4, 0.35, 0.35), Vector3.new(side * 0.9, -3.4, -0.2), legs, nil, CFrame.Angles(0, 0, math.rad(90)))
		add("Foot", BLOCK, Vector3.new(0.9, 0.2, 1.0), Vector3.new(side * 0.9, -4.1, -0.5), legs)
	end
	-- Nubecita de tormenta sobre la cabeza con rayitos
	local cloud = Color3.fromRGB(90, 95, 115)
	for i, off in { Vector3.new(0, 4.6, -1.4), Vector3.new(-1.1, 4.4, -1.2), Vector3.new(1.1, 4.4, -1.3), Vector3.new(0.4, 5.1, -0.9) } do
		add("StormCloud" .. i, BALL, Vector3.one * (if i == 1 then 1.8 else 1.4), off, cloud)
	end
	for i, bolt in { { Vector3.new(-0.5, 3.6, -1.5), 25 }, { Vector3.new(-0.2, 3.1, -1.5), -25 }, { Vector3.new(0.6, 3.7, -1.3), -25 } } do
		add("Bolt" .. i, BLOCK, Vector3.new(0.18, 0.75, 0.18), bolt[1], Color3.fromRGB(255, 255, 120), { Material = Enum.Material.Neon }, CFrame.Angles(0, 0, math.rad(bolt[2])))
	end
	return kit.Model
end

function AssetFactory.makeNightmare(nightmareId: string): Model
	local def = Nightmares[nightmareId]
	local model = findOverride("Nightmares", nightmareId, def and def.Size or Vector3.new(8, 10, 8), AssetFactory.YawOverrides[nightmareId] or (def and def.Yaw))

	if not model and def and NIGHTMARE_BUILDERS[nightmareId] then
		model = NIGHTMARE_BUILDERS[nightmareId](def)
	end

	if not model then
		model = Instance.new("Model")
		local size = def and def.Size or Vector3.new(8, 10, 8)
		local body = part({
			Name = "Body",
			Size = size,
			Color = def and def.Color or Color3.new(0.2, 0.2, 0.2),
			Material = Enum.Material.Fabric,
		})
		body.Parent = model
		model.PrimaryPart = body
		for _, side in { -1, 1 } do
			local eye = part({
				Name = "Eye",
				Size = Vector3.new(size.X * 0.18, size.Y * 0.1, 0.4),
				Color = def and def.EyeColor or Color3.new(1, 0, 0),
				Material = Enum.Material.Neon,
				CFrame = body.CFrame * CFrame.new(side * size.X * 0.22, size.Y * 0.25, -size.Z / 2 - 0.1),
			})
			eye.Parent = model
			weld(body, eye)
		end
	end

	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
		end
	end

	local primary = model.PrimaryPart :: BasePart
	local sizeY = primary.Size.Y
	AssetFactory.label(primary, sizeY / 2 + 2, {
		{ key = "nightmare." .. nightmareId, color = Color3.fromRGB(255, 90, 110) },
	}, GameConfig.Labels.Nightmare)

	model.Name = "Nightmare_" .. nightmareId
	model:SetAttribute("NightmareId", nightmareId)
	return model
end

return AssetFactory
