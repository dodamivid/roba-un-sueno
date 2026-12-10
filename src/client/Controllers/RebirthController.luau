-- Botón de Renacer (debajo de la barra de progreso) y panel de confirmación.
-- También lo abre el Altar de Renacer del lobby (ProximityPrompt "RebirthPrompt").
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Formulas = require(Shared.Formulas)
local Remotes = require(Shared.Remotes)

local UI = require(script.Parent.UI)
local Loc = require(script.Parent.LocalizationController)
local HudController = require(script.Parent.HudController)

local player = Players.LocalPlayer
local request = Remotes.get("Request") :: RemoteFunction

local RebirthController = {}

local FONT = UI.Theme.Font
local PINK = Color3.fromRGB(255, 120, 200)
local READY = Color3.fromRGB(255, 200, 70)

local button: TextButton? = nil
local buttonStroke: UIStroke? = nil
local panel: Frame? = nil
local refs: any = {}
local pulse: Tween? = nil

local function stats()
	local rebirths = player:GetAttribute("Rebirths") or 0
	local speed = player:GetAttribute("Speed") or 0
	local need = Formulas.rebirthCost(rebirths)
	return rebirths, speed, need
end

local function text(props)
	local d = {
		BackgroundTransparency = 1,
		Font = FONT,
		TextScaled = true,
		TextColor3 = UI.Theme.Text,
		TextStrokeTransparency = 0.3,
		Text = "",
	}
	for k, v in props do
		d[k] = v
	end
	return UI.new("TextLabel", d)
end

local function refresh()
	local rebirths, speed, need = stats()
	local ready = speed >= need
	if button then
		button.Text = if ready then Loc.t("ui.rebirthReady") else Loc.t("ui.rebirthNeed", { need = need })
		button.BackgroundColor3 = if ready then READY else UI.Theme.Panel
		button.TextColor3 = if ready then Color3.fromRGB(60, 30, 10) else UI.Theme.Text
		if buttonStroke then
			buttonStroke.Color = if ready then Color3.new(1, 1, 1) else PINK
		end
		if ready and not pulse then
			local scale = button:FindFirstChildOfClass("UIScale") :: UIScale
			pulse = TweenService:Create(scale, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.07 })
			pulse:Play()
		elseif not ready and pulse then
			pulse:Cancel()
			pulse = nil
			(button:FindFirstChildOfClass("UIScale") :: UIScale).Scale = 1
		end
	end
	if panel and panel.Visible then
		local nextCount = rebirths + 1
		refs.Title.Text = Loc.t("ui.rebirthTitle", { n = nextCount })
		refs.Status.Text = Loc.t("ui.rebirthStatus", { n = rebirths, mult = Formulas.rebirthMultiplier(rebirths) })
		if ready then
			refs.Body.Text = Loc.t("ui.rebirthBody", { mult = Formulas.rebirthMultiplier(nextCount) })
		else
			refs.Body.Text = Loc.t("ui.rebirthNeedBody", { need = need, have = math.floor(speed) })
		end
		refs.Confirm.Text = Loc.t("ui.rebirthConfirm")
		refs.Confirm.BackgroundColor3 = if ready then READY else UI.Theme.Disabled
		refs.Confirm.AutoButtonColor = ready
		refs.Close.Text = Loc.t("ui.close")
	end
end

local function open()
	if panel then
		panel.Visible = true
		refresh()
	end
end

local function close()
	if panel then
		panel.Visible = false
	end
end

local function build(gui: ScreenGui)
	button = UI.new("TextButton", {
		Name = "RebirthButton",
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.fromScale(0.012, 0.283),
		Size = UDim2.fromScale(0.17, 0.034),
		BackgroundColor3 = UI.Theme.Panel,
		Font = FONT,
		TextScaled = true,
		TextColor3 = UI.Theme.Text,
		AutoButtonColor = true,
		Parent = gui,
	}, {
		UI.new("UIAspectRatioConstraint", { AspectRatio = 7 }),
		UI.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		UI.new("UIPadding", { PaddingLeft = UDim.new(0.06, 0), PaddingRight = UDim.new(0.06, 0), PaddingTop = UDim.new(0.12, 0), PaddingBottom = UDim.new(0.12, 0) }),
		UI.new("UIScale", {}),
	})
	buttonStroke = UI.new("UIStroke", { Color = PINK, Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = button })
	button.Activated:Connect(open)

	panel = UI.new("Frame", {
		Name = "RebirthPanel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.36, 0.42),
		BackgroundColor3 = UI.Theme.Panel,
		Visible = false,
		ZIndex = 20,
		Parent = gui,
	}, {
		UI.new("UIAspectRatioConstraint", { AspectRatio = 1.35 }),
		UI.new("UICorner", { CornerRadius = UDim.new(0.06, 0) }),
		UI.new("UIStroke", { Color = PINK, Thickness = 4 }),
		UI.new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(70, 40, 120), Color3.fromRGB(30, 22, 60)), Rotation = 90 }),
	})
	refs.Title = text({ Position = UDim2.fromScale(0.05, 0.04), Size = UDim2.fromScale(0.9, 0.16), TextColor3 = PINK, ZIndex = 21, Parent = panel })
	refs.Status = text({ Position = UDim2.fromScale(0.05, 0.21), Size = UDim2.fromScale(0.9, 0.08), TextColor3 = UI.Theme.SubText, ZIndex = 21, Parent = panel })
	refs.Body = text({ Position = UDim2.fromScale(0.07, 0.32), Size = UDim2.fromScale(0.86, 0.38), TextScaled = true, TextWrapped = true, ZIndex = 21, Parent = panel })
	refs.Confirm = UI.new("TextButton", {
		Position = UDim2.fromScale(0.08, 0.76),
		Size = UDim2.fromScale(0.5, 0.17),
		BackgroundColor3 = READY,
		Font = FONT,
		TextScaled = true,
		TextColor3 = Color3.fromRGB(60, 30, 10),
		ZIndex = 21,
		Parent = panel,
	}, { UI.new("UICorner", { CornerRadius = UDim.new(0.35, 0) }), UI.new("UIPadding", { PaddingTop = UDim.new(0.15, 0), PaddingBottom = UDim.new(0.15, 0) }) })
	refs.Close = UI.new("TextButton", {
		Position = UDim2.fromScale(0.62, 0.76),
		Size = UDim2.fromScale(0.3, 0.17),
		BackgroundColor3 = Color3.fromRGB(200, 70, 90),
		Font = FONT,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
		ZIndex = 21,
		Parent = panel,
	}, { UI.new("UICorner", { CornerRadius = UDim.new(0.35, 0) }), UI.new("UIPadding", { PaddingTop = UDim.new(0.15, 0), PaddingBottom = UDim.new(0.15, 0) }) })

	refs.Confirm.Activated:Connect(function()
		local _, speed, need = stats()
		if speed < need then
			return
		end
		local ok = request:InvokeServer("Rebirth")
		if ok then
			close()
		end
	end)
	refs.Close.Activated:Connect(close)
end

function RebirthController.init()
	if not GameConfig.Rebirth.Enabled then
		return
	end
	local gui = HudController.Gui
	if not gui then
		return
	end
	build(gui)
	refresh()
	player.AttributeChanged:Connect(function(name)
		if name == "Speed" or name == "Rebirths" then
			refresh()
		end
	end)
	Loc.Changed:Connect(refresh)
	ProximityPromptService.PromptTriggered:Connect(function(prompt, who)
		if who == player and prompt.Name == "RebirthPrompt" then
			open()
		end
	end)
end

return RebirthController
