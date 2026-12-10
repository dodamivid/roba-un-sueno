-- Asigna un cuarto a cada jugador y dibuja sus frascos con sueños.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Formulas = require(Shared.Formulas)
local Format = require(Shared.Format)

local DataService = require(script.Parent.DataService)
local AssetFactory = require(Shared.AssetFactory)

local PlotService = {}

local plots = {}
local owners: { [number]: Player } = {}
local rendered: { [number]: { Model } } = {}
local sellHandler: ((Player, number) -> ())? = nil

function PlotService.getPlot(player: Player)
	local session = DataService.getSession(player)
	if session and session.PlotIndex then
		return plots[session.PlotIndex]
	end
	return nil
end

function PlotService.isAtHome(player: Player, position: Vector3): boolean
	local plot = PlotService.getPlot(player)
	if not plot then
		return false
	end
	local flat = Vector3.new(position.X - plot.Center.X, 0, position.Z - plot.Center.Z)
	return flat.Magnitude <= GameConfig.Chase.DepositRadius
end

function PlotService.onSell(handler: (Player, number) -> ())
	sellHandler = handler
end

local function clearRendered(index: number)
	for _, model in rendered[index] or {} do
		model:Destroy()
	end
	rendered[index] = {}
end

local function makeSellPrompt(player: Player, jarIndex: number, glass: BasePart, value: number)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "SellPrompt"
	prompt.ActionText = "Sell"
	prompt.HoldDuration = 0.6
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("LocKey", "prompt.sell")
	prompt:SetAttribute("LocKeyObject", "ui.cost")
	prompt:SetAttribute("LocArgsObject", HttpService:JSONEncode({ cost = Format.number(value) }))
	prompt:SetAttribute("OwnerUserId", player.UserId)
	prompt.Triggered:Connect(function(who)
		if who == player and sellHandler then
			sellHandler(player, jarIndex)
		end
	end)
	prompt.Parent = glass
	return prompt
end

function PlotService.refresh(player: Player)
	local plot = PlotService.getPlot(player)
	local data = DataService.get(player)
	if not (plot and data) then
		return
	end
	clearRendered(plot.Index)
	local slots = DataService.effectiveJarSlots(player)

	for i, jarPart in plot.JarParts do
		local existing = jarPart.Glass:FindFirstChild("SellPrompt")
		if existing then
			existing:Destroy()
		end
		local active = i <= slots
		jarPart.Glass.Transparency = if active then 0.6 else 1
		jarPart.Base.Transparency = if active then 0 else 0.85
		for _, e in jarPart.Extras or {} do
			e.Transparency = if active then e:GetAttribute("BaseTransparency") or 0 else 1
		end
		-- aro de luz: del color de la rareza del sueño que guarda (azul suave si está vacío)
		if jarPart.Glow then
			local jar = data.Jars[i]
			local rarity = jar and Formulas.getRarity(jar.Rarity)
			jarPart.Glow.Color = if rarity then rarity.Color else Color3.fromRGB(150, 200, 255)
			jarPart.Glow.Transparency = if not active then 1 elseif jar then 0.1 else 0.6
		end
	end

	for i, jar in data.Jars do
		local spot = plot.JarSpots[i]
		if spot then
			local model = AssetFactory.makeDream(jar.Dream, jar.Rarity)
			model:PivotTo(spot)
			for _, d in model:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored = true
					d.CanCollide = false
					d.CastShadow = false
				elseif d:IsA("Light") then
					-- Sin luz en los frascos: con muchos sueños se juntaban decenas de luces
					-- y el piso parpadeaba al mover la cámara. El neón del frasco ya brilla.
					d:Destroy()
				end
			end
			model.Parent = plot.Model
			table.insert(rendered[plot.Index], model)

			local value = Formulas.dreamZps(jar.Dream, jar.Rarity, jar.World) * GameConfig.Jars.SellSeconds
			makeSellPrompt(player, i, plot.JarParts[i].Glass, value)
		end
	end
end

-- Dónde aparece el jugador dentro de su cuarto
function PlotService.homeCFrame(player: Player): CFrame?
	local plot = PlotService.getPlot(player)
	if not plot then
		return nil
	end
	local pos = plot.Center + Vector3.new(0, 4, GameConfig.Layout.PlotSize.Z / 2 - 6)
	return CFrame.lookAt(pos, pos + Vector3.new(0, 0, 1))
end

local function teleportHome(player: Player, character: Model)
	local plot = PlotService.getPlot(player)
	if not plot then
		return
	end
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not root then
		return
	end
	task.wait() -- deja que el personaje termine de aparecer
	local pos = plot.Center + Vector3.new(0, 4, GameConfig.Layout.PlotSize.Z / 2 - 6)
	character:PivotTo(CFrame.lookAt(pos, pos + Vector3.new(0, 0, 1)))
	DataService.sync(player)
end

local function assign(player: Player)
	for i = 1, #plots do
		if not owners[i] then
			owners[i] = player
			local session = DataService.getSession(player)
			session.PlotIndex = i
			player:SetAttribute("PlotIndex", i)

			local plot = plots[i]
			plot.Floor.Color = GameConfig.Colors.PlotOwned
			plot.Sign:SetAttribute("LocKey", "plot.owner")
			plot.Sign:SetAttribute("LocArgs", HttpService:JSONEncode({ name = player.DisplayName }))
			plot.Bed:SetAttribute("OwnerUserId", player.UserId)

			PlotService.refresh(player)
			if player.Character then
				task.spawn(teleportHome, player, player.Character)
			end
			return true
		end
	end
	return false
end

local function release(player: Player)
	for i, owner in owners do
		if owner == player then
			owners[i] = nil
			clearRendered(i)
			local plot = plots[i]
			plot.Floor.Color = GameConfig.Colors.Plot
			plot.Sign:SetAttribute("LocKey", "plot.free")
			plot.Sign:SetAttribute("LocArgs", nil)
			plot.Bed:SetAttribute("OwnerUserId", nil)
			for _, jarPart in plot.JarParts do
				local prompt = jarPart.Glass:FindFirstChild("SellPrompt")
				if prompt then
					prompt:Destroy()
				end
				if jarPart.Glow then
					jarPart.Glow.Color = Color3.fromRGB(150, 200, 255)
					jarPart.Glow.Transparency = jarPart.Glow:GetAttribute("BaseTransparency") or 0.35
				end
			end
		end
	end
end

function PlotService.init(map, notify: (Player, string, any?) -> ())
	plots = map.Plots
	for i in plots do
		rendered[i] = {}
	end

	DataService.Loaded:Connect(function(player)
		if not assign(player) then
			notify(player, "notify.noPlot")
		end
	end)

	Players.PlayerAdded:Connect(function(player)
		player.CharacterAdded:Connect(function(character)
			teleportHome(player, character)
		end)
	end)
	for _, player in Players:GetPlayers() do
		player.CharacterAdded:Connect(function(character)
			teleportHome(player, character)
		end)
	end

	Players.PlayerRemoving:Connect(release)
end

return PlotService
