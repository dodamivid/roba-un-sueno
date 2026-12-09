-- Decoración de cada bioma (etapa) y de su nido, según world.Theme.Style.
-- Para crear un bioma nuevo: agrega una entrada en STYLES con Decorate y DecorateNest,
-- y pon Theme.Style = "<Nombre>" en Worlds.luau. Lo que no tenga estilo usa "Generic".
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)

local BiomeBuilder = {}

local Layout = GameConfig.Layout
local NestCfg = GameConfig.Nest
local UP = CFrame.Angles(0, 0, math.rad(90)) -- los cilindros de Roblox van en X; esto los para

-- ===== Helpers =====

-- Busca un lugar libre a los costados del camino. Devuelve x, z (relativos al origen) o nil.
local function findSpot(ctx, size: number, minX: number?)
	local rng = ctx.Rng
	for _ = 1, 12 do
		local x = (if rng:NextInteger(0, 1) == 0 then -1 else 1) * rng:NextNumber(minX or 14, ctx.Width / 2 - size / 2 - 1)
		local z = ctx.ZStart + rng:NextNumber(6, ctx.Length - 6)
		if not ctx.Blocked(x, z, size) then
			return x, z
		end
	end
	return nil, nil
end

local function pick(rng: Random, list)
	return list[rng:NextInteger(1, #list)]
end

local function cylinder(ctx, name: string, height: number, diameter: number, center: Vector3, color: Color3, props)
	local p = {
		Name = name,
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(height, diameter, diameter),
		CFrame = CFrame.new(center) * UP,
		Color = color,
		Material = Enum.Material.SmoothPlastic,
	}
	for k, v in props or {} do
		p[k] = v
	end
	return ctx.Part(p)
end

local function ball(ctx, name: string, size: number, center: Vector3, color: Color3, props)
	local p = {
		Name = name,
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * size,
		CFrame = CFrame.new(center),
		Color = color,
		Material = Enum.Material.SmoothPlastic,
	}
	for k, v in props or {} do
		p[k] = v
	end
	return ctx.Part(p)
end

local function nestGlow(ctx, color: Color3)
	local glow = Instance.new("PointLight")
	glow.Color = color
	glow.Range = 18
	glow.Brightness = 1.2
	glow.Parent = ctx.Nest
	local sparkles = Instance.new("Sparkles")
	sparkles.SparkleColor = color
	sparkles.Parent = ctx.Nest
end

-- Anillo de bolitas alrededor del nido (cada estilo elige colores/tamaños)
local function nestRing(ctx, colors, sizeScale: number, material: Enum.Material?, name: string)
	local count = NestCfg.RingBalls
	for i = 1, count do
		local angle = (i / count) * math.pi * 2
		local size = NestCfg.RingBallSize * sizeScale * (0.85 + 0.3 * ((i * 37) % 10) / 10)
		local offset = Vector3.new(
			math.cos(angle) * NestCfg.RingRadius,
			Layout.NestSize.Y / 2 + size * 0.3,
			math.sin(angle) * NestCfg.RingRadius
		)
		ball(ctx, name .. i, size, ctx.NestPosition + offset, colors[(i % #colors) + 1], {
			CanCollide = false,
			Material = material or Enum.Material.SmoothPlastic,
		})
	end
end

-- ===== Estilo Generic (el que tenían todas las etapas) =====

local Generic = {}

function Generic.Decorate(ctx)
	local world, rng, origin = ctx.World, ctx.Rng, ctx.Origin
	local shapes = { Enum.PartType.Ball, Enum.PartType.Block, Enum.PartType.Cylinder }
	for i = 1, world.Theme.PropCount do
		local s = rng:NextNumber(3, 10)
		local x, z = findSpot(ctx, s)
		if x then
			local floating = rng:NextNumber() < 0.35
			local y = if floating then rng:NextNumber(8, 20) else s / 2
			ctx.Part({
				Name = "Prop" .. i,
				Shape = pick(rng, shapes),
				Size = Vector3.one * s,
				CFrame = CFrame.new(origin + Vector3.new(x, y, z)) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0),
				Color = pick(rng, world.Theme.Props),
				Material = if rng:NextNumber() < 0.3 then Enum.Material.Neon else Enum.Material.SmoothPlastic,
				CanCollide = not floating,
			})
		end
	end
end

function Generic.DecorateNest(ctx)
	nestRing(ctx, ctx.World.Theme.Props, 1, nil, "NestPillow")
	nestGlow(ctx, ctx.World.Theme.Props[1])
end

-- ===== Estilo Candy (Tierra de Dulces) =====

local Candy = {}

local CANDY = {
	Pink = Color3.fromRGB(255, 120, 180),
	HotPink = Color3.fromRGB(255, 70, 150),
	Mint = Color3.fromRGB(140, 240, 200),
	Sky = Color3.fromRGB(140, 210, 255),
	Lemon = Color3.fromRGB(255, 235, 120),
	Grape = Color3.fromRGB(180, 120, 255),
	White = Color3.fromRGB(255, 250, 250),
	Red = Color3.fromRGB(235, 50, 70),
	Choco = Color3.fromRGB(110, 60, 35),
	ChocoLight = Color3.fromRGB(150, 90, 55),
	Wrapper = Color3.fromRGB(255, 200, 220),
}
local BRIGHT = { CANDY.Pink, CANDY.Mint, CANDY.Sky, CANDY.Lemon, CANDY.Grape, CANDY.HotPink }

local function lollipop(ctx, x: number, z: number)
	local rng, o = ctx.Rng, ctx.Origin
	local h = rng:NextNumber(8, 14)
	local d = rng:NextNumber(5, 8)
	cylinder(ctx, "LollipopStick", h, 0.7, o + Vector3.new(x, h / 2, z), CANDY.White, { CanCollide = true })
	-- Disco de frente al camino (eje del cilindro hacia X -> se ve desde Z)
	local color = pick(rng, BRIGHT)
	local yaw = CFrame.Angles(0, math.rad(90), 0)
	ctx.Part({
		Name = "LollipopCandy",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.9, d, d),
		CFrame = CFrame.new(o + Vector3.new(x, h + d / 2 - 0.5, z)) * yaw,
		Color = color,
		CanCollide = false,
	})
	ctx.Part({
		Name = "LollipopSwirl",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1, d * 0.55, d * 0.55),
		CFrame = CFrame.new(o + Vector3.new(x, h + d / 2 - 0.5, z)) * yaw,
		Color = CANDY.White,
		CanCollide = false,
	})
	ctx.Part({
		Name = "LollipopCenter",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1.1, d * 0.25, d * 0.25),
		CFrame = CFrame.new(o + Vector3.new(x, h + d / 2 - 0.5, z)) * yaw,
		Color = color,
		CanCollide = false,
	})
end

local function gumdrop(ctx, x: number, z: number)
	local rng, o = ctx.Rng, ctx.Origin
	local s = rng:NextNumber(4, 7)
	ball(ctx, "Gumdrop", s, o + Vector3.new(x, s * 0.25, z), pick(rng, BRIGHT), {
		Material = Enum.Material.Glass,
		Transparency = 0.15,
		CanCollide = true,
	})
end

local function cupcake(ctx, x: number, z: number)
	local rng, o = ctx.Rng, ctx.Origin
	local d = rng:NextNumber(5, 7)
	local h = d * 0.6
	cylinder(ctx, "CupcakeWrapper", h, d, o + Vector3.new(x, h / 2, z), CANDY.Wrapper, { CanCollide = true })
	cylinder(ctx, "CupcakeCake", 0.8, d * 1.05, o + Vector3.new(x, h + 0.2, z), CANDY.ChocoLight)
	ball(ctx, "CupcakeFrosting", d * 0.95, o + Vector3.new(x, h + d * 0.25, z), pick(rng, { CANDY.Pink, CANDY.White, CANDY.Mint }), { CanCollide = false })
	ball(ctx, "CupcakeCherry", d * 0.25, o + Vector3.new(x, h + d * 0.75, z), CANDY.Red, { CanCollide = false })
end

local function candyCane(ctx, x: number, z: number)
	local rng, o = ctx.Rng, ctx.Origin
	local segments = rng:NextInteger(8, 12)
	local segH = 1.4
	for i = 1, segments do
		cylinder(ctx, "CaneSegment", segH, 1.6, o + Vector3.new(x, (i - 0.5) * segH, z), if i % 2 == 0 then CANDY.Red else CANDY.White, {
			CanCollide = true,
		})
	end
	ball(ctx, "CaneTop", 2.2, o + Vector3.new(x, segments * segH + 0.6, z), CANDY.Red, { CanCollide = false })
end

local function cottonCloud(ctx, x: number, z: number)
	local rng, o = ctx.Rng, ctx.Origin
	local y = rng:NextNumber(14, 22)
	local color = pick(rng, { CANDY.Pink, CANDY.Sky, CANDY.Grape })
	for i = 1, rng:NextInteger(3, 5) do
		local s = rng:NextNumber(4, 7)
		ball(ctx, "CottonCandy", s, o + Vector3.new(x + rng:NextNumber(-3, 3), y + rng:NextNumber(-1, 1), z + rng:NextNumber(-3, 3)), color, {
			Material = Enum.Material.SmoothPlastic,
			Transparency = 0.1,
			CanCollide = false,
		})
	end
end

local CANDY_PROPS = {
	{ Fn = lollipop, Size = 8, Weight = 3 },
	{ Fn = gumdrop, Size = 7, Weight = 3 },
	{ Fn = cupcake, Size = 7, Weight = 2 },
	{ Fn = candyCane, Size = 3, Weight = 2 },
	{ Fn = cottonCloud, Size = 8, Weight = 2 },
}

function Candy.Decorate(ctx)
	local world, rng, o = ctx.World, ctx.Rng, ctx.Origin

	-- Río de chocolate por el centro del camino
	ctx.Part({
		Name = "ChocolatePath",
		Size = Vector3.new(12, 0.1, ctx.Length),
		CFrame = CFrame.new(o + Vector3.new(0, 0.05, ctx.ZStart + ctx.Length / 2)),
		Color = CANDY.Choco,
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
	})
	for _, side in { -1, 1 } do
		ctx.Part({
			Name = "ChocolateEdge",
			Size = Vector3.new(1, 0.15, ctx.Length),
			CFrame = CFrame.new(o + Vector3.new(side * 6.5, 0.07, ctx.ZStart + ctx.Length / 2)),
			Color = CANDY.White,
			CanCollide = false,
		})
	end

	local totalWeight = 0
	for _, prop in CANDY_PROPS do
		totalWeight += prop.Weight
	end
	for _ = 1, world.Theme.PropCount do
		local roll = rng:NextNumber() * totalWeight
		local chosen = CANDY_PROPS[1]
		for _, prop in CANDY_PROPS do
			roll -= prop.Weight
			if roll <= 0 then
				chosen = prop
				break
			end
		end
		local x, z = findSpot(ctx, chosen.Size)
		if x then
			chosen.Fn(ctx, x, z)
		end
	end
end

function Candy.DecorateNest(ctx)
	-- Plato de chocolate con gomitas alrededor y chispas
	ctx.Nest.Color = CANDY.Choco
	ctx.Nest.Material = Enum.Material.SmoothPlastic
	cylinder(ctx, "NestFrosting", 0.3, Layout.NestSize.X * 0.8, ctx.NestPosition + Vector3.new(0, Layout.NestSize.Y / 2 + 0.1, 0), CANDY.Pink, {
		CanCollide = false,
	})
	nestRing(ctx, BRIGHT, 1.1, Enum.Material.Glass, "NestGumdrop")
	-- Chispas de colores sobre el betún
	local rng = ctx.Rng
	for i = 1, 18 do
		local angle = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(0.5, Layout.NestSize.X * 0.35)
		ctx.Part({
			Name = "Sprinkle" .. i,
			Size = Vector3.new(0.25, 0.25, 0.9),
			CFrame = CFrame.new(ctx.NestPosition + Vector3.new(math.cos(angle) * r, Layout.NestSize.Y / 2 + 0.35, math.sin(angle) * r))
				* CFrame.Angles(0, rng:NextNumber(0, math.pi), 0),
			Color = pick(rng, BRIGHT),
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
	end
	nestGlow(ctx, CANDY.Pink)
end

-- ===== Registro =====

local STYLES = {
	Generic = Generic,
	Candy = Candy,
}

function BiomeBuilder.build(ctx)
	local style = STYLES[ctx.World.Theme.Style or "Generic"] or Generic
	style.Decorate(ctx)
	style.DecorateNest(ctx)
end

return BiomeBuilder
