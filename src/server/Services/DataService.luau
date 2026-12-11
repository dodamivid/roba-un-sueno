-- Carga, guarda y replica (vía Attributes) los datos de cada jugador.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Products = require(Shared.Config.Products)
local Worlds = require(Shared.Config.Worlds)
local Formulas = require(Shared.Formulas)

local DataService = {}
DataService.SleepMultHook = nil :: ((Player, any) -> number)?

local MAX_RECEIPTS = 100
local RETRIES = 3

local store: DataStore? = nil
local sessions: { [Player]: any } = {}
local loadedEvent = Instance.new("BindableEvent")
DataService.Loaded = loadedEvent.Event -- (player)

local function defaultData()
	return {
		Zzz = GameConfig.Player.StartingZzz,
		Speed = 0,
		Rebirths = 0,
		BedLevel = 0,
		Owned = { Pillow = {}, Trail = {} }, -- id -> true (lo comprado con Zzz)
		Equipped = {}, -- { Pillow = id?, Trail = id? }
		Streak = 0, -- días seguidos jugando
		LastDay = 0, -- último día (UTC) que entró
		JarSlots = GameConfig.Jars.StartingSlots,
		Unlocked = { Worlds[1].Id },
		Jars = {}, -- { {Dream=, Rarity=, World=} }
		Shields = 0,
		Receipts = {}, -- purchaseId -> true
		ReceiptOrder = {},
	}
end

local function reconcile(data, template)
	for key, value in template do
		if data[key] == nil then
			data[key] = if type(value) == "table" then table.clone(value) else value
		end
	end
	return data
end

local function withRetries(fn)
	local ok, result
	for attempt = 1, RETRIES do
		ok, result = pcall(fn)
		if ok then
			return true, result
		end
		-- En Studio sin acceso a la API no tiene caso reintentar
		local message = tostring(result)
		if string.find(message, "403") or string.find(message, "Studio") then
			break
		end
		if attempt < RETRIES then
			task.wait(attempt)
		end
	end
	return false, result
end

local function keyFor(player: Player): string
	return "player_" .. player.UserId
end

-- ===== Sesión =====

function DataService.getSession(player: Player)
	return sessions[player]
end

function DataService.get(player: Player)
	local session = sessions[player]
	return session and session.Data
end

function DataService.hasPass(player: Player, passKey: string): boolean
	local session = sessions[player]
	return session ~= nil and session.Passes[passKey] == true
end

function DataService.passValue(player: Player, kind: string, default: number): number
	local session = sessions[player]
	if not session then
		return default
	end
	for key, pass in Products.GamePasses do
		if pass.Kind == kind and session.Passes[key] then
			return pass.Value
		end
	end
	return default
end

function DataService.effectiveJarSlots(player: Player): number
	local data = DataService.get(player)
	if not data then
		return 0
	end
	return data.JarSlots + DataService.passValue(player, "ExtraJarSlots", 0)
end

function DataService.income(player: Player): number
	local data = DataService.get(player)
	if not data then
		return 0
	end
	local total = 0
	for _, jar in data.Jars do
		total += Formulas.dreamZps(jar.Dream, jar.Rarity, jar.World)
	end
	return total * DataService.passValue(player, "ZzzMultiplier", 1) * Formulas.rebirthMultiplier(data.Rebirths or 0)
end

function DataService.speedBonus(player: Player): number
	local session = sessions[player]
	if session and session.BoostEnds > workspace:GetServerTimeNow() then
		return session.BoostBonus
	end
	return 0
end

function DataService.isUnlocked(player: Player, worldId: string): boolean
	if not GameConfig.Progression.RequireUnlock then
		return true
	end
	local data = DataService.get(player)
	return data ~= nil and table.find(data.Unlocked, worldId) ~= nil
end

-- Copia los datos a Attributes del jugador para que el cliente los lea
function DataService.sync(player: Player)
	local session = sessions[player]
	if not session then
		return
	end
	local data = session.Data
	player:SetAttribute("Zzz", data.Zzz)
	player:SetAttribute("Speed", data.Speed)
	player:SetAttribute("BedLevel", data.BedLevel)
	player:SetAttribute("Rebirths", data.Rebirths)
	player:SetAttribute("JarSlots", DataService.effectiveJarSlots(player))
	player:SetAttribute("BaseJarSlots", data.JarSlots)
	player:SetAttribute("Unlocked", HttpService:JSONEncode(data.Unlocked))
	player:SetAttribute("Jars", HttpService:JSONEncode(data.Jars))
	player:SetAttribute("Shields", data.Shields)
	player:SetAttribute("Income", DataService.income(player))
	player:SetAttribute("BoostEnds", session.BoostEnds)
	player:SetAttribute("SleepMultiplier", DataService.passValue(player, "SleepMultiplier", 1))
	player:SetAttribute("Passes", HttpService:JSONEncode(session.Passes))
	player:SetAttribute("Owned", HttpService:JSONEncode(data.Owned))
	player:SetAttribute("Equipped", HttpService:JSONEncode(data.Equipped))
	player:SetAttribute("Streak", data.Streak)
	if DataService.SleepMultHook then
		-- BonusService calcula el multiplicador total de dormir (sin el sueño profundo)
		player:SetAttribute("SleepMult", DataService.SleepMultHook(player, data))
	end

	local leaderstats = player:FindFirstChild("leaderstats")
	if leaderstats then
		leaderstats["💤"].Value = math.floor(data.Zzz)
		leaderstats["⚡"].Value = math.floor(data.Speed)
		leaderstats["🔁"].Value = data.Rebirths or 0
	end

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = DataService.walkSpeedFor(player, data)
	end
end

-- WalkSpeed final: stat + bonos, por el multiplicador de obstáculos (charcos)
function DataService.walkSpeedFor(player: Player, data): number
	local slow = player:GetAttribute("SlowMult")
	local mult = if type(slow) == "number" then slow else 1
	return Formulas.walkSpeed(data.Speed, DataService.speedBonus(player)) * mult
end

-- Vuelve a aplicar la velocidad al personaje (p. ej. al entrar o salir de un charco)
function DataService.refreshWalkSpeed(player: Player)
	local session = sessions[player]
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if session and humanoid then
		humanoid.WalkSpeed = DataService.walkSpeedFor(player, session.Data)
	end
end

-- Versión ligera para cambios frecuentes (ingreso cada segundo, dormir):
-- sólo replica Zzz/Speed y la velocidad del personaje, sin re-codificar frascos ni pases.
function DataService.updateLight(player: Player, fn: (any) -> ())
	local session = sessions[player]
	if not session then
		return
	end
	local data = session.Data
	fn(data)
	player:SetAttribute("Zzz", data.Zzz)
	player:SetAttribute("Speed", data.Speed)
	local leaderstats = player:FindFirstChild("leaderstats")
	if leaderstats then
		leaderstats["💤"].Value = math.floor(data.Zzz)
		leaderstats["⚡"].Value = math.floor(data.Speed)
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = DataService.walkSpeedFor(player, data)
	end
end

-- Llamar después de cambiar datos
function DataService.update(player: Player, fn: (any) -> ())
	local data = DataService.get(player)
	if not data then
		return
	end
	fn(data)
	DataService.sync(player)
end

function DataService.recordReceipt(player: Player, purchaseId: string): boolean
	local data = DataService.get(player)
	if not data then
		return false
	end
	if data.Receipts[purchaseId] then
		return false
	end
	data.Receipts[purchaseId] = true
	table.insert(data.ReceiptOrder, purchaseId)
	while #data.ReceiptOrder > MAX_RECEIPTS do
		local old = table.remove(data.ReceiptOrder, 1)
		data.Receipts[old] = nil
	end
	return true
end

-- ===== Persistencia =====

function DataService.save(player: Player): boolean
	local session = sessions[player]
	if not (session and store and session.CanSave) then
		return false
	end
	local data = session.Data
	local ok, err = withRetries(function()
		return (store :: DataStore):UpdateAsync(keyFor(player), function()
			return data
		end)
	end)
	if not ok then
		warn("[DataService] No se pudo guardar", player.Name, err)
	end
	return ok
end

local function createLeaderstats(player: Player)
	local folder = Instance.new("Folder")
	folder.Name = "leaderstats"
	local zzz = Instance.new("NumberValue")
	zzz.Name = "💤"
	zzz.Parent = folder
	local speed = Instance.new("NumberValue")
	speed.Name = "⚡"
	speed.Parent = folder
	local rebirths = Instance.new("IntValue")
	rebirths.Name = "🔁"
	rebirths.Parent = folder
	folder.Parent = player
end

local function onPlayerAdded(player: Player)
	local data = nil
	local canSave = false
	if store then
		local ok, result = withRetries(function()
			return (store :: DataStore):GetAsync(keyFor(player))
		end)
		if ok then
			data = result
			canSave = true
		else
			warn("[DataService] No se pudo cargar a", player.Name, "- no se guardará esta sesión", result)
		end
	end
	if not player.Parent then
		return
	end

	data = reconcile(data or defaultData(), defaultData())
	data.Owned.Pillow = data.Owned.Pillow or {}
	data.Owned.Trail = data.Owned.Trail or {}

	sessions[player] = {
		Data = data,
		CanSave = canSave,
		Passes = {},
		BoostEnds = 0,
		BoostBonus = 0,
		Carrying = nil,
		Sleeping = false,
		PlotIndex = nil,
	}

	createLeaderstats(player)
	DataService.sync(player)
	player:SetAttribute("Loaded", true)
	loadedEvent:Fire(player)
end

local function onPlayerRemoving(player: Player)
	DataService.save(player)
	sessions[player] = nil
end

function DataService.init()
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(GameConfig.DataStoreName)
	end)
	if ok then
		store = result
	else
		warn("[DataService] DataStore no disponible (activa 'Enable Studio Access to API Services'):", result)
	end

	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end

	-- Autosave
	task.spawn(function()
		while true do
			task.wait(GameConfig.AutosaveSeconds)
			for player in sessions do
				task.spawn(DataService.save, player)
			end
		end
	end)

	game:BindToClose(function()
		local pending = 0
		for player in sessions do
			pending += 1
			task.spawn(function()
				DataService.save(player)
				pending -= 1
			end)
		end
		local start = os.clock()
		while pending > 0 and os.clock() - start < 25 do
			task.wait(0.1)
		end
	end)
end

return DataService
