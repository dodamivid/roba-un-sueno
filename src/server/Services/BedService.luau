-- La cama-caminadora: te acuestas en tu cama y mientras duermes sube tu velocidad.
-- Te levantas moviéndote, saltando o con el botón "Despertar" (lo pide el cliente con Request "Wake").
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Formulas = require(Shared.Formulas)

local DataService = require(script.Parent.DataService)
local BonusService = require(script.Parent.BonusService)
local PlotService = require(script.Parent.PlotService)

local BedService = {}

local function getParts(player: Player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return character, root, humanoid
end

local function setSleeping(player: Player, value: boolean)
	local session = DataService.getSession(player)
	if session then
		session.Sleeping = value
		-- inicio del sueño profundo (se reinicia al levantarte)
		session.SleepSince = if value then os.clock() else nil
	end
	if player.Parent then
		player:SetAttribute("Sleeping", value)
		-- hora del servidor en que te dormiste, para que el HUD calcule el sueño profundo
		player:SetAttribute("SleepSince", if value then workspace:GetServerTimeNow() else nil)
	end
end

-- Acostado boca arriba, con la cabeza hacia la almohada (lado -Z del colchón)
local function lieDown(player: Player, bed: BasePart)
	local character, root, humanoid = getParts(player)
	if not (character and root and humanoid) then
		return
	end
	humanoid.Sit = false
	humanoid.PlatformStand = true
	root.Anchored = true
	local lying = bed.CFrame * CFrame.new(GameConfig.Bed.LieOffset) * CFrame.Angles(math.rad(-90), 0, 0) * CFrame.Angles(0, math.pi, 0)
	-- Cama King Size: acostarse sobre su colchón (más alto)
	local surface = bed:GetAttribute("SurfaceY")
	if type(surface) == "number" then
		local topOfNormal = bed.Position.Y + bed.Size.Y / 2
		lying += Vector3.new(0, surface - topOfNormal, 0)
	end
	character:PivotTo(lying)
end

local function standUp(player: Player)
	local character, root, humanoid = getParts(player)
	if not (character and root and humanoid) then
		return
	end
	root.Anchored = false
	humanoid.PlatformStand = false
	local plot = PlotService.getPlot(player)
	if plot then
		-- Te paras al lado de la cama, viendo hacia la salida del cuarto
		local halfWidth = plot.Bed.Size.X / 2
		local king = plot.Model:FindFirstChild("ItemKingBed")
		if king and king:IsA("Model") then
			local _, size = king:GetBoundingBox()
			halfWidth = math.max(halfWidth, math.min(size.X, size.Z) / 2)
		end
		local pos = plot.Bed.Position + Vector3.new(halfWidth + 3, 3, 0)
		character:PivotTo(CFrame.lookAt(pos, pos + Vector3.new(0, 0, 1)))
	end
	humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
end

function BedService.stop(player: Player)
	local session = DataService.getSession(player)
	if session and session.Sleeping then
		setSleeping(player, false)
		standUp(player)
	end
end

function BedService.wake(player: Player)
	BedService.stop(player)
	return true
end

local function onSleep(player: Player, bed: BasePart)
	local session = DataService.getSession(player)
	local plot = PlotService.getPlot(player)
	if not (session and plot and plot.Bed == bed) or session.Sleeping or session.Carrying then
		return
	end
	lieDown(player, bed)
	setSleeping(player, true)
end

-- Te acuesta en tu cama desde donde estés (p. ej. al renacer)
function BedService.sendToBed(player: Player): boolean
	local plot = PlotService.getPlot(player)
	if not plot then
		return false
	end
	BedService.stop(player)
	onSleep(player, plot.Bed)
	return true
end

function BedService.init(map)
	for _, plot in map.Plots do
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "SleepPrompt"
		prompt.ActionText = "Sleep"
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt:SetAttribute("LocKey", "prompt.sleep")
		prompt:SetAttribute("OwnerFromParent", true)
		prompt.Triggered:Connect(function(player)
			onSleep(player, plot.Bed)
		end)
		prompt.Parent = plot.Bed
	end

	Players.PlayerAdded:Connect(function(player)
		player.CharacterAdded:Connect(function()
			setSleeping(player, false) -- al reaparecer no sigues dormido
		end)
	end)

	task.spawn(function()
		while true do
			task.wait(GameConfig.Bed.TickSeconds)
			for _, player in Players:GetPlayers() do
				local session = DataService.getSession(player)
				if session and session.Sleeping then
					local plot = PlotService.getPlot(player)
					local _, root, humanoid = getParts(player)
					if not (plot and root and humanoid and humanoid.Health > 0)
						or (root.Position - plot.Bed.Position).Magnitude > GameConfig.Bed.SleepRadius
					then
						BedService.stop(player)
					else
						DataService.updateLight(player, function(data)
							local mult = BonusService.sleepMultiplier(player, data)
							data.Speed += Formulas.bedGain(data.BedLevel, mult)
						end)
					end
				end
			end
		end
	end)
end

return BedService
