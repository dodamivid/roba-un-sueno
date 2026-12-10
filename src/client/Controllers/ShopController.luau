-- Tienda estilo tarjetas (como los juegos top): encabezado de color con X grande, pestañas,
-- y una cuadrícula de tarjetas con ícono grande, píldora de beneficio y botones de precio
-- (rojo = Zzz, morado = Robux). Se escala sola para PC y celular.
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Worlds = require(Shared.Config.Worlds)
local Products = require(Shared.Config.Products)
local Cosmetics = require(Shared.Config.Cosmetics)
local Format = require(Shared.Format)
local Formulas = require(Shared.Formulas)
local Remotes = require(Shared.Remotes)

local UI = require(script.Parent.UI)
local Loc = require(script.Parent.LocalizationController)
local HudController = require(script.Parent.HudController)

local player = Players.LocalPlayer
local requestRemote = Remotes.get("Request") :: RemoteFunction

local ShopController = {}

local FONT = UI.Theme.Font
local ZZZ_COLOR = Color3.fromRGB(230, 70, 80) -- botón de precio en Zzz
local ROBUX_COLOR = Color3.fromRGB(150, 70, 230) -- botón de precio en Robux
local DISABLED = Color3.fromRGB(110, 110, 125)
local HEADER = Color3.fromRGB(240, 90, 200)
local QUICK = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local BOUNCE = TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

local frame: Frame? = nil
local title: TextLabel? = nil
local content: ScrollingFrame? = nil
local tabButtons = {}
local currentTab = "upgrades"
local priceCache: { [string]: string } = {}

local function attr(name: string, default: any)
	local value = player:GetAttribute(name)
	return if value == nil then default else value
end

local function decodeAttr(name: string, default: any)
	local raw = player:GetAttribute(name)
	if type(raw) ~= "string" or raw == "" then
		return default
	end
	local ok, value = pcall(HttpService.JSONDecode, HttpService, raw)
	return if ok then value else default
end

local function request(action: string, arg: any?)
	task.spawn(function()
		requestRemote:InvokeServer(action, arg)
	end)
end

-- ===== Piezas visuales =====

local function outlinedText(props)
	local defaults = {
		BackgroundTransparency = 1,
		Font = FONT,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
		TextStrokeTransparency = 0,
		TextStrokeColor3 = Color3.fromRGB(30, 20, 40),
		Text = "",
	}
	for k, v in props do
		defaults[k] = v
	end
	return UI.new("TextLabel", defaults)
end

local function pressable(button: GuiButton)
	local scale = UI.new("UIScale", { Parent = button })
	button.MouseEnter:Connect(function()
		TweenService:Create(scale, QUICK, { Scale = 1.05 }):Play()
	end)
	button.MouseLeave:Connect(function()
		TweenService:Create(scale, QUICK, { Scale = 1 }):Play()
	end)
	button.MouseButton1Down:Connect(function()
		TweenService:Create(scale, QUICK, { Scale = 0.92 }):Play()
	end)
	button.MouseButton1Up:Connect(function()
		TweenService:Create(scale, BOUNCE, { Scale = 1 }):Play()
	end)
end

local function priceButton(parent: Instance, order: number, widthScale: number, text: string, color: Color3, enabled: boolean, onClick: (() -> ())?)
	local button = UI.new("TextButton", {
		LayoutOrder = order,
		Size = UDim2.fromScale(widthScale, 1),
		AutoButtonColor = false,
		BackgroundColor3 = if enabled then color else DISABLED,
		Font = FONT,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
		TextStrokeTransparency = 0,
		TextStrokeColor3 = Color3.fromRGB(30, 20, 40),
		Text = text,
		Parent = parent,
	}, {
		UI.corner(10),
		UI.stroke(Color3.fromRGB(30, 15, 40), 3),
		UI.new("UIGradient", { Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(185, 185, 185)), Rotation = 90 }),
		UI.new("UIPadding", { PaddingTop = UDim.new(0.18, 0), PaddingBottom = UDim.new(0.18, 0), PaddingLeft = UDim.new(0.08, 0), PaddingRight = UDim.new(0.08, 0) }),
	})
	if enabled and onClick then
		pressable(button)
		button.Activated:Connect(onClick)
	end
	return button
end

-- data = { Title, Subtitle, Icon = {Icon, Image, Color}, Stat, Buttons = { {Text, Color, Enabled, OnClick} } }
local function card(order: number, data)
	local color = (data.Icon and data.Icon.Color) or UI.Theme.Accent
	local c = UI.new("Frame", {
		LayoutOrder = order,
		BackgroundColor3 = color,
		Parent = content,
	}, {
		UI.corner(14),
		UI.stroke(Color3.new(1, 1, 1), 4),
		UI.new("UIGradient", { Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(175, 175, 190)), Rotation = 90 }),
	})

	-- Título y subtítulo
	outlinedText({ Position = UDim2.fromScale(0.05, 0.03), Size = UDim2.fromScale(0.9, 0.13), Text = data.Title, Parent = c })
	outlinedText({ Position = UDim2.fromScale(0.08, 0.155), Size = UDim2.fromScale(0.84, 0.075), Text = data.Subtitle or "", Parent = c })

	-- Ícono grande (emoji o imagen)
	local icon = data.Icon or {}
	if icon.Image and icon.Image ~= 0 then
		UI.new("ImageLabel", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.47),
			Size = UDim2.fromScale(0.62, 0.38),
			Image = "rbxassetid://" .. icon.Image,
			ScaleType = Enum.ScaleType.Fit,
			Parent = c,
		})
	else
		local emoji = UI.new("TextLabel", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.47),
			Size = UDim2.fromScale(0.62, 0.36),
			Font = FONT,
			TextScaled = true,
			Text = icon.Icon or "✨",
			Parent = c,
		})
		-- flota suavecito
		local base = emoji.Position
		TweenService:Create(emoji, TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
			Position = base + UDim2.fromScale(0, -0.025),
		}):Play()
	end

	-- Píldora de beneficio
	local stat = UI.new("Frame", {
		Position = UDim2.fromScale(0.05, 0.68),
		Size = UDim2.fromScale(0.9, 0.12),
		BackgroundColor3 = Color3.fromRGB(30, 25, 45),
		BackgroundTransparency = 0.35,
		Parent = c,
	}, { UI.corner(10), UI.new("UIPadding", { PaddingTop = UDim.new(0.14, 0), PaddingBottom = UDim.new(0.14, 0), PaddingLeft = UDim.new(0.05, 0), PaddingRight = UDim.new(0.05, 0) }) })
	outlinedText({ Size = UDim2.fromScale(1, 1), Text = data.Stat or "", Parent = stat })

	-- Botones de precio
	local row = UI.new("Frame", {
		Position = UDim2.fromScale(0.05, 0.83),
		Size = UDim2.fromScale(0.9, 0.14),
		BackgroundTransparency = 1,
		Parent = c,
	}, {
		UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0.03, 0), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local buttons = data.Buttons or {}
	local width = if #buttons > 1 then (1 - 0.03 * (#buttons - 1)) / #buttons else 1
	for i, b in buttons do
		priceButton(row, i, width, b.Text, b.Color, b.Enabled, b.OnClick)
	end
	return c
end

local function clear()
	if not content then
		return
	end
	for _, child in content:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
end

-- ===== Precios en Robux =====

local function fetchPrice(key: string, id: number, isPass: boolean)
	if priceCache[key] or id == 0 then
		return
	end
	priceCache[key] = "…"
	task.spawn(function()
		local ok, info = pcall(MarketplaceService.GetProductInfo, MarketplaceService, id, if isPass then Enum.InfoType.GamePass else Enum.InfoType.Product)
		if ok and info and info.PriceInRobux then
			priceCache[key] = "R$ " .. info.PriceInRobux
		else
			priceCache[key] = nil
		end
		if frame and frame.Visible then
			ShopController.render()
		end
	end)
end

-- ===== Pestañas =====

local function renderUpgrades()
	local level = attr("BedLevel", 0)
	local mult = attr("SleepMult", 1) -- total de bonos (pases, renacer, almohada, estela, racha...)
	local maxBed = level >= GameConfig.Bed.MaxLevel
	local nextGain = string.format("%.2f", Formulas.bedGain(level + 1, mult))
	card(1, {
		Title = Loc.t("ui.upgradeBed", { level = level }),
		Subtitle = "",
		Icon = Products.UpgradeIcons.UpgradeBed,
		Stat = if maxBed then Loc.t("ui.maxed") else Loc.t("ui.upgradeBed.desc", { gain = nextGain }),
		Buttons = {
			{
				Text = if maxBed then Loc.t("ui.maxed") else "💤 " .. Format.number(Formulas.bedUpgradeCost(level)),
				Color = ZZZ_COLOR,
				Enabled = not maxBed,
				OnClick = function()
					request("UpgradeBed")
				end,
			},
		},
	})

	local baseSlots = attr("BaseJarSlots", GameConfig.Jars.StartingSlots)
	local maxJars = baseSlots >= GameConfig.Jars.MaxSlots
	card(2, {
		Title = Loc.t("ui.buyJar", { slots = attr("JarSlots", baseSlots), max = GameConfig.Jars.MaxSlots }),
		Subtitle = "",
		Icon = Products.UpgradeIcons.BuyJar,
		Stat = Loc.t("ui.buyJar.desc"),
		Buttons = {
			{
				Text = if maxJars then Loc.t("ui.maxed") else "💤 " .. Format.number(Formulas.jarCost(baseSlots)),
				Color = ZZZ_COLOR,
				Enabled = not maxJars,
				OnClick = function()
					request("BuyJar")
				end,
			},
		},
	})
end

local function renderWorlds()
	local unlocked = decodeAttr("Unlocked", {})
	for i, world in Worlds do
		local isUnlocked = table.find(unlocked, world.Id) ~= nil
		local prevUnlocked = i == 1 or table.find(unlocked, Worlds[i - 1].Id) ~= nil
		card(i, {
			Title = Loc.t("world." .. world.Id),
			Subtitle = Loc.t("ui.stageSign", { n = i, world = "" }),
			Icon = Products.UpgradeIcons.World,
			Stat = Loc.t("ui.worldInfo", { speed = world.NightmareSpeed, mult = world.Multiplier }),
			Buttons = {
				{
					Text = if isUnlocked then Loc.t("ui.unlocked") else "💤 " .. Format.number(world.UnlockCost),
					Color = ZZZ_COLOR,
					Enabled = not isUnlocked and prevUnlocked,
					OnClick = function()
						request("UnlockWorld", world.Id)
					end,
				},
			},
		})
	end
end

local function renderStore()
	local passes = decodeAttr("Passes", {})
	for i, key in Products.Order do
		local pass = Products.GamePasses[key]
		local product = Products.DevProducts[key]
		local item = pass or product
		if item then
			local buttonText, enabled
			if pass and passes[key] then
				buttonText, enabled = Loc.t("ui.owned"), false
			elseif item.Id == 0 then
				-- en modo prueba se puede "comprar" gratis para calarlo
				local dev = player:GetAttribute("IsDev") == true
				buttonText, enabled = if dev then Loc.t("ui.devTest") else Loc.t("ui.unavailable"), dev
			else
				fetchPrice(key, item.Id, pass ~= nil)
				local price = priceCache[key]
				buttonText = if price and price ~= "…" then price else Loc.t("ui.buy")
				enabled = true
			end
			card(i, {
				Title = Loc.t("product." .. key .. ".name"),
				Subtitle = if pass then "∞" else "",
				Icon = item,
				Stat = Loc.t("product." .. key .. ".desc"),
				Buttons = {
					{
						Text = buttonText,
						Color = ROBUX_COLOR,
						Enabled = enabled,
						OnClick = function()
							request("Purchase", key)
						end,
					},
				},
			})
		end
	end
end

-- Almohadas / estelas: comprar con Zzz, desbloquear con renacimientos o con Robux; equipar
local EQUIP_COLOR = Color3.fromRGB(90, 140, 255)
local EQUIPPED_COLOR = Color3.fromRGB(70, 190, 120)

local function renderCosmetics(kind: string)
	local owned = decodeAttr("Owned", {})
	local equipped = decodeAttr("Equipped", {})
	local passes = decodeAttr("Passes", {})
	local rebirths = attr("Rebirths", 0)
	local zzz = attr("Zzz", 0)
	local ids = {}
	for id in Cosmetics[kind] do
		table.insert(ids, id)
	end
	table.sort(ids, function(a, b)
		return Cosmetics[kind][a].Order < Cosmetics[kind][b].Order
	end)
	for i, id in ids do
		local item = Cosmetics[kind][id]
		local price = item.Price
		local has
		if price.Pass then
			has = passes[price.Pass] == true
		elseif price.Rebirths then
			has = rebirths >= price.Rebirths
		else
			has = owned[kind] ~= nil and owned[kind][id] == true
		end
		if player:GetAttribute("IsDev") == true then
			has = true -- modo prueba: todo disponible para equipar
		end
		local button
		if has then
			local isOn = equipped[kind] == id
			button = {
				Text = if isOn then Loc.t("ui.equipped") else Loc.t("ui.equip"),
				Color = if isOn then EQUIPPED_COLOR else EQUIP_COLOR,
				Enabled = true,
				OnClick = function()
					request("EquipCosmetic", { Kind = kind, Id = id })
				end,
			}
		elseif price.Zzz then
			button = {
				Text = "💤 " .. Format.number(price.Zzz),
				Color = ZZZ_COLOR,
				Enabled = zzz >= price.Zzz,
				OnClick = function()
					request("BuyCosmetic", { Kind = kind, Id = id })
				end,
			}
		elseif price.Rebirths then
			button = { Text = Loc.t("ui.needRebirths", { n = price.Rebirths }), Color = DISABLED, Enabled = false }
		else
			local pass = Products.GamePasses[price.Pass]
			local dev = player:GetAttribute("IsDev") == true
			local available = pass ~= nil and (pass.Id ~= 0 or dev)
			local text = Loc.t("ui.unavailable")
			if pass and pass.Id == 0 and dev then
				text = Loc.t("ui.devTest")
			elseif available then
				fetchPrice(price.Pass, pass.Id, true)
				local p = priceCache[price.Pass]
				text = if p and p ~= "…" then p else Loc.t("ui.buy")
			end
			button = {
				Text = text,
				Color = ROBUX_COLOR,
				Enabled = available,
				OnClick = function()
					request("Purchase", price.Pass)
				end,
			}
		end
		card(i, {
			Title = Loc.t(string.lower(kind) .. "." .. id .. ".name"),
			Subtitle = "",
			Icon = item,
			Stat = Loc.t("ui.cosmeticMult", { mult = item.Mult }),
			Buttons = { button },
		})
	end
end

function ShopController.render()
	if not (frame and frame.Visible) then
		return
	end
	clear()
	if currentTab == "upgrades" then
		renderUpgrades()
	elseif currentTab == "worlds" then
		renderWorlds()
	elseif currentTab == "pillows" then
		renderCosmetics("Pillow")
	elseif currentTab == "trails" then
		renderCosmetics("Trail")
	else
		renderStore()
	end
	for id, button in tabButtons do
		local active = id == currentTab
		button.BackgroundColor3 = if active then Color3.fromRGB(255, 200, 70) else Color3.fromRGB(70, 60, 110)
		button.TextColor3 = if active then Color3.fromRGB(60, 35, 10) else Color3.new(1, 1, 1)
		button.Text = Loc.t("ui.tab." .. id)
	end
	if title then
		title.Text = "🛒 " .. Loc.t("ui.shop")
	end
end

local function show(visible: boolean)
	if not frame then
		return
	end
	if visible and not frame.Visible then
		frame.Visible = true
		local scale = frame:FindFirstChild("Pop") :: UIScale?
		if scale then
			scale.Scale = 0.85
			TweenService:Create(scale, BOUNCE, { Scale = 1 }):Play()
		end
	elseif not visible then
		frame.Visible = false
	end
	ShopController.render()
end

-- Abre la tienda directo en una pestaña (la usan los puestos del Mercado de Sueños)
function ShopController.open(tab: string?)
	if tab and tabButtons[tab] then
		currentTab = tab
	end
	show(true)
end

function ShopController.toggle()
	show(not (frame and frame.Visible))
end

-- ===== Construcción =====

local function build()
	local gui = HudController.Gui :: ScreenGui
	frame = UI.new("Frame", {
		Name = "Shop",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromOffset(780, 500),
		BackgroundColor3 = Color3.fromRGB(28, 24, 40),
		Visible = false,
		ZIndex = 10,
		Parent = gui,
	}, {
		UI.corner(18),
		UI.stroke(Color3.fromRGB(15, 10, 25), 5),
	})
	local f = frame :: Frame
	UI.new("UIScale", { Name = "Pop", Parent = f })

	-- El tamaño del panel se ajusta a la pantalla; todo lo de adentro va en Scale
	local holder = UI.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = f })
	local function rescale()
		local camera = workspace.CurrentCamera
		if camera then
			local vp = camera.ViewportSize
			local s = math.clamp(math.min(vp.X / 860, vp.Y / 580), 0.45, 1.4)
			f.Size = UDim2.fromOffset(780 * s, 500 * s)
		end
	end
	rescale()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)

	-- Encabezado rosa con rayas diagonales y X grande
	local header = UI.new("Frame", {
		Size = UDim2.fromScale(1, 0.15),
		BackgroundColor3 = HEADER,
		Parent = holder,
	}, {
		UI.corner(18),
		UI.new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(255, 130, 220), Color3.fromRGB(220, 70, 190)), Rotation = 90 }),
	})
	for k = 0, 5 do
		UI.new("Frame", {
			Position = UDim2.fromScale(0.5 + k * 0.06, -0.2),
			Size = UDim2.fromScale(0.025, 1.4),
			Rotation = 25,
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.8,
			BorderSizePixel = 0,
			Parent = header,
		})
	end
	header.ClipsDescendants = true
	title = outlinedText({ Position = UDim2.fromScale(0.03, 0.12), Size = UDim2.fromScale(0.6, 0.76), TextXAlignment = Enum.TextXAlignment.Left, Parent = header })
	local close = UI.new("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(0.985, 0.5),
		Size = UDim2.fromScale(0.08, 0.8),
		AutoButtonColor = false,
		BackgroundColor3 = Color3.fromRGB(230, 50, 60),
		Font = FONT,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
		TextStrokeTransparency = 0,
		Text = "X",
		Parent = header,
	}, {
		UI.new("UIAspectRatioConstraint", { AspectRatio = 1.1 }),
		UI.corner(10),
		UI.stroke(Color3.fromRGB(40, 10, 15), 3),
		UI.new("UIPadding", { PaddingTop = UDim.new(0.12, 0), PaddingBottom = UDim.new(0.12, 0) }),
	})
	pressable(close)
	close.Activated:Connect(ShopController.toggle)

	-- Pestañas
	local tabs = UI.new("Frame", {
		Position = UDim2.fromScale(0.03, 0.17),
		Size = UDim2.fromScale(0.94, 0.08),
		BackgroundTransparency = 1,
		Parent = holder,
	}, {
		UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0.015, 0), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local tabIds = if GameConfig.Progression.RequireUnlock
		then { "upgrades", "worlds", "pillows", "trails", "store" }
		else { "upgrades", "pillows", "trails", "store" }
	for order, id in tabIds do
		local button = UI.new("TextButton", {
			LayoutOrder = order,
			Size = UDim2.fromScale((1 - 0.015 * (#tabIds - 1)) / #tabIds, 1),
			AutoButtonColor = false,
			Font = FONT,
			TextScaled = true,
			Parent = tabs,
		}, {
			UI.corner(10),
			UI.stroke(Color3.fromRGB(20, 10, 30), 2),
			UI.new("UIPadding", { PaddingTop = UDim.new(0.15, 0), PaddingBottom = UDim.new(0.15, 0) }),
		})
		pressable(button)
		button.Activated:Connect(function()
			currentTab = id
			ShopController.render()
		end)
		tabButtons[id] = button
	end

	-- Cuadrícula de tarjetas (3 por fila, se desliza si hay más)
	content = UI.new("ScrollingFrame", {
		Position = UDim2.fromScale(0.03, 0.28),
		Size = UDim2.fromScale(0.94, 0.69),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = holder,
	}, {
		UI.new("UIGridLayout", {
			CellSize = UDim2.new(0.315, 0, 0, 10), -- la altura se fija abajo según el ancho
			CellPadding = UDim2.new(0.02, 0, 0, 10),
			SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
		}),
		UI.new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }),
	})
	local scroller = content :: ScrollingFrame
	local grid = scroller:FindFirstChildOfClass("UIGridLayout") :: UIGridLayout
	local function sizeCells()
		local w = scroller.AbsoluteSize.X * 0.315
		grid.CellSize = UDim2.new(0.315, 0, 0, math.floor(w * 1.3)) -- tarjetas verticales
		grid.CellPadding = UDim2.new(0.02, 0, 0, math.floor(w * 0.06))
	end
	sizeCells()
	scroller:GetPropertyChangedSignal("AbsoluteSize"):Connect(sizeCells)
end

function ShopController.init()
	build()
	HudController.onShop(ShopController.toggle)
	-- Sólo re-dibujar cuando cambia algo que afecta la tienda (no cada tick de Zzz)
	local relevant = { BedLevel = true, JarSlots = true, BaseJarSlots = true, Unlocked = true, Passes = true, SleepMultiplier = true, SleepMult = true, Owned = true, Equipped = true, Rebirths = true, IsDev = true }
	player.AttributeChanged:Connect(function(name)
		if relevant[name] then
			ShopController.render()
		end
	end)
	Loc.Changed:Connect(ShopController.render)

	-- Puestos del Mercado de Sueños: su prompt trae el Attribute OpenShopTab
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		local tab = prompt:GetAttribute("OpenShopTab")
		if type(tab) == "string" then
			ShopController.open(tab)
		end
	end)
end

return ShopController
