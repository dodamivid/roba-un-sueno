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
local AssetFactory = require(script.Parent.AssetFactory)

local StealService = {}

local rng = Random.new()
local chases: { [Player]: any } = {}
local notify: (Player, string, any?) -> () = function() end
local Formulas = require(Shared.Formulas)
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
		if not (player.Parent and root and humanoid and humanoid.Health > 0 and chase.Model.Parent) then
			endChase(player)
			continue
		end

		if PlotService.isAtHome(player, root.Position) then
			removeNightmare(chase)
			tryDeposit(player, chase)
			continue
		end

		local nightmare = chase.Nightmare
		if not nightmare then
			continue -- ya escapaste; sólo falta depositar
		end

		-- Cruzaste la línea roja: la pesadilla se rinde
		if safeLineZ and root.Position.Z < safeLineZ then
			removeNightmare(chase)
			notify(player, "notify.escaped")
			continue
		end

		local elapsed = now - chase.StartedAt
		if elapsed > GameConfig.Chase.MaxChaseSeconds then
			removeNightmare(chase)
			continue
		end

		if not chase.Awake then
			if elapsed >= chase.World.WakeDelay then
				chase.Awake = true
				notify(player, "notify.wake", { nightmare = "nightmare." .. chase.World.NightmareId })
			else
				continue
			end
		end

		local current = nightmare:GetPivot().Position
		local targetZ = root.Position.Z
		if safeLineZ then
			-- nunca pasa de la línea roja
			targetZ = math.max(targetZ, safeLineZ + (nightmare.PrimaryPart :: BasePart).Size.Z / 2)
		end
		local target = Vector3.new(root.Position.X, chase.NightmareY, targetZ)
		local offset = target - current
		local distance = offset.Magnitude
		local move = chase.World.NightmareSpeed * dt
		local nextPos = if distance <= move then target else current + offset.Unit * move
		if distance > 0.05 then
			nightmare:PivotTo(CFrame.lookAt(nextPos, target + Vector3.new(0, 0, 0.001)))
		end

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
			end
		end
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

	RunService.Heartbeat:Connect(step)
	Players.PlayerRemoving:Connect(endChase)
end

return StealService
