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

function AssetFactory.makeDream(dreamId: string, rarityId: string, hideRarity: boolean?): Model
	local def = Dreams.Dreams[dreamId]
	local rarity = Formulas.getRarity(rarityId) or Dreams.Rarities[1]
	local model = findOverride("Dreams", dreamId)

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
