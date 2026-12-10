-- Tienda: mejoras con Zzz, mundos y productos con Robux.
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Worlds = require(Shared.Config.Worlds)
local Products = require(Shared.Config.Products)
local Format = require(Shared.Format)
local Formulas = require(Shared.Formulas)
local Remotes = require(Shared.Remotes)

local UI = require(script.Parent.UI)
local Loc = require(script.Parent.LocalizationController)
local HudController = require(script.Parent.HudController)

local player = Players.LocalPlayer
local requestRemote = Remotes.get("Request") :: RemoteFunction

local ShopController = {}

local frame: Frame? = nil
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

-- Cuadrito con el ícono del producto (emoji o imagen si config trae Image)
local function iconTile(parent: Instance, icon)
	local tile = UI.new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = icon and icon.Color or UI.Theme.Accent,
		Parent = parent,
	}, {
		UI.new("UIAspectRatioConstraint", { AspectRatio = 1 }),
		UI.corner(12),
		UI.stroke(Color3.fromRGB(20, 10, 40), 2),
		UI.new("UIGradient", { Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 170)), Rotation = 90 }),
	})
	if icon and icon.Image and icon.Image ~= 0 then
		UI.new("ImageLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(0.85, 0.85),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Image = "rbxassetid://" .. icon.Image,
			ScaleType = Enum.ScaleType.Fit,
			Parent = tile,
		})
	else
		UI.new("TextLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Font = UI.Theme.Font,
			TextScaled = true,
			Text = icon and icon.Icon or "✨",
			Parent = tile,
		}, { UI.padding(6) })
	end
	return tile
end

local function row(order: number, title: string, desc: string, buttonText: string, enabled: boolean, onClick: (() -> ())?, icon: any?)
	local r = UI.new("Frame", {
		LayoutOrder = order,
		Size = UDim2.new(1, -8, 0, 84),
		BackgroundColor3 = UI.Theme.PanelLight,
		Parent = content,
	}, { UI.corner(12), UI.padding(8) })
	local iconHolder = UI.new("Frame", { Size = UDim2.fromScale(0.15, 1), BackgroundTransparency = 1, Parent = r })
	iconTile(iconHolder, icon)
	local texts = UI.new("Frame", { Position = UDim2.fromScale(0.17, 0), Size = UDim2.fromScale(0.5, 1), BackgroundTransparency = 1, Parent = r })
	UI.label({ Size = UDim2.new(1, 0, 0.5, 0), Text = title, TextXAlignment = Enum.TextXAlignment.Left, MaxTextSize = 24, Parent = texts })
	UI.label({
		Position = UDim2.fromScale(0, 0.52),
		Size = UDim2.new(1, 0, 0.45, 0),
		Text = desc,
		TextColor3 = UI.Theme.SubText,
		TextXAlignment = Enum.TextXAlignment.Left,
		MaxTextSize = 18,
		Parent = texts,
	})
	local button = UI.button({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.new(0.33, 0, 0.85, 0),
		Text = buttonText,
		BackgroundColor3 = if enabled then UI.Theme.Good else UI.Theme.Disabled,
		AutoButtonColor = enabled,
		Parent = r,
	})
	if enabled and onClick then
		button.Activated:Connect(onClick)
	end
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

local function renderUpgrades()
	local level = attr("BedLevel", 0)
	local mult = attr("SleepMultiplier", 1)
	if level >= GameConfig.Bed.MaxLevel then
		row(1, Loc.t("ui.upgradeBed", { level = level }), "", Loc.t("ui.maxed"), false, nil, Products.UpgradeIcons.UpgradeBed)
	else
		local nextGain = string.format("%.2f", Formulas.bedGain(level + 1, mult))
		row(1, Loc.t("ui.upgradeBed", { level = level }), Loc.t("ui.upgradeBed.desc", { gain = nextGain }),
			Loc.t("ui.cost", { cost = Format.number(Formulas.bedUpgradeCost(level)) }), true, function()
				request("UpgradeBed")
			end, Products.UpgradeIcons.UpgradeBed)
	end

	local baseSlots = attr("BaseJarSlots", GameConfig.Jars.StartingSlots)
	local title = Loc.t("ui.buyJar", { slots = attr("JarSlots", baseSlots), max = GameConfig.Jars.MaxSlots })
	if baseSlots >= GameConfig.Jars.MaxSlots then
		row(2, title, Loc.t("ui.buyJar.desc"), Loc.t("ui.maxed"), false, nil, Products.UpgradeIcons.BuyJar)
	else
		row(2, title, Loc.t("ui.buyJar.desc"), Loc.t("ui.cost", { cost = Format.number(Formulas.jarCost(baseSlots)) }), true, function()
			request("BuyJar")
		end, Products.UpgradeIcons.BuyJar)
	end
end

local function renderWorlds()
	local unlocked = decodeAttr("Unlocked", {})
	for i, world in Worlds do
		local isUnlocked = table.find(unlocked, world.Id) ~= nil
		local prevUnlocked = i == 1 or table.find(unlocked, Worlds[i - 1].Id) ~= nil
		local desc = Loc.t("ui.worldInfo", { speed = world.NightmareSpeed, mult = world.Multiplier })
		if isUnlocked then
			row(i, Loc.t("world." .. world.Id), desc, Loc.t("ui.unlocked"), false, nil, Products.UpgradeIcons.World)
		else
			row(i, Loc.t("world." .. world.Id), desc, Loc.t("ui.cost", { cost = Format.number(world.UnlockCost) }), prevUnlocked, function()
				request("UnlockWorld", world.Id)
			end, Products.UpgradeIcons.World)
		end
	end
end

local function fetchPrice(key: string, id: number, isPass: boolean)
	if priceCache[key] or id == 0 then
		return
	end
	priceCache[key] = "…"
	task.spawn(function()
		local ok, info = pcall(
			MarketplaceService.GetProductInfo,
			MarketplaceService,
			id,
			if isPass then Enum.InfoType.GamePass else Enum.InfoType.Product
		)
		if ok and info and info.PriceInRobux then
			priceCache[key] = "R$ " .. info.PriceInRobux
		else
			priceCache[key] = nil
		end
		if frame and frame.Visible and currentTab == "store" then
			ShopController.render()
		end
	end)
end

local function renderStore()
	local passes = decodeAttr("Passes", {})
	for i, key in Products.Order do
		local pass = Products.GamePasses[key]
		local product = Products.DevProducts[key]
		local item = pass or product
		if item then
			local title = Loc.t("product." .. key .. ".name")
			local desc = Loc.t("product." .. key .. ".desc")
			if item.Id == 0 then
				row(i, title, desc, Loc.t("ui.unavailable"), false, nil, item)
			elseif pass and passes[key] then
				row(i, title, desc, Loc.t("ui.owned"), false, nil, item)
			else
				fetchPrice(key, item.Id, pass ~= nil)
				local price = priceCache[key]
				local text = if price and price ~= "…" then price else Loc.t("ui.buy")
				row(i, title, desc, text, true, function()
					request("Purchase", key)
				end, item)
			end
		end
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
	else
		renderStore()
	end
	for id, button in tabButtons do
		button.BackgroundColor3 = if id == currentTab then UI.Theme.Accent else UI.Theme.PanelLight
		button.Text = Loc.t("ui.tab." .. id)
	end
	frame.Title.Text = "🛒 " .. Loc.t("ui.shop")
end

-- Abre la tienda directo en una pestaña (la usan los puestos del Mercado de Sueños)
function ShopController.open(tab: string?)
	if not frame then
		return
	end
	if tab and tabButtons[tab] then
		currentTab = tab
	end
	frame.Visible = true
	ShopController.render()
end

function ShopController.toggle()
	if not frame then
		return
	end
	frame.Visible = not frame.Visible
	ShopController.render()
end

local function build()
	local gui = HudController.Gui :: ScreenGui
	frame = UI.new("Frame", {
		Name = "Shop",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.55),
		Size = UDim2.fromOffset(560, 440),
		BackgroundColor3 = UI.Theme.Panel,
		Visible = false,
		Parent = gui,
	}, { UI.corner(16), UI.stroke(UI.Theme.Accent, 3) })
	local f = frame :: Frame

	-- Se ajusta al tamaño de pantalla (PC y celular)
	local scale = UI.new("UIScale", { Parent = f })
	local function rescale()
		local camera = workspace.CurrentCamera
		if camera then
			local vp = camera.ViewportSize
			scale.Scale = math.clamp(math.min(vp.X / 620, vp.Y / 520), 0.5, 1.4)
		end
	end
	rescale()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)

	UI.label({ Name = "Title", Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -80, 0, 40), TextXAlignment = Enum.TextXAlignment.Left, MaxTextSize = 32, Parent = f })
	local close = UI.button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 10),
		Size = UDim2.fromOffset(40, 40),
		Text = "X",
		BackgroundColor3 = Color3.fromRGB(230, 80, 100),
		Parent = f,
	})
	close.Activated:Connect(ShopController.toggle)

	local tabs = UI.new("Frame", {
		Position = UDim2.fromOffset(12, 56),
		Size = UDim2.new(1, -24, 0, 40),
		BackgroundTransparency = 1,
		Parent = f,
	}, {
		UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8) }),
	})
	-- La pestaña Mundos sólo existe si las etapas se compran
	local tabIds = if GameConfig.Progression.RequireUnlock then { "upgrades", "worlds", "store" } else { "upgrades", "store" }
	for order, id in tabIds do
		local button = UI.button({ LayoutOrder = order, Size = UDim2.new(1 / #tabIds, -6, 1, 0), Parent = tabs })
		button.Activated:Connect(function()
			currentTab = id
			ShopController.render()
		end)
		tabButtons[id] = button
	end

	content = UI.new("ScrollingFrame", {
		Position = UDim2.fromOffset(12, 104),
		Size = UDim2.new(1, -24, 1, -116),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = f,
	}, {
		UI.new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
end

function ShopController.init()
	build()
	HudController.onShop(ShopController.toggle)
	-- Sólo re-dibujar cuando cambia algo que afecta la tienda (no cada tick de Zzz)
	local relevant = { BedLevel = true, JarSlots = true, BaseJarSlots = true, Unlocked = true, Passes = true, SleepMultiplier = true }
	player.AttributeChanged:Connect(function(name)
		if relevant[name] then
			ShopController.render()
		end
	end)
	Loc.Changed:Connect(ShopController.render)

	-- Puestos del Mercado de Sueños: su prompt trae el Attribute OpenShopTab
	game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt)
		local tab = prompt:GetAttribute("OpenShopTab")
		if type(tab) == "string" then
			ShopController.open(tab)
		end
	end)
end

return ShopController
