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

-- Te atraparon: después de volar un poco, fundido a negro y apareces en tu cuarto
local fadeGui: ScreenGui? = nil
local function sendHome(data)
	local TweenService = game:GetService("TweenService")
	if not fadeGui then
		local gui = Instance.new("ScreenGui")
		gui.Name = "Fade"
		gui.IgnoreGuiInset = true
		gui.ResetOnSpawn = false
		gui.DisplayOrder = 100
		local frame = Instance.new("Frame")
		frame.Name = "Black"
		frame.Size = UDim2.fromScale(1, 1)
		frame.BackgroundColor3 = Color3.new(0, 0, 0)
		frame.BackgroundTransparency = 1
		frame.BorderSizePixel = 0
		frame.Parent = gui
		gui.Parent = player:WaitForChild("PlayerGui")
		fadeGui = gui
	end
	local black = (fadeGui :: ScreenGui).Black :: Frame
	local fade = data.Fade or 0.35
	task.wait(data.Delay or 0.9)
	local fadeIn = TweenService:Create(black, TweenInfo.new(fade), { BackgroundTransparency = 0 })
	fadeIn:Play()
	fadeIn.Completed:Wait()

	knockedUntil = 0 -- cancela el "levantarse" pendiente del golpe
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if root and humanoid then
		humanoid.PlatformStand = false
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		character:PivotTo(data.CFrame)
		humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
	end
	task.wait(0.25)
	TweenService:Create(black, TweenInfo.new(fade * 1.5), { BackgroundTransparency = 1 }):Play()
end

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
		elseif name == "SendHome" and type(data) == "table" and typeof(data.CFrame) == "CFrame" then
			task.spawn(sendHome, data)
		end
	end)
end

return EffectsController
