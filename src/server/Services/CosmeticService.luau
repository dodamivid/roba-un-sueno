-- Almohadas y estelas: comprar (Zzz / renacimientos / Robux), equipar y mostrarlas.
--   * La almohada equipada aparece en tu cama (modelo de ReplicatedStorage.Assets.Pillows.<Id>
--     si existe; si no, una hecha con piezas).
--   * La estela equipada cambia los colores de tu estela al correr (RebirthService).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cosmetics = require(Shared.Config.Cosmetics)
local Products = require(Shared.Config.Products)

local DataService = require(script.Parent.DataService)
local ModelFit = require(script.Parent.ModelFit)
local GameConfig = require(Shared.Config.GameConfig)
local PlotService = require(script.Parent.PlotService)
local RebirthService = require(script.Parent.RebirthService)

local CosmeticService = {}

local notify: (Player, string, any?) -> () = function() end

-- ¿Tiene este objeto? (comprado con Zzz, desbloqueado por renacer o por game pass)
function CosmeticService.owns(player: Player, kind: string, id: string): boolean
	local item = Cosmetics[kind] and Cosmetics[kind][id]
	local data = DataService.get(player)
	if not (item and data) then
		return false
	end
	-- Modo prueba: tienes todo para calarlo
	if player:GetAttribute("IsDev") == true then
		return true
	end
	local price = item.Price
	if price.Pass then
		return DataService.hasPass(player, price.Pass)
	end
	if price.Rebirths then
		return (data.Rebirths or 0) >= price.Rebirths
	end
	return data.Owned[kind][id] == true
end

-- ===== Almohada en la cama =====

local function piece(parent: Instance, shape: Enum.PartType, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CastShadow = false
	p.Shape = shape
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material
	p.Parent = parent
	return p
end

local function buildPillow(id: string, at: CFrame): Model
	local model = Instance.new("Model")
	model.Name = "CosmeticPillow"
	local override = ReplicatedStorage:FindFirstChild("Assets")
	override = override and override:FindFirstChild("Pillows")
	-- acepta "Feather" o "FeatherPillow" (así los nombró el Asistente)
	override = override and (override:FindFirstChild(id) or override:FindFirstChild(id .. "Pillow"))
	if override then
		local clone = override:Clone()
		for _, d in clone:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
				d.CastShadow = false
			end
		end
		clone.Parent = model
		-- Acostada (lo más delgado hacia arriba), a lo ancho de la cama, lado largo = 5.5,
		-- apoyada sobre el colchón (base de la almohada normal).
		local rule = table.clone(GameConfig.ItemFit.Pillow)
		rule.Yaw = GameConfig.ItemFit.PillowYaw[id] or 0
		local target = at - Vector3.new(0, 0.4, 0)
		local manual = ModelFit.manualFor(id)
		if manual then
			ModelFit.manual(model, target, manual, 5.5, "bottom")
		elseif GameConfig.ItemFit.PillowLayFlat[id] then
			-- acostarla midiendo sus piezas reales (como quedó bien la Estrella)
			ModelFit.scaleLongest(model, 5.5)
			model:PivotTo(CFrame.new(target.Position) * (model:GetPivot() - model:GetPivot().Position))
			ModelFit.layFlat(model)
			if rule.Yaw ~= 0 then
				local b = model:GetBoundingBox()
				model:PivotTo(CFrame.new(b.Position) * CFrame.Angles(0, math.rad(rule.Yaw), 0) * CFrame.new(-b.Position) * model:GetPivot())
			end
			ModelFit.place(model, target, "bottom")
		else
			ModelFit.fit(model, target, 5.5, rule, "bottom")
		end
		return model
	end

	local item = Cosmetics.Pillow[id]
	if id == "Feather" then
		piece(model, Enum.PartType.Block, Vector3.new(5, 0.9, 2.2), at, Color3.fromRGB(250, 250, 255), Enum.Material.Fabric)
		for _, x in { -2.4, 2.4 } do
			piece(model, Enum.PartType.Ball, Vector3.one * 1.3, at * CFrame.new(x, 0, 0), Color3.fromRGB(250, 250, 255), Enum.Material.Fabric)
		end
		local feather = piece(model, Enum.PartType.Block, Vector3.new(0.15, 0.1, 1.6), at * CFrame.new(1.2, 0.5, 0) * CFrame.Angles(0, math.rad(35), math.rad(15)), Color3.fromRGB(220, 230, 255), Enum.Material.Neon)
		feather.Transparency = 0.2
	elseif id == "Cloud" then
		for _, b in { { -1.8, 0, 1.6 }, { -0.6, 0.25, 1.9 }, { 0.7, 0.2, 1.9 }, { 1.9, 0, 1.6 }, { 0, -0.1, 2.2 } } do
			piece(model, Enum.PartType.Ball, Vector3.one * b[3], at * CFrame.new(b[1], b[2], 0), item.Color:Lerp(Color3.new(1, 1, 1), 0.45), Enum.Material.SmoothPlastic)
		end
	else
		local base = piece(model, Enum.PartType.Block, Vector3.new(5, 0.9, 2.2), at, item.Color, Enum.Material.Fabric)
		local star = piece(model, Enum.PartType.Ball, Vector3.one * 1.1, at * CFrame.new(0, 0.6, 0), Color3.fromRGB(255, 240, 150), Enum.Material.Neon)
		local sparkles = Instance.new("Sparkles")
		sparkles.SparkleColor = item.Color
		sparkles.Parent = star
		local light = Instance.new("PointLight")
		light.Color = item.Color
		light.Range = 10
		light.Brightness = 1.2
		light.Parent = base
	end
	return model
end

function CosmeticService.refreshPillow(player: Player)
	local plot = PlotService.getPlot(player)
	local data = DataService.get(player)
	if not plot then
		return
	end
	local bedModel = plot.Bed.Parent
	local default = bedModel and bedModel:FindFirstChild("Pillow")
	local old = bedModel and bedModel:FindFirstChild("CosmeticPillow")
	if old then
		old:Destroy()
	end
	local id = data and data.Equipped.Pillow
	if default and default:IsA("BasePart") then
		default.Transparency = if id then 1 else 0
		if id and Cosmetics.Pillow[id] then
			local at = default.CFrame
			-- Con la cama King Size: medimos su altura justo donde va la almohada (rayo hacia
			-- abajo) para apoyarla encima y que no flote ni se hunda.
			local king = plot.Model:FindFirstChild("ItemKingBed")
			if king then
				local params = RaycastParams.new()
				params.FilterType = Enum.RaycastFilterType.Include
				params.FilterDescendantsInstances = { king }
				local from = Vector3.new(at.Position.X, plot.Center.Y + 14, at.Position.Z)
				local hit = workspace:Raycast(from, Vector3.new(0, -16, 0), params)
				local surface = if hit then hit.Position.Y else plot.Bed:GetAttribute("SurfaceY")
				if type(surface) == "number" then
					-- un poco hundida (-0.25) para que se vea apoyada sobre la tela
					at = CFrame.new(at.Position.X, surface + 0.4 - 0.25, at.Position.Z) * (at - at.Position)
				end
			end
			local model = buildPillow(id, at)
			model.Parent = bedModel
		end
	end
end

-- ===== Comprar / equipar =====

function CosmeticService.buy(player: Player, arg): boolean
	if type(arg) ~= "table" or type(arg.Kind) ~= "string" or type(arg.Id) ~= "string" then
		return false
	end
	local kind, id = arg.Kind, arg.Id
	local item = Cosmetics[kind] and Cosmetics[kind][id]
	local data = DataService.get(player)
	if not (item and data) then
		return false
	end
	if CosmeticService.owns(player, kind, id) then
		return CosmeticService.equip(player, arg)
	end
	local price = item.Price
	if price.Rebirths then
		notify(player, "notify.needRebirths", { n = price.Rebirths })
		return false
	end
	if price.Pass then
		local pass = Products.GamePasses[price.Pass]
		return pass ~= nil and pass.Id ~= 0 -- el cliente abre la compra con "Purchase"
	end
	if data.Zzz < price.Zzz then
		notify(player, "notify.notEnough")
		return false
	end
	DataService.update(player, function(d)
		d.Zzz -= price.Zzz
		d.Owned[kind][id] = true
		d.Equipped[kind] = id
	end)
	notify(player, "notify.cosmeticBought", { item = string.lower(kind) .. "." .. id .. ".name" })
	CosmeticService.applyVisuals(player)
	return true
end

-- Equipar (o quitar si ya la traías puesta)
function CosmeticService.equip(player: Player, arg): boolean
	if type(arg) ~= "table" or type(arg.Kind) ~= "string" or type(arg.Id) ~= "string" then
		return false
	end
	local kind, id = arg.Kind, arg.Id
	if not (Cosmetics[kind] and Cosmetics[kind][id]) or not CosmeticService.owns(player, kind, id) then
		return false
	end
	DataService.update(player, function(d)
		d.Equipped[kind] = if d.Equipped[kind] == id then nil else id
	end)
	CosmeticService.applyVisuals(player)
	return true
end

function CosmeticService.applyVisuals(player: Player)
	CosmeticService.refreshPillow(player)
	RebirthService.refreshOverhead(player)
end

-- Al comprar un game pass de almohada/estela, se equipa solo
function CosmeticService.onPassGranted(player: Player, key: string)
	local pass = Products.GamePasses[key]
	if not (pass and pass.Kind == "Cosmetic" and pass.Item) then
		return
	end
	local kind, id = string.match(pass.Item, "^(%a+)%.(%a+)$")
	if kind and id then
		DataService.update(player, function(d)
			d.Equipped[kind] = id
		end)
		CosmeticService.applyVisuals(player)
	end
end

function CosmeticService.init(notifyFn)
	notify = notifyFn
	DataService.Loaded:Connect(function(player)
		-- espera a que le asignen cuarto
		task.delay(1, function()
			if player.Parent then
				CosmeticService.applyVisuals(player)
			end
		end)
	end)
	Players.PlayerRemoving:Connect(function(player)
		local plot = PlotService.getPlot(player)
		local bedModel = plot and plot.Bed.Parent
		local old = bedModel and bedModel:FindFirstChild("CosmeticPillow")
		if old then
			old:Destroy()
		end
		local default = bedModel and bedModel:FindFirstChild("Pillow")
		if default and default:IsA("BasePart") then
			default.Transparency = 0
		end
	end)
end

return CosmeticService
