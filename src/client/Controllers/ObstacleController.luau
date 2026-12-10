-- Barredoras: el servidor las deja quietas en el centro y aquí se mueven de lado a lado.
-- Usan la hora del servidor, así todos los jugadores las ven en el mismo lugar.
-- Si la barra te alcanza (y no la saltaste), te avienta hacia donde iba.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)

local Effects = require(script.Parent.EffectsController)

local player = Players.LocalPlayer

local ObstacleController = {}

local tracked: { [BasePart]: any } = {}
local lastHit = 0

local function track(instance: Instance)
	if not instance:IsA("BasePart") or tracked[instance] then
		return
	end
	tracked[instance] = {
		Y = instance.Position.Y,
		Z = instance.Position.Z,
		Rotation = instance.CFrame - instance.Position,
		BaseX = instance:GetAttribute("BaseX") or 0,
		OffsetX = instance:GetAttribute("OffsetX") or 0,
		Amp = instance:GetAttribute("Amp") or 0,
		Period = math.max(instance:GetAttribute("Period") or 3, 0.5),
		Phase = instance:GetAttribute("Phase") or 0,
		Hits = instance:GetAttribute("Hits") == true,
	}
end

local function untrack(instance: Instance)
	tracked[instance :: BasePart] = nil
end

local function step()
	local cfg = GameConfig.Obstacles and GameConfig.Obstacles.Sweeper
	if not cfg then
		return
	end
	local now = workspace:GetServerTimeNow()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")

	for part, d in tracked do
		local w = (now / d.Period) * math.pi * 2 + d.Phase
		local center = d.BaseX + math.sin(w) * d.Amp
		part.CFrame = CFrame.new(center + d.OffsetX, d.Y, d.Z) * d.Rotation

		if d.Hits and root and humanoid and humanoid.Health > 0 and os.clock() - lastHit > cfg.Cooldown then
			local pos = root.Position
			local halfLen = part.Size.X / 2 + 1.2
			local halfThick = part.Size.Y / 2 + 1.2
			local feet = pos.Y - (humanoid.HipHeight + root.Size.Y / 2)
			local top = d.Y + part.Size.Y / 2
			if math.abs(pos.X - center) < halfLen and math.abs(pos.Z - d.Z) < halfThick and feet < top - 0.3 and pos.Y > d.Y - 4 then
				lastHit = os.clock()
				-- hacia donde se mueve la barra (derivada del seno)
				local dir = if math.cos(w) >= 0 then 1 else -1
				Effects.knockback(Vector3.new(dir, 0, 0), cfg.Knockback, cfg.KnockUp, cfg.StunSeconds)
			end
		end
	end
end

function ObstacleController.init()
	for _, instance in CollectionService:GetTagged("Sweeper") do
		track(instance)
	end
	CollectionService:GetInstanceAddedSignal("Sweeper"):Connect(track)
	CollectionService:GetInstanceRemovedSignal("Sweeper"):Connect(untrack)
	RunService.RenderStepped:Connect(step)
end

return ObstacleController
