-- Renacer + presumir velocidad:
--   * Renacer: con ⚡ suficiente vuelves a ⚡0 y 💤 inicial (conservas cama, frascos y sueños)
--     y dormir te da más velocidad para siempre (Formulas.rebirthMultiplier).
--   * Encima de la cabeza: título según renacimientos + ⚡ y 🔁.
--   * Estela al correr con el color de tu título.
--   * Lobby: tablero con el top de renacimientos (OrderedDataStore, todos los servidores) y altar de renacer.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Formulas = require(Shared.Formulas)
local Format = require(Shared.Format)
local Cosmetics = require(Shared.Config.Cosmetics)

local DataService = require(script.Parent.DataService)
local StealService = require(script.Parent.StealService)
local BedService = require(script.Parent.BedService)
local PlotService = require(script.Parent.PlotService)

local RebirthService = {}

local notify: (Player, string, any?) -> () = function() end
local rankStore: OrderedDataStore? = nil
local boardList: Frame? = nil
local nameCache: { [number]: string } = {}

local FONT = Enum.Font.FredokaOne

-- ===== Renacer =====

function RebirthService.rebirth(player: Player): boolean
	local cfg = GameConfig.Rebirth
	local data = DataService.get(player)
	if not (cfg.Enabled and data) then
		return false
	end
	if StealService.isCarrying(player) then
		notify(player, "notify.rebirthCarrying")
		return false
	end
	local need = Formulas.rebirthCost(data.Rebirths or 0)
	if data.Speed < need then
		notify(player, "notify.rebirthNotReady", { need = need })
		return false
	end
	BedService.stop(player)
	local gain = DataService.passValue(player, "RebirthMultiplier", 1)
	DataService.update(player, function(d)
		d.Rebirths = (d.Rebirths or 0) + gain
		d.Speed = 0
		d.Zzz = GameConfig.Player.StartingZzz
		-- también se reinician la cama y los sueños (conservas frascos comprados, pases, almohadas y estelas)
		d.BedLevel = 0
		d.Jars = {}
	end)
	local rebirths = data.Rebirths
	notify(player, "notify.rebirth", { n = rebirths, mult = Formulas.rebirthMultiplier(rebirths) })
	-- Directo a tu cama, ya dormido, para empezar a ganar velocidad con el nuevo bonus
	PlotService.refresh(player) -- vacía los frascos en tu cuarto
	BedService.sendToBed(player)
	if rankStore then
		task.spawn(pcall, function()
			(rankStore :: OrderedDataStore):SetAsync(tostring(player.UserId), rebirths)
		end)
	end
	return true
end

-- ===== Cabeza y estela =====

local function label(parent: Instance, y: number, h: number, color: Color3, locKey: string?): TextLabel
	local l = Instance.new("TextLabel")
	if locKey then
		l:SetAttribute("LocKey", locKey)
	end
	l.BackgroundTransparency = 1
	l.Position = UDim2.fromScale(0, y)
	l.Size = UDim2.fromScale(1, h)
	l.Font = FONT
	l.TextScaled = true
	l.TextColor3 = color
	l.TextStrokeTransparency = 0.2
	l.Parent = parent
	return l
end

function RebirthService.refreshOverhead(player: Player)
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	if not head then
		return
	end
	local gui = head:FindFirstChild("Overhead")
	if not gui then
		return
	end
	local rebirths = player:GetAttribute("Rebirths") or 0
	local speed = player:GetAttribute("Speed") or 0
	local title = Formulas.rebirthTitle(rebirths)
	local titleLabel = gui:FindFirstChild("Title") :: TextLabel
	titleLabel:SetAttribute("LocKey", title.Key) -- el cliente lo traduce
	titleLabel.TextColor3 = title.Color
	local stats = gui:FindFirstChild("Stats") :: TextLabel
	stats.Text = (if DataService.hasPass(player, "VIP") then "💎 VIP   " else "")
		.. "⚡ " .. Format.number(math.floor(speed))
		.. (if rebirths > 0 then "   🔁 " .. rebirths else "")

	local root = character:FindFirstChild("HumanoidRootPart")
	local trail = root and root:FindFirstChild("SpeedTrail") :: Trail?
	if trail then
		-- Estela equipada (tienda) o, si no traes, la del color de tu título
		local data = DataService.get(player)
		local equippedId = data and data.Equipped and data.Equipped.Trail
		local equipped = equippedId and Cosmetics.Trail[equippedId]
		if equipped then
			local colors = equipped.Colors
			local keys = {}
			for i, c in colors do
				table.insert(keys, ColorSequenceKeypoint.new(if #colors == 1 then 0 else (i - 1) / (#colors - 1), c))
			end
			if #keys == 1 then
				table.insert(keys, ColorSequenceKeypoint.new(1, colors[1]))
			end
			trail.Color = ColorSequence.new(keys)
			trail.LightEmission = 1
		else
			trail.Color = ColorSequence.new(title.Color, Color3.new(1, 1, 1))
			trail.LightEmission = 0.6
		end
		trail.Enabled = equipped ~= nil or speed >= GameConfig.Rebirth.TrailMinSpeed or rebirths > 0
		trail.Lifetime = math.clamp(0.15 + speed / 400, 0.15, 0.5)
	end
end

local function setupCharacter(player: Player, character: Model)
	local head = character:WaitForChild("Head", 10)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not (head and root) then
		return
	end
	-- Ocultamos el nombre de Roblox y lo ponemos nosotros arriba del título
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "Overhead"
	gui.Size = UDim2.fromScale(7, 2.7)
	gui.StudsOffset = Vector3.new(0, 3.6, 0)
	gui.MaxDistance = 90
	gui.LightInfluence = 0
	local name = label(gui, 0, 0.34, Color3.new(1, 1, 1))
	name.Name = "PlayerName"
	name.Text = player.DisplayName
	local title = label(gui, 0.34, 0.33, Color3.new(1, 1, 1))
	title.Name = "Title"
	-- LocKey antes de meterlo al mundo: el cliente lo traduce al detectarlo
	local t = Formulas.rebirthTitle(player:GetAttribute("Rebirths") or 0)
	title:SetAttribute("LocKey", t.Key)
	title.TextColor3 = t.Color
	local stats = label(gui, 0.67, 0.33, Color3.fromRGB(255, 230, 120))
	stats.Name = "Stats"
	gui.Parent = head

	local top = Instance.new("Attachment")
	top.Name = "TrailTop"
	top.Position = Vector3.new(0, 0.9, 0)
	top.Parent = root
	local bottom = Instance.new("Attachment")
	bottom.Name = "TrailBottom"
	bottom.Position = Vector3.new(0, -0.9, 0)
	bottom.Parent = root
	local trail = Instance.new("Trail")
	trail.Name = "SpeedTrail"
	trail.Attachment0 = top
	trail.Attachment1 = bottom
	trail.LightEmission = 0.6
	trail.FaceCamera = true
	trail.MinLength = 0.2
	trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
	trail.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.2) })
	trail.Enabled = false
	trail.Parent = root

	RebirthService.refreshOverhead(player)
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character)
		setupCharacter(player, character)
	end)
	if player.Character then
		task.spawn(setupCharacter, player, player.Character)
	end
	local last = 0
	player.AttributeChanged:Connect(function(name)
		if name == "Rebirths" then
			RebirthService.refreshOverhead(player)
		elseif name == "Speed" then
			-- la velocidad cambia cada segundo al dormir: refresco ligero
			local now = os.clock()
			if now - last > 0.5 then
				last = now
				RebirthService.refreshOverhead(player)
			end
		end
	end)
end

-- ===== Lobby: tablero y altar =====

local function surface(part: BasePart, ppS: number): SurfaceGui
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = ppS
	gui.LightInfluence = 0
	gui.Parent = part
	return gui
end

local function newPart(parent: Instance, props): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CastShadow = false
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

local function buildBoard(folder: Instance)
	local cfg = GameConfig.Leaderboard
	local base = GameConfig.Layout.Origin + cfg.Position
	-- mira hacia los cuartos (-Z) para que lo veas al salir
	local facing = CFrame.lookAt(base, base - Vector3.new(0, 0, 1))
	for _, side in { -1, 1 } do
		newPart(folder, { Name = "BoardPost", Size = Vector3.new(0.8, 6, 0.8), CFrame = facing * CFrame.new(side * 7.5, 3, 0), Color = Color3.fromRGB(60, 50, 100), Material = Enum.Material.Metal })
	end
	local board = newPart(folder, {
		Name = "Leaderboard",
		Size = Vector3.new(16, 13, 0.6),
		CFrame = facing * CFrame.new(0, 12.5, 0),
		Color = Color3.fromRGB(30, 24, 60),
		Material = Enum.Material.SmoothPlastic,
	})
	local frame = newPart(folder, { Name = "BoardFrame", Size = Vector3.new(16.8, 13.8, 0.4), CFrame = facing * CFrame.new(0, 12.5, 0.2), Color = Color3.fromRGB(255, 210, 90), Material = Enum.Material.Neon })
	frame.CanCollide = false
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 210, 120)
	light.Range = 18
	light.Brightness = 1
	light.Parent = board

	local gui = surface(board, 40)
	local root = Instance.new("Frame")
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.Parent = gui
	label(root, 0.02, 0.12, Color3.fromRGB(255, 220, 100), "board.title")
	local list = Instance.new("Frame")
	list.BackgroundTransparency = 1
	list.Position = UDim2.fromScale(0.05, 0.16)
	list.Size = UDim2.fromScale(0.9, 0.82)
	list.Parent = root
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0.01, 0)
	layout.Parent = list
	boardList = list
end

local function buildAltar(folder: Instance)
	local base = GameConfig.Layout.Origin + GameConfig.RebirthAltar.Position
	local purple = Color3.fromRGB(190, 120, 255)
	newPart(folder, { Name = "AltarBase", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, 10, 10), CFrame = CFrame.new(base + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(70, 55, 130), Material = Enum.Material.Marble })
	newPart(folder, { Name = "AltarRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 10.8, 10.8), CFrame = CFrame.new(base + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = purple, Material = Enum.Material.Neon, CanCollide = false })
	newPart(folder, { Name = "AltarPillar", Shape = Enum.PartType.Cylinder, Size = Vector3.new(4, 2.4, 2.4), CFrame = CFrame.new(base + Vector3.new(0, 3.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(90, 70, 160), Material = Enum.Material.Marble })
	local orb = newPart(folder, { Name = "RebirthOrb", Shape = Enum.PartType.Ball, Size = Vector3.one * 3.2, CFrame = CFrame.new(base + Vector3.new(0, 7, 0)), Color = purple, Material = Enum.Material.Neon, CanCollide = false })
	orb:AddTag("Bob")
	local light = Instance.new("PointLight")
	light.Color = purple
	light.Range = 20
	light.Brightness = 2
	light.Parent = orb
	local sparkles = Instance.new("Sparkles")
	sparkles.SparkleColor = purple
	sparkles.Parent = orb

	local sign = Instance.new("BillboardGui")
	sign.Size = UDim2.fromScale(14, 2.4)
	sign.StudsOffset = Vector3.new(0, 4, 0)
	sign.MaxDistance = GameConfig.Labels.Sign
	sign.LightInfluence = 0
	label(sign, 0, 1, Color3.fromRGB(230, 200, 255), "altar.title")
	sign.Parent = orb

	-- El prompt abre el panel de renacer en el cliente (RebirthController)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "RebirthPrompt"
	prompt.ActionText = "Rebirth"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("LocKey", "prompt.rebirth")
	prompt.Parent = orb
end

local function nameFor(userId: number): string
	if nameCache[userId] then
		return nameCache[userId]
	end
	local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, userId)
	nameCache[userId] = if ok and name then name else ("#" .. userId)
	return nameCache[userId]
end

local function renderBoard(entries)
	local list = boardList
	if not list then
		return
	end
	for _, child in list:GetChildren() do
		if child:IsA("TextLabel") then
			child:Destroy()
		end
	end
	if #entries == 0 then
		local empty = label(list, 0, 0.1, Color3.fromRGB(200, 190, 240), "board.empty")
		empty.Size = UDim2.fromScale(1, 0.1)
		return
	end
	local medals = { "🥇", "🥈", "🥉" }
	for i, e in entries do
		local row = label(list, 0, 0.09, if i <= 3 then Color3.fromRGB(255, 225, 120) else Color3.fromRGB(235, 230, 255))
		row.Size = UDim2.fromScale(1, 0.088)
		row.LayoutOrder = i
		row.TextXAlignment = Enum.TextXAlignment.Left
		row.Text = (medals[i] or ("  " .. i .. ".")) .. "  " .. e.Name .. "  —  🔁 " .. e.Value
	end
end

local function refreshBoard()
	local cfg = GameConfig.Leaderboard
	local entries = {}
	local ok = false
	if rankStore then
		ok = pcall(function()
			local pages = (rankStore :: OrderedDataStore):GetSortedAsync(false, cfg.Size)
			for _, item in pages:GetCurrentPage() do
				if item.value > 0 then
					table.insert(entries, { Name = nameFor(tonumber(item.key) or 0), Value = item.value })
				end
			end
		end)
	end
	if not ok then
		-- Sin DataStore (Studio sin API): top de este servidor
		entries = {}
		for _, player in Players:GetPlayers() do
			local data = DataService.get(player)
			if data and (data.Rebirths or 0) > 0 then
				table.insert(entries, { Name = player.Name, Value = data.Rebirths })
			end
		end
		table.sort(entries, function(a, b)
			return a.Value > b.Value
		end)
		while #entries > cfg.Size do
			table.remove(entries)
		end
	end
	renderBoard(entries)
end

function RebirthService.init(map, notifyFn)
	notify = notifyFn
	local ok, store = pcall(DataStoreService.GetOrderedDataStore, DataStoreService, GameConfig.Leaderboard.StoreName)
	if ok then
		rankStore = store
	end

	local folder = Instance.new("Folder")
	folder.Name = "Rebirth"
	folder.Parent = map.Folder
	buildBoard(folder)
	buildAltar(folder)

	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end

	-- Al entrar, sube tu marca al top (por si renaciste en otro servidor sin que se guardara)
	DataService.Loaded:Connect(function(player)
		local data = DataService.get(player)
		RebirthService.refreshOverhead(player)
		if rankStore and data and (data.Rebirths or 0) > 0 then
			task.spawn(pcall, function()
				(rankStore :: OrderedDataStore):SetAsync(tostring(player.UserId), data.Rebirths)
			end)
		end
	end)

	task.spawn(function()
		task.wait(5)
		while true do
			refreshBoard()
			task.wait(GameConfig.Leaderboard.RefreshSeconds)
		end
	end)
end

return RebirthService
