-- Nido de Etapa: pesadilla dormida visible, sueño en exhibición y panel flotante con info.
-- El flotado/giro y el color verde/rojo de la velocidad recomendada los hace el cliente (WorldController).
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Formulas = require(Shared.Formulas)
local Format = require(Shared.Format)

local AssetFactory = require(Shared.AssetFactory)

local NestService = {}

local Nest = GameConfig.Nest

local function textLabel(parent: Instance, order: number, key: string, args, color: Color3, height: number)
	local label = Instance.new("TextLabel")
	label.Name = "Line" .. order
	label.LayoutOrder = order
	label.BackgroundTransparency = 1
	label.Size = UDim2.new(1, 0, 0, height)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.4
	label.Text = key
	label:SetAttribute("LocKey", key)
	if args then
		label:SetAttribute("LocArgs", HttpService:JSONEncode(args))
	end
	label.Parent = parent
	return label
end

-- Pesadilla dormida detrás del nido, mirando hacia la entrada
local function buildIdleNightmare(worldInfo)
	local world = worldInfo.Config
	local model = AssetFactory.makeNightmare(world.NightmareId)
	local primary = model.PrimaryPart :: BasePart
	local size = primary.Size
	local nestRadius = GameConfig.Layout.NestSize.Z / 2
	local pos = worldInfo.NestPosition
		+ Vector3.new(0, size.Y / 2 + GameConfig.Chase.HoverHeight, nestRadius + size.Z / 2 + Nest.IdleGap)
	local pivot = CFrame.lookAt(pos, pos - Vector3.new(0, 0, 1))
	model:PivotTo(pivot)
	model.Name = "Idle_" .. world.NightmareId
	model:SetAttribute("IdleWorldId", world.Id)
	model:AddTag("Bob")

	-- "Zzz" flotando encima
	local gui = Instance.new("BillboardGui")
	gui.Name = "Sleeping"
	gui.Size = UDim2.fromScale(6, 3)
	gui.StudsOffset = Vector3.new(size.X / 2, size.Y / 2 + 4, 0)
	gui.LightInfluence = 0
	gui.MaxDistance = GameConfig.Labels.Nightmare
	local z = Instance.new("TextLabel")
	z.BackgroundTransparency = 1
	z.Size = UDim2.fromScale(1, 1)
	z.Font = Enum.Font.FredokaOne
	z.TextScaled = true
	z.Text = "z Z z"
	z.TextColor3 = Color3.fromRGB(190, 200, 255)
	z.TextStrokeTransparency = 0.3
	z.Parent = gui
	gui.Adornee = primary
	gui.Parent = primary

	model.Parent = worldInfo.Folder
	worldInfo.IdlePivot = pivot
	worldInfo.IdleModel = model
end

-- Sueño en exhibición sobre el nido, rotando entre los sueños de la etapa
local function startShowcase(worldInfo)
	local world = worldInfo.Config
	local anchor = CFrame.new(worldInfo.NestPosition + Vector3.new(0, Nest.ShowcaseHeight, 0))
	local index = 0
	local current: Model? = nil
	task.spawn(function()
		while worldInfo.Folder.Parent do
			index = index % #world.Dreams + 1
			local model = AssetFactory.makeDream(world.Dreams[index], "Common", true)
			model:PivotTo(anchor)
			model.Name = "Showcase"
			model:AddTag("Spin")
			model.Parent = worldInfo.Folder
			if current then
				current:Destroy()
			end
			current = model
			task.wait(Nest.ShowcaseSeconds)
		end
	end)
end

-- Panel flotante con la info de la pesadilla
local function buildPanel(worldInfo)
	local world = worldInfo.Config
	local index = worldInfo.Index
	local pos = worldInfo.NestPosition + Nest.PanelOffset
	-- De frente a la entrada (-Z), girado PanelYaw grados hacia el centro del camino
	local towardCenter = if pos.X < worldInfo.NestPosition.X then -1 else 1
	local facing = CFrame.lookAt(pos, pos - Vector3.new(0, 0, 1)) * CFrame.Angles(0, math.rad(Nest.PanelYaw or 0) * towardCenter, 0)

	local panel = Instance.new("Part")
	panel.Name = "InfoPanel"
	panel.Anchored = true
	panel.CanCollide = false
	panel.CanQuery = false
	panel.CanTouch = false
	panel.Size = Nest.PanelSize
	panel.CFrame = facing
	panel.Color = Nest.PanelColor
	panel.Material = Enum.Material.Glass
	panel.Transparency = Nest.PanelTransparency
	panel:AddTag("Bob")

	local glow = Instance.new("SelectionBox")
	glow.Adornee = panel
	glow.Color3 = world.Theme.Props[1]
	glow.LineThickness = 0.08
	glow.SurfaceTransparency = 1
	glow.Parent = panel

	local light = Instance.new("PointLight")
	light.Color = world.Theme.Props[1]
	light.Range = 14
	light.Brightness = 1.5
	light.Parent = panel

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = Nest.PanelPixelsPerStud
	gui.LightInfluence = 0
	gui.Parent = panel

	local frame = Instance.new("Frame")
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.fromScale(1, 1)
	frame.Parent = gui
	local padding = Instance.new("UIPadding")
	for _, prop in { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" } do
		(padding :: any)[prop] = UDim.new(0.05, 0)
	end
	padding.Parent = frame
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Padding = UDim.new(0.015, 0)
	list.Parent = frame

	-- Las alturas de texto están pensadas para un panel de 11 de alto; se escalan al tamaño real
	local px = Nest.PanelPixelsPerStud
	local scale = Nest.PanelSize.Y / 11
	local function h(studs: number)
		return math.floor(studs * scale * px)
	end

	textLabel(frame, 1, "ui.stageSign", { n = index, world = "world." .. world.Id }, Color3.fromRGB(200, 190, 255), h(0.9))
	textLabel(frame, 2, "nightmare." .. world.NightmareId, nil, Nest.DangerColor, h(1.6))
	textLabel(frame, 3, "panel.nightmareSpeed", { speed = world.NightmareSpeed }, Color3.new(1, 1, 1), h(0.9))
	local recommended = Formulas.recommendedSpeed(index)
	local rec = textLabel(frame, 4, "panel.recommended", { speed = recommended }, Nest.SafeColor, h(1.1))
	rec:SetAttribute("RecommendedSpeed", recommended)
	rec:AddTag("SpeedCheck")
	textLabel(frame, 5, "panel.income", { mult = Format.number(world.Multiplier) }, Color3.fromRGB(255, 220, 120), h(0.9))
	textLabel(frame, 6, "panel.dreams", nil, Color3.fromRGB(190, 220, 255), h(0.8))
	for i, dreamId in world.Dreams do
		textLabel(frame, 6 + i, "dream." .. dreamId, nil, Color3.new(1, 1, 1), h(0.75))
	end

	panel.Parent = worldInfo.Folder
	worldInfo.Panel = panel
end

local worldsByIndex = {}

-- Vuelve a crear la pesadilla dormida de una etapa (p. ej. tras girarla desde el panel 🛠)
function NestService.rebuildIdle(index: number)
	local worldInfo = worldsByIndex[index]
	if not worldInfo then
		return
	end
	if worldInfo.IdleModel then
		worldInfo.IdleModel:Destroy()
	end
	buildIdleNightmare(worldInfo)
end

function NestService.init(map)
	worldsByIndex = map.Worlds
	for _, worldInfo in map.Worlds do
		buildIdleNightmare(worldInfo)
		startShowcase(worldInfo)
		buildPanel(worldInfo)
	end
end

return NestService
