-- Música según dónde estás (cuarto / etapas / persecución) y efectos según los avisos del servidor.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Audio = require(Shared.Config.Audio)
local Remotes = require(Shared.Remotes)

local player = Players.LocalPlayer

local MusicController = {}

local tracks: { [string]: Sound } = {}
local sfx: { [string]: Sound } = {}
local current: string? = nil
local chasing = false
local muted = false

-- Aviso del servidor -> efecto de sonido / cambio de estado
local NOTIFY_SFX = {
	["notify.wake"] = "Wake",
	["notify.spotted"] = "Wake",
	["notify.caught"] = "Caught",
	["notify.escaped"] = "Escaped",
	["notify.deposited"] = "Deposit",
	["notify.bedUpgraded"] = "Buy",
	["notify.jarBought"] = "Buy",
	["notify.worldUnlocked"] = "Buy",
	["notify.thanks"] = "Buy",
	["notify.rebirth"] = "Escaped",
}

local function makeSound(id: number, looped: boolean, volume: number): Sound?
	if not id or id == 0 then
		return nil
	end
	local sound = Instance.new("Sound")
	sound.SoundId = "rbxassetid://" .. id
	sound.Looped = looped
	sound.Volume = volume
	sound.Parent = SoundService
	return sound
end

local function fadeTo(name: string?)
	if name == current then
		return
	end
	local info = TweenInfo.new(Audio.FadeSeconds)
	for key, sound in tracks do
		if key == name then
			if not sound.IsPlaying then
				sound.Volume = 0
				sound:Play()
			end
			TweenService:Create(sound, info, { Volume = if muted then 0 else Audio.MusicVolume }):Play()
		elseif sound.IsPlaying then
			local tween = TweenService:Create(sound, info, { Volume = 0 })
			tween.Completed:Once(function()
				if current ~= key then
					sound:Pause()
				end
			end)
			tween:Play()
		end
	end
	current = name
end

function MusicController.playSfx(name: string)
	local sound = sfx[name]
	if sound and not muted then
		sound:Play()
	end
end

function MusicController.isMuted(): boolean
	return muted
end

function MusicController.toggleMute()
	muted = not muted
	for key, sound in tracks do
		sound.Volume = if muted or key ~= current then 0 else Audio.MusicVolume
	end
	return muted
end

local function desiredTrack(): string
	if chasing then
		return "Chase"
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local safeLineZ = workspace:GetAttribute("SafeLineZ")
	if root and type(safeLineZ) == "number" and root.Position.Z > safeLineZ then
		return "Stage"
	end
	return "Home"
end

function MusicController.init()
	for name, id in Audio.Music do
		tracks[name] = makeSound(id, true, 0)
	end
	for name, id in Audio.Sfx do
		sfx[name] = makeSound(id, false, Audio.SfxVolume)
	end

	local notifyRemote = Remotes.get("Notify") :: RemoteEvent
	notifyRemote.OnClientEvent:Connect(function(key: string)
		local name = NOTIFY_SFX[key]
		if name then
			MusicController.playSfx(name)
		end
		if key == "notify.wake" or key == "notify.spotted" then
			chasing = true
		elseif key == "notify.caught" or key == "notify.escaped" or key == "notify.deposited" or key == "notify.shieldUsed" then
			chasing = false
		end
	end)

	-- Te dejó de perseguir sin sueño (escapaste o llegaste a casa)
	player:GetAttributeChangedSignal("ChasedWorld"):Connect(function()
		if player:GetAttribute("ChasedWorld") == nil and player:GetAttribute("Carrying") == nil then
			chasing = false
		end
	end)

	-- Robar / soltar el sueño
	player:GetAttributeChangedSignal("Carrying"):Connect(function()
		local carrying = player:GetAttribute("Carrying")
		if carrying and carrying ~= "" then
			MusicController.playSfx("Steal")
		else
			chasing = false
		end
	end)
	player:GetAttributeChangedSignal("Sleeping"):Connect(function()
		if player:GetAttribute("Sleeping") then
			MusicController.playSfx("Sleep")
		end
	end)

	task.spawn(function()
		while true do
			fadeTo(desiredTrack())
			task.wait(0.5)
		end
	end)
end

return MusicController
