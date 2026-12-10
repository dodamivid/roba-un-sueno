-- HUD estilo cartoon, todo en Scale (se adapta a PC y celular):
--   arriba: Zzz (con animación al ganar) y velocidad + barra de progreso a la siguiente etapa
--   centro: tarjeta "LLEVAS" cuando cargas un sueño (borde del color de su rareza)
--   izquierda: Tienda / idioma / sonido     abajo: inventario rápido (Leche Tibia, Atrapasueños) y Despertar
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
local Worlds = require(Shared.Config.Worlds)
local Products = require(Shared.Config.Products)
local GameConfig = require(Shared.Config.GameConfig)

local UI = require(script.Parent.UI)
local Loc = require(script.Parent.LocalizationController)
local Music = require(script.Parent.MusicController)

local player = Players.LocalPlayer
local request = Remotes.get("Request") :: RemoteFunction

local HudController = {}
HudController.Gui = nil :: ScreenGui?

local shopCallback: (() -> ())? = nil
local refs: any = {}
local lastZzz: number? = nil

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

-- ===== Helpers de estilo (todo en Scale) =====

local FONT = UI.Theme.Font
local QUICK = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local BOUNCE = TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

local function aspect(ratio: number)
	return UI.new("UIAspectRatioConstraint", { AspectRatio = ratio })
end

local function scaleText(props)
	local defaults = {
		BackgroundTransparency = 1,
		Font = FONT,
		TextScaled = true,
		TextColor3 = UI.Theme.Text,
		TextStrokeTransparency = 0.5,
		Text = "",
	}
	for k, v in props do
		defaults[k] = v
	end
	return UI.new("TextLabel", defaults)
end

local function pill(props, strokeColor: Color3)
	local defaults = { BackgroundColor3 = UI.Theme.Panel, BackgroundTransparency = 0.05 }
	for k, v in props do
		defaults[k] = v
	end
	local frame = UI.new("Frame", defaults, {
		UI.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		UI.new("UIStroke", { Color = strokeColor, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		UI.new("UIGradient", {
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 190, 230)),
			Rotation = 90,
		}),
	})
	UI.new("UIScale", { Name = "Pop", Parent = frame })
	return frame
end

-- Botón cartoon con animación al pasar el mouse y al presionar
local function cartoonButton(props, color: Color3)
	local defaults = {
		AutoButtonColor = false,
		BackgroundColor3 = color,
		Font = FONT,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
		TextStrokeTransparency = 0.4,
		Text = "",
	}
	for k, v in props do
		defaults[k] = v
	end
	local button = UI.new("TextButton", defaults, {
		UI.new("UICorner", { CornerRadius = UDim.new(0.3, 0) }),
		UI.new("UIStroke", { Color = Color3.fromRGB(25, 15, 45), Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		UI.new("UIGradient", { Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(190, 190, 190)), Rotation = 90 }),
		UI.new("UIPadding", { PaddingLeft = UDim.new(0.08, 0), PaddingRight = UDim.new(0.08, 0), PaddingTop = UDim.new(0.12, 0), PaddingBottom = UDim.new(0.12, 0) }),
	})
	local scale = UI.new("UIScale", { Parent = button })
	button.MouseEnter:Connect(function()
		TweenService:Create(scale, QUICK, { Scale = 1.06 }):Play()
	end)
	button.MouseLeave:Connect(function()
		TweenService:Create(scale, QUICK, { Scale = 1 }):Play()
	end)
	button.MouseButton1Down:Connect(function()
		TweenService:Create(scale, QUICK, { Scale = 0.92 }):Play()
	end)
	button.MouseButton1Up:Connect(function()
		TweenService:Create(scale, BOUNCE, { Scale = 1.04 }):Play()
	end)
	return button
end

local function pop(frame: Instance, amount: number)
	local scale = frame:FindFirstChild("Pop") :: UIScale?
	if not scale then
		return
	end
	scale.Scale = amount
	TweenService:Create(scale, BOUNCE, { Scale = 1 }):Play()
end

-- Texto "+123" que sube y se desvanece desde un elemento
local function floatingGain(anchor: GuiObject, text: string)
	local gui = HudController.Gui
	if not gui then
		return
	end
	local pos = anchor.AbsolutePosition + Vector2.new(anchor.AbsoluteSize.X * 0.5, anchor.AbsoluteSize.Y)
	local viewport = gui.AbsoluteSize
	local label = scaleText({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(pos.X / viewport.X, pos.Y / viewport.Y),
		Size = UDim2.fromScale(0.12, 0.045),
		Text = text,
		TextColor3 = UI.Theme.Gold,
		TextStrokeTransparency = 0.2,
		ZIndex = 20,
		Parent = gui,
	})
	local info = TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(label, info, {
		Position = label.Position + UDim2.fromScale(0, 0.06),
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}):Play()
	task.delay(1.15, function()
		label:Destroy()
	end)
end

-- ===== Lógica de datos =====

-- Siguiente etapa a la que tu velocidad todavía no alcanza
local function nextStageInfo(speed: number)
	for i in Worlds do
		local need = Formulas.recommendedSpeed(i)
		if speed < need then
			local prev = if i > 1 then Formulas.recommendedSpeed(i - 1) else 0
			return i, need, prev
		end
	end
	return nil, nil, nil
end

local function decodeCarrying()
	local raw = attr("Carrying", "")
	if raw == "" then
		return nil
	end
	local ok, info = pcall(HttpService.JSONDecode, HttpService, raw)
	return if ok then info else nil
end

local function decodeJson(name: string)
	local raw = player:GetAttribute(name)
	if type(raw) ~= "string" or raw == "" then
		return {}
	end
	local ok, value = pcall(HttpService.JSONDecode, HttpService, raw)
	return if ok and type(value) == "table" then value else {}
end

local function refresh()
	if not refs.ZzzValue then
		return
	end
	local zzz = attr("Zzz", 0)
	local speed = attr("Speed", 0)
	refs.ZzzValue.Text = Format.number(zzz)
	refs.Income.Text = Loc.t("ui.perSecond", { value = "+" .. Format.number(attr("Income", 0)) })
	refs.SpeedValue.Text = Format.number(speed)
	refs.SpeedLabel.Text = Loc.t("ui.speed")

	-- Barra de progreso a la siguiente etapa
	local n, need, prev = nextStageInfo(speed)
	if n then
		local progress = math.clamp((speed - prev) / math.max(need - prev, 0.001), 0, 1)
		TweenService:Create(refs.BarFill, QUICK, { Size = UDim2.fromScale(progress, 1) }):Play()
		refs.BarText.Text = Loc.t("ui.nextStage", { n = n, have = math.floor(speed), need = need })
	else
		refs.BarFill.Size = UDim2.fromScale(1, 1)
		refs.BarText.Text = Loc.t("ui.maxStage")
	end

	-- Tarjeta "LLEVAS"
	local carrying = decodeCarrying()
	refs.CarryCard.Visible = carrying ~= nil
	if carrying then
		local rarity = Formulas.getRarity(carrying.Rarity)
		local color = if rarity then rarity.Color else UI.Theme.Accent
		refs.CarryStroke.Color = color
		refs.CarryTitle.Text = Loc.t("ui.carryTitle")
		refs.CarryName.Text = Loc.t("dream." .. carrying.Dream) .. "  ·  " .. Loc.t("rarity." .. carrying.Rarity)
		refs.CarryName.TextColor3 = color
	end

	-- Estado (durmiendo)
	if attr("Sleeping", false) then
		local passes = decodeJson("Passes")
		local hasMask = passes.SleepMask == true
		local since = attr("SleepSince", workspace:GetServerTimeNow())
		local deep = Formulas.deepSleepMultiplier(workspace:GetServerTimeNow() - since, hasMask)
		local mult = attr("SleepMult", 1) * deep
		local gain = Formulas.bedGain(attr("BedLevel", 0), mult)
		local text = Loc.t("ui.sleeping", { mult = string.format("%.2f", mult), gain = string.format("%.2f", gain) })
		if deep > 1.01 then
			text ..= "\n" .. Loc.t("ui.deepSleep", { mult = string.format("%.2f", deep) })
		end
		refs.Status.Text = text
		refs.Status.Visible = true
	else
		refs.Status.Visible = false
	end

	-- Inventario rápido
	local boostLeft = attr("BoostEnds", 0) - workspace:GetServerTimeNow()
	refs.MilkCount.Text = if boostLeft > 0 then string.format("%d:%02d", math.floor(boostLeft / 60), math.floor(boostLeft % 60)) else "+"
	local shields = attr("Shields", 0)
	refs.CatcherCount.Text = if shields > 0 then "x" .. shields else "+"

	refs.ShopButton.Text = "🛒 " .. Loc.t("ui.shop")
	refs.LangButton.Text = "🌐 " .. Loc.t("ui.langButton")
	refs.WakeButton.Text = "☀️ " .. Loc.t("ui.wake")
	refs.WakeButton.Visible = attr("Sleeping", false)
end

local function onZzzChanged()
	local zzz = attr("Zzz", 0)
	if lastZzz and zzz > lastZzz then
		local delta = zzz - lastZzz
		local income = attr("Income", 0)
		if delta > math.max(income * 2, 1) then
			-- Ganancia grande (vender, paquete...): pop fuerte + "+X" flotando
			pop(refs.ZzzPill, 1.18)
			floatingGain(refs.ZzzPill, "+" .. Format.number(delta))
		else
			pop(refs.ZzzPill, 1.05)
		end
	end
	lastZzz = zzz
end

-- ===== Despertar: botón, saltar o moverse =====

local lastWake = 0
local function requestWake()
	if not attr("Sleeping", false) or os.clock() - lastWake < 0.5 then
		return
	end
	lastWake = os.clock()
	task.spawn(request.InvokeServer, request, "Wake")
end

-- ===== Avisos (toasts) =====

local NOTIFY_COLORS = {
	["notify.caught"] = Color3.fromRGB(255, 110, 110),
	["notify.wake"] = Color3.fromRGB(255, 150, 80),
	["notify.spotted"] = Color3.fromRGB(255, 90, 90),
	["notify.notEnough"] = Color3.fromRGB(255, 110, 110),
	["notify.jarsFull"] = Color3.fromRGB(255, 200, 90),
	["notify.deposited"] = Color3.fromRGB(120, 255, 170),
	["notify.escaped"] = Color3.fromRGB(120, 255, 170),
	["notify.thanks"] = Color3.fromRGB(255, 220, 120),
	["notify.rebirth"] = Color3.fromRGB(255, 140, 210),
}

function HudController.toast(text: string, color: Color3?)
	local container = refs.Toasts
	if not container then
		return
	end
	local toast = UI.new("Frame", {
		ZIndex = 50,
		Size = UDim2.fromScale(1, 0.22),
		BackgroundColor3 = UI.Theme.Panel,
		BackgroundTransparency = 0.05,
		Parent = container,
	}, {
		UI.new("UICorner", { CornerRadius = UDim.new(0.4, 0) }),
		UI.new("UIStroke", { Color = color or UI.Theme.Accent, Thickness = 3 }),
		UI.new("UIPadding", { PaddingLeft = UDim.new(0.04, 0), PaddingRight = UDim.new(0.04, 0), PaddingTop = UDim.new(0.12, 0), PaddingBottom = UDim.new(0.12, 0) }),
	})
	local scale = UI.new("UIScale", { Scale = 0.6, Parent = toast })
	local label = scaleText({ ZIndex = 51, Size = UDim2.fromScale(1, 1), Text = text, TextColor3 = color or UI.Theme.Text, Parent = toast })
	TweenService:Create(scale, BOUNCE, { Scale = 1 }):Play()
	task.delay(3, function()
		local info = TweenInfo.new(0.35)
		TweenService:Create(toast, info, { BackgroundTransparency = 1 }):Play()
		TweenService:Create(label, info, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		local stroke = toast:FindFirstChildOfClass("UIStroke")
		if stroke then
			TweenService:Create(stroke, info, { Transparency = 1 }):Play()
		end
		task.wait(0.4)
		toast:Destroy()
	end)
end

-- ===== Construcción =====

local function inventorySlot(parent: Instance, order: number, icon: string, productKey: string, color: Color3)
	local slot = cartoonButton({ LayoutOrder = order, Size = UDim2.fromScale(0.45, 1), Parent = parent }, color)
	aspect(1).Parent = slot
	-- nombrecito debajo del ícono
	scaleText({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 1.12),
		Size = UDim2.fromScale(1.3, 0.32),
		TextStrokeTransparency = 0.2,
		Text = "",
		Name = "Caption",
		Parent = slot,
	}):SetAttribute("CaptionKey", "product." .. productKey .. ".name")
	-- Imagen del producto si existe (Products.luau → Image); si no, el emoji
	local product = Products.DevProducts[productKey]
	if product and product.Image and product.Image ~= 0 then
		UI.new("ImageLabel", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.02),
			Size = UDim2.fromScale(0.8, 0.62),
			Image = "rbxassetid://" .. product.Image,
			ScaleType = Enum.ScaleType.Fit,
			Parent = slot,
		})
	else
		scaleText({ Size = UDim2.fromScale(1, 0.62), Text = icon, Parent = slot })
	end
	local count = scaleText({ Position = UDim2.fromScale(0, 0.6), Size = UDim2.fromScale(1, 0.4), Text = "+", TextColor3 = UI.Theme.Gold, TextStrokeTransparency = 0.2, Parent = slot })
	-- Si no tienes, al tocarlo abre la compra
	slot.Activated:Connect(function()
		local product = Products.DevProducts[productKey]
		if product and product.Id ~= 0 then
			task.spawn(request.InvokeServer, request, "Purchase", productKey)
		elseif shopCallback then
			shopCallback()
		end
	end)
	return count
end

local function build()
	local gui = UI.new("ScreenGui", {
		Name = "HUD",
		ResetOnSpawn = false,
		IgnoreGuiInset = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = player:WaitForChild("PlayerGui"),
	})
	HudController.Gui = gui

	-- ===== Arriba al centro: Zzz y velocidad =====
	-- Esquina superior izquierda (debajo de los botones de Roblox): el centro queda libre
	local top = UI.new("Frame", {
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.fromScale(0.012, 0.115),
		Size = UDim2.fromScale(0.17, 0.12),
		BackgroundTransparency = 1,
		Parent = gui,
	}, {
		aspect(2.6),
		UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0.06, 0), SortOrder = Enum.SortOrder.LayoutOrder }),
	})

	refs.ZzzPill = pill({ LayoutOrder = 1, Size = UDim2.fromScale(1, 0.47), Parent = top }, UI.Theme.Gold)
	scaleText({ Position = UDim2.fromScale(0.03, 0.1), Size = UDim2.fromScale(0.16, 0.8), Text = "💤", Parent = refs.ZzzPill })
	refs.ZzzValue = scaleText({ Position = UDim2.fromScale(0.26, 0.06), Size = UDim2.fromScale(0.68, 0.58), TextColor3 = UI.Theme.Gold, TextXAlignment = Enum.TextXAlignment.Left, Parent = refs.ZzzPill })
	refs.Income = scaleText({ Position = UDim2.fromScale(0.26, 0.6), Size = UDim2.fromScale(0.68, 0.32), TextColor3 = UI.Theme.SubText, TextXAlignment = Enum.TextXAlignment.Left, Parent = refs.ZzzPill })

	refs.SpeedPill = pill({ LayoutOrder = 2, Size = UDim2.fromScale(1, 0.47), Parent = top }, UI.Theme.Accent)
	scaleText({ Position = UDim2.fromScale(0.03, 0.1), Size = UDim2.fromScale(0.16, 0.8), Text = "⚡", Parent = refs.SpeedPill })
	refs.SpeedValue = scaleText({ Position = UDim2.fromScale(0.27, 0.06), Size = UDim2.fromScale(0.66, 0.58), TextXAlignment = Enum.TextXAlignment.Left, Parent = refs.SpeedPill })
	refs.SpeedLabel = scaleText({ Position = UDim2.fromScale(0.27, 0.6), Size = UDim2.fromScale(0.66, 0.32), TextColor3 = UI.Theme.SubText, TextXAlignment = Enum.TextXAlignment.Left, Parent = refs.SpeedPill })

	-- Barra de progreso hacia la siguiente etapa
	local bar = UI.new("Frame", {
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.fromScale(0.012, 0.245),
		Size = UDim2.fromScale(0.17, 0.026),
		BackgroundColor3 = Color3.fromRGB(25, 20, 45),
		Parent = gui,
	}, {
		aspect(16),
		UI.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		UI.new("UIStroke", { Color = Color3.fromRGB(15, 10, 30), Thickness = 2 }),
	})
	refs.BarFill = UI.new("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Color3.fromRGB(110, 230, 150),
		Parent = bar,
	}, {
		UI.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		UI.new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(120, 255, 170), Color3.fromRGB(80, 200, 255)) }),
	})
	refs.BarText = scaleText({ Size = UDim2.fromScale(1, 1), ZIndex = 2, TextStrokeTransparency = 0.2, Parent = bar })

	-- Tarjeta "LLEVAS" (borde del color de la rareza, late suavecito)
	refs.CarryCard = UI.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.8),
		Size = UDim2.fromScale(0.28, 0.065),
		BackgroundColor3 = UI.Theme.Panel,
		Visible = false,
		Parent = gui,
	}, {
		aspect(6),
		UI.new("UICorner", { CornerRadius = UDim.new(0.35, 0) }),
	})
	refs.CarryStroke = UI.new("UIStroke", { Thickness = 4, Parent = refs.CarryCard })
	refs.CarryTitle = scaleText({ Position = UDim2.fromScale(0.05, 0.05), Size = UDim2.fromScale(0.9, 0.35), TextColor3 = UI.Theme.SubText, Parent = refs.CarryCard })
	refs.CarryName = scaleText({ Position = UDim2.fromScale(0.05, 0.4), Size = UDim2.fromScale(0.9, 0.52), Parent = refs.CarryCard })
	local carryScale = UI.new("UIScale", { Parent = refs.CarryCard })
	task.spawn(function()
		while gui.Parent do
			if refs.CarryCard.Visible then
				carryScale.Scale = 1 + math.sin(os.clock() * 5) * 0.03
			end
			task.wait()
		end
	end)

	refs.Status = scaleText({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.725),
		Size = UDim2.fromScale(0.4, 0.035),
		TextColor3 = Color3.fromRGB(150, 230, 255),
		TextStrokeTransparency = 0.3,
		Visible = false,
		Parent = gui,
	})

	-- ===== Izquierda: Tienda, idioma, sonido =====
	local left = UI.new("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0.012, 0.5),
		Size = UDim2.fromScale(0.13, 0.32),
		BackgroundTransparency = 1,
		Parent = gui,
	}, {
		aspect(0.75),
		UI.new("UIListLayout", { Padding = UDim.new(0.04, 0), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	refs.ShopButton = cartoonButton({ LayoutOrder = 1, Size = UDim2.fromScale(1, 0.38), Parent = left }, Color3.fromRGB(80, 210, 120))
	refs.ShopButton.Activated:Connect(function()
		if shopCallback then
			shopCallback()
		end
	end)
	refs.LangButton = cartoonButton({ LayoutOrder = 2, Size = UDim2.fromScale(1, 0.26), Parent = left }, Color3.fromRGB(110, 90, 200))
	refs.LangButton.Activated:Connect(Loc.toggle)
	local mute = cartoonButton({ LayoutOrder = 3, Size = UDim2.fromScale(0.5, 0.26), Text = "🔊", Parent = left }, Color3.fromRGB(90, 80, 140))
	mute.Activated:Connect(function()
		mute.Text = if Music.toggleMute() then "🔇" else "🔊"
	end)

	-- ===== Abajo al centro: inventario rápido =====
	local inventory = UI.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.935),
		Size = UDim2.fromScale(0.2, 0.11),
		BackgroundColor3 = UI.Theme.Panel,
		BackgroundTransparency = 0.25,
		Parent = gui,
	}, {
		aspect(2.2),
		UI.new("UICorner", { CornerRadius = UDim.new(0.3, 0) }),
		UI.new("UIStroke", { Color = Color3.fromRGB(15, 10, 30), Thickness = 2 }),
		UI.new("UIPadding", { PaddingLeft = UDim.new(0.05, 0), PaddingRight = UDim.new(0.05, 0), PaddingTop = UDim.new(0.1, 0), PaddingBottom = UDim.new(0.1, 0) }),
		UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0.06, 0), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	refs.MilkCount = inventorySlot(inventory, 1, "🥛", "WarmMilk", Color3.fromRGB(120, 170, 255))
	refs.CatcherCount = inventorySlot(inventory, 2, "🕸️", "DreamCatcher", Color3.fromRGB(190, 120, 255))
	refs.Inventory = inventory
	refs.InventoryAspect = inventory:FindFirstChildOfClass("UIAspectRatioConstraint")

	-- Despertar (encima del inventario)
	refs.WakeButton = cartoonButton({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.805),
		Size = UDim2.fromScale(0.18, 0.07),
		TextColor3 = Color3.fromRGB(50, 35, 10),
		Visible = false,
		Parent = gui,
	}, UI.Theme.Gold)
	aspect(3.4).Parent = refs.WakeButton
	refs.WakeButton.Activated:Connect(requestWake)

	-- ===== Avisos =====
	refs.Toasts = UI.new("Frame", {
		ZIndex = 50,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(0.985, 0.4),
		Size = UDim2.fromScale(0.28, 0.3),
		BackgroundTransparency = 1,
		Parent = gui,
	}, {
		UI.new("UIListLayout", { Padding = UDim.new(0.03, 0), HorizontalAlignment = Enum.HorizontalAlignment.Right }),
	})
end

-- Slot extra en la barra de abajo (lo usa "Mis Sueños"); se muestra/oculta con setExtraSlotVisible
function HudController.addExtraSlot(imageId: number, emoji: string, captionKey: string, color: Color3, onClick: () -> ())
	local slot = cartoonButton({ LayoutOrder = 3, Size = UDim2.fromScale(0.3, 1), Visible = false, Parent = refs.Inventory }, color)
	aspect(1).Parent = slot
	if imageId and imageId ~= 0 then
		UI.new("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromScale(0.85, 0.85), Image = "rbxassetid://" .. imageId, ScaleType = Enum.ScaleType.Fit, Parent = slot })
	else
		scaleText({ Size = UDim2.fromScale(1, 0.8), Text = emoji, Parent = slot })
	end
	scaleText({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 1.12), Size = UDim2.fromScale(1.3, 0.32), TextStrokeTransparency = 0.2, Name = "Caption", Parent = slot }):SetAttribute("CaptionKey", captionKey)
	slot.Activated:Connect(onClick)
	refs.ExtraSlot = slot
	HudController.refreshCaptions()
	return slot
end

function HudController.setExtraSlotVisible(visible: boolean)
	local slot = refs.ExtraSlot
	if not slot or slot.Visible == visible then
		return
	end
	slot.Visible = visible
	-- con 3 íconos la barra se ensancha
	local width = if visible then 0.3 else 0.45
	for _, child in refs.Inventory:GetChildren() do
		if child:IsA("GuiButton") then
			child.Size = UDim2.fromScale(width, 1)
		end
	end
	if refs.InventoryAspect then
		refs.InventoryAspect.AspectRatio = if visible then 3.2 else 2.2
	end
	refs.Inventory.Size = UDim2.fromScale(if visible then 0.29 else 0.2, 0.11)
	if visible then
		local scale = slot:FindFirstChildOfClass("UIScale")
		if scale then
			scale.Scale = 0.6
			TweenService:Create(scale, BOUNCE, { Scale = 1 }):Play()
		end
	end
end

-- Traduce los nombrecitos debajo de los íconos de la barra
function HudController.refreshCaptions()
	if not refs.Inventory then
		return
	end
	for _, d in refs.Inventory:GetDescendants() do
		if d:IsA("TextLabel") and d:GetAttribute("CaptionKey") then
			d.Text = Loc.t(d:GetAttribute("CaptionKey"))
		end
	end
end

-- ===== Indicador de etapa (arriba al centro) =====
-- Muestra en qué etapa estás según tu posición; al cruzar a otra etapa aparece un título grande unos segundos.
local stageLayout = Formulas.stageLayout()
local currentStage = 0

local function stageAt(z: number): number
	local rel = z - GameConfig.Layout.Origin.Z
	for i, st in stageLayout.Stages do
		if rel >= st.ZStart and rel < st.ZEnd then
			return i
		end
	end
	return 0
end

local function stageText(i: number): string
	return Loc.t("ui.stageSign", { n = i, world = "world." .. Worlds[i].Id })
end

local function buildStageBanner(gui: ScreenGui)
	refs.StageChip = pill({
		Name = "StageChip",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.012),
		Size = UDim2.fromScale(0.26, 0.05),
		Visible = false,
		Parent = gui,
	}, UI.Theme.Gold)
	aspect(7).Parent = refs.StageChip
	refs.StageChipText = scaleText({
		Position = UDim2.fromScale(0.05, 0.12),
		Size = UDim2.fromScale(0.9, 0.76),
		TextStrokeTransparency = 0.3,
		Parent = refs.StageChip,
	})

	refs.StageFlash = scaleText({
		Name = "StageFlash",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.22),
		Size = UDim2.fromScale(0.5, 0.08),
		TextStrokeTransparency = 0,
		TextTransparency = 1,
		TextStrokeColor3 = Color3.new(0, 0, 0),
		Visible = false,
		Parent = gui,
	})
end

local function flashStage(i: number, color: Color3)
	local label = refs.StageFlash
	label.Text = stageText(i)
	label.TextColor3 = color
	label.TextTransparency = 1
	label.TextStrokeTransparency = 1
	label.Visible = true
	local inInfo = TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	TweenService:Create(label, inInfo, { TextTransparency = 0, TextStrokeTransparency = 0.2 }):Play()
	task.delay(1.8, function()
		if label.Text ~= stageText(i) then
			return
		end
		local out = TweenService:Create(label, TweenInfo.new(0.6), { TextTransparency = 1, TextStrokeTransparency = 1 })
		out:Play()
		out.Completed:Wait()
		if label.TextTransparency >= 1 then
			label.Visible = false
		end
	end)
end

local function updateStage()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local i = if root then stageAt(root.Position.Z) else 0
	if i == currentStage then
		return
	end
	currentStage = i
	local chip = refs.StageChip
	if i == 0 then
		chip.Visible = false
		return
	end
	local color = Worlds[i].Theme and Worlds[i].Theme.Props and Worlds[i].Theme.Props[1] or UI.Theme.Gold
	refs.StageChipText.Text = stageText(i)
	local stroke = chip:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Color = color
	end
	chip.Visible = true
	pop(chip, 1.15)
	flashStage(i, color)
end

function HudController.init()
	build()
	buildStageBanner(HudController.Gui :: ScreenGui)
	refresh()
	lastZzz = attr("Zzz", 0)
	player.AttributeChanged:Connect(function(name)
		if name == "Zzz" then
			onZzzChanged()
		end
		refresh()
	end)
	Loc.Changed:Connect(refresh)
	Loc.Changed:Connect(HudController.refreshCaptions)
	Loc.Changed:Connect(function()
		if currentStage > 0 then
			refs.StageChipText.Text = stageText(currentStage)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.2)
			updateStage()
		end
	end)
	HudController.refreshCaptions()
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
