-- Efectos locales pedidos por el servidor (el personaje lo mueve el cliente, por eso va aquí).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Remotes = require(Shared.Remotes)

local Music = require(script.Parent.MusicController)

local player = Players.LocalPlayer

local EffectsController = {}

local knockedUntil = 0

-- La pesadilla te avienta: sales volando y quedas tirado un momento
local function knockback(direction: Vector3)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (root and humanoid) then
		return
	end
	local chase = GameConfig.Chase
	Music.playSfx("Hit")

	humanoid.PlatformStand = true
	root.AssemblyLinearVelocity = direction * chase.KnockbackForce + Vector3.new(0, chase.KnockbackUp, 0)
	root.AssemblyAngularVelocity = Vector3.new(direction.Z, 0, -direction.X) * 8 -- giro de "volteado"

	local token = os.clock()
	knockedUntil = token
	task.delay(chase.KnockbackSeconds, function()
		if knockedUntil ~= token or not humanoid.Parent then
			return
		end
		humanoid.PlatformStand = false
		humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
	end)
end

function EffectsController.init()
	local effectRemote = Remotes.get("Effect") :: RemoteEvent
	effectRemote.OnClientEvent:Connect(function(name: string, data)
		if name == "Knockback" and typeof(data) == "Vector3" then
			knockback(data)
		end
	end)
end

return EffectsController
