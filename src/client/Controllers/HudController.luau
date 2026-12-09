-- HUD: Zzz, velocidad, estado, botones y avisos.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared.Format)
local Formulas = require(Shared.Formulas)
local Remotes = require(Shared.Remotes)

local UI = require(script.Parent.UI)
local Loc = require(script.Parent.LocalizationController)
local Music = require(script.Parent.MusicController)

local player = Players.LocalPlayer

local HudController = {}
HudController.Gui = nil :: ScreenGui?

local shopCallback: (() -> ())? = nil
local refs: any = {}

function HudController.onShop(callback: () -> ())
	shopCallback = callback
end

local function attr(name: string, default: any)
	local value = player:GetAttribute(name)
	if value == nil then
		return default
	end
	return value
end

local function statusText(): string
	local carrying = attr("Carrying", "")
	if carrying ~= "" then
		local ok, info = pcall(HttpService.JSONDecode, HttpService, carrying)
		if ok then
			return Loc.t("ui.carrying", { dream = "dream." .. info.Dream })
		end
	end
	if attr("Sleeping", false) then
		local gain = Formulas.bedGain(attr("BedLevel", 0), attr("SleepMultiplier", 1))
		return Loc.t("ui.sleeping", { gain = string.format("%.2f", gain) })
	end
	return ""
end

local function extrasText(): string
	local parts = {}
	local remaining = attr("BoostEnds", 0) - workspace:GetServerTimeNow()
	if remaining > 0 then
		table.insert(parts, Loc.t("ui.boost", { seconds = math.ceil(remaining) }))
	end
	local shields = attr("Shields", 0)
	if shields > 0 then
		table.insert(parts, Loc.t("ui.shields", { count = shields }))
	end
	return table.concat(parts, "   ·   ")
end

local function refresh()
	if not refs.Zzz then
		return
	end
	refs.Zzz.Text = "💤 " .. Format.number(attr("Zzz", 0))
	refs.Income.Text = Loc.t("ui.perSecond", { value = "+" .. Format.number(attr("Income", 0)) })
	local bonus = if attr("BoostEnds", 0) > workspace:GetServerTimeNow() then 1 else 0
	refs.Speed.Text = "⚡ " .. Loc.t("ui.speed") .. ": " .. Format.number(attr("Speed", 0)) .. (if bonus > 0 then " 🥛" else "")
	local status = statusText()
	refs.Status.Text = status
	refs.Status.Visible = status ~= ""
	local extras = extrasText()
	refs.Extras.Text = extras
	refs.Extras.Visible = extras ~= ""
	refs.ShopButton.Text = "🛒 " .. Loc.t("ui.shop")
	refs.LangButton.Text = "🌐 " .. Loc.t("ui.langButton")
	refs.WakeButton.Text = "☀️ " .. Loc.t("ui.wake")
	refs.WakeButton.Visible = attr("Sleeping", false)
end

-- Despertar: botón, saltar o moverse
local lastWake = 0
local function requestWake()
	if not attr("Sleeping", false) or os.clock() - lastWake < 0.5 then
		return
	end
	lastWake = os.clock()
	local request = Remotes.get("Request") :: RemoteFunction
	task.spawn(request.InvokeServer, request, "Wake")
end

function HudController.toast(text: string, color: Color3?)
	local container = refs.Toasts
	if not container then
		return
	end
	local toast = UI.new("Frame", {
		Size = UDim2.new(1, 0, 0, 40),
		BackgroundColor3 = UI.Theme.Panel,
		BackgroundTransparency = 0.1,
		Parent = container,
	}, { UI.corner(10), UI.stroke(color or UI.Theme.Accent, 2) })
	local label = UI.label({
		Size = UDim2.fromScale(1, 1),
		Text = text,
		TextColor3 = color or UI.Theme.Text,
		MaxTextSize = 22,
		Parent = toast,
	})
	UI.padding(6).Parent = toast
	task.delay(3, function()
		local info = TweenInfo.new(0.4)
		TweenService:Create(toast, info, { BackgroundTransparency = 1 }):Play()
		TweenService:Create(label, info, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		task.wait(0.45)
		toast:Destroy()
	end)
end

local NOTIFY_COLORS = {
	["notify.caught"] = Color3.fromRGB(255, 110, 110),
	["notify.wake"] = Color3.fromRGB(255, 150, 80),
	["notify.notEnough"] = Color3.fromRGB(255, 110, 110),
	["notify.jarsFull"] = Color3.fromRGB(255, 200, 90),
	["notify.deposited"] = Color3.fromRGB(120, 255, 170),
	["notify.thanks"] = Color3.fromRGB(255, 220, 120),
}

local function build()
	local gui = UI.new("ScreenGui", {
		Name = "HUD",
		ResetOnSpawn = false,
		IgnoreGuiInset = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = player:WaitForChild("PlayerGui"),
	})
	HudController.Gui = gui

	local scale = UI.new("UIScale", { Parent = gui })
	local function rescale()
		local camera = workspace.CurrentCamera
		if camera then
			scale.Scale = math.clamp(camera.ViewportSize.Y / 720, 0.6, 1.3)
		end
	end
	rescale()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)

	-- Stats arriba al centro
	local stats = UI.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.fromOffset(460, 56),
		BackgroundTransparency = 1,
		Parent = gui,
	}, {
		UI.new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			Padding = UDim.new(0, 10),
		}),
	})

	local zzzPill = UI.new("Frame", {
		Size = UDim2.fromOffset(230, 56),
		BackgroundColor3 = UI.Theme.Panel,
		Parent = stats,
	}, { UI.corner(14), UI.stroke(UI.Theme.Gold, 2) })
	refs.Zzz = UI.label({ Size = UDim2.new(1, -12, 0.6, 0), Position = UDim2.fromOffset(6, 2), TextColor3 = UI.Theme.Gold, Parent = zzzPill })
	refs.Income = UI.label({ Size = UDim2.new(1, -12, 0.35, 0), Position = UDim2.new(0, 6, 0.62, 0), TextColor3 = UI.Theme.SubText, MaxTextSize = 18, Parent = zzzPill })

	local speedPill = UI.new("Frame", {
		Size = UDim2.fromOffset(220, 56),
		BackgroundColor3 = UI.Theme.Panel,
		Parent = stats,
	}, { UI.corner(14), UI.stroke(UI.Theme.Accent, 2) })
	refs.Speed = UI.label({ Size = UDim2.new(1, -12, 0.7, 0), Position = UDim2.new(0, 6, 0.15, 0), Parent = speedPill })

	refs.Status = UI.label({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 70),
		Size = UDim2.fromOffset(560, 30),
		TextColor3 = Color3.fromRGB(150, 230, 255),
		MaxTextSize = 24,
		Parent = gui,
	})
	refs.Extras = UI.label({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 100),
		Size = UDim2.fromOffset(560, 24),
		TextColor3 = UI.Theme.Gold,
		MaxTextSize = 20,
		Parent = gui,
	})

	-- Botones a la izquierda
	refs.ShopButton = UI.button({
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 12, 0.45, 0),
		Size = UDim2.fromOffset(150, 60),
		BackgroundColor3 = UI.Theme.Good,
		MaxTextSize = 28,
		Parent = gui,
	})
	refs.ShopButton.Activated:Connect(function()
		if shopCallback then
			shopCallback()
		end
	end)

	refs.LangButton = UI.button({
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 12, 0.45, 70),
		Size = UDim2.fromOffset(150, 40),
		BackgroundColor3 = UI.Theme.PanelLight,
		MaxTextSize = 20,
		Parent = gui,
	})
	refs.LangButton.Activated:Connect(Loc.toggle)

	local muteButton = UI.button({
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 12, 0.45, 120),
		Size = UDim2.fromOffset(60, 40),
		BackgroundColor3 = UI.Theme.PanelLight,
		Text = "🔊",
		MaxTextSize = 22,
		Parent = gui,
	})
	muteButton.Activated:Connect(function()
		muteButton.Text = if Music.toggleMute() then "🔇" else "🔊"
	end)

	refs.WakeButton = UI.button({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -40),
		Size = UDim2.fromOffset(220, 60),
		BackgroundColor3 = UI.Theme.Gold,
		TextColor3 = Color3.fromRGB(40, 30, 10),
		MaxTextSize = 28,
		Visible = false,
		Parent = gui,
	})
	refs.WakeButton.Activated:Connect(requestWake)

	-- Avisos
	refs.Toasts = UI.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 130),
		Size = UDim2.fromOffset(460, 200),
		BackgroundTransparency = 1,
		Parent = gui,
	}, {
		UI.new("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center }),
	})
end

function HudController.init()
	build()
	refresh()
	player.AttributeChanged:Connect(refresh)
	Loc.Changed:Connect(refresh)
	task.spawn(function()
		while true do
			task.wait(0.5)
			refresh()
		end
	end)

	UserInputService.JumpRequest:Connect(requestWake)
	RunService.Heartbeat:Connect(function()
		if not attr("Sleeping", false) then
			return
		end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.MoveDirection.Magnitude > 0.1 then
			requestWake()
		end
	end)

	local notifyRemote = Remotes.get("Notify") :: RemoteEvent
	notifyRemote.OnClientEvent:Connect(function(key: string, args)
		HudController.toast(Loc.t(key, args), NOTIFY_COLORS[key])
	end)
end

return HudController
