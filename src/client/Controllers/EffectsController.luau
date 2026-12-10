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

-- La pesadilla (o un obstáculo) te avienta: sales volando y quedas tirado un momento.
-- force/up/seconds opcionales; por defecto usa los de GameConfig.Chase.
local function knockback(direction: Vector3, force: number?, up: number?, seconds: number?)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (root and humanoid) then
		return
	end
	local chase = GameConfig.Chase
	Music.playSfx("Hit")

	humanoid.PlatformStand = true
	root.AssemblyLinearVelocity = direction * (force or chase.KnockbackForce) + Vector3.new(0, up or chase.KnockbackUp, 0)
	root.AssemblyAngularVelocity = Vector3.new(direction.Z, 0, -direction.X) * 8 -- giro de "volteado"

	local token = os.clock()
	knockedUntil = token
	task.delay(seconds or chase.KnockbackSeconds, function()
		if knockedUntil ~= token or not humanoid.Parent then
			return
		end
		humanoid.PlatformStand = false
		humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
	end)
end

-- Temblor de cámara cuando despierta la pesadilla
local function cameraShake(seconds: number, strength: number)
	local RunService = game:GetService("RunService")
	local start = os.clock()
	local name = "WakeShake" .. tostring(start)
	RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 1, function()
		local t = os.clock() - start
		if t > seconds then
			RunService:UnbindFromRenderStep(name)
			return
		end
		local fade = 1 - t / seconds
		local camera = workspace.CurrentCamera
		local s = strength * fade
		camera.CFrame = camera.CFrame * CFrame.Angles(
			math.rad((math.random() - 0.5) * 2 * s),
			math.rad((math.random() - 0.5) * 2 * s),
			0
		) + Vector3.new((math.random() - 0.5) * s, (math.random() - 0.5) * s, 0)
	end)
end

EffectsController.knockback = knockback

function EffectsController.init()
	local notifyRemote = Remotes.get("Notify") :: RemoteEvent
	notifyRemote.OnClientEvent:Connect(function(key: string)
		if key == "notify.wake" then
			local anim = GameConfig.Chase.Animation
			cameraShake(anim.ShakeSeconds, anim.ShakeStrength)
		end
	end)

	local effectRemote = Remotes.get("Effect") :: RemoteEvent
	effectRemote.OnClientEvent:Connect(function(name: string, data)
		if name == "Knockback" and typeof(data) == "Vector3" then
			knockback(data)
		end
	end)
end

return EffectsController
