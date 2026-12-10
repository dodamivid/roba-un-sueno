-- Inventario "Mis Sueños": sólo disponible dentro de tu cuarto.
-- Tarjetas con el modelo 3D del sueño girando, su producción y botón para venderlo (+ Vender todo).
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Format = require(Shared.Format)
local Formulas = require(Shared.Formulas)
local Remotes = require(Shared.Remotes)
local AssetFactory = require(Shared.AssetFactory)

local UI = require(script.Parent.UI)
local Loc = require(script.Parent.LocalizationController)
local HudController = require(script.Parent.HudController)

local player = Players.LocalPlayer
local request = Remotes.get("Request") :: RemoteFunction

local InventoryController = {}

local FONT = UI.Theme.Font
local SELL_COLOR = Color3.fromRGB(230, 70, 80)
local HEADER = Color3.fromRGB(130, 90, 240)
local QUICK = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local BOUNCE = TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local HOME_EXTRA = 6 -- un poco más de margen que el radio de depósito para "estar en tu cuarto"

local openButton: TextButton? = nil
local frame: Frame? = nil
local title: TextLabel? = nil
local content: ScrollingFrame? = nil
local sellAllButton: TextButton? = nil
local spinning: { Model } = {}
local atHome = false

local function outlined(props)
	local d = {
		BackgroundTransparency = 1,
		Font = FONT,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
		TextStrokeTransparency = 0,
		TextStrokeColor3 = Color3.fromRGB(30, 20, 40),
		Text = "",
	}
	for k, v in props do
		d[k] = v
	end
	return UI.new("TextLabel", d)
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

local function jars()
	local raw = player:GetAttribute("Jars")
	if type(raw) ~= "string" or raw == "" then
		return {}
	end
	local ok, list = pcall(HttpService.JSONDecode, HttpService, raw)
	return if ok then list else {}
end

-- ¿Estoy dentro de mi cuarto?
local function computeAtHome(): boolean
	local index = player:GetAttribute("PlotIndex")
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local map = workspace:FindFirstChild("Map")
	local plots = map and map:FindFirstChild("Plots")
	local plot = plots and index and plots:FindFirstChild("Plot" .. index)
	local floor = plot and plot:FindFirstChild("Floor") :: BasePart?
	if not (root and floor) then
		return false
	end
	local flat = Vector3.new(root.Position.X - floor.Position.X, 0, root.Position.Z - floor.Position.Z)
	return flat.Magnitude <= GameConfig.Chase.DepositRadius + HOME_EXTRA
end

-- Modelo 3D del sueño dentro de un ViewportFrame
local function dreamViewport(parent: Instance, dreamId: string, rarityId: string)
	local vp = UI.new("ViewportFrame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.fromScale(0.75, 0.42),
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(200, 200, 220),
		LightColor = Color3.new(1, 1, 1),
		LightDirection = Vector3.new(-0.5, -1, 0.6),
		Parent = parent,
	})
	local ok, model = pcall(AssetFactory.makeDream, dreamId, rarityId, true)
	if not ok or not model then
		return vp
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BillboardGui") or d:IsA("Light") then
			d:Destroy()
		end
	end
	model:PivotTo(CFrame.new())
	model.Parent = vp
	local _, size = model:GetBoundingBox()
	local radius = math.max(size.X, size.Y, size.Z)
	local camera = Instance.new("Camera")
	camera.FieldOfView = 40
	camera.CFrame = CFrame.lookAt(Vector3.new(0, radius * 0.25, -radius * 1.9), Vector3.zero)
	camera.Parent = vp
	vp.CurrentCamera = camera
	table.insert(spinning, model)
	return vp
end

local function clear()
	if not content then
		return
	end
	for _, child in content:GetChildren() do
		if child:IsA("Frame") or child:IsA("TextLabel") then
			child:Destroy()
		end
	end
	table.clear(spinning)
end

function InventoryController.render()
	if not (frame and frame.Visible and content) then
		return
	end
	clear()
	local list = jars()
	local slots = player:GetAttribute("JarSlots") or 0
	if title then
		title.Text = "🫙 " .. Loc.t("ui.myDreamsCount", { n = #list, max = slots })
	end

	local total = 0
	for i, jar in list do
		local zps = Formulas.dreamZps(jar.Dream, jar.Rarity, jar.World)
		local value = zps * GameConfig.Jars.SellSeconds
		total += value
		local rarity = Formulas.getRarity(jar.Rarity)
		local color = if rarity then rarity.Color else UI.Theme.Accent

		local c = UI.new("Frame", {
			LayoutOrder = i,
			BackgroundColor3 = color:Lerp(Color3.fromRGB(40, 30, 70), 0.45),
			Parent = content,
		}, {
			UI.corner(14),
			UI.stroke(color, 4),
			UI.new("UIGradient", { Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 190)), Rotation = 90 }),
		})
		outlined({ Position = UDim2.fromScale(0.05, 0.03), Size = UDim2.fromScale(0.9, 0.12), Text = Loc.t("dream." .. jar.Dream), Parent = c })
		outlined({ Position = UDim2.fromScale(0.1, 0.15), Size = UDim2.fromScale(0.8, 0.08), Text = Loc.t("rarity." .. jar.Rarity), TextColor3 = color, Parent = c })
		dreamViewport(c, jar.Dream, jar.Rarity)

		local stat = UI.new("Frame", {
			Position = UDim2.fromScale(0.05, 0.68),
			Size = UDim2.fromScale(0.9, 0.12),
			BackgroundColor3 = Color3.fromRGB(30, 25, 45),
			BackgroundTransparency = 0.35,
			Parent = c,
		}, { UI.corner(10), UI.new("UIPadding", { PaddingTop = UDim.new(0.14, 0), PaddingBottom = UDim.new(0.14, 0) }) })
		outlined({ Size = UDim2.fromScale(1, 1), Text = Loc.t("ui.zps", { value = Format.number(zps) }), TextColor3 = UI.Theme.Gold, Parent = stat })

		local sell = UI.new("TextButton", {
			Position = UDim2.fromScale(0.05, 0.83),
			Size = UDim2.fromScale(0.9, 0.14),
			AutoButtonColor = false,
			BackgroundColor3 = SELL_COLOR,
			Font = FONT,
			TextScaled = true,
			TextColor3 = Color3.new(1, 1, 1),
			TextStrokeTransparency = 0,
			Text = Loc.t("prompt.sell") .. " · 💤 " .. Format.number(value),
			Parent = c,
		}, {
			UI.corner(10),
			UI.stroke(Color3.fromRGB(40, 10, 20), 3),
			UI.new("UIPadding", { PaddingTop = UDim.new(0.18, 0), PaddingBottom = UDim.new(0.18, 0), PaddingLeft = UDim.new(0.06, 0), PaddingRight = UDim.new(0.06, 0) }),
		})
		pressable(sell)
		sell.Activated:Connect(function()
			task.spawn(request.InvokeServer, request, "SellDream", i)
		end)
	end

	if #list == 0 then
		outlined({ LayoutOrder = 1, Size = UDim2.fromScale(0.9, 0.15), Text = Loc.t("ui.inventoryEmpty"), Parent = content })
	end
	if sellAllButton then
		sellAllButton.Visible = #list > 0
		sellAllButton.Text = Loc.t("ui.sellAll", { value = Format.number(total) })
	end
end

local function show(visible: boolean)
	if not frame then
		return
	end
	if visible and not frame.Visible then
		frame.Visible = true
		local pop = frame:FindFirstChild("Pop") :: UIScale?
		if pop then
			pop.Scale = 0.85
			TweenService:Create(pop, BOUNCE, { Scale = 1 }):Play()
		end
		InventoryController.render()
	elseif not visible then
		frame.Visible = false
		clear()
	end
end

local function build()
	local gui = HudController.Gui :: ScreenGui

	-- Botón "Mis Sueños" (sólo aparece en tu cuarto)
	openButton = UI.new("TextButton", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0.012, 0.73),
		Size = UDim2.fromScale(0.13, 0.08),
		AutoButtonColor = false,
		BackgroundColor3 = HEADER,
		Font = FONT,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
		TextStrokeTransparency = 0.3,
		Visible = false,
		Parent = gui,
	}, {
		UI.new("UIAspectRatioConstraint", { AspectRatio = 2.4 }),
		UI.new("UICorner", { CornerRadius = UDim.new(0.3, 0) }),
		UI.stroke(Color3.fromRGB(25, 15, 45), 3),
		UI.new("UIGradient", { Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(190, 190, 190)), Rotation = 90 }),
		UI.new("UIPadding", { PaddingLeft = UDim.new(0.08, 0), PaddingRight = UDim.new(0.08, 0), PaddingTop = UDim.new(0.14, 0), PaddingBottom = UDim.new(0.14, 0) }),
	})
	local opener = openButton :: TextButton
	pressable(opener)
	opener.Activated:Connect(function()
		show(not (frame and frame.Visible))
	end)

	-- Panel
	frame = UI.new("Frame", {
		Name = "Inventory",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromOffset(780, 500),
		BackgroundColor3 = Color3.fromRGB(28, 24, 40),
		Visible = false,
		ZIndex = 10,
		Parent = gui,
	}, { UI.corner(18), UI.stroke(Color3.fromRGB(15, 10, 25), 5) })
	local f = frame :: Frame
	UI.new("UIScale", { Name = "Pop", Parent = f })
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

	local header = UI.new("Frame", { Size = UDim2.fromScale(1, 0.15), BackgroundColor3 = HEADER, ClipsDescendants = true, Parent = f }, {
		UI.corner(18),
		UI.new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(170, 130, 255), Color3.fromRGB(110, 70, 220)), Rotation = 90 }),
	})
	for k = 0, 5 do
		UI.new("Frame", { Position = UDim2.fromScale(0.5 + k * 0.06, -0.2), Size = UDim2.fromScale(0.025, 1.4), Rotation = 25, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.8, BorderSizePixel = 0, Parent = header })
	end
	title = outlined({ Position = UDim2.fromScale(0.03, 0.12), Size = UDim2.fromScale(0.6, 0.76), TextXAlignment = Enum.TextXAlignment.Left, Parent = header })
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
	}, { UI.new("UIAspectRatioConstraint", { AspectRatio = 1.1 }), UI.corner(10), UI.stroke(Color3.fromRGB(40, 10, 15), 3), UI.new("UIPadding", { PaddingTop = UDim.new(0.12, 0), PaddingBottom = UDim.new(0.12, 0) }) })
	pressable(close)
	close.Activated:Connect(function()
		show(false)
	end)

	-- Vender todo
	sellAllButton = UI.new("TextButton", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(0.97, 0.17),
		Size = UDim2.fromScale(0.36, 0.08),
		AutoButtonColor = false,
		BackgroundColor3 = SELL_COLOR,
		Font = FONT,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
		TextStrokeTransparency = 0,
		Parent = f,
	}, { UI.corner(10), UI.stroke(Color3.fromRGB(40, 10, 20), 3), UI.new("UIPadding", { PaddingTop = UDim.new(0.15, 0), PaddingBottom = UDim.new(0.15, 0), PaddingLeft = UDim.new(0.04, 0), PaddingRight = UDim.new(0.04, 0) }) })
	local sellAll = sellAllButton :: TextButton
	pressable(sellAll)
	sellAll.Activated:Connect(function()
		task.spawn(request.InvokeServer, request, "SellAll")
	end)

	content = UI.new("ScrollingFrame", {
		Position = UDim2.fromScale(0.03, 0.28),
		Size = UDim2.fromScale(0.94, 0.69),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = f,
	}, {
		UI.new("UIGridLayout", { CellSize = UDim2.new(0.23, 0, 0, 10), CellPadding = UDim2.new(0.02, 0, 0, 10), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }),
		UI.new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }),
	})
	local scroller = content :: ScrollingFrame
	local grid = scroller:FindFirstChildOfClass("UIGridLayout") :: UIGridLayout
	local function sizeCells()
		local w = scroller.AbsoluteSize.X * 0.23
		grid.CellSize = UDim2.new(0.23, 0, 0, math.floor(w * 1.35))
		grid.CellPadding = UDim2.new(0.02, 0, 0, math.floor(w * 0.07))
	end
	sizeCells()
	scroller:GetPropertyChangedSignal("AbsoluteSize"):Connect(sizeCells)
end

function InventoryController.init()
	build()

	-- Mostrar/ocultar el botón según estés en tu cuarto; si sales, se cierra el panel
	task.spawn(function()
		while true do
			local nowHome = computeAtHome()
			if nowHome ~= atHome then
				atHome = nowHome
				local button = openButton :: TextButton
				button.Visible = atHome
				if atHome then
					local scale = button:FindFirstChildOfClass("UIScale")
					if scale then
						scale.Scale = 0.6
						TweenService:Create(scale, BOUNCE, { Scale = 1 }):Play()
					end
				else
					show(false)
				end
			end
			if openButton then
				openButton.Text = "🫙 " .. Loc.t("ui.myDreams")
			end
			task.wait(0.3)
		end
	end)

	player:GetAttributeChangedSignal("Jars"):Connect(InventoryController.render)
	Loc.Changed:Connect(InventoryController.render)

	-- Los sueños del inventario giran despacito
	RunService.RenderStepped:Connect(function(dt)
		for _, model in spinning do
			if model.Parent then
				model:PivotTo(model:GetPivot() * CFrame.Angles(0, dt * 0.9, 0))
			end
		end
	end)
end

return InventoryController
