-- Panel 🛠 de pruebas (sólo si el servidor marca al jugador como dev). Textos sólo para ti, sin traducir.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Formulas = require(Shared.Formulas)
local Worlds = require(Shared.Config.Worlds)
local Nightmares = require(Shared.Config.Nightmares)
local GameConfig = require(Shared.Config.GameConfig)
local Remotes = require(Shared.Remotes)

local UI = require(script.Parent.UI)
local HudController = require(script.Parent.HudController)

local player = Players.LocalPlayer
local request = Remotes.get("Request") :: RemoteFunction

local DevController = {}

local function call(action: string, arg: any?)
	task.spawn(request.InvokeServer, request, action, arg)
end

local function build()
	local gui = HudController.Gui :: ScreenGui

	local toggle = UI.button({
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -12, 1, -12),
		Size = UDim2.fromOffset(56, 44),
		Text = "🛠",
		BackgroundColor3 = Color3.fromRGB(60, 60, 70),
		Parent = gui,
	})

	local panel = UI.new("Frame", {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -12, 1, -64),
		Size = UDim2.fromOffset(290, 190 + #Worlds * 32),
		BackgroundColor3 = UI.Theme.Panel,
		Visible = false,
		Parent = gui,
	}, {
		UI.corner(12),
		UI.stroke(Color3.fromRGB(255, 200, 80), 2),
		UI.padding(10),
		UI.new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	toggle.Activated:Connect(function()
		panel.Visible = not panel.Visible
	end)

	local header = UI.new("Frame", { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, Parent = panel })
	UI.label({ Size = UDim2.new(1, -36, 1, 0), Text = "🛠 DEV", TextColor3 = UI.Theme.Gold, TextXAlignment = Enum.TextXAlignment.Left, Parent = header })
	local close = UI.button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(28, 28), Text = "X", BackgroundColor3 = Color3.fromRGB(230, 80, 100), Parent = header })
	close.Activated:Connect(function()
		panel.Visible = false
	end)

	local row = UI.new("Frame", { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, Parent = panel })
	local box = UI.new("TextBox", {
		Size = UDim2.new(0.55, -4, 1, 0),
		BackgroundColor3 = UI.Theme.PanelLight,
		TextColor3 = UI.Theme.Text,
		PlaceholderText = "Velocidad",
		Font = UI.Theme.Font,
		TextScaled = true,
		ClearTextOnFocus = false,
		Text = "",
		Parent = row,
	}, { UI.corner(8) })
	local set = UI.button({ Position = UDim2.fromScale(0.55, 0), Size = UDim2.new(0.45, 0, 1, 0), Text = "Fijar", Parent = row })
	set.Activated:Connect(function()
		local value = tonumber(box.Text)
		if value then
			call("DebugSetSpeed", value)
		end
	end)

	-- Por etapa: botón que pone su velocidad recomendada + botón ↻ que gira su pesadilla 90°
	for i, world in Worlds do
		local rec = Formulas.recommendedSpeed(i)
		local row = UI.new("Frame", { LayoutOrder = 2 + i, Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, Parent = panel })
		local b = UI.button({
			Size = UDim2.new(0.78, -4, 1, 0),
			Text = string.format("Etapa %d (%s) → %d", i, world.Id, rec),
			BackgroundColor3 = UI.Theme.PanelLight,
			MaxTextSize = 16,
			Parent = row,
		})
		b.Activated:Connect(function()
			call("DebugSetSpeed", rec)
		end)
		local turn = UI.button({
			Position = UDim2.fromScale(0.78, 0),
			Size = UDim2.fromScale(0.22, 1),
			BackgroundColor3 = Color3.fromRGB(200, 120, 40),
			MaxTextSize = 16,
			Parent = row,
		})
		-- Muestra el giro actual de la pesadilla (el servidor lo publica en workspace)
		local id = world.NightmareId
		local def = Nightmares[id]
		local function showYaw()
			local yaw = workspace:GetAttribute("DevYaw_" .. id)
			if yaw == nil then
				yaw = (def and def.Yaw) or GameConfig.CustomModelYaw.Nightmares or 0
			end
			turn.Text = "↻ " .. tostring(yaw)
		end
		showYaw()
		workspace:GetAttributeChangedSignal("DevYaw_" .. id):Connect(showYaw)
		turn.Activated:Connect(function()
			call("DebugRotateNightmare", i)
		end)
	end

	-- Giro exacto: escribe etapa y ángulo
	local yawRow = UI.new("Frame", { LayoutOrder = 40, Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, Parent = panel })
	local function box(x: number, w: number, placeholder: string)
		return UI.new("TextBox", {
			Position = UDim2.fromScale(x, 0),
			Size = UDim2.new(w, -4, 1, 0),
			BackgroundColor3 = UI.Theme.PanelLight,
			TextColor3 = UI.Theme.Text,
			PlaceholderText = placeholder,
			Font = UI.Theme.Font,
			TextScaled = true,
			ClearTextOnFocus = false,
			Text = "",
			Parent = yawRow,
		}, { UI.corner(8) })
	end
	local stageBox = box(0, 0.3, "Etapa")
	local angleBox = box(0.3, 0.35, "Ángulo")
	local apply = UI.button({ Position = UDim2.fromScale(0.65, 0), Size = UDim2.fromScale(0.35, 1), Text = "Aplicar", BackgroundColor3 = Color3.fromRGB(200, 120, 40), MaxTextSize = 16, Parent = yawRow })
	apply.Activated:Connect(function()
		local index, yaw = tonumber(stageBox.Text), tonumber(angleBox.Text)
		if index and yaw then
			call("DebugSetNightmareYaw", { index = index, yaw = yaw })
		end
	end)

	local zzz = UI.button({ LayoutOrder = 50, Size = UDim2.new(1, 0, 0, 32), Text = "+Zzz", BackgroundColor3 = UI.Theme.Good, Parent = panel })
	zzz.Activated:Connect(function()
		call("DebugAddZzz")
	end)
	local reset = UI.button({ LayoutOrder = 51, Size = UDim2.new(1, 0, 0, 32), Text = "Velocidad a 0", BackgroundColor3 = Color3.fromRGB(200, 80, 90), Parent = panel })
	reset.Activated:Connect(function()
		call("DebugSetSpeed", 0)
	end)
end

function DevController.init()
	if player:GetAttribute("IsDev") then
		build()
	else
		local conn
		conn = player:GetAttributeChangedSignal("IsDev"):Connect(function()
			if player:GetAttribute("IsDev") then
				conn:Disconnect()
				build()
			end
		end)
	end
end

return DevController
