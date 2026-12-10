-- Robar sueños del nido, persecución de la pesadilla y depósito en tu cuarto.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)

local DataService = require(script.Parent.DataService)
local PlotService = require(script.Parent.PlotService)
local BedService = require(script.Parent.BedService)
local AssetFactory = require(Shared.AssetFactory)

local StealService = {}

local rng = Random.new()
local chases: { [Player]: any } = {}
local notify: (Player, string, any?) -> () = function() end
local Formulas = require(Shared.Formulas)
local Nightmares = require(Shared.Config.Nightmares)
local Audio = require(Shared.Config.Audio)
local safeLineZ: number? = nil
local effect: (Player, string, any?) -> () = function() end

local function setCarryingAttr(player: Player, carrying)
	if carrying then
		player:SetAttribute("Carrying", HttpService:JSONEncode({ Dream = carrying.Dream, Rarity = carrying.Rarity, World = carrying.World }))
	else
		player:SetAttribute("Carrying", "")
	end
end

local function attachToHead(model: Model, character: Model): boolean
	local head = character:FindFirstChild("Head") :: BasePart?
	local primary = model.PrimaryPart
	if not (head and primary) then
		return false
	end
	model:PivotTo(head.CFrame * CFrame.new(0, 4, 0))
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = false
			d.Massless = true
			if d ~= primary and not d:FindFirstChildOfClass("WeldConstraint") then
				local w = Instance.new("WeldConstraint")
				w.Part0 = primary
				w.Part1 = d
				w.Parent = d
			end
		end
	end
	local w = Instance.new("WeldConstraint")
	w.Part0 = head
	w.Part1 = primary
	w.Parent = primary
	model.Parent = character
	return true
end

-- Al despertar: "rugido" (crece y regresa), "!" rojo, ojos que alumbran y estela de partículas
local function wakeUp(nightmare: Model, nightmareId: string)
	local primary = nightmare.PrimaryPart
	if not primary then
		return
	end
	local def = Nightmares[nightmareId]
	local eyeColor = def and def.EyeColor or Color3.fromRGB(255, 60, 60)
	local anim = GameConfig.Chase.Animation

	local light = Instance.new("PointLight")
	light.Color = eyeColor
	light.Range = 18
	light.Brightness = 2
	light.Parent = primary

	local trail = Instance.new("ParticleEmitter")
	trail.Color = ColorSequence.new(eyeColor)
	trail.LightEmission = 0.8
	trail.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 0) })
	trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	trail.Lifetime = NumberRange.new(0.5, 0.9)
	trail.Rate = 35
	trail.Speed = NumberRange.new(1, 3)
	trail.SpreadAngle = Vector2.new(180, 180)
	trail.Parent = primary

	local alert = Instance.new("BillboardGui")
	alert.Name = "Alert"
	alert.Size = UDim2.fromScale(3, 3)
	alert.StudsOffset = Vector3.new(0, primary.Size.Y / 2 + 5, 0)
	alert.AlwaysOnTop = true
	alert.LightInfluence = 0
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Size = UDim2.fromScale(1, 1)
	text.Font = Enum.Font.FredokaOne
	text.TextScaled = true
	text.Text = "!"
	text.TextColor3 = Color3.fromRGB(255, 60, 60)
	text.TextStrokeTransparency = 0
	text.Parent = alert
	alert.Adornee = primary
	alert.Parent = primary

	-- Rugido: crece rápido y regresa
	task.spawn(function()
		local base = nightmare:GetScale() -- los modelos generados ya vienen escalados
		local steps = 8
		for i = 1, steps do
			if not nightmare.Parent then
				return
			end
			local t = i / steps
			local scale = 1 + math.sin(t * math.pi) * (anim.RoarScale - 1)
			nightmare:ScaleTo(base * scale)
			task.wait(anim.RoarSeconds / steps)
		end
		if nightmare.Parent then
			nightmare:ScaleTo(base)
		end
	end)
end

local function removeNightmare(chase)
	if chase.Nightmare then
		chase.Nightmare:Destroy()
		chase.Nightmare = nil
	end
end

local function endChase(player: Player)
	local chase = chases[player]
	if not chase then
		return
	end
	removeNightmare(chase)
	if chase.Model then
		chase.Model:Destroy()
	end
	chases[player] = nil
	local session = DataService.getSession(player)
	if session then
		session.Carrying = nil
	end
	if player.Parent then
		setCarryingAttr(player, nil)
		player:SetAttribute("ChasedWorld", nil)
	end
end

-- Te atraparon: el cliente hace fundido a negro y te lleva a tu cuarto
local function sendHome(player: Player)
	local chaseCfg = GameConfig.Chase
	if not chaseCfg.SendHome then
		return
	end
	local home = PlotService.homeCFrame(player)
	if home then
		effect(player, "SendHome", { CFrame = home, Delay = chaseCfg.SendHomeDelay, Fade = chaseCfg.FadeSeconds })
	end
end

local function onSteal(player: Player, worldInfo)
	local session = DataService.getSession(player)
	local data = DataService.get(player)
	local character = player.Character
	if not (session and data and character and PlotService.getPlot(player)) then
		return
	end
	local world = worldInfo.Config
	if session.Carrying then
		notify(player, "notify.alreadyCarrying")
		return
	end
	if chases[player] then
		notify(player, "notify.ambushed")
		return
	end
	if not DataService.isUnlocked(player, world.Id) then
		notify(player, "notify.worldLocked")
		return
	end
	if #data.Jars >= DataService.effectiveJarSlots(player) then
		notify(player, "notify.jarsFull")
		return
	end

	local dreamId = world.Dreams[rng:NextInteger(1, #world.Dreams)]
	local rarityId = Formulas.rollRarity(rng)
	local model = AssetFactory.makeDream(dreamId, rarityId)
	if not attachToHead(model, character) then
		model:Destroy()
		return
	end

	local safe = false
	if data.Shields > 0 then
		safe = true
		DataService.update(player, function(d)
			d.Shields -= 1
		end)
	end

	local nightmare = AssetFactory.makeNightmare(world.NightmareId)
	-- Arranca exactamente donde duerme la pesadilla del nido (el cliente oculta la dormida al ladrón)
	local nmSize = (nightmare.PrimaryPart :: BasePart).Size
	local startPivot = worldInfo.IdlePivot
		or CFrame.new(worldInfo.NestPosition + Vector3.new(0, nmSize.Y / 2 + GameConfig.Chase.HoverHeight, 4))
	local startPos = startPivot.Position
	nightmare:PivotTo(startPivot)
	nightmare.Parent = worldInfo.Folder

	local carrying = { Dream = dreamId, Rarity = rarityId, World = world.Id }
	session.Carrying = carrying
	setCarryingAttr(player, carrying)
	BedService.stop(player)

	chases[player] = {
		World = world,
		Model = model,
		Nightmare = nightmare,
		NightmareY = startPos.Y,
		StartedAt = os.clock(),
		Awake = false,
		Safe = safe,
		Carrying = carrying,
	}
end

local function tryDeposit(player: Player, chase): boolean
	local data = DataService.get(player)
	if not data then
		return false
	end
	if #data.Jars >= DataService.effectiveJarSlots(player) then
		if not chase.WarnedFull then
			chase.WarnedFull = true
			notify(player, "notify.jarsFull")
		end
		return false
	end
	local carrying = chase.Carrying
	DataService.update(player, function(d)
		table.insert(d.Jars, { Dream = carrying.Dream, Rarity = carrying.Rarity, World = carrying.World })
	end)
	notify(player, "notify.deposited", { dream = "dream." .. carrying.Dream, rarity = "rarity." .. carrying.Rarity })
	endChase(player)
	PlotService.refresh(player)
	DataService.sync(player)
	return true
end

local function step(dt: number)
	local now = os.clock()
	for player, chase in chases do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not (player.Parent and root and humanoid and humanoid.Health > 0 and (chase.Model == nil or chase.Model.Parent)) then
			endChase(player)
			continue
		end

		if PlotService.isAtHome(player, root.Position) then
			removeNightmare(chase)
			if chase.Carrying then
				tryDeposit(player, chase)
			else
				endChase(player) -- te perseguía sin sueño: llegar a casa la termina
			end
			continue
		end

		local nightmare = chase.Nightmare
		if not nightmare then
			if not chase.Carrying then
				endChase(player)
			end
			continue -- ya escapaste; sólo falta depositar
		end

		-- Cruzaste la línea roja: la pesadilla se rinde
		if safeLineZ and root.Position.Z < safeLineZ then
			removeNightmare(chase)
			if chase.Carrying then
				notify(player, "notify.escaped")
			else
				endChase(player)
			end
			continue
		end

		local elapsed = now - chase.StartedAt
		if elapsed > GameConfig.Chase.MaxChaseSeconds then
			removeNightmare(chase)
			if not chase.Carrying then
				endChase(player)
			end
			continue
		end

		if not chase.Awake then
			if elapsed >= (chase.WakeDelay or chase.World.WakeDelay) then
				chase.Awake = true
				chase.AwokeAt = now
				chase.Pos = nightmare:GetPivot().Position
				wakeUp(nightmare, chase.World.NightmareId)
				if chase.Carrying then
					notify(player, "notify.wake", { nightmare = "nightmare." .. chase.World.NightmareId })
				end
			else
				continue
			end
		end

		local current = chase.Pos or nightmare:GetPivot().Position
		local targetZ = root.Position.Z
		if safeLineZ then
			-- nunca pasa de la línea roja
			targetZ = math.max(targetZ, safeLineZ + (nightmare.PrimaryPart :: BasePart).Size.Z / 2)
		end
		local target = Vector3.new(root.Position.X, chase.NightmareY, targetZ)
		local offset = target - current
		local distance = offset.Magnitude
		-- Arranca más lenta y acelera hasta su velocidad máxima
		local chaseCfg = GameConfig.Chase
		local ramp = 1
		if (chaseCfg.RampSeconds or 0) > 0 then
			local t = math.clamp((now - (chase.AwokeAt or now)) / chaseCfg.RampSeconds, 0, 1)
			ramp = (chaseCfg.RampStart or 1) + (1 - (chaseCfg.RampStart or 1)) * t
		end
		local move = chase.World.NightmareSpeed * ramp * dt
		local nextPos = if distance <= move then target else current + offset.Unit * move
		chase.Pos = nextPos
		if distance > 0.05 then
			chase.Facing = CFrame.lookAt(nextPos, target + Vector3.new(0, 0, 0.001))
		end
		-- Animación al correr: saltitos, inclinado hacia adelante y meneándose
		local anim = GameConfig.Chase.Animation
		local phase = now * anim.HopSpeed
		local hop = math.abs(math.sin(phase)) * anim.HopHeight
		local facing = chase.Facing or CFrame.new(nextPos)
		nightmare:PivotTo(
			CFrame.new(nextPos + Vector3.new(0, hop, 0)) * facing.Rotation
				* CFrame.Angles(math.rad(-anim.LeanDegrees), 0, math.sin(phase) * math.rad(anim.WobbleDegrees))
		)

		local flat = Vector3.new(root.Position.X - nextPos.X, 0, root.Position.Z - nextPos.Z)
		local reach = GameConfig.Chase.CatchRadius + (nightmare.PrimaryPart :: BasePart).Size.X / 2
		if flat.Magnitude <= reach then
			if chase.Safe then
				if not chase.ShieldNotified then
					chase.ShieldNotified = true
					notify(player, "notify.shieldUsed")
				end
				removeNightmare(chase)
			else
				notify(player, "notify.caught", { nightmare = "nightmare." .. chase.World.NightmareId })
				-- ¡Golpe! te avienta en la dirección contraria a la pesadilla
				local push = if flat.Magnitude > 0.01 then flat.Unit else Vector3.new(0, 0, -1)
				effect(player, "Knockback", push)
				endChase(player)
				sendHome(player)
			end
		end
	end
end

-- La pesadilla te vio sin sueño: despierta y te persigue (si te alcanza, te regresa a tu cuarto)
local function ambush(player: Player, worldInfo)
	local character = player.Character
	local session = DataService.getSession(player)
	if not (character and session) or session.Carrying or chases[player] then
		return
	end
	local world = worldInfo.Config
	local nightmare = AssetFactory.makeNightmare(world.NightmareId)
	local nmSize = (nightmare.PrimaryPart :: BasePart).Size
	local startPivot = worldInfo.IdlePivot
		or CFrame.new(worldInfo.NestPosition + Vector3.new(0, nmSize.Y / 2 + GameConfig.Chase.HoverHeight, 4))
	nightmare:PivotTo(startPivot)
	nightmare.Parent = worldInfo.Folder
	player:SetAttribute("ChasedWorld", world.Id) -- el cliente oculta la dormida para no ver dos
	BedService.stop(player)
	chases[player] = {
		World = world,
		Model = nil,
		Nightmare = nightmare,
		NightmareY = startPivot.Position.Y,
		StartedAt = os.clock(),
		WakeDelay = GameConfig.Chase.Peek.AmbushWake,
		Awake = false,
		Safe = false,
		Carrying = nil,
	}
	notify(player, "notify.spotted", { nightmare = "nightmare." .. world.NightmareId })
end

local function setSleepLabel(worldInfo, text: string, color: Color3)
	local model = worldInfo.IdleModel
	local gui = model and model:FindFirstChild("Sleeping", true)
	local label = gui and gui:FindFirstChildOfClass("TextLabel")
	if label then
		label.Text = text
		label.TextColor3 = color
	end
end

local function setPeekLight(worldInfo, on: boolean)
	local model = worldInfo.IdleModel
	local primary = model and model.PrimaryPart
	if not primary then
		return
	end
	local light = primary:FindFirstChild("PeekLight")
	if on and not light then
		local def = Nightmares[worldInfo.Config.NightmareId]
		light = Instance.new("PointLight")
		light.Name = "PeekLight"
		light.Color = def and def.EyeColor or Color3.fromRGB(255, 60, 60)
		light.Range = 20
		light.Brightness = 2.5
		light.Parent = primary
		-- gruñido 3D al abrir el ojo: se oye cerca del nido
		local id = Audio.Sfx.Wake
		if id and id ~= 0 then
			local growl = Instance.new("Sound")
			growl.Name = "PeekGrowl"
			growl.SoundId = "rbxassetid://" .. id
			growl.Volume = 0.6
			growl.PlaybackSpeed = 0.75 -- más grave que el rugido
			growl.RollOffMaxDistance = 80
			growl.Parent = light
			growl:Play()
		end
	elseif not on and light then
		light:Destroy()
	end
end

-- "Ojo abierto": se remueve (aviso "?"), abre el ojo y busca ladrones cerca del nido
local function peekLoop(worldInfo)
	local cfg = GameConfig.Chase.Peek
	local sleepColor = Color3.fromRGB(190, 200, 255)
	while true do
		task.wait(rng:NextNumber(cfg.IntervalMin, cfg.IntervalMax))
		setSleepLabel(worldInfo, "?", Color3.fromRGB(255, 220, 90))
		task.wait(cfg.StirSeconds)
		setSleepLabel(worldInfo, "👁", Color3.fromRGB(255, 70, 70))
		setPeekLight(worldInfo, true)
		local openUntil = os.clock() + cfg.OpenSeconds
		while os.clock() < openUntil do
			for _, player in Players:GetPlayers() do
				local character = player.Character
				local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")
				if root and humanoid and humanoid.Health > 0 and not chases[player] then
					local flat = Vector3.new(root.Position.X - worldInfo.NestPosition.X, 0, root.Position.Z - worldInfo.NestPosition.Z)
					if flat.Magnitude <= cfg.Radius then
						ambush(player, worldInfo)
					end
				end
			end
			task.wait(0.1)
		end
		setPeekLight(worldInfo, false)
		setSleepLabel(worldInfo, "z Z z", sleepColor)
	end
end

function StealService.isCarrying(player: Player): boolean
	return chases[player] ~= nil
end

function StealService.init(map, notifyFn, effectFn)
	notify = notifyFn
	effect = effectFn or effect
	safeLineZ = map.SafeLineZ
	for _, worldInfo in map.Worlds do
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "StealPrompt"
		prompt.ActionText = "Steal dream"
		prompt.HoldDuration = 0.4
		prompt.MaxActivationDistance = 12
		prompt.RequiresLineOfSight = false
		prompt:SetAttribute("LocKey", "prompt.steal")
		prompt:SetAttribute("LocKeyObject", "world." .. worldInfo.Config.Id)
		prompt.Triggered:Connect(function(player)
			onSteal(player, worldInfo)
		end)
		prompt.Parent = worldInfo.Nest
	end

	local peek = GameConfig.Chase.Peek
	if peek then
		for index, worldInfo in map.Worlds do
			if index >= peek.FromStage then
				task.spawn(peekLoop, worldInfo)
			end
		end
	end

	RunService.Heartbeat:Connect(step)
	Players.PlayerRemoving:Connect(endChase)
end

return StealService
