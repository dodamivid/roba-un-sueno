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

local function findOverride(category: string, id: string): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local folder = assets and assets:FindFirstChild(category)
	local model = folder and folder:FindFirstChild(id)
	if model and model:IsA("Model") then
		local clone = model:Clone()
		if not clone.PrimaryPart then
			clone.PrimaryPart = clone:FindFirstChildWhichIsA("BasePart", true)
		end
		return clone
	end
	return nil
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

function AssetFactory.makeDream(dreamId: string, rarityId: string, hideRarity: boolean?): Model
	local def = Dreams.Dreams[dreamId]
	local rarity = Formulas.getRarity(rarityId) or Dreams.Rarities[1]
	local model = findOverride("Dreams", dreamId)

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

function AssetFactory.makeNightmare(nightmareId: string): Model
	local def = Nightmares[nightmareId]
	local model = findOverride("Nightmares", nightmareId)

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
