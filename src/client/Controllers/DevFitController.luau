-- 🧩 Acomodar objetos (sólo modo prueba): gira, sube/baja y cambia el tamaño de los modelos de
-- la tienda en vivo. Cada cambio se aplica al instante; en la Salida (Output) del servidor sale la
-- línea para pegar en GameConfig.ItemFit.Manual y dejarlo fijo.
-- También trae "🎁 Darme todo" para probar todos los pases y productos sin comprar.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Remotes = require(Shared.Remotes)

local UI = require(script.Parent.UI)
local HudController = require(script.Parent.HudController)

local player = Players.LocalPlayer
local request = Remotes.get("Request") :: RemoteFunction

local DevFitController = {}

local ITEMS = {
	{ Name = "Feather", Label = "🪶 Almohada Pluma", Size = 5.5 },
	{ Name = "Cloud", Label = "☁️ Almohada Nube", Size = 5.5 },
	{ Name = "Star", Label = "⭐ Almohada Estrella", Size = 5.5 },
	{ Name = "KingSizeBed", Label = "👑 Cama King Size", Size = 17 },
	{ Name = "DreamCatcher", Label = "🕸️ Atrapasueños", Size = 3.8 },
	{ Name = "WarmMilk", Label = "🥛 Leche", Size = 1.4 },
	{ Name = "SleepMask", Label = "😴 Antifaz (duérmete)", Size = 1.35 },
}

local current = 1
local values = { Rot = { 0, 0, 0 }, Up = 0, Size = 5.5 }
local refs: any = {}

local function call(action: string, arg: any?)
	task.spawn(request.InvokeServer, request, action, arg)
end

-- Valores actuales del objeto: lo que ya se ajustó en esta sesión, lo de la config o de cero
local function load()
	local item = ITEMS[current]
	local raw = workspace:GetAttribute("DevFit_" .. item.Name)
	local cfg = nil
	if type(raw) == "string" then
		local ok, v = pcall(HttpService.JSONDecode, HttpService, raw)
		cfg = ok and v or nil
	end
	cfg = cfg or (GameConfig.ItemFit.Manual and GameConfig.ItemFit.Manual[item.Name])
	values = {
		Rot = cfg and cfg.Rot and { cfg.Rot[1] or 0, cfg.Rot[2] or 0, cfg.Rot[3] or 0 } or { 0, 0, 0 },
		Up = cfg and cfg.Up or 0,
		Size = cfg and cfg.Size or item.Size,
	}
end

local function show()
	local item = ITEMS[current]
	refs.Name.Text = item.Label
	refs.RotX.Text = "Giro X: " .. values.Rot[1] .. "°"
	refs.RotY.Text = "Giro Y: " .. values.Rot[2] .. "°"
	refs.RotZ.Text = "Giro Z: " .. values.Rot[3] .. "°"
	refs.Up.Text = string.format("Altura: %.2f", values.Up)
	refs.Size.Text = string.format("Tamaño: %.2f", values.Size)
	refs.Line.Text = string.format("%s = { Rot = { %d, %d, %d }, Up = %.2f, Size = %.2f },", item.Name, values.Rot[1], values.Rot[2], values.Rot[3], values.Up, values.Size)
end

local function send()
	call("DebugSetFit", { Name = ITEMS[current].Name, Rot = values.Rot, Up = values.Up, Size = values.Size })
	show()
end

local function build()
	local gui = HudController.Gui :: ScreenGui

	local toggle = UI.button({
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -76, 1, -12),
		Size = UDim2.fromOffset(56, 44),
		Text = "🧩",
		BackgroundColor3 = Color3.fromRGB(60, 60, 70),
		Parent = gui,
	})

	local panel = UI.new("Frame", {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -140, 1, -12),
		Size = UDim2.fromOffset(300, 372),
		BackgroundColor3 = UI.Theme.Panel,
		Visible = false,
		Parent = gui,
	}, {
		UI.corner(12),
		UI.stroke(Color3.fromRGB(120, 200, 255), 2),
		UI.padding(10),
		UI.new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	toggle.Activated:Connect(function()
		panel.Visible = not panel.Visible
		if panel.Visible then
			load()
			show()
		end
	end)

	local header = UI.new("Frame", { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, Parent = panel })
	UI.label({ Size = UDim2.new(1, -34, 1, 0), Text = "🧩 Acomodar objetos", TextColor3 = Color3.fromRGB(150, 220, 255), TextXAlignment = Enum.TextXAlignment.Left, Parent = header })
	local close = UI.button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(26, 26), Text = "X", BackgroundColor3 = Color3.fromRGB(230, 80, 100), Parent = header })
	close.Activated:Connect(function()
		panel.Visible = false
	end)

	-- Selector de objeto  ◀ nombre ▶
	local pick = UI.new("Frame", { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, Parent = panel })
	local prev = UI.button({ Size = UDim2.fromScale(0.15, 1), Text = "◀", Parent = pick })
	refs.Name = UI.label({ Position = UDim2.fromScale(0.15, 0), Size = UDim2.fromScale(0.7, 1), Text = "", Parent = pick })
	local nextB = UI.button({ Position = UDim2.fromScale(0.85, 0), Size = UDim2.fromScale(0.15, 1), Text = "▶", Parent = pick })
	prev.Activated:Connect(function()
		current = (current - 2) % #ITEMS + 1
		load()
		show()
	end)
	nextB.Activated:Connect(function()
		current = current % #ITEMS + 1
		load()
		show()
	end)

	-- Fila:  [ − ]  texto  [ + ]
	local function stepper(order: number, key: string, apply: (number) -> ())
		local row = UI.new("Frame", { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, Parent = panel })
		local minus = UI.button({ Size = UDim2.fromScale(0.2, 1), Text = "−", BackgroundColor3 = Color3.fromRGB(200, 90, 110), Parent = row })
		refs[key] = UI.label({ Position = UDim2.fromScale(0.2, 0), Size = UDim2.fromScale(0.6, 1), Text = "", Parent = row })
		local plus = UI.button({ Position = UDim2.fromScale(0.8, 0), Size = UDim2.fromScale(0.2, 1), Text = "+", BackgroundColor3 = UI.Theme.Good, Parent = row })
		minus.Activated:Connect(function()
			apply(-1)
			send()
		end)
		plus.Activated:Connect(function()
			apply(1)
			send()
		end)
	end
	stepper(3, "RotX", function(d) values.Rot[1] = (values.Rot[1] + d * 15) % 360 end)
	stepper(4, "RotY", function(d) values.Rot[2] = (values.Rot[2] + d * 15) % 360 end)
	stepper(5, "RotZ", function(d) values.Rot[3] = (values.Rot[3] + d * 15) % 360 end)
	stepper(6, "Up", function(d) values.Up = math.floor((values.Up + d * 0.1) * 100 + 0.5) / 100 end)
	stepper(7, "Size", function(d) values.Size = math.max(0.2, math.floor((values.Size + d * 0.25) * 100 + 0.5) / 100) end)

	-- Línea para pegar en GameConfig.ItemFit.Manual (también sale en la Salida)
	refs.Line = UI.new("TextBox", {
		LayoutOrder = 8,
		Size = UDim2.new(1, 0, 0, 40),
		BackgroundColor3 = UI.Theme.PanelLight,
		TextColor3 = Color3.fromRGB(200, 255, 200),
		Font = Enum.Font.Code,
		TextScaled = true,
		TextWrapped = true,
		ClearTextOnFocus = false,
		TextEditable = false,
		Text = "",
		Parent = panel,
	}, { UI.corner(8) })

	local actions = UI.new("Frame", { LayoutOrder = 9, Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, Parent = panel })
	local reset = UI.button({ Size = UDim2.new(0.5, -3, 1, 0), Text = "↺ Automático", BackgroundColor3 = Color3.fromRGB(110, 110, 140), Parent = actions })
	reset.Activated:Connect(function()
		call("DebugSetFit", { Name = ITEMS[current].Name, Reset = true })
		values = { Rot = { 0, 0, 0 }, Up = 0, Size = ITEMS[current].Size }
		show()
	end)
	local all = UI.button({ Position = UDim2.new(0.5, 3, 0, 0), Size = UDim2.new(0.5, -3, 1, 0), Text = "🎁 Darme todo", BackgroundColor3 = Color3.fromRGB(230, 150, 60), Parent = actions })
	all.Activated:Connect(function()
		call("DebugGrantAll")
	end)

	load()
	show()
end

function DevFitController.init()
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

return DevFitController
