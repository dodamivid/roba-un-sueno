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

local function nestGlow(ctx, color: Color3, brightness: number?)
	local glow = Instance.new("PointLight")
	glow.Color = color
	glow.Range = 18
	glow.Brightness = brightness or 1.2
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
	-- Plato de chocolate con betún y chispas (sin bolitas alrededor)
	ctx.Nest.Color = CANDY.Choco
	ctx.Nest.Material = Enum.Material.SmoothPlastic
	cylinder(ctx, "NestFrosting", 0.3, Layout.NestSize.X * 0.8, ctx.NestPosition + Vector3.new(0, Layout.NestSize.Y / 2 + 0.1, 0), CANDY.Pink, {
		CanCollide = false,
	})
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

-- ===== Estilo Sky (Islas Flotantes) =====
-- El piso real se vuelve invisible (sigue siendo sólido: nadie se cae) y encima van
-- islas de pasto separadas por huecos, unidas por puentes de nube. Abajo, un mar de nubes.

local Sky = {}

local SKY = {
	Grass = Color3.fromRGB(120, 210, 120),
	GrassDark = Color3.fromRGB(90, 175, 95),
	Dirt = Color3.fromRGB(130, 95, 65),
	Rock = Color3.fromRGB(120, 120, 135),
	Cloud = Color3.fromRGB(250, 250, 255),
	CloudShade = Color3.fromRGB(215, 225, 245),
	Leaf = Color3.fromRGB(90, 200, 120),
	LeafLight = Color3.fromRGB(150, 235, 150),
	Trunk = Color3.fromRGB(120, 80, 50),
	Water = Color3.fromRGB(120, 200, 255),
	Twig = Color3.fromRGB(110, 75, 45),
	Feather = Color3.fromRGB(235, 235, 245),
}

local ISLAND_LENGTH = 26
local ISLAND_GAP = 8
local BRIDGE_WIDTH = 22

-- Calcula los tramos de isla [z0, z1] (relativos al origen); la última llega al final de la etapa
local function skyIslands(ctx)
	local islands = {}
	local z = ctx.ZStart
	local zEnd = ctx.ZStart + ctx.Length
	while z < zEnd do
		local z1 = z + ISLAND_LENGTH
		if zEnd - z1 < ISLAND_LENGTH then
			z1 = zEnd -- la última isla se estira hasta el final (ahí está el nido)
		end
		table.insert(islands, { z, z1 })
		z = z1 + ISLAND_GAP
	end
	return islands
end

local function onIsland(islands, z: number, margin: number): boolean
	for _, isl in islands do
		if z > isl[1] + margin and z < isl[2] - margin then
			return true
		end
	end
	return false
end

local function cloudPuff(ctx, center: Vector3, scale: number, count: number)
	local rng = ctx.Rng
	for _ = 1, count do
		local s = rng:NextNumber(3, 6) * scale
		ball(ctx, "Cloud", s, center + Vector3.new(rng:NextNumber(-3, 3) * scale, rng:NextNumber(-0.8, 0.8) * scale, rng:NextNumber(-2, 2) * scale),
			if rng:NextNumber() < 0.7 then SKY.Cloud else SKY.CloudShade, { CanCollide = false })
	end
end

local function skyTree(ctx, base: Vector3)
	local rng = ctx.Rng
	local h = rng:NextNumber(4, 7)
	cylinder(ctx, "Trunk", h, 1, base + Vector3.new(0, h / 2, 0), SKY.Trunk, { CanCollide = true })
	for i = 1, rng:NextInteger(2, 3) do
		ball(ctx, "Leaves", rng:NextNumber(3.5, 5), base + Vector3.new(rng:NextNumber(-1, 1), h + i * 0.9, rng:NextNumber(-1, 1)),
			if i % 2 == 0 then SKY.LeafLight else SKY.Leaf, { CanCollide = false })
	end
end

local function skyRock(ctx, base: Vector3)
	local s = ctx.Rng:NextNumber(2.5, 4.5)
	ball(ctx, "Rock", s, base + Vector3.new(0, s * 0.3, 0), SKY.Rock, { Material = Enum.Material.Slate, CanCollide = true })
end

-- Cascada que cae hacia ARRIBA (agua que sube al cielo)
local function skyWaterfall(ctx, base: Vector3)
	local h = ctx.Rng:NextNumber(14, 22)
	ctx.Part({
		Name = "UpwardFall",
		Size = Vector3.new(3, h, 1.2),
		CFrame = CFrame.new(base + Vector3.new(0, h / 2, 0)),
		Color = SKY.Water,
		Material = Enum.Material.Glass,
		Transparency = 0.35,
		CanCollide = false,
	})
	cloudPuff(ctx, base + Vector3.new(0, h + 1, 0), 0.5, 3) -- espuma arriba
	ball(ctx, "Pool", 4, base + Vector3.new(0, 0.2, 0), SKY.Water, { Material = Enum.Material.Glass, Transparency = 0.3, CanCollide = false })
end

local function miniIsland(ctx, center: Vector3)
	local rng = ctx.Rng
	local w = rng:NextNumber(5, 8)
	ctx.Part({ Name = "MiniIsle", Size = Vector3.new(w, 1, w), CFrame = CFrame.new(center), Color = SKY.Grass, CanCollide = false })
	ctx.Part({ Name = "MiniIsleDirt", Size = Vector3.new(w * 0.7, 2, w * 0.7), CFrame = CFrame.new(center - Vector3.new(0, 1.5, 0)), Color = SKY.Dirt, CanCollide = false })
	ctx.Part({ Name = "MiniIsleRock", Size = Vector3.new(w * 0.35, 2, w * 0.35), CFrame = CFrame.new(center - Vector3.new(0, 3.5, 0)), Color = SKY.Rock, CanCollide = false })
	if rng:NextNumber() < 0.6 then
		local h = rng:NextNumber(2, 3.5)
		cylinder(ctx, "MiniTrunk", h, 0.6, center + Vector3.new(0, 0.5 + h / 2, 0), SKY.Trunk, { CanCollide = false })
		ball(ctx, "MiniLeaves", 2.6, center + Vector3.new(0, 0.5 + h + 0.8, 0), SKY.Leaf, { CanCollide = false })
	end
end

-- Arcoíris: arco de bandas de colores hecho con bloques
local RAINBOW = {
	Color3.fromRGB(255, 80, 80), Color3.fromRGB(255, 160, 60), Color3.fromRGB(255, 230, 80),
	Color3.fromRGB(110, 220, 110), Color3.fromRGB(90, 160, 255), Color3.fromRGB(170, 110, 255),
}
local function skyRainbow(ctx, base: Vector3)
	local radius = ctx.Rng:NextNumber(10, 14)
	local segments = 14
	for band, color in RAINBOW do
		local r = radius - (band - 1) * 0.9
		for i = 0, segments - 1 do
			local a0 = (i / segments) * math.pi
			local a1 = ((i + 1) / segments) * math.pi
			local p0 = Vector3.new(0, math.sin(a0) * r, math.cos(a0) * r)
			local p1 = Vector3.new(0, math.sin(a1) * r, math.cos(a1) * r)
			local mid = (p0 + p1) / 2
			ctx.Part({
				Name = "Rainbow",
				Size = Vector3.new(0.6, 0.9, (p1 - p0).Magnitude + 0.15),
				CFrame = CFrame.lookAt(base + mid, base + p1),
				Color = color,
				Material = Enum.Material.Neon,
				Transparency = 0.15,
				CanCollide = false,
			})
		end
	end
	cloudPuff(ctx, base + Vector3.new(0, 0.5, radius - 2.5), 0.6, 3)
	cloudPuff(ctx, base + Vector3.new(0, 0.5, -radius + 2.5), 0.6, 3)
end

local function hotAirBalloon(ctx, center: Vector3)
	local rng = ctx.Rng
	local c1, c2 = pick(rng, RAINBOW), pick(rng, RAINBOW)
	ball(ctx, "BalloonEnvelope", 7, center, c1, { CanCollide = false })
	for i = 0, 3 do
		local a = i * math.pi / 2
		ctx.Part({ Name = "BalloonStripe", Size = Vector3.new(0.3, 6.6, 1.2), CFrame = CFrame.new(center) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -3.25), Color = c2, CanCollide = false })
	end
	ctx.Part({ Name = "BalloonBasket", Size = Vector3.new(2.4, 1.8, 2.4), CFrame = CFrame.new(center - Vector3.new(0, 6, 0)), Color = SKY.Trunk, Material = Enum.Material.WoodPlanks, CanCollide = false })
	for _, dx in { -1, 1 } do
		for _, dz in { -1, 1 } do
			ctx.Part({ Name = "BalloonRope", Size = Vector3.new(0.1, 3.4, 0.1), CFrame = CFrame.new(center + Vector3.new(dx * 1.1, -4, dz * 1.1)), Color = SKY.Trunk, CanCollide = false })
		end
	end
end

local function floatingCrystal(ctx, center: Vector3)
	local rng = ctx.Rng
	local color = pick(rng, { Color3.fromRGB(120, 220, 255), Color3.fromRGB(200, 140, 255), Color3.fromRGB(140, 255, 210) })
	ctx.Part({ Name = "CrystalRock", Shape = Enum.PartType.Ball, Size = Vector3.one * 3, CFrame = CFrame.new(center - Vector3.new(0, 1.2, 0)), Color = SKY.Rock, Material = Enum.Material.Slate, CanCollide = false })
	for i = 1, rng:NextInteger(3, 5) do
		local h = rng:NextNumber(2, 4.5)
		ctx.Part({
			Name = "Crystal",
			Size = Vector3.new(0.9, h, 0.9),
			CFrame = CFrame.new(center + Vector3.new(rng:NextNumber(-0.8, 0.8), h / 2 - 0.4, rng:NextNumber(-0.8, 0.8)))
				* CFrame.Angles(rng:NextNumber(-0.4, 0.4), rng:NextNumber(0, math.pi), rng:NextNumber(-0.4, 0.4)),
			Color = color,
			Material = Enum.Material.Neon,
			Transparency = 0.1,
			CanCollide = false,
		})
	end
end

local function flowerPatch(ctx, base: Vector3)
	local rng = ctx.Rng
	for _ = 1, rng:NextInteger(5, 9) do
		local p = base + Vector3.new(rng:NextNumber(-2.5, 2.5), 0, rng:NextNumber(-2.5, 2.5))
		cylinder(ctx, "Stem", 1, 0.15, p + Vector3.new(0, 0.5, 0), SKY.Leaf, { CanCollide = false })
		ball(ctx, "Flower", rng:NextNumber(0.5, 0.8), p + Vector3.new(0, 1.1, 0), pick(rng, RAINBOW), { CanCollide = false })
	end
end

local function bush(ctx, base: Vector3)
	local rng = ctx.Rng
	for _ = 1, 3 do
		ball(ctx, "Bush", rng:NextNumber(2, 3), base + Vector3.new(rng:NextNumber(-1, 1), 0.8, rng:NextNumber(-1, 1)), if rng:NextNumber() < 0.5 then SKY.Leaf else SKY.LeafLight, { CanCollide = false })
	end
end

local function birdFlock(ctx, center: Vector3)
	local rng = ctx.Rng
	for _ = 1, rng:NextInteger(3, 6) do
		local p = center + Vector3.new(rng:NextNumber(-5, 5), rng:NextNumber(-2, 2), rng:NextNumber(-5, 5))
		for _, side in { -1, 1 } do
			ctx.Part({ Name = "Bird", Size = Vector3.new(1.2, 0.15, 0.4), CFrame = CFrame.new(p + Vector3.new(side * 0.5, 0, 0)) * CFrame.Angles(0, 0, math.rad(side * 25)), Color = Color3.fromRGB(60, 60, 80), CanCollide = false })
		end
	end
end

-- Islas gigantes a lo lejos (fuera de las paredes): sólo fondo, dan profundidad
local function distantIslands(ctx)
	local rng, o = ctx.Rng, ctx.Origin
	for _, side in { -1, 1 } do
		for z = ctx.ZStart + 10, ctx.ZStart + ctx.Length, 30 do
			local x = side * rng:NextNumber(ctx.Width / 2 + 25, ctx.Width / 2 + 70)
			local y = rng:NextNumber(-15, 25)
			local w = rng:NextNumber(14, 26)
			local c = o + Vector3.new(x, y, z + rng:NextNumber(-8, 8))
			ctx.Part({ Name = "FarIsle", Size = Vector3.new(w, 2, w * 0.8), CFrame = CFrame.new(c), Color = SKY.Grass, Material = Enum.Material.Grass, CanCollide = false })
			ctx.Part({ Name = "FarIsleDirt", Size = Vector3.new(w * 0.75, 5, w * 0.6), CFrame = CFrame.new(c - Vector3.new(0, 3.5, 0)), Color = SKY.Dirt, CanCollide = false })
			ctx.Part({ Name = "FarIsleRock", Size = Vector3.new(w * 0.4, 6, w * 0.3), CFrame = CFrame.new(c - Vector3.new(0, 9, 0)), Color = SKY.Rock, Material = Enum.Material.Slate, CanCollide = false })
			for _ = 1, rng:NextInteger(1, 3) do
				skyTree(ctx, c + Vector3.new(rng:NextNumber(-w / 3, w / 3), 1, rng:NextNumber(-w / 4, w / 4)))
			end
			if rng:NextNumber() < 0.4 then
				skyWaterfall(ctx, c + Vector3.new(0, 1, 0))
			end
		end
	end
end

function Sky.Decorate(ctx)
	local o, rng, w = ctx.Origin, ctx.Rng, ctx.Width
	if ctx.Floor then
		ctx.Floor.Transparency = 1 -- sigue sólido: protege de caídas durante la persecución
	end
	-- Paredes laterales invisibles (siguen sólidas) para ver el cielo y las islas lejanas
	for _, child in ctx.Folder:GetChildren() do
		if child.Name == "Wall" and child:IsA("BasePart") then
			child.Transparency = 1
		end
	end
	distantIslands(ctx)

	local islands = skyIslands(ctx)
	ctx.Islands = islands
	for i, isl in islands do
		local len = isl[2] - isl[1]
		local zc = (isl[1] + isl[2]) / 2
		ctx.Part({ Name = "IslandGrass" .. i, Size = Vector3.new(w - 4, 1, len), CFrame = CFrame.new(o + Vector3.new(0, -0.5, zc)), Color = SKY.Grass, Material = Enum.Material.Grass })
		ctx.Part({ Name = "IslandEdge" .. i, Size = Vector3.new(w - 2, 0.6, len + 1), CFrame = CFrame.new(o + Vector3.new(0, -1.2, zc)), Color = SKY.GrassDark, CanCollide = false })
		ctx.Part({ Name = "IslandDirt" .. i, Size = Vector3.new((w - 4) * 0.85, 3, len * 0.85), CFrame = CFrame.new(o + Vector3.new(0, -3, zc)), Color = SKY.Dirt, CanCollide = false })
		ctx.Part({ Name = "IslandRock" .. i, Size = Vector3.new((w - 4) * 0.55, 3, len * 0.55), CFrame = CFrame.new(o + Vector3.new(0, -6, zc)), Color = SKY.Rock, Material = Enum.Material.Slate, CanCollide = false })
		ctx.Part({ Name = "IslandTip" .. i, Size = Vector3.new((w - 4) * 0.25, 3, len * 0.25), CFrame = CFrame.new(o + Vector3.new(0, -9, zc)), Color = SKY.Rock, Material = Enum.Material.Slate, CanCollide = false })

		-- Puente de nube hacia la siguiente isla
		local nextIsl = islands[i + 1]
		if nextIsl then
			local gz0, gz1 = isl[2], nextIsl[1]
			for x = -BRIDGE_WIDTH / 2, BRIDGE_WIDTH / 2, 3 do
				for z = gz0 + 1, gz1 - 1, 3 do
					ball(ctx, "Bridge", rng:NextNumber(3, 4), o + Vector3.new(x + rng:NextNumber(-0.5, 0.5), -0.9, z), if rng:NextNumber() < 0.7 then SKY.Cloud else SKY.CloudShade, {
						CanCollide = false,
					})
				end
			end
		end
	end

	-- Mar de nubes muy abajo
	ctx.Part({
		Name = "CloudSea",
		Size = Vector3.new(w * 4, 2, ctx.Length + 40),
		CFrame = CFrame.new(o + Vector3.new(0, -32, ctx.ZStart + ctx.Length / 2)),
		Color = SKY.CloudShade,
		Material = Enum.Material.SmoothPlastic,
		Transparency = 0.25,
		CanCollide = false,
	})

	-- Decoración: en tierra sólo sobre islas; lo flotante donde sea
	local kinds = {
		{ Fn = skyTree, Size = 5, Weight = 4, Ground = true },
		{ Fn = skyRock, Size = 4, Weight = 2, Ground = true },
		{ Fn = skyWaterfall, Size = 4, Weight = 1, Ground = true },
		{ Fn = miniIsland, Size = 7, Weight = 3, Height = { 12, 22 } },
		{ Fn = function(c, base)
			cloudPuff(c, base, 1, rng:NextInteger(3, 5))
		end, Size = 8, Weight = 3, Height = { 16, 26 } },
		{ Fn = flowerPatch, Size = 5, Weight = 4, Ground = true },
		{ Fn = bush, Size = 4, Weight = 3, Ground = true },
		{ Fn = skyRainbow, Size = 6, Weight = 1, Ground = true, MinX = 24 },
		{ Fn = hotAirBalloon, Size = 8, Weight = 1, Height = { 20, 30 } },
		{ Fn = floatingCrystal, Size = 4, Weight = 2, Height = { 6, 16 } },
		{ Fn = birdFlock, Size = 10, Weight = 1, Height = { 24, 34 } },
	}
	local total = 0
	for _, k in kinds do
		total += k.Weight
	end
	for _ = 1, ctx.World.Theme.PropCount do
		local roll = rng:NextNumber() * total
		local chosen = kinds[1]
		for _, k in kinds do
			roll -= k.Weight
			if roll <= 0 then
				chosen = k
				break
			end
		end
		for _ = 1, 6 do
			local x, z = findSpot(ctx, chosen.Size, chosen.MinX)
			if x and (not chosen.Ground or onIsland(islands, z, chosen.Size / 2 + 1)) then
				local y = if chosen.Height then rng:NextNumber(chosen.Height[1], chosen.Height[2]) else 0
				chosen.Fn(ctx, o + Vector3.new(x, y, z))
				break
			end
		end
	end
end

function Sky.DecorateNest(ctx)
	local rng = ctx.Rng
	local top = ctx.NestPosition + Vector3.new(0, Layout.NestSize.Y / 2, 0)
	ctx.Nest.Color = SKY.Twig
	ctx.Nest.Material = Enum.Material.Wood

	-- Anillo de ramitas entrelazadas
	local count = 22
	for i = 1, count do
		local a = (i / count) * math.pi * 2
		local r = NestCfg.RingRadius - 1 + rng:NextNumber(-0.4, 0.4)
		ctx.Part({
			Name = "Twig" .. i,
			Size = Vector3.new(0.5, 0.5, rng:NextNumber(3.5, 5)),
			CFrame = CFrame.new(top + Vector3.new(math.cos(a) * r, rng:NextNumber(0.2, 1.2), math.sin(a) * r))
				* CFrame.Angles(0, -a, 0)
				* CFrame.Angles(rng:NextNumber(-0.4, 0.4), 0, rng:NextNumber(-0.3, 0.3)),
			Color = if i % 3 == 0 then SKY.Trunk else SKY.Twig,
			Material = Enum.Material.Wood,
			CanCollide = false,
		})
	end
	-- Plumas saliendo del nido
	for i = 1, 6 do
		local a = (i / 6) * math.pi * 2 + 0.3
		local r = NestCfg.RingRadius - 0.5
		ctx.Part({
			Name = "Feather" .. i,
			Size = Vector3.new(0.15, 2.4, 0.9),
			CFrame = CFrame.new(top + Vector3.new(math.cos(a) * r, 1.4, math.sin(a) * r)) * CFrame.Angles(0, -a, math.rad(25)),
			Color = if i % 2 == 0 then SKY.Feather else Color3.fromRGB(150, 160, 190),
			CanCollide = false,
		})
	end
	-- Nubecitas alrededor
	for i = 1, 4 do
		local a = (i / 4) * math.pi * 2 + math.pi / 4
		cloudPuff(ctx, top + Vector3.new(math.cos(a) * 10, 0.5, math.sin(a) * 10), 0.45, 3)
	end
	nestGlow(ctx, Color3.fromRGB(180, 220, 255))
end

-- ===== Estilo Toys (Bosque de Juguetes Rotos) =====
-- Bosque oscurito donde los "árboles" son juguetes gigantes, sobre un tapete de juego con carretera.

local Toys = {}

local TOY = {
	Mat = Color3.fromRGB(80, 70, 110),
	Road = Color3.fromRGB(55, 55, 65),
	RoadLine = Color3.fromRGB(240, 240, 240),
	Red = Color3.fromRGB(220, 60, 60),
	Blue = Color3.fromRGB(60, 120, 230),
	Yellow = Color3.fromRGB(250, 210, 60),
	Green = Color3.fromRGB(70, 180, 90),
	Orange = Color3.fromRGB(245, 140, 50),
	Purple = Color3.fromRGB(150, 90, 220),
	Wood = Color3.fromRGB(190, 140, 90),
	WoodDark = Color3.fromRGB(130, 90, 55),
	Faded = Color3.fromRGB(170, 140, 150),
	FadedDark = Color3.fromRGB(120, 100, 115),
	Army = Color3.fromRGB(90, 120, 60),
	Lamp = Color3.fromRGB(255, 200, 120),
}
local TOY_COLORS = { TOY.Red, TOY.Blue, TOY.Yellow, TOY.Green, TOY.Orange, TOY.Purple }
local LETTERS = { "A", "B", "C", "Z", "X", "?", "!", "O" }

local function letterFace(p: BasePart, letter: string, face: Enum.NormalId)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.LightInfluence = 0.3
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = letter
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0.5
	t.Parent = gui
	gui.Parent = p
end

-- Torre de bloques de letras, chueca
local function blockTower(ctx, base: Vector3)
	local rng = ctx.Rng
	local y = 0
	for i = 1, rng:NextInteger(2, 4) do
		local s = rng:NextNumber(3, 4.2)
		local b = ctx.Part({
			Name = "LetterBlock",
			Size = Vector3.one * s,
			CFrame = CFrame.new(base + Vector3.new(rng:NextNumber(-0.6, 0.6), y + s / 2, rng:NextNumber(-0.6, 0.6)))
				* CFrame.Angles(0, rng:NextNumber(-0.5, 0.5), rng:NextNumber(-0.08, 0.08)),
			Color = pick(rng, TOY_COLORS),
			Material = Enum.Material.Wood,
			CanCollide = true,
		})
		letterFace(b, pick(rng, LETTERS), Enum.NormalId.Front)
		letterFace(b, pick(rng, LETTERS), Enum.NormalId.Right)
		y += s
		if i == 1 then
			ctx.LastBlock = b
		end
	end
end

-- Crayón gigante clavado en el piso, un poco inclinado
local function crayon(ctx, base: Vector3)
	local rng = ctx.Rng
	local h = rng:NextNumber(10, 16)
	local color = pick(rng, TOY_COLORS)
	local tilt = CFrame.Angles(rng:NextNumber(-0.2, 0.2), 0, rng:NextNumber(-0.2, 0.2))
	local root = CFrame.new(base) * tilt
	ctx.Part({ Name = "CrayonBody", Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, 2.2, 2.2), CFrame = root * CFrame.new(0, h / 2, 0) * UP, Color = color, CanCollide = true })
	ctx.Part({ Name = "CrayonWrapper", Shape = Enum.PartType.Cylinder, Size = Vector3.new(h * 0.45, 2.35, 2.35), CFrame = root * CFrame.new(0, h * 0.45, 0) * UP, Color = Color3.new(1, 1, 1):Lerp(color, 0.35), CanCollide = false })
	ctx.Part({ Name = "CrayonBand", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 2.4, 2.4), CFrame = root * CFrame.new(0, h * 0.7, 0) * UP, Color = TOY.Road, CanCollide = false })
	ctx.Part({ Name = "CrayonTip", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.8, CFrame = root * CFrame.new(0, h + 0.3, 0), Color = color, CanCollide = false })
end

-- Caja de juguetes volteada con su tapa
local function toyBox(ctx, base: Vector3)
	local rng = ctx.Rng
	local yaw = rng:NextNumber(0, math.pi)
	ctx.Part({ Name = "ToyBox", Size = Vector3.new(7, 4.5, 5), CFrame = CFrame.new(base + Vector3.new(0, 2.25, 0)) * CFrame.Angles(0, yaw, 0), Color = pick(rng, TOY_COLORS), Material = Enum.Material.Wood, CanCollide = true })
	ctx.Part({ Name = "ToyBoxLid", Size = Vector3.new(7.4, 0.5, 5.4), CFrame = CFrame.new(base + Vector3.new(0, 0.8, 0)) * CFrame.Angles(0, yaw, 0) * CFrame.new(0, 0, 4) * CFrame.Angles(math.rad(-25), 0, 0), Color = TOY.Wood, Material = Enum.Material.Wood, CanCollide = false })
	-- juguetitos regados
	for _ = 1, 3 do
		ball(ctx, "SpilledBall", rng:NextNumber(0.8, 1.4), base + Vector3.new(rng:NextNumber(-4, 4), 0.6, rng:NextNumber(-4, 4)), pick(rng, TOY_COLORS), { CanCollide = false })
	end
end

-- Peluche abandonado sentado (despintado)
local function oldPlush(ctx, base: Vector3)
	local rng = ctx.Rng
	local s = rng:NextNumber(1.2, 1.8)
	local fur = if rng:NextNumber() < 0.5 then TOY.Faded else TOY.FadedDark
	local yaw = CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
	local root = CFrame.new(base) * yaw
	local function b(name, size, off, color)
		ctx.Part({ Name = name, Shape = Enum.PartType.Ball, Size = Vector3.one * size * s, CFrame = root * CFrame.new(off * s), Color = color, Material = Enum.Material.Fabric, CanCollide = false })
	end
	b("PlushBody", 3, Vector3.new(0, 1.5, 0), fur)
	b("PlushHead", 2.4, Vector3.new(0, 3.6, 0), fur)
	b("PlushEarL", 0.9, Vector3.new(-0.9, 4.6, 0), fur)
	b("PlushEarR", 0.9, Vector3.new(0.9, 4.6, 0), fur)
	b("PlushLegL", 1.2, Vector3.new(-0.8, 0.5, -0.9), fur)
	b("PlushLegR", 1.2, Vector3.new(0.8, 0.5, -0.9), fur)
	b("PlushEye", 0.35, Vector3.new(-0.4, 3.8, -1.1), TOY.Road)
	b("PlushEyeX", 0.35, Vector3.new(0.4, 3.8, -1.1), TOY.Red) -- ojo zurcido
end

-- Soldadito verde caído
local function soldier(ctx, base: Vector3)
	local rng = ctx.Rng
	local yaw = CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
	local lying = CFrame.new(base + Vector3.new(0, 0.6, 0)) * yaw * CFrame.Angles(0, 0, math.rad(90))
	local function blk(name, size, off)
		ctx.Part({ Name = name, Size = size, CFrame = lying * CFrame.new(off), Color = TOY.Army, CanCollide = false })
	end
	blk("SoldierBase", Vector3.new(2.4, 0.4, 2.4), Vector3.new(0, -2.6, 0))
	blk("SoldierLegs", Vector3.new(1.2, 2, 0.8), Vector3.new(0, -1.4, 0))
	blk("SoldierBody", Vector3.new(1.4, 1.8, 0.9), Vector3.new(0, 0.5, 0))
	ctx.Part({ Name = "SoldierHead", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.1, CFrame = lying * CFrame.new(0, 1.9, 0), Color = TOY.Army, CanCollide = false })
	blk("SoldierRifle", Vector3.new(0.25, 2.4, 0.25), Vector3.new(0.9, 0.8, 0))
end

-- Carrito de juguete
local function toyCar(ctx, base: Vector3)
	local rng = ctx.Rng
	local color = pick(rng, TOY_COLORS)
	local root = CFrame.new(base) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
	ctx.Part({ Name = "CarBody", Size = Vector3.new(3.4, 1.4, 6), CFrame = root * CFrame.new(0, 1.4, 0), Color = color, CanCollide = true })
	ctx.Part({ Name = "CarTop", Size = Vector3.new(3, 1.2, 3), CFrame = root * CFrame.new(0, 2.6, 0.4), Color = color, CanCollide = false })
	ctx.Part({ Name = "CarWindow", Size = Vector3.new(2.8, 0.9, 0.1), CFrame = root * CFrame.new(0, 2.6, -1.15), Color = Color3.fromRGB(170, 220, 255), Material = Enum.Material.Glass, Transparency = 0.3, CanCollide = false })
	for _, wx in { -1.8, 1.8 } do
		for _, wz in { -1.9, 1.9 } do
			ctx.Part({ Name = "Wheel", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 1.4, 1.4), CFrame = root * CFrame.new(wx, 0.7, wz), Color = TOY.Road, CanCollide = false })
		end
	end
end

-- Lamparita de noche (da luz cálida al bosque)
local function nightLamp(ctx, base: Vector3)
	local h = ctx.Rng:NextNumber(5, 8)
	cylinder(ctx, "LampPole", h, 0.5, base + Vector3.new(0, h / 2, 0), TOY.WoodDark, { CanCollide = true })
	local bulb = ball(ctx, "LampBulb", 2, base + Vector3.new(0, h + 0.8, 0), TOY.Lamp, { Material = Enum.Material.Neon, CanCollide = false })
	local light = Instance.new("PointLight")
	light.Color = TOY.Lamp
	light.Range = 16
	light.Brightness = 1.4
	light.Parent = bulb
end

function Toys.Decorate(ctx)
	local o, rng = ctx.Origin, ctx.Rng
	if ctx.Floor then
		ctx.Floor.Color = TOY.Mat
		ctx.Floor.Material = Enum.Material.Fabric
	end

	-- Carretera dibujada en el tapete, con línea punteada
	local zc = ctx.ZStart + ctx.Length / 2
	ctx.Part({ Name = "PlayRoad", Size = Vector3.new(12, 0.1, ctx.Length), CFrame = CFrame.new(o + Vector3.new(0, 0.05, zc)), Color = TOY.Road, CanCollide = false })
	for z = ctx.ZStart + 3, ctx.ZStart + ctx.Length - 3, 6 do
		ctx.Part({ Name = "RoadDash", Size = Vector3.new(0.6, 0.12, 3), CFrame = CFrame.new(o + Vector3.new(0, 0.08, z)), Color = TOY.RoadLine, CanCollide = false })
	end

	local kinds = {
		{ Fn = blockTower, Size = 5, Weight = 3 },
		{ Fn = crayon, Size = 3, Weight = 3 },
		{ Fn = toyBox, Size = 9, Weight = 2 },
		{ Fn = oldPlush, Size = 5, Weight = 2 },
		{ Fn = soldier, Size = 4, Weight = 2 },
		{ Fn = toyCar, Size = 7, Weight = 2 },
		{ Fn = nightLamp, Size = 3, Weight = 2 },
	}
	local total = 0
	for _, k in kinds do
		total += k.Weight
	end
	for _ = 1, ctx.World.Theme.PropCount do
		local roll = rng:NextNumber() * total
		local chosen = kinds[1]
		for _, k in kinds do
			roll -= k.Weight
			if roll <= 0 then
				chosen = k
				break
			end
		end
		local x, z = findSpot(ctx, chosen.Size)
		if x then
			chosen.Fn(ctx, o + Vector3.new(x, 0, z))
		end
	end
end

function Toys.DecorateNest(ctx)
	local rng = ctx.Rng
	local center = ctx.NestPosition
	local top = center.Y + Layout.NestSize.Y / 2
	ctx.Nest.Color = TOY.WoodDark
	ctx.Nest.Material = Enum.Material.Wood

	-- Caja de juguetes abierta y rota alrededor (el lado de la entrada, -Z, queda abierto)
	local half = NestCfg.RingRadius
	local wallH = 2.6
	local walls = {
		{ Vector3.new(0, 0, half), Vector3.new(half * 2 + 1, wallH, 0.8), CFrame.identity }, -- fondo
		{ Vector3.new(-half, 0, 0), Vector3.new(0.8, wallH, half * 2), CFrame.Angles(0, 0, math.rad(-12)) }, -- lado chueco
		{ Vector3.new(half, 0, 0.5), Vector3.new(0.8, wallH * 0.7, half * 1.6), CFrame.identity }, -- lado roto (más bajo)
	}
	for i, w in walls do
		ctx.Part({
			Name = "BoxWall" .. i,
			Size = w[2],
			CFrame = CFrame.new(Vector3.new(center.X, top + wallH / 2, center.Z) + w[1]) * w[3],
			Color = if i % 2 == 0 then TOY.Red else TOY.Blue,
			Material = Enum.Material.Wood,
			CanCollide = false,
		})
	end
	-- Pared del frente caída en el piso
	ctx.Part({
		Name = "BoxFrontFallen",
		Size = Vector3.new(half * 2, 0.8, wallH),
		CFrame = CFrame.new(center.X, top + 0.4, center.Z - half - wallH / 2) * CFrame.Angles(0, rng:NextNumber(-0.15, 0.15), 0),
		Color = TOY.Yellow,
		Material = Enum.Material.Wood,
		CanCollide = false,
	})
	-- Piezas de rompecabezas y canicas regadas
	for i = 1, 8 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(half + 1.5, half + 5)
		ctx.Part({
			Name = "Puzzle" .. i,
			Size = Vector3.new(1.4, 0.25, 1.4),
			CFrame = CFrame.new(center.X + math.cos(a) * r, 0.15, center.Z + math.sin(a) * r) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0),
			Color = pick(rng, TOY_COLORS),
			CanCollide = false,
		})
	end
	for i = 1, 10 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(1, half + 4)
		ball(ctx, "Marble" .. i, rng:NextNumber(0.6, 0.9), Vector3.new(center.X + math.cos(a) * r, top + 0.4, center.Z + math.sin(a) * r), pick(rng, TOY_COLORS), {
			Material = Enum.Material.Glass,
			Transparency = 0.2,
			CanCollide = false,
		})
	end
	nestGlow(ctx, TOY.Lamp)
end

-- Utilidad: elige un tipo de decoración por peso y lo coloca N veces
local function scatter(ctx, kinds, count: number)
	local rng, o = ctx.Rng, ctx.Origin
	local total = 0
	for _, k in kinds do
		total += k.Weight
	end
	for _ = 1, count do
		local roll = rng:NextNumber() * total
		local chosen = kinds[1]
		for _, k in kinds do
			roll -= k.Weight
			if roll <= 0 then
				chosen = k
				break
			end
		end
		local x, z = findSpot(ctx, chosen.Size, chosen.MinX)
		if x then
			local y = if chosen.Height then rng:NextNumber(chosen.Height[1], chosen.Height[2]) else 0
			chosen.Fn(ctx, o + Vector3.new(x, y, z))
		end
	end
end

-- Roblox sólo dibuja cierta cantidad de luces cerca de la cámara; si hay demasiadas,
-- se prenden y apagan al moverte (el "parpadeo" del entorno). Por eso dejamos una luz
-- como máximo cada LIGHT_SPACING studs; el neón sigue brillando sin necesidad de luz.
local LIGHT_SPACING = 22
local placedLights: { Vector3 } = {}

local function pointLight(parent: Instance, color: Color3, range: number, brightness: number)
	if parent:IsA("BasePart") then
		local pos = parent.Position
		for _, other in placedLights do
			if (other - pos).Magnitude < LIGHT_SPACING then
				return nil
			end
		end
		table.insert(placedLights, pos)
	end
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range
	light.Brightness = brightness
	light.Parent = parent
	return light
end

local function surfaceText(p: BasePart, text: string, face: Enum.NormalId, color: Color3)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.LightInfluence = 0.2
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 25
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.PermanentMarker
	t.TextScaled = true
	t.Text = text
	t.TextColor3 = color
	t.Parent = gui
	gui.Parent = p
end

-- ===== Estilo School (Escuela Infinita) =====

local School = {}

local SCH = {
	TileA = Color3.fromRGB(235, 235, 230),
	TileB = Color3.fromRGB(45, 45, 55),
	Locker = { Color3.fromRGB(70, 110, 170), Color3.fromRGB(60, 150, 150) },
	LockerDark = Color3.fromRGB(30, 35, 50),
	DeskTop = Color3.fromRGB(200, 160, 110),
	Metal = Color3.fromRGB(140, 145, 155),
	Board = Color3.fromRGB(40, 80, 60),
	BoardFrame = Color3.fromRGB(150, 100, 60),
	Chalk = Color3.fromRGB(240, 240, 230),
	Paper = Color3.fromRGB(250, 250, 245),
	Pencil = Color3.fromRGB(250, 200, 50),
	Eraser = Color3.fromRGB(255, 140, 160),
	Fluor = Color3.fromRGB(220, 240, 255),
	Apple = Color3.fromRGB(220, 30, 40),
}
local BOARD_TEXT = { "2+2=5", "?!?", "EXAM", "∞", "A+B=?", "ZZZ", "π=4", "F-" }

local function desk(ctx, base: Vector3)
	local rng = ctx.Rng
	local floating = rng:NextNumber() < 0.5
	local root = CFrame.new(base + Vector3.new(0, if floating then rng:NextNumber(4, 10) else 0, 0))
		* CFrame.Angles(if floating then rng:NextNumber(-0.8, 0.8) else 0, rng:NextNumber(0, math.pi * 2), if floating then rng:NextNumber(-0.8, 0.8) else 0)
	ctx.Part({ Name = "DeskTop", Size = Vector3.new(4, 0.3, 2.6), CFrame = root * CFrame.new(0, 2.6, 0), Color = SCH.DeskTop, Material = Enum.Material.Wood, CanCollide = not floating })
	for _, lx in { -1.8, 1.8 } do
		for _, lz in { -1.1, 1.1 } do
			ctx.Part({ Name = "DeskLeg", Size = Vector3.new(0.2, 2.5, 0.2), CFrame = root * CFrame.new(lx, 1.25, lz), Color = SCH.Metal, Material = Enum.Material.Metal, CanCollide = false })
		end
	end
	ctx.Part({ Name = "ChairSeat", Size = Vector3.new(2, 0.25, 2), CFrame = root * CFrame.new(0, 1.6, 2.4), Color = SCH.DeskTop, Material = Enum.Material.Wood, CanCollide = false })
	ctx.Part({ Name = "ChairBack", Size = Vector3.new(2, 1.6, 0.2), CFrame = root * CFrame.new(0, 2.5, 3.4), Color = SCH.DeskTop, Material = Enum.Material.Wood, CanCollide = false })
end

local function chalkboard(ctx, base: Vector3)
	local rng = ctx.Rng
	local root = CFrame.new(base) * CFrame.Angles(0, rng:NextNumber(-0.6, 0.6), 0)
	local board = ctx.Part({ Name = "Chalkboard", Size = Vector3.new(7, 4.5, 0.3), CFrame = root * CFrame.new(0, 4.5, 0), Color = SCH.Board, Material = Enum.Material.Slate, CanCollide = true })
	ctx.Part({ Name = "BoardFrame", Size = Vector3.new(7.6, 5.1, 0.25), CFrame = root * CFrame.new(0, 4.5, 0.1), Color = SCH.BoardFrame, Material = Enum.Material.Wood, CanCollide = false })
	surfaceText(board, pick(rng, BOARD_TEXT), Enum.NormalId.Front, SCH.Chalk)
	for _, lx in { -2.8, 2.8 } do
		ctx.Part({ Name = "BoardLeg", Size = Vector3.new(0.3, 4.5, 0.3), CFrame = root * CFrame.new(lx, 1.1, 0.2), Color = SCH.BoardFrame, CanCollide = false })
	end
end

local function wallClock(ctx, center: Vector3)
	local rng = ctx.Rng
	local root = CFrame.new(center) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(-0.6, 0.6), 0)
	ctx.Part({ Name = "ClockFace", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 3.2, 3.2), CFrame = root * CFrame.Angles(0, math.rad(90), 0), Color = SCH.Paper, CanCollide = false })
	ctx.Part({ Name = "ClockRim", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 3.6, 3.6), CFrame = root * CFrame.new(0, 0, 0.1) * CFrame.Angles(0, math.rad(90), 0), Color = SCH.Apple, CanCollide = false })
	for i, len in { 1.1, 1.4 } do
		ctx.Part({ Name = "ClockHand", Size = Vector3.new(0.12, len, 0.1), CFrame = root * CFrame.new(0, 0, -0.25) * CFrame.Angles(0, 0, rng:NextNumber(0, math.pi * 2)) * CFrame.new(0, len / 2, 0), Color = if i == 1 then SCH.LockerDark else SCH.Apple, CanCollide = false })
	end
end

local function flyingPapers(ctx, center: Vector3)
	local rng = ctx.Rng
	for _ = 1, rng:NextInteger(4, 7) do
		ctx.Part({
			Name = "TestPaper",
			Size = Vector3.new(1.4, 0.05, 1.9),
			CFrame = CFrame.new(center + Vector3.new(rng:NextNumber(-3, 3), rng:NextNumber(-2, 2), rng:NextNumber(-3, 3)))
				* CFrame.Angles(rng:NextNumber(-1, 1), rng:NextNumber(0, math.pi), rng:NextNumber(-1, 1)),
			Color = SCH.Paper,
			CanCollide = false,
		})
	end
end

local function giantPencil(ctx, base: Vector3)
	local rng = ctx.Rng
	local h = rng:NextNumber(9, 14)
	local root = CFrame.new(base) * CFrame.Angles(rng:NextNumber(-0.25, 0.25), 0, rng:NextNumber(-0.25, 0.25))
	ctx.Part({ Name = "PencilBody", Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, 1.6, 1.6), CFrame = root * CFrame.new(0, h / 2 + 1, 0) * UP, Color = SCH.Pencil, CanCollide = true })
	ctx.Part({ Name = "PencilBand", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 1.7, 1.7), CFrame = root * CFrame.new(0, h + 1.2, 0) * UP, Color = SCH.Metal, Material = Enum.Material.Metal, CanCollide = false })
	ctx.Part({ Name = "PencilEraser", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 1.6, 1.6), CFrame = root * CFrame.new(0, h + 2, 0) * UP, Color = SCH.Eraser, CanCollide = false })
	ctx.Part({ Name = "PencilWood", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.5, CFrame = root * CFrame.new(0, 0.9, 0), Color = SCH.DeskTop, CanCollide = false })
	ctx.Part({ Name = "PencilTip", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.6, CFrame = root * CFrame.new(0, 0.2, 0), Color = SCH.LockerDark, CanCollide = false })
end

local function bookStack(ctx, base: Vector3)
	local rng = ctx.Rng
	local y = 0
	for _ = 1, rng:NextInteger(3, 6) do
		local h = rng:NextNumber(0.5, 0.9)
		ctx.Part({ Name = "Book", Size = Vector3.new(rng:NextNumber(2, 2.8), h, rng:NextNumber(2.8, 3.4)), CFrame = CFrame.new(base + Vector3.new(0, y + h / 2, 0)) * CFrame.Angles(0, rng:NextNumber(-0.4, 0.4), 0), Color = pick(rng, TOY_COLORS), CanCollide = true })
		y += h
	end
end

function School.Decorate(ctx)
	local o, w = ctx.Origin, ctx.Width
	-- Piso de mosaico tipo ajedrez
	local tile = 7
	local cols = math.floor(w / tile)
	local rows = math.floor(ctx.Length / tile)
	for c = 0, cols - 1 do
		for r = 0, rows - 1 do
			if (c + r) % 2 == 0 then
				ctx.Part({
					Name = "Tile",
					Size = Vector3.new(tile, 0.06, tile),
					CFrame = CFrame.new(o + Vector3.new(-w / 2 + (c + 0.5) * tile, 0.03, ctx.ZStart + (r + 0.5) * tile)),
					Color = SCH.TileB,
					CanCollide = false,
				})
			end
		end
	end
	if ctx.Floor then
		ctx.Floor.Color = SCH.TileA
	end

	-- Casilleros pegados a las paredes
	for _, side in { -1, 1 } do
		local x = side * (w / 2 - 1.3)
		local i = 0
		for z = ctx.ZStart + 2, ctx.ZStart + ctx.Length - 2, 2.7 do
			i += 1
			if not ctx.Blocked(x, z, 2.6) then
				local color = SCH.Locker[(i % 2) + 1]
				local locker = ctx.Part({ Name = "Locker", Size = Vector3.new(2.4, 7, 2.5), CFrame = CFrame.new(o + Vector3.new(x, 3.5, z)), Color = color, Material = Enum.Material.Metal, CanCollide = true })
				for v = 0, 2 do
					ctx.Part({ Name = "Vent", Size = Vector3.new(0.1, 0.12, 1.4), CFrame = CFrame.new(o + Vector3.new(x - side * 1.22, 6 - v * 0.3, z)), Color = SCH.LockerDark, CanCollide = false })
				end
				if ctx.Rng:NextNumber() < 0.2 then
					-- Casillero abierto con hojas saliendo
					locker.Color = SCH.LockerDark
					ctx.Part({ Name = "LockerDoor", Size = Vector3.new(0.15, 6.8, 2.4), CFrame = CFrame.new(o + Vector3.new(x - side * 2.2, 3.5, z + 1.2)) * CFrame.Angles(0, math.rad(side * 70), 0), Color = color, Material = Enum.Material.Metal, CanCollide = false })
					flyingPapers(ctx, o + Vector3.new(x - side * 2.5, 2, z))
				end
			end
		end
	end

	-- Lámparas fluorescentes del techo (parpadean en el cliente).
	-- Van altas y lejos del nido para no deslumbrar al Maestro sin Cara (es blanco).
	local nestZ = ctx.NestPosition.Z
	for z = ctx.ZStart + 8, ctx.ZStart + ctx.Length - 4, 14 do
		if math.abs(z - nestZ) > 26 then
			for _, x in { -14, 14 } do
				local tube = ctx.Part({ Name = "FluorTube", Size = Vector3.new(1, 0.4, 7), CFrame = CFrame.new(o + Vector3.new(x, 30, z)), Color = SCH.Fluor, Material = Enum.Material.Neon, CanCollide = false })
				tube:AddTag("Flicker")
				pointLight(tube, SCH.Fluor, 22, 0.7)
			end
		end
	end

	scatter(ctx, {
		{ Fn = desk, Size = 6, Weight = 4, MinX = 14 },
		{ Fn = chalkboard, Size = 8, Weight = 2, MinX = 16 },
		{ Fn = wallClock, Size = 4, Weight = 2, Height = { 8, 14 } },
		{ Fn = flyingPapers, Size = 6, Weight = 3, Height = { 5, 12 } },
		{ Fn = giantPencil, Size = 3, Weight = 2 },
		{ Fn = bookStack, Size = 4, Weight = 2 },
	}, ctx.World.Theme.PropCount)
end

function School.DecorateNest(ctx)
	local c = ctx.NestPosition
	local top = c.Y + Layout.NestSize.Y / 2
	ctx.Nest.Color = SCH.DeskTop
	ctx.Nest.Material = Enum.Material.Wood
	-- Escritorio del maestro detrás del nido
	local deskPos = Vector3.new(c.X, 0, c.Z + NestCfg.RingRadius + 1)
	ctx.Part({ Name = "TeacherDesk", Size = Vector3.new(10, 3.4, 3), CFrame = CFrame.new(deskPos + Vector3.new(0, 1.7, 0)), Color = SCH.BoardFrame, Material = Enum.Material.Wood, CanCollide = false })
	ctx.Part({ Name = "TeacherDeskTop", Size = Vector3.new(10.6, 0.3, 3.4), CFrame = CFrame.new(deskPos + Vector3.new(0, 3.5, 0)), Color = SCH.DeskTop, Material = Enum.Material.Wood, CanCollide = false })
	-- Manzana
	ball(ctx, "Apple", 1.2, deskPos + Vector3.new(-3, 4.25, 0), SCH.Apple, { CanCollide = false })
	ctx.Part({ Name = "AppleLeaf", Size = Vector3.new(0.4, 0.08, 0.25), CFrame = CFrame.new(deskPos + Vector3.new(-2.8, 4.95, 0)) * CFrame.Angles(0, 0, math.rad(30)), Color = Color3.fromRGB(80, 180, 80), CanCollide = false })
	-- Pila de libros
	bookStack(ctx, deskPos + Vector3.new(0.5, 3.65, 0))
	-- Globo terráqueo
	cylinder(ctx, "GlobeStand", 0.8, 0.3, deskPos + Vector3.new(3.4, 4.05, 0), SCH.Metal, { CanCollide = false })
	ball(ctx, "Globe", 1.6, deskPos + Vector3.new(3.4, 5.2, 0), Color3.fromRGB(70, 140, 220), { CanCollide = false })
	ball(ctx, "GlobeLand", 0.9, deskPos + Vector3.new(3.15, 5.4, -0.35), Color3.fromRGB(90, 180, 90), { CanCollide = false })
	-- Hojas de examen regadas sobre el nido
	for i = 1, 6 do
		local a = i * 1.05
		ctx.Part({ Name = "NestPaper" .. i, Size = Vector3.new(1.4, 0.05, 1.9), CFrame = CFrame.new(c.X + math.cos(a) * 4, top + 0.05, c.Z + math.sin(a) * 4) * CFrame.Angles(0, a, 0), Color = SCH.Paper, CanCollide = false })
	end
	-- Luz tenue y cálida (la blanca lo quemaba)
	nestGlow(ctx, Color3.fromRGB(255, 190, 120), 0.35)
end

-- ===== Estilo Ocean (Océano de Estrellas) =====

local Ocean = {}

local OCN = {
	Sand = Color3.fromRGB(25, 35, 80),
	Coral = { Color3.fromRGB(255, 90, 160), Color3.fromRGB(255, 160, 70), Color3.fromRGB(130, 90, 255), Color3.fromRGB(60, 230, 200) },
	Algae = Color3.fromRGB(90, 255, 150),
	Bubble = Color3.fromRGB(180, 230, 255),
	Jelly = Color3.fromRGB(220, 150, 255),
	Shell = Color3.fromRGB(255, 220, 230),
	ShellRidge = Color3.fromRGB(240, 180, 200),
	Pearl = Color3.fromRGB(255, 255, 255),
	Star = Color3.fromRGB(255, 250, 200),
	Starfish = Color3.fromRGB(255, 130, 70),
	Planets = { Color3.fromRGB(255, 180, 90), Color3.fromRGB(120, 200, 255), Color3.fromRGB(200, 120, 255) },
}

local function coral(ctx, base: Vector3)
	local rng = ctx.Rng
	local color = pick(rng, OCN.Coral)
	local function branch(from: Vector3, len: number, depth: number, tilt: CFrame)
		local cf = CFrame.new(from) * tilt
		local tip = (cf * CFrame.new(0, len, 0)).Position
		ctx.Part({ Name = "Coral", Shape = Enum.PartType.Cylinder, Size = Vector3.new(len, 0.7, 0.7), CFrame = cf * CFrame.new(0, len / 2, 0) * UP, Color = color, Material = Enum.Material.Neon, CanCollide = false })
		ball(ctx, "CoralTip", 0.9, tip, color, { Material = Enum.Material.Neon, CanCollide = false })
		if depth > 0 then
			for _ = 1, 2 do
				branch(tip, len * 0.7, depth - 1, tilt * CFrame.Angles(rng:NextNumber(-0.7, 0.7), rng:NextNumber(0, math.pi), rng:NextNumber(-0.7, 0.7)))
			end
		end
	end
	branch(base, rng:NextNumber(2.5, 4), 2, CFrame.identity)
	pointLight(ctx.Part({ Name = "CoralGlow", Size = Vector3.one * 0.2, CFrame = CFrame.new(base + Vector3.new(0, 3, 0)), Transparency = 1, CanCollide = false }), color, 12, 1)
end

local function algae(ctx, base: Vector3)
	local rng = ctx.Rng
	for s = 1, rng:NextInteger(3, 5) do
		local offset = Vector3.new(rng:NextNumber(-1.5, 1.5), 0, rng:NextNumber(-1.5, 1.5))
		local h = 0
		for seg = 1, rng:NextInteger(4, 7) do
			local sway = math.sin(seg * 0.9 + s) * 0.35
			ctx.Part({ Name = "Algae", Size = Vector3.new(0.4, 1.4, 0.2), CFrame = CFrame.new(base + offset + Vector3.new(sway, h + 0.7, 0)) * CFrame.Angles(0, 0, sway * 0.6), Color = OCN.Algae, Material = Enum.Material.Neon, Transparency = 0.15, CanCollide = false })
			h += 1.3
		end
	end
end

local function bubbles(ctx, base: Vector3)
	local rng = ctx.Rng
	local y = 1
	for _ = 1, rng:NextInteger(6, 10) do
		local s = rng:NextNumber(0.5, 1.4)
		ball(ctx, "Bubble", s, base + Vector3.new(rng:NextNumber(-0.6, 0.6), y, rng:NextNumber(-0.6, 0.6)), OCN.Bubble, { Material = Enum.Material.Glass, Transparency = 0.5, CanCollide = false })
		y += rng:NextNumber(1.5, 3)
	end
end

local function miniJelly(ctx, center: Vector3)
	local rng = ctx.Rng
	local s = rng:NextNumber(1.6, 2.6)
	ball(ctx, "JellyDome", s, center, OCN.Jelly, { Material = Enum.Material.Glass, Transparency = 0.3, CanCollide = false })
	for i = 1, 5 do
		local a = i / 5 * math.pi * 2
		ctx.Part({ Name = "Tentacle", Size = Vector3.new(0.12, s * 1.3, 0.12), CFrame = CFrame.new(center + Vector3.new(math.cos(a) * s * 0.25, -s * 0.8, math.sin(a) * s * 0.25)) * CFrame.Angles(math.sin(a) * 0.2, 0, math.cos(a) * 0.2), Color = OCN.Jelly, Material = Enum.Material.Neon, CanCollide = false })
	end
	pointLight(ctx.Part({ Name = "JellyGlow", Size = Vector3.one * 0.2, CFrame = CFrame.new(center), Transparency = 1, CanCollide = false }), OCN.Jelly, 8, 0.8)
end

local function giantShell(ctx, base: Vector3)
	local rng = ctx.Rng
	local root = CFrame.new(base) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
	for i = -3, 3 do
		ctx.Part({ Name = "ShellRib", Size = Vector3.new(0.9, 0.9, 5), CFrame = root * CFrame.Angles(0, math.rad(i * 18), 0) * CFrame.new(0, 0.6, -2) * CFrame.Angles(math.rad(-15), 0, 0), Color = if i % 2 == 0 then OCN.Shell else OCN.ShellRidge, CanCollide = false })
	end
	ball(ctx, "ShellBase", 1.6, (root * CFrame.new(0, 0.6, 0.2)).Position, OCN.ShellRidge, { CanCollide = true })
end

local function miniPlanet(ctx, center: Vector3)
	local rng = ctx.Rng
	local s = rng:NextNumber(2, 4)
	local color = pick(rng, OCN.Planets)
	ball(ctx, "Planet", s, center, color, { CanCollide = false })
	ctx.Part({ Name = "PlanetRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.15, s * 1.8, s * 1.8), CFrame = CFrame.new(center) * CFrame.Angles(rng:NextNumber(-0.5, 0.5), 0, math.rad(90) + rng:NextNumber(-0.4, 0.4)), Color = Color3.new(1, 1, 1):Lerp(color, 0.4), Material = Enum.Material.Neon, Transparency = 0.3, CanCollide = false })
end

local function starfish(ctx, base: Vector3)
	local rng = ctx.Rng
	local yaw = rng:NextNumber(0, math.pi * 2)
	for i = 1, 5 do
		local a = yaw + i / 5 * math.pi * 2
		ctx.Part({ Name = "StarfishArm", Size = Vector3.new(0.7, 0.3, 1.6), CFrame = CFrame.new(base + Vector3.new(math.cos(a) * 0.8, 0.15, math.sin(a) * 0.8)) * CFrame.Angles(0, -a + math.pi / 2, 0), Color = OCN.Starfish, CanCollide = false })
	end
end

-- Algas gigantes ondulando (bosque de kelp)
local function giantKelp(ctx, base: Vector3)
	local rng = ctx.Rng
	local segs = rng:NextInteger(9, 15)
	local color = if rng:NextNumber() < 0.5 then OCN.Algae else Color3.fromRGB(60, 200, 255)
	local pos = base
	for i = 1, segs do
		local sway = math.sin(i * 0.6) * 0.5
		local seg = Vector3.new(sway, 1.5, sway * 0.4)
		ctx.Part({ Name = "Kelp", Size = Vector3.new(0.7, 1.7, 0.25), CFrame = CFrame.lookAt(pos + seg / 2, pos + seg) * CFrame.Angles(math.rad(-90), 0, 0), Color = color, Material = Enum.Material.Neon, Transparency = 0.2, CanCollide = false })
		if i % 3 == 0 then
			ball(ctx, "KelpBulb", 0.6, pos + seg, Color3.fromRGB(255, 240, 150), { Material = Enum.Material.Neon, CanCollide = false })
		end
		pos += seg
	end
end

-- Arco de coral que pasa por encima del camino
local function coralArch(ctx, zPos: number)
	local o = ctx.Origin
	local color = pick(ctx.Rng, OCN.Coral)
	local radius = 15
	local segments = 16
	for i = 0, segments - 1 do
		local a0, a1 = i / segments * math.pi, (i + 1) / segments * math.pi
		local p0 = Vector3.new(math.cos(a0) * radius, math.sin(a0) * radius, 0)
		local p1 = Vector3.new(math.cos(a1) * radius, math.sin(a1) * radius, 0)
		local mid = (p0 + p1) / 2
		ctx.Part({ Name = "CoralArch", Size = Vector3.new(1.6, 1.6, (p1 - p0).Magnitude + 0.4), CFrame = CFrame.lookAt(o + Vector3.new(0, 0, zPos) + mid, o + Vector3.new(0, 0, zPos) + p1), Color = color, Material = Enum.Material.Neon, Transparency = 0.1, CanCollide = false })
		if i % 3 == 1 then
			ball(ctx, "ArchPolyp", 1.6, o + Vector3.new(0, 0, zPos) + mid + Vector3.new(0, 0.8, 0), Color3.new(1, 1, 1):Lerp(color, 0.5), { Material = Enum.Material.Neon, CanCollide = false })
		end
	end
	pointLight(ctx.Part({ Name = "ArchGlow", Size = Vector3.one * 0.2, CFrame = CFrame.new(o + Vector3.new(0, radius, zPos)), Transparency = 1, CanCollide = false }), color, 26, 1.4)
end

-- Cardumen de pececitos brillantes
local function fishSchool(ctx, center: Vector3)
	local rng = ctx.Rng
	local color = pick(rng, { Color3.fromRGB(255, 200, 80), Color3.fromRGB(120, 230, 255), Color3.fromRGB(255, 130, 200) })
	local yaw = rng:NextNumber(0, math.pi * 2)
	for _ = 1, rng:NextInteger(8, 14) do
		local p = center + Vector3.new(rng:NextNumber(-4, 4), rng:NextNumber(-2, 2), rng:NextNumber(-4, 4))
		local cf = CFrame.new(p) * CFrame.Angles(0, yaw, 0)
		ctx.Part({ Name = "Fish", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.7, CFrame = cf, Color = color, Material = Enum.Material.Neon, CanCollide = false })
		ctx.Part({ Name = "FishTail", Size = Vector3.new(0.1, 0.5, 0.5), CFrame = cf * CFrame.new(0, 0, 0.5) * CFrame.Angles(math.rad(45), 0, 0), Color = color, Material = Enum.Material.Neon, CanCollide = false })
	end
end

local function mantaRay(ctx, center: Vector3)
	local rng = ctx.Rng
	local cf = CFrame.new(center) * CFrame.Angles(rng:NextNumber(-0.15, 0.15), rng:NextNumber(0, math.pi * 2), rng:NextNumber(-0.2, 0.2))
	local color = Color3.fromRGB(70, 60, 140)
	ctx.Part({ Name = "MantaBody", Size = Vector3.new(6, 0.4, 6), CFrame = cf * CFrame.Angles(0, math.rad(45), 0), Color = color, CanCollide = false })
	ctx.Part({ Name = "MantaTail", Size = Vector3.new(0.2, 0.2, 5), CFrame = cf * CFrame.new(0, 0, 6), Color = color, CanCollide = false })
	for _, x in { -1.6, 1.6 } do
		ctx.Part({ Name = "MantaSpot", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.6, CFrame = cf * CFrame.new(x, 0.25, 0.5), Color = Color3.fromRGB(120, 230, 255), Material = Enum.Material.Neon, CanCollide = false })
	end
end

local function anemone(ctx, base: Vector3)
	local rng = ctx.Rng
	local color = pick(rng, OCN.Coral)
	ball(ctx, "AnemoneBase", 2.2, base + Vector3.new(0, 0.6, 0), color:Lerp(Color3.new(0, 0, 0), 0.3), { CanCollide = true })
	for i = 1, 12 do
		local a = i / 12 * math.pi * 2
		ctx.Part({ Name = "Tentacle", Size = Vector3.new(0.25, 1.8, 0.25), CFrame = CFrame.new(base + Vector3.new(0, 1.4, 0)) * CFrame.Angles(0, a, math.rad(30)) * CFrame.new(0, 0.9, 0), Color = color, Material = Enum.Material.Neon, CanCollide = false })
	end
end

local function sunkenShip(ctx, base: Vector3)
	local rng = ctx.Rng
	local wood = Color3.fromRGB(90, 70, 60)
	local root = CFrame.new(base) * CFrame.Angles(0, rng:NextNumber(-0.4, 0.4), math.rad(rng:NextNumber(10, 20)))
	ctx.Part({ Name = "Hull", Size = Vector3.new(6, 4, 14), CFrame = root * CFrame.new(0, 1.5, 0), Color = wood, Material = Enum.Material.WoodPlanks, CanCollide = true })
	ctx.Part({ Name = "Bow", Size = Vector3.new(4, 3.6, 4), CFrame = root * CFrame.new(0, 1.8, -8) * CFrame.Angles(0, math.rad(45), 0), Color = wood, Material = Enum.Material.WoodPlanks, CanCollide = false })
	ctx.Part({ Name = "Mast", Size = Vector3.new(0.8, 12, 0.8), CFrame = root * CFrame.new(0, 8, 0) * CFrame.Angles(math.rad(-15), 0, 0), Color = wood, Material = Enum.Material.Wood, CanCollide = false })
	ctx.Part({ Name = "TornSail", Size = Vector3.new(5, 4, 0.1), CFrame = root * CFrame.new(0, 10, 0.5) * CFrame.Angles(math.rad(-15), 0, math.rad(8)), Color = Color3.fromRGB(200, 190, 170), Material = Enum.Material.Fabric, Transparency = 0.2, CanCollide = false })
	local lamp = ball(ctx, "ShipLantern", 0.9, (root * CFrame.new(2.4, 3.8, -4)).Position, Color3.fromRGB(255, 210, 120), { Material = Enum.Material.Neon, CanCollide = false })
	pointLight(lamp, Color3.fromRGB(255, 210, 120), 14, 1.2)
end

local function treasure(ctx, base: Vector3)
	local root = CFrame.new(base) * CFrame.Angles(0, ctx.Rng:NextNumber(0, math.pi * 2), 0)
	ctx.Part({ Name = "Chest", Size = Vector3.new(3, 1.8, 2), CFrame = root * CFrame.new(0, 0.9, 0), Color = Color3.fromRGB(120, 80, 45), Material = Enum.Material.Wood, CanCollide = true })
	ctx.Part({ Name = "ChestLid", Size = Vector3.new(3, 0.4, 2), CFrame = root * CFrame.new(0, 2, 0.9) * CFrame.Angles(math.rad(-60), 0, 0), Color = Color3.fromRGB(120, 80, 45), Material = Enum.Material.Wood, CanCollide = false })
	local gold = ctx.Part({ Name = "Gold", Size = Vector3.new(2.6, 0.5, 1.6), CFrame = root * CFrame.new(0, 1.85, 0), Color = Color3.fromRGB(255, 200, 60), Material = Enum.Material.Neon, CanCollide = false })
	pointLight(gold, Color3.fromRGB(255, 200, 60), 10, 1)
end

-- Rayos de luz que bajan desde arriba
local function lightRays(ctx)
	local o, rng = ctx.Origin, ctx.Rng
	for z = ctx.ZStart + 10, ctx.ZStart + ctx.Length - 10, 22 do
		local x = rng:NextNumber(-ctx.Width / 3, ctx.Width / 3)
		ctx.Part({ Name = "LightRay", Size = Vector3.new(5, 40, 5), CFrame = CFrame.new(o + Vector3.new(x, 20, z)) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-12, 12))), Color = Color3.fromRGB(170, 220, 255), Material = Enum.Material.Neon, Transparency = 0.9, CanCollide = false })
	end
end

function Ocean.Decorate(ctx)
	lightRays(ctx)
	for z = ctx.ZStart + 25, ctx.ZStart + ctx.Length - 45, 40 do
		coralArch(ctx, z)
	end
	scatter(ctx, {
		{ Fn = giantKelp, Size = 3, Weight = 4 },
		{ Fn = anemone, Size = 4, Weight = 3 },
		{ Fn = fishSchool, Size = 9, Weight = 3, Height = { 5, 16 } },
		{ Fn = mantaRay, Size = 7, Weight = 2, Height = { 12, 24 } },
		{ Fn = sunkenShip, Size = 14, Weight = 1, MinX = 26 },
		{ Fn = treasure, Size = 4, Weight = 2 },
	}, 45)
	local o, rng = ctx.Origin, ctx.Rng
	if ctx.Floor then
		ctx.Floor.Color = OCN.Sand
		ctx.Floor.Material = Enum.Material.Sand
	end
	-- Arena con estrellitas brillando
	for i = 1, 60 do
		local x, z = findSpot(ctx, 1, 0.5)
		if x then
			ctx.Part({ Name = "SandStar" .. i, Size = Vector3.new(0.4, 0.06, 0.4), CFrame = CFrame.new(o + Vector3.new(x, 0.03, z)) * CFrame.Angles(0, math.rad(45), 0), Color = OCN.Star, Material = Enum.Material.Neon, CanCollide = false })
		end
	end
	-- Camino de arena más clarita al centro
	ctx.Part({ Name = "SandPath", Size = Vector3.new(14, 0.08, ctx.Length), CFrame = CFrame.new(o + Vector3.new(0, 0.04, ctx.ZStart + ctx.Length / 2)), Color = Color3.fromRGB(50, 70, 140), Material = Enum.Material.Sand, CanCollide = false })
	-- Paredes como agua profunda
	for _, child in ctx.Folder:GetChildren() do
		if child.Name == "Wall" and child:IsA("BasePart") then
			child.Color = Color3.fromRGB(20, 50, 120)
			child.Material = Enum.Material.Glass
			child.Transparency = 0.5
		end
	end
	scatter(ctx, {
		{ Fn = coral, Size = 5, Weight = 4 },
		{ Fn = algae, Size = 4, Weight = 3 },
		{ Fn = bubbles, Size = 3, Weight = 3 },
		{ Fn = miniJelly, Size = 4, Weight = 3, Height = { 6, 18 } },
		{ Fn = giantShell, Size = 6, Weight = 2 },
		{ Fn = miniPlanet, Size = 6, Weight = 2, Height = { 14, 26 } },
		{ Fn = starfish, Size = 3, Weight = 2 },
	}, ctx.World.Theme.PropCount)
	local _ = rng
end

function Ocean.DecorateNest(ctx)
	local c = ctx.NestPosition
	local top = c.Y + Layout.NestSize.Y / 2
	ctx.Nest.Color = OCN.Shell
	ctx.Nest.Material = Enum.Material.SmoothPlastic
	-- Concha gigante abierta: tapa con costillas levantada detrás
	local hinge = Vector3.new(c.X, top, c.Z + NestCfg.RingRadius)
	for i = -4, 4 do
		ctx.Part({
			Name = "ClamRib",
			Size = Vector3.new(1.4, 0.6, 9),
			CFrame = CFrame.new(hinge) * CFrame.Angles(math.rad(-65), 0, 0) * CFrame.Angles(0, math.rad(i * 9), 0) * CFrame.new(0, 0, -4.5),
			Color = if i % 2 == 0 then OCN.Shell else OCN.ShellRidge,
			CanCollide = false,
		})
	end
	-- Perla brillante
	local pearl = ball(ctx, "Pearl", 1.6, Vector3.new(c.X + 2.5, top + 0.8, c.Z + 2), OCN.Pearl, { Material = Enum.Material.Neon, CanCollide = false })
	pointLight(pearl, OCN.Pearl, 14, 1.2)
	-- Corales alrededor
	for i = 1, 5 do
		local a = math.rad(200 + i * 28)
		coral(ctx, Vector3.new(c.X + math.cos(a) * 9.5, 0, c.Z + math.sin(a) * 9.5 + 3))
	end
	nestGlow(ctx, Color3.fromRGB(150, 220, 255))
end

-- ===== Estilo Attic (El Ático) =====

local Attic = {}

local ATC = {
	Plank = Color3.fromRGB(85, 60, 45),
	PlankDark = Color3.fromRGB(60, 42, 32),
	Beam = Color3.fromRGB(70, 50, 38),
	Box = Color3.fromRGB(160, 125, 85),
	BoxTape = Color3.fromRGB(190, 160, 110),
	Sheet = Color3.fromRGB(225, 225, 230),
	Frame = Color3.fromRGB(120, 85, 40),
	Mirror = Color3.fromRGB(170, 190, 200),
	Horse = Color3.fromRGB(200, 160, 120),
	Mane = Color3.fromRGB(120, 60, 40),
	Wax = Color3.fromRGB(245, 235, 210),
	Flame = Color3.fromRGB(255, 170, 60),
	Web = Color3.fromRGB(230, 230, 240),
	Moon = Color3.fromRGB(190, 210, 255),
	Trunk = Color3.fromRGB(90, 55, 35),
	Metal = Color3.fromRGB(150, 130, 90),
	Evil = Color3.fromRGB(120, 255, 80),
}

local function boxStack(ctx, base: Vector3)
	local rng = ctx.Rng
	local y = 0
	for _ = 1, rng:NextInteger(1, 3) do
		local s = Vector3.new(rng:NextNumber(3, 4.5), rng:NextNumber(2.2, 3.2), rng:NextNumber(3, 4.5))
		local cf = CFrame.new(base + Vector3.new(rng:NextNumber(-0.4, 0.4), y + s.Y / 2, rng:NextNumber(-0.4, 0.4))) * CFrame.Angles(0, rng:NextNumber(-0.4, 0.4), 0)
		ctx.Part({ Name = "Box", Size = s, CFrame = cf, Color = ATC.Box, Material = Enum.Material.Cardboard, CanCollide = true })
		ctx.Part({ Name = "BoxTape", Size = Vector3.new(0.5, 0.05, s.Z + 0.02), CFrame = cf * CFrame.new(0, s.Y / 2 + 0.02, 0), Color = ATC.BoxTape, CanCollide = false })
		y += s.Y
	end
end

-- Mueble tapado con sábana (parece fantasma)
local function sheetFurniture(ctx, base: Vector3)
	local rng = ctx.Rng
	local h = rng:NextNumber(3.5, 6)
	local w = rng:NextNumber(3, 5)
	local root = CFrame.new(base) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
	ctx.Part({ Name = "SheetBody", Size = Vector3.new(w, h, w * 0.8), CFrame = root * CFrame.new(0, h / 2, 0), Color = ATC.Sheet, Material = Enum.Material.Fabric, CanCollide = true })
	ball(ctx, "SheetTop", w * 0.75, (root * CFrame.new(0, h, 0)).Position, ATC.Sheet, { Material = Enum.Material.Fabric, CanCollide = false })
	ctx.Part({ Name = "SheetHem", Size = Vector3.new(w + 0.6, 0.6, w * 0.8 + 0.6), CFrame = root * CFrame.new(0, 0.3, 0), Color = ATC.Sheet, Material = Enum.Material.Fabric, CanCollide = false })
end

local function oldMirror(ctx, base: Vector3)
	local rng = ctx.Rng
	local root = CFrame.new(base) * CFrame.Angles(0, rng:NextNumber(-0.7, 0.7), math.rad(rng:NextNumber(-8, 8)))
	ctx.Part({ Name = "MirrorFrame", Size = Vector3.new(3.6, 6.4, 0.4), CFrame = root * CFrame.new(0, 3.4, 0), Color = ATC.Frame, Material = Enum.Material.Wood, CanCollide = true })
	ctx.Part({ Name = "MirrorGlass", Size = Vector3.new(3, 5.8, 0.1), CFrame = root * CFrame.new(0, 3.4, -0.22), Color = ATC.Mirror, Material = Enum.Material.Glass, Reflectance = 0.5, CanCollide = false })
end

local function rockingHorse(ctx, base: Vector3)
	local rng = ctx.Rng
	local root = CFrame.new(base) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
	ctx.Part({ Name = "HorseBody", Size = Vector3.new(1.6, 1.6, 3.6), CFrame = root * CFrame.new(0, 2.6, 0), Color = ATC.Horse, Material = Enum.Material.Wood, CanCollide = false })
	ctx.Part({ Name = "HorseNeck", Size = Vector3.new(1.1, 2, 1.1), CFrame = root * CFrame.new(0, 3.8, -1.6) * CFrame.Angles(math.rad(-25), 0, 0), Color = ATC.Horse, Material = Enum.Material.Wood, CanCollide = false })
	ctx.Part({ Name = "HorseHead", Size = Vector3.new(1, 1, 2), CFrame = root * CFrame.new(0, 4.8, -2.4), Color = ATC.Horse, Material = Enum.Material.Wood, CanCollide = false })
	ctx.Part({ Name = "HorseMane", Size = Vector3.new(0.3, 1.8, 1), CFrame = root * CFrame.new(0, 4.2, -1.2) * CFrame.Angles(math.rad(-25), 0, 0), Color = ATC.Mane, CanCollide = false })
	for _, lx in { -0.6, 0.6 } do
		for _, lz in { -1.3, 1.3 } do
			ctx.Part({ Name = "HorseLeg", Size = Vector3.new(0.35, 1.6, 0.35), CFrame = root * CFrame.new(lx, 1.2, lz), Color = ATC.Horse, CanCollide = false })
		end
		-- balancín curvo (3 tramos)
		for k = -1, 1 do
			ctx.Part({ Name = "Rocker", Size = Vector3.new(0.3, 0.3, 2), CFrame = root * CFrame.new(lx, 0.35 + math.abs(k) * 0.3, k * 1.8) * CFrame.Angles(math.rad(-k * 18), 0, 0), Color = ATC.Frame, Material = Enum.Material.Wood, CanCollide = false })
		end
	end
end

local function candle(ctx, base: Vector3)
	local rng = ctx.Rng
	local h = rng:NextNumber(0.8, 1.6)
	cylinder(ctx, "CandleWax", h, 0.6, base + Vector3.new(0, h / 2, 0), ATC.Wax, { CanCollide = false })
	local flame = ball(ctx, "CandleFlame", 0.4, base + Vector3.new(0, h + 0.3, 0), ATC.Flame, { Material = Enum.Material.Neon, CanCollide = false })
	pointLight(flame, ATC.Flame, 10, 1)
	flame:AddTag("Flicker")
end

local function oldTrunk(ctx, base: Vector3)
	local rng = ctx.Rng
	local root = CFrame.new(base) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
	ctx.Part({ Name = "Trunk", Size = Vector3.new(4.5, 2.4, 2.6), CFrame = root * CFrame.new(0, 1.2, 0), Color = ATC.Trunk, Material = Enum.Material.Wood, CanCollide = true })
	ctx.Part({ Name = "TrunkLid", Shape = Enum.PartType.Cylinder, Size = Vector3.new(4.5, 2.6, 2.6), CFrame = root * CFrame.new(0, 2.4, 0), Color = ATC.Trunk, Material = Enum.Material.Wood, CanCollide = false })
	for _, bx in { -1.6, 1.6 } do
		ctx.Part({ Name = "TrunkBand", Size = Vector3.new(0.3, 3.8, 2.7), CFrame = root * CFrame.new(bx, 1.9, 0), Color = ATC.Metal, Material = Enum.Material.Metal, CanCollide = false })
	end
end

function Attic.Decorate(ctx)
	local o, w = ctx.Origin, ctx.Width
	if ctx.Floor then
		ctx.Floor.Color = ATC.Plank
		ctx.Floor.Material = Enum.Material.WoodPlanks
	end
	-- Juntas de tablones
	for x = -w / 2 + 3, w / 2 - 3, 3.5 do
		ctx.Part({ Name = "PlankSeam", Size = Vector3.new(0.12, 0.05, ctx.Length), CFrame = CFrame.new(o + Vector3.new(x, 0.03, ctx.ZStart + ctx.Length / 2)), Color = ATC.PlankDark, CanCollide = false })
	end
	-- Paredes de madera vieja y vigas del techo con telarañas
	-- Paredes más altas para que el techo quede arriba de la pesadilla
	local wallH = 34
	for _, child in ctx.Folder:GetChildren() do
		if child.Name == "Wall" and child:IsA("BasePart") then
			child.Color = ATC.PlankDark
			child.Material = Enum.Material.WoodPlanks
			child.Transparency = 0
			child.Size = Vector3.new(child.Size.X, wallH, child.Size.Z)
			child.CFrame = CFrame.new(child.Position.X, o.Y + wallH / 2, child.Position.Z)
		end
	end
	local beamY = wallH - 2
	for z = ctx.ZStart + 6, ctx.ZStart + ctx.Length - 4, 12 do
		ctx.Part({ Name = "Beam", Size = Vector3.new(w + 2, 1.4, 1.4), CFrame = CFrame.new(o + Vector3.new(0, beamY, z)), Color = ATC.Beam, Material = Enum.Material.Wood, CanCollide = false })
		for _, side in { -1, 1 } do
			-- telaraña en la esquina viga-pared
			for k = 0, 2 do
				ctx.Part({
					Name = "Web",
					Size = Vector3.new(0.05, 3.2 - k * 0.8, 0.05),
					CFrame = CFrame.new(o + Vector3.new(side * (w / 2 - 1.5), beamY - 1.5, z)) * CFrame.Angles(0, 0, math.rad(side * (30 + k * 25))),
					Color = ATC.Web,
					Material = Enum.Material.Neon,
					Transparency = 0.4,
					CanCollide = false,
				})
			end
		end
	end
	-- Ventanas redondas con luz de luna
	for _, side in { -1, 1 } do
		for _, frac in { 0.3, 0.75 } do
			local pos = o + Vector3.new(side * (w / 2 - 0.2), 14, ctx.ZStart + ctx.Length * frac)
			local win = ctx.Part({ Name = "MoonWindow", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 5, 5), CFrame = CFrame.new(pos), Color = ATC.Moon, Material = Enum.Material.Neon, Transparency = 0.2, CanCollide = false })
			ctx.Part({ Name = "WindowFrame", Size = Vector3.new(0.35, 5, 0.3), CFrame = CFrame.new(pos), Color = ATC.Beam, CanCollide = false })
			ctx.Part({ Name = "WindowFrame", Size = Vector3.new(0.35, 0.3, 5), CFrame = CFrame.new(pos), Color = ATC.Beam, CanCollide = false })
			pointLight(win, ATC.Moon, 24, 1.3)
		end
	end
	scatter(ctx, {
		{ Fn = boxStack, Size = 5, Weight = 4 },
		{ Fn = sheetFurniture, Size = 6, Weight = 3 },
		{ Fn = oldMirror, Size = 4, Weight = 1, MinX = 18 },
		{ Fn = rockingHorse, Size = 5, Weight = 2 },
		{ Fn = candle, Size = 2, Weight = 3 },
		{ Fn = oldTrunk, Size = 5, Weight = 2 },
	}, ctx.World.Theme.PropCount)
end

function Attic.DecorateNest(ctx)
	local c = ctx.NestPosition
	local top = c.Y + Layout.NestSize.Y / 2
	local rng = ctx.Rng
	ctx.Nest.Color = ATC.Sheet
	ctx.Nest.Material = Enum.Material.Fabric
	-- Cama vieja: cabecera detrás, postes y sábanas revueltas
	local back = c.Z + NestCfg.RingRadius + 0.5
	ctx.Part({ Name = "OldHeadboard", Size = Vector3.new(14, 6, 0.8), CFrame = CFrame.new(c.X, 3, back), Color = ATC.Frame, Material = Enum.Material.Wood, CanCollide = false })
	for _, side in { -1, 1 } do
		cylinder(ctx, "BedPost", 7.5, 0.8, Vector3.new(c.X + side * 7, 3.75, back), ATC.Beam, { Material = Enum.Material.Wood, CanCollide = false })
		ball(ctx, "BedPostKnob", 1.1, Vector3.new(c.X + side * 7, 7.7, back), ATC.Beam, { Material = Enum.Material.Wood, CanCollide = false })
	end
	for i = 1, 6 do
		ctx.Part({
			Name = "MessySheet" .. i,
			Size = Vector3.new(rng:NextNumber(3, 5), 0.5, rng:NextNumber(2, 4)),
			CFrame = CFrame.new(c.X + rng:NextNumber(-5, 5), top + 0.3, c.Z + rng:NextNumber(-4, 4)) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, math.pi), rng:NextNumber(-0.3, 0.3)),
			Color = if i % 2 == 0 then ATC.Sheet else Color3.fromRGB(200, 195, 210),
			Material = Enum.Material.Fabric,
			CanCollide = false,
		})
	end
	ctx.Part({ Name = "OldPillow", Size = Vector3.new(5, 1, 2.2), CFrame = CFrame.new(c.X, top + 0.5, back - 2), Color = ATC.Sheet, Material = Enum.Material.Fabric, CanCollide = false })
	-- Brillo verde que sale de debajo de la cama
	local evil = ctx.Part({ Name = "UnderBedGlow", Size = Vector3.new(12, 0.1, 10), CFrame = CFrame.new(c.X, 0.06, c.Z), Color = ATC.Evil, Material = Enum.Material.Neon, Transparency = 0.6, CanCollide = false })
	pointLight(evil, ATC.Evil, 16, 1.5)
	-- Velas alrededor
	for i = 1, 4 do
		local a = math.rad(225 + i * 18)
		candle(ctx, Vector3.new(c.X + math.cos(a) * 10, 0, c.Z + math.sin(a) * 10))
	end
end

-- Utilidad: tiñe las paredes laterales de la etapa
local function styleWalls(ctx, color: Color3, material: Enum.Material, transparency: number)
	for _, child in ctx.Folder:GetChildren() do
		if child.Name == "Wall" and child:IsA("BasePart") then
			child.Color = color
			child.Material = material
			child.Transparency = transparency
		end
	end
end

-- ===== Estilo Shroom (Bosque de Hongos Brillantes) =====

local Shroom = {}

local SHR = {
	Moss = Color3.fromRGB(35, 70, 45),
	MossLight = Color3.fromRGB(60, 110, 70),
	Stem = Color3.fromRGB(235, 225, 200),
	Caps = { Color3.fromRGB(255, 80, 170), Color3.fromRGB(90, 230, 255), Color3.fromRGB(170, 110, 255), Color3.fromRGB(120, 255, 170) },
	Spot = Color3.fromRGB(255, 255, 230),
	Firefly = Color3.fromRGB(255, 240, 120),
	Spore = Color3.fromRGB(255, 150, 220),
	Bark = Color3.fromRGB(70, 50, 40),
	Vine = Color3.fromRGB(110, 255, 160),
	Rock = Color3.fromRGB(80, 90, 85),
}

-- Hongo: tallo + sombrero (bola) con "panza" de discos + puntitos que brillan
local function mushroom(ctx, base: Vector3, scale: number, capColor: Color3?)
	local rng = ctx.Rng
	local color = capColor or pick(rng, SHR.Caps)
	local h = rng:NextNumber(4, 7) * scale
	local stemD = rng:NextNumber(1.4, 2.2) * scale
	cylinder(ctx, "ShroomStem", h, stemD, base + Vector3.new(0, h / 2, 0), SHR.Stem, { CanCollide = scale > 1 })
	local capD = stemD * rng:NextNumber(2.8, 3.6)
	local capPos = base + Vector3.new(0, h, 0)
	ball(ctx, "ShroomCap", capD, capPos + Vector3.new(0, capD * 0.12, 0), color, { Material = Enum.Material.Neon, Transparency = 0.05, CanCollide = false })
	cylinder(ctx, "ShroomGills", 0.5 * scale, capD * 1.02, capPos - Vector3.new(0, capD * 0.12, 0), color:Lerp(Color3.new(0, 0, 0), 0.35), { CanCollide = false })
	for _ = 1, rng:NextInteger(4, 7) do
		local a = rng:NextNumber(0, math.pi * 2)
		local up = rng:NextNumber(0.3, 0.9)
		local dir = Vector3.new(math.cos(a) * (1 - up * 0.5), up, math.sin(a) * (1 - up * 0.5)).Unit
		ball(ctx, "ShroomSpot", capD * 0.16, capPos + Vector3.new(0, capD * 0.12, 0) + dir * capD * 0.48, SHR.Spot, { Material = Enum.Material.Neon, CanCollide = false })
	end
	if scale > 1.2 then
		pointLight(ctx.Part({ Name = "ShroomGlow", Size = Vector3.one * 0.2, CFrame = CFrame.new(capPos), Transparency = 1, CanCollide = false }), color, 16 * scale, 1.2)
	end
end

local function giantShroom(ctx, base: Vector3)
	mushroom(ctx, base, ctx.Rng:NextNumber(1.6, 2.4))
end

local function shroomCluster(ctx, base: Vector3)
	local rng = ctx.Rng
	local color = pick(rng, SHR.Caps)
	for _ = 1, rng:NextInteger(3, 6) do
		mushroom(ctx, base + Vector3.new(rng:NextNumber(-2.5, 2.5), 0, rng:NextNumber(-2.5, 2.5)), rng:NextNumber(0.35, 0.7), color)
	end
end

local function fireflies(ctx, center: Vector3)
	local rng = ctx.Rng
	for _ = 1, rng:NextInteger(6, 10) do
		local p = ball(ctx, "Firefly", rng:NextNumber(0.25, 0.45), center + Vector3.new(rng:NextNumber(-5, 5), rng:NextNumber(-3, 3), rng:NextNumber(-5, 5)), SHR.Firefly, { Material = Enum.Material.Neon, CanCollide = false })
		if rng:NextNumber() < 0.25 then
			p:AddTag("Flicker")
		end
	end
end

local function spores(ctx, center: Vector3)
	local rng = ctx.Rng
	for _ = 1, rng:NextInteger(8, 14) do
		ball(ctx, "Spore", rng:NextNumber(0.3, 0.7), center + Vector3.new(rng:NextNumber(-4, 4), rng:NextNumber(-4, 4), rng:NextNumber(-4, 4)), SHR.Spore, { Material = Enum.Material.Neon, Transparency = 0.3, CanCollide = false })
	end
end

local function glowFern(ctx, base: Vector3)
	local rng = ctx.Rng
	for i = 1, rng:NextInteger(5, 8) do
		local a = i * 0.9 + rng:NextNumber(-0.2, 0.2)
		local len = rng:NextNumber(2.5, 4)
		ctx.Part({
			Name = "Fern",
			Size = Vector3.new(0.6, len, 0.15),
			CFrame = CFrame.new(base) * CFrame.Angles(0, a, 0) * CFrame.Angles(math.rad(35), 0, 0) * CFrame.new(0, len / 2, 0),
			Color = SHR.Vine,
			Material = Enum.Material.Neon,
			Transparency = 0.15,
			CanCollide = false,
		})
	end
end

local function vineTree(ctx, base: Vector3)
	local rng = ctx.Rng
	local h = rng:NextNumber(12, 18)
	cylinder(ctx, "TreeTrunk", h, 2.4, base + Vector3.new(0, h / 2, 0), SHR.Bark, { Material = Enum.Material.Wood, CanCollide = true })
	for i = 1, 3 do
		local a = i * 2.1 + rng:NextNumber(-0.3, 0.3)
		local len = rng:NextNumber(4, 6)
		ctx.Part({ Name = "Branch", Size = Vector3.new(len, 0.9, 0.9), CFrame = CFrame.new(base + Vector3.new(0, h - i * 2, 0)) * CFrame.Angles(0, a, math.rad(25)) * CFrame.new(len / 2, 0, 0), Color = SHR.Bark, Material = Enum.Material.Wood, CanCollide = false })
	end
	ball(ctx, "Canopy", rng:NextNumber(7, 10), base + Vector3.new(0, h + 2, 0), SHR.MossLight, { Material = Enum.Material.Grass, CanCollide = false })
	-- lianas de luz colgando
	for i = 1, 5 do
		local a = i / 5 * math.pi * 2
		local len = rng:NextNumber(4, 8)
		ctx.Part({ Name = "GlowVine", Size = Vector3.new(0.2, len, 0.2), CFrame = CFrame.new(base + Vector3.new(math.cos(a) * 3.5, h + 1 - len / 2, math.sin(a) * 3.5)), Color = SHR.Vine, Material = Enum.Material.Neon, CanCollide = false })
	end
end

local function mossRock(ctx, base: Vector3)
	local s = ctx.Rng:NextNumber(2.5, 5)
	ball(ctx, "MossRock", s, base + Vector3.new(0, s * 0.3, 0), SHR.Rock, { Material = Enum.Material.Slate, CanCollide = true })
	ball(ctx, "MossTop", s * 0.8, base + Vector3.new(0, s * 0.5, 0), SHR.MossLight, { Material = Enum.Material.Grass, CanCollide = false })
end

function Shroom.Decorate(ctx)
	local o = ctx.Origin
	if ctx.Floor then
		ctx.Floor.Color = SHR.Moss
		ctx.Floor.Material = Enum.Material.Grass
	end
	styleWalls(ctx, Color3.fromRGB(25, 45, 35), Enum.Material.Grass, 0.2)
	-- Camino de piedras que brillan
	for z = ctx.ZStart + 4, ctx.ZStart + ctx.Length - 4, 5 do
		local x = math.sin(z * 0.08) * 3
		ctx.Part({ Name = "GlowStone", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 3.4, 3.4), CFrame = CFrame.new(o + Vector3.new(x, 0.1, z)) * UP, Color = Color3.fromRGB(120, 220, 200), Material = Enum.Material.Neon, Transparency = 0.35, CanCollide = false })
	end
	scatter(ctx, {
		{ Fn = giantShroom, Size = 9, Weight = 4 },
		{ Fn = shroomCluster, Size = 6, Weight = 4 },
		{ Fn = vineTree, Size = 9, Weight = 2, MinX = 18 },
		{ Fn = glowFern, Size = 4, Weight = 3 },
		{ Fn = mossRock, Size = 5, Weight = 2 },
		{ Fn = fireflies, Size = 8, Weight = 3, Height = { 3, 10 } },
		{ Fn = spores, Size = 8, Weight = 2, Height = { 8, 18 } },
	}, ctx.World.Theme.PropCount)
end

function Shroom.DecorateNest(ctx)
	local c = ctx.NestPosition
	ctx.Nest.Color = SHR.MossLight
	ctx.Nest.Material = Enum.Material.Grass
	-- Anillo de hadas: hongos chiquitos en círculo
	for i = 1, 12 do
		local a = i / 12 * math.pi * 2
		mushroom(ctx, Vector3.new(c.X + math.cos(a) * 8.5, 0, c.Z + math.sin(a) * 8.5), 0.45, SHR.Caps[(i % #SHR.Caps) + 1])
	end
	fireflies(ctx, c + Vector3.new(0, 5, 0))
	nestGlow(ctx, SHR.Vine)
end

-- ===== Estilo Desert (Desierto de los Relojes) =====

local Desert = {}

local DST = {
	Sand = Color3.fromRGB(235, 195, 125),
	SandDark = Color3.fromRGB(210, 165, 95),
	Gold = Color3.fromRGB(255, 200, 70),
	ClockFace = Color3.fromRGB(250, 245, 230),
	Hand = Color3.fromRGB(40, 30, 30),
	Wood = Color3.fromRGB(140, 90, 50),
	Glass = Color3.fromRGB(200, 230, 255),
	Cactus = Color3.fromRGB(90, 170, 100),
	Flower = Color3.fromRGB(255, 110, 150),
	Stone = Color3.fromRGB(215, 180, 120),
	Sky = Color3.fromRGB(255, 170, 90),
}

-- Duna: bola grande medio enterrada
local function dune(ctx, base: Vector3)
	local s = ctx.Rng:NextNumber(10, 18)
	ball(ctx, "Dune", s, base - Vector3.new(0, s * 0.35, 0), if ctx.Rng:NextNumber() < 0.5 then DST.Sand else DST.SandDark, { Material = Enum.Material.Sand, CanCollide = false })
end

-- Reloj derretido (estilo Dalí): cara del reloj + parte que "escurre" sobre una rama
local function meltingClock(ctx, base: Vector3)
	local rng = ctx.Rng
	local h = rng:NextNumber(4, 7)
	local root = CFrame.new(base) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
	ctx.Part({ Name = "ClockBranch", Size = Vector3.new(0.6, h, 0.6), CFrame = root * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, 0, math.rad(10)), Color = DST.Wood, Material = Enum.Material.Wood, CanCollide = true })
	ctx.Part({ Name = "ClockArm", Size = Vector3.new(4, 0.5, 0.5), CFrame = root * CFrame.new(1.6, h, 0), Color = DST.Wood, Material = Enum.Material.Wood, CanCollide = false })
	local top = root * CFrame.new(2.2, h + 0.3, 0)
	ctx.Part({ Name = "ClockTop", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 3.2, 3.2), CFrame = top * CFrame.Angles(0, 0, math.rad(90)), Color = DST.ClockFace, CanCollide = false })
	ctx.Part({ Name = "ClockRim", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.25, 3.5, 3.5), CFrame = top * CFrame.new(0, -0.05, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = DST.Gold, Material = Enum.Material.Metal, CanCollide = false })
	-- la parte que escurre hacia abajo
	ctx.Part({ Name = "ClockDrip", Size = Vector3.new(0.3, 2.6, 2.2), CFrame = top * CFrame.new(1.7, -1.1, 0), Color = DST.ClockFace, CanCollide = false })
	ctx.Part({ Name = "ClockDripRim", Size = Vector3.new(0.35, 2.6, 0.2), CFrame = top * CFrame.new(1.72, -1.1, 1.15), Color = DST.Gold, Material = Enum.Material.Metal, CanCollide = false })
	for i, len in { 1, 1.4 } do
		ctx.Part({ Name = "ClockHand", Size = Vector3.new(0.12, 0.1, len), CFrame = top * CFrame.new(0, 0.2, 0) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0) * CFrame.new(0, 0, -len / 2), Color = if i == 1 then DST.Hand else Color3.fromRGB(200, 40, 40), CanCollide = false })
	end
end

local function hourglass(ctx, base: Vector3)
	local rng = ctx.Rng
	local s = rng:NextNumber(1, 1.6)
	local function disc(y, d, color, mat, transp)
		cylinder(ctx, "Hourglass", 0.8 * s, d * s, base + Vector3.new(0, y * s, 0), color, { Material = mat, Transparency = transp, CanCollide = false })
	end
	disc(0.4, 5, DST.Wood, Enum.Material.Wood, 0)
	disc(9.6, 5, DST.Wood, Enum.Material.Wood, 0)
	for _, x in { -2, 2 } do
		cylinder(ctx, "HourglassPost", 9 * s, 0.4 * s, base + Vector3.new(x * s, 5 * s, 0), DST.Wood, { Material = Enum.Material.Wood, CanCollide = false })
	end
	-- vidrio: discos que se angostan al centro y arena abajo
	local widths = { 3.6, 3.2, 2.4, 1.4, 0.6, 1.4, 2.4, 3.2, 3.6 }
	for i, wdt in widths do
		local y = 0.8 + i * 0.95
		disc(y, wdt, DST.Glass, Enum.Material.Glass, 0.55)
		if i >= 6 then
			disc(y - 0.1, wdt * 0.85, DST.Gold, Enum.Material.Sand, 0)
		end
	end
	ctx.Part({ Name = "SandStream", Size = Vector3.new(0.15 * s, 3 * s, 0.15 * s), CFrame = CFrame.new(base + Vector3.new(0, 5.6 * s, 0)), Color = DST.Gold, Material = Enum.Material.Neon, CanCollide = false })
	pointLight(ctx.Part({ Name = "HourglassGlow", Size = Vector3.one * 0.2, CFrame = CFrame.new(base + Vector3.new(0, 5 * s, 0)), Transparency = 1, CanCollide = false }), DST.Gold, 12, 1)
end

local function cactus(ctx, base: Vector3)
	local rng = ctx.Rng
	local h = rng:NextNumber(5, 9)
	cylinder(ctx, "Cactus", h, 1.6, base + Vector3.new(0, h / 2, 0), DST.Cactus, { CanCollide = true })
	ball(ctx, "CactusTop", 1.6, base + Vector3.new(0, h, 0), DST.Cactus, { CanCollide = false })
	for _, side in { -1, 1 } do
		local armY = rng:NextNumber(h * 0.35, h * 0.6)
		ctx.Part({ Name = "CactusArmH", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.6, 1, 1), CFrame = CFrame.new(base + Vector3.new(side * 1.2, armY, 0)), Color = DST.Cactus, CanCollide = false })
		cylinder(ctx, "CactusArmV", 2.4, 1, base + Vector3.new(side * 2, armY + 1.1, 0), DST.Cactus, { CanCollide = false })
	end
	ball(ctx, "CactusFlower", 0.9, base + Vector3.new(0, h + 0.7, 0), DST.Flower, { Material = Enum.Material.Neon, CanCollide = false })
end

local function stepPyramid(ctx, base: Vector3)
	local s = ctx.Rng:NextNumber(8, 12)
	local y = 0
	for i = 0, 4 do
		local w = s * (1 - i * 0.2)
		ctx.Part({ Name = "PyramidStep", Size = Vector3.new(w, 1.6, w), CFrame = CFrame.new(base + Vector3.new(0, y + 0.8, 0)), Color = if i % 2 == 0 then DST.Stone else DST.SandDark, Material = Enum.Material.Sandstone, CanCollide = i == 0 })
		y += 1.6
	end
	ball(ctx, "PyramidOrb", 1.4, base + Vector3.new(0, y + 0.7, 0), DST.Gold, { Material = Enum.Material.Neon, CanCollide = false })
end

local function floatingGear(ctx, center: Vector3)
	local rng = ctx.Rng
	local d = rng:NextNumber(3, 6)
	local tilt = CFrame.new(center) * CFrame.Angles(rng:NextNumber(-0.6, 0.6), rng:NextNumber(0, math.pi), rng:NextNumber(-0.6, 0.6))
	ctx.Part({ Name = "Gear", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, d, d), CFrame = tilt, Color = DST.Gold, Material = Enum.Material.Metal, CanCollide = false })
	local teeth = 10
	for i = 1, teeth do
		local a = i / teeth * math.pi * 2
		ctx.Part({ Name = "GearTooth", Size = Vector3.new(0.6, d * 0.18, d * 0.18), CFrame = tilt * CFrame.Angles(a, 0, 0) * CFrame.new(0, d / 2 + d * 0.06, 0), Color = DST.Gold, Material = Enum.Material.Metal, CanCollide = false })
	end
	ctx.Part({ Name = "GearHub", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.8, d * 0.3, d * 0.3), CFrame = tilt, Color = DST.Hand, CanCollide = false })
end

function Desert.Decorate(ctx)
	local o = ctx.Origin
	if ctx.Floor then
		ctx.Floor.Color = DST.Sand
		ctx.Floor.Material = Enum.Material.Sand
	end
	styleWalls(ctx, DST.SandDark, Enum.Material.Sandstone, 0)
	-- Huellas/rayas de viento en la arena
	for z = ctx.ZStart + 6, ctx.ZStart + ctx.Length - 6, 9 do
		ctx.Part({ Name = "WindRipple", Size = Vector3.new(ctx.Width * 0.8, 0.06, 0.5), CFrame = CFrame.new(o + Vector3.new(0, 0.04, z)) * CFrame.Angles(0, math.rad(8), 0), Color = DST.SandDark, CanCollide = false })
	end
	scatter(ctx, {
		{ Fn = dune, Size = 10, Weight = 3, MinX = 22 },
		{ Fn = meltingClock, Size = 6, Weight = 4 },
		{ Fn = hourglass, Size = 6, Weight = 3 },
		{ Fn = cactus, Size = 5, Weight = 3 },
		{ Fn = stepPyramid, Size = 11, Weight = 1, MinX = 22 },
		{ Fn = floatingGear, Size = 6, Weight = 3, Height = { 10, 22 } },
	}, ctx.World.Theme.PropCount)
end

function Desert.DecorateNest(ctx)
	local c = ctx.NestPosition
	local top = c.Y + Layout.NestSize.Y / 2
	ctx.Nest.Color = DST.Stone
	ctx.Nest.Material = Enum.Material.Sandstone
	-- Reloj de sol: números alrededor y gnomon
	for i = 1, 12 do
		local a = i / 12 * math.pi * 2
		ctx.Part({ Name = "SundialMark", Size = Vector3.new(0.4, 0.3, 1.4), CFrame = CFrame.new(c.X + math.cos(a) * 6, top + 0.15, c.Z + math.sin(a) * 6) * CFrame.Angles(0, -a, 0), Color = DST.Gold, Material = Enum.Material.Metal, CanCollide = false })
	end
	ctx.Part({ Name = "Gnomon", Size = Vector3.new(0.5, 3, 4), CFrame = CFrame.new(c.X, top + 1.2, c.Z + 2) * CFrame.Angles(math.rad(-35), 0, 0), Color = DST.Gold, Material = Enum.Material.Metal, CanCollide = false })
	for i = 1, 3 do
		local a = math.rad(200 + i * 45)
		floatingGear(ctx, Vector3.new(c.X + math.cos(a) * 10, 6 + i, c.Z + math.sin(a) * 10))
	end
	nestGlow(ctx, DST.Gold)
end

-- ===== Estilo Glacier (Glaciar de Sueños Congelados) =====

local Glacier = {}

local GLC = {
	Ice = Color3.fromRGB(190, 230, 255),
	Snow = Color3.fromRGB(245, 250, 255),
	Crystal = Color3.fromRGB(140, 220, 255),
	CrystalPink = Color3.fromRGB(220, 180, 255),
	DeepIce = Color3.fromRGB(100, 170, 230),
	Carrot = Color3.fromRGB(255, 140, 40),
	Coal = Color3.fromRGB(30, 30, 40),
	Scarf = Color3.fromRGB(230, 60, 80),
	Aurora = { Color3.fromRGB(100, 255, 180), Color3.fromRGB(120, 180, 255), Color3.fromRGB(220, 120, 255) },
}

local function iceCrystal(ctx, base: Vector3)
	local rng = ctx.Rng
	local color = if rng:NextNumber() < 0.75 then GLC.Crystal else GLC.CrystalPink
	for _ = 1, rng:NextInteger(3, 6) do
		local h = rng:NextNumber(4, 11)
		ctx.Part({
			Name = "IceCrystal",
			Size = Vector3.new(rng:NextNumber(1.2, 2.2), h, rng:NextNumber(1.2, 2.2)),
			CFrame = CFrame.new(base + Vector3.new(rng:NextNumber(-1.5, 1.5), h / 2 - 0.5, rng:NextNumber(-1.5, 1.5)))
				* CFrame.Angles(rng:NextNumber(-0.35, 0.35), rng:NextNumber(0, math.pi), rng:NextNumber(-0.35, 0.35)),
			Color = color,
			Material = Enum.Material.Glass,
			Transparency = 0.25,
			CanCollide = true,
		})
	end
	pointLight(ctx.Part({ Name = "CrystalGlow", Size = Vector3.one * 0.2, CFrame = CFrame.new(base + Vector3.new(0, 3, 0)), Transparency = 1, CanCollide = false }), color, 14, 1)
end

local function iceberg(ctx, base: Vector3)
	local rng = ctx.Rng
	local s = rng:NextNumber(6, 11)
	ctx.Part({ Name = "Iceberg", Size = Vector3.new(s, s * 0.8, s * 0.9), CFrame = CFrame.new(base + Vector3.new(0, s * 0.3, 0)) * CFrame.Angles(rng:NextNumber(-0.2, 0.2), rng:NextNumber(0, math.pi), rng:NextNumber(-0.2, 0.2)), Color = GLC.DeepIce, Material = Enum.Material.Glacier, CanCollide = true })
	ctx.Part({ Name = "IcebergSnow", Size = Vector3.new(s * 0.85, 1, s * 0.75), CFrame = CFrame.new(base + Vector3.new(0, s * 0.72, 0)), Color = GLC.Snow, Material = Enum.Material.Snow, CanCollide = false })
end

local function frozenTree(ctx, base: Vector3)
	local rng = ctx.Rng
	local h = rng:NextNumber(3, 4)
	cylinder(ctx, "FrozenTrunk", h, 0.9, base + Vector3.new(0, h / 2, 0), Color3.fromRGB(120, 100, 90), { Material = Enum.Material.Wood, CanCollide = true })
	local y = h
	for i = 1, 3 do
		local s = 6 - i * 1.4
		ball(ctx, "SnowyLeaves", s, base + Vector3.new(0, y + s * 0.3, 0), if i % 2 == 0 then GLC.Snow else Color3.fromRGB(200, 235, 245), { Material = Enum.Material.Snow, CanCollide = false })
		y += s * 0.55
	end
	for i = 1, 6 do
		local a = i / 6 * math.pi * 2
		ctx.Part({ Name = "Icicle", Size = Vector3.new(0.25, 1.4, 0.25), CFrame = CFrame.new(base + Vector3.new(math.cos(a) * 2.6, h + 0.2, math.sin(a) * 2.6)), Color = GLC.Crystal, Material = Enum.Material.Glass, Transparency = 0.2, CanCollide = false })
	end
end

local function igloo(ctx, base: Vector3)
	local rng = ctx.Rng
	local s = rng:NextNumber(7, 9)
	local yaw = CFrame.Angles(0, if base.X < ctx.Origin.X then math.rad(90) else math.rad(-90), 0)
	ball(ctx, "IglooDome", s, base, GLC.Snow, { Material = Enum.Material.Snow, CanCollide = true })
	local door = CFrame.new(base) * yaw * CFrame.new(0, 1.2, -s / 2 + 0.6)
	ctx.Part({ Name = "IglooDoor", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2.4, 2.6, 2.6), CFrame = door * CFrame.Angles(0, math.rad(90), 0), Color = GLC.Snow, Material = Enum.Material.Snow, CanCollide = false })
	local glow = ctx.Part({ Name = "IglooLight", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 1.8, 1.8), CFrame = door * CFrame.new(0, 0, -1.25) * CFrame.Angles(0, math.rad(90), 0), Color = Color3.fromRGB(255, 200, 120), Material = Enum.Material.Neon, CanCollide = false })
	pointLight(glow, Color3.fromRGB(255, 200, 120), 10, 1)
end

local function snowman(ctx, base: Vector3)
	local rng = ctx.Rng
	local yaw = CFrame.Angles(0, rng:NextNumber(-0.6, 0.6), 0)
	local root = CFrame.new(base) * yaw
	ctx.Part({ Name = "SnowBottom", Shape = Enum.PartType.Ball, Size = Vector3.one * 3.4, CFrame = root * CFrame.new(0, 1.5, 0), Color = GLC.Snow, Material = Enum.Material.Snow, CanCollide = true })
	ctx.Part({ Name = "SnowMiddle", Shape = Enum.PartType.Ball, Size = Vector3.one * 2.5, CFrame = root * CFrame.new(0, 3.6, 0), Color = GLC.Snow, Material = Enum.Material.Snow, CanCollide = false })
	ctx.Part({ Name = "SnowHead", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.8, CFrame = root * CFrame.new(0, 5.2, 0), Color = GLC.Snow, Material = Enum.Material.Snow, CanCollide = false })
	ctx.Part({ Name = "CarrotNose", Size = Vector3.new(0.25, 0.25, 0.9), CFrame = root * CFrame.new(0, 5.2, -1.2), Color = GLC.Carrot, CanCollide = false })
	for _, x in { -0.35, 0.35 } do
		ctx.Part({ Name = "CoalEye", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.25, CFrame = root * CFrame.new(x, 5.5, -0.8), Color = GLC.Coal, CanCollide = false })
	end
	ctx.Part({ Name = "Scarf", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 2.1, 2.1), CFrame = root * CFrame.new(0, 4.5, 0) * UP, Color = GLC.Scarf, Material = Enum.Material.Fabric, CanCollide = false })
end

local function snowPile(ctx, base: Vector3)
	for _ = 1, 3 do
		local s = ctx.Rng:NextNumber(2, 4)
		ball(ctx, "SnowPile", s, base + Vector3.new(ctx.Rng:NextNumber(-1.5, 1.5), 0, ctx.Rng:NextNumber(-1.5, 1.5)), GLC.Snow, { Material = Enum.Material.Snow, CanCollide = false })
	end
end

-- Auroras: listones de luz ondulados en lo alto
local function auroras(ctx)
	local o, rng = ctx.Origin, ctx.Rng
	for band = 1, 3 do
		local color = GLC.Aurora[band]
		local y = 28 + band * 4
		for z = ctx.ZStart, ctx.ZStart + ctx.Length, 6 do
			local x = math.sin(z * 0.05 + band) * 18
			ctx.Part({
				Name = "Aurora",
				Size = Vector3.new(14, 7, 0.3),
				CFrame = CFrame.new(o + Vector3.new(x, y + math.sin(z * 0.08 + band) * 3, z)) * CFrame.Angles(0, math.rad(70 + band * 10), 0),
				Color = color,
				Material = Enum.Material.Neon,
				Transparency = 0.75 + rng:NextNumber(0, 0.1),
				CanCollide = false,
			})
		end
	end
end

function Glacier.Decorate(ctx)
	local o = ctx.Origin
	if ctx.Floor then
		ctx.Floor.Color = GLC.Ice
		ctx.Floor.Material = Enum.Material.Ice
	end
	styleWalls(ctx, GLC.DeepIce, Enum.Material.Glacier, 0.15)
	-- Parches de nieve sobre el hielo
	for i = 1, 14 do
		local x, z = findSpot(ctx, 6, 8)
		if x then
			ctx.Part({ Name = "SnowPatch" .. i, Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, ctx.Rng:NextNumber(6, 12), ctx.Rng:NextNumber(6, 12)), CFrame = CFrame.new(o + Vector3.new(x, 0.1, z)) * UP, Color = GLC.Snow, Material = Enum.Material.Snow, CanCollide = false })
		end
	end
	auroras(ctx)
	scatter(ctx, {
		{ Fn = iceCrystal, Size = 5, Weight = 4 },
		{ Fn = iceberg, Size = 10, Weight = 2, MinX = 20 },
		{ Fn = frozenTree, Size = 6, Weight = 3 },
		{ Fn = igloo, Size = 9, Weight = 1, MinX = 24 },
		{ Fn = snowman, Size = 4, Weight = 2 },
		{ Fn = snowPile, Size = 4, Weight = 3 },
	}, ctx.World.Theme.PropCount)
end

function Glacier.DecorateNest(ctx)
	local c = ctx.NestPosition
	local rng = ctx.Rng
	ctx.Nest.Color = GLC.Snow
	ctx.Nest.Material = Enum.Material.Snow
	-- Corona de cristales de hielo alrededor (detrás y a los lados, el frente queda libre)
	for i = 1, 9 do
		local a = math.rad(-10 + i * 22) -- de 12 a 188 grados: lado de atrás (+Z)
		local h = rng:NextNumber(3, 6)
		ctx.Part({
			Name = "NestCrystal" .. i,
			Size = Vector3.new(1.3, h, 1.3),
			CFrame = CFrame.new(c.X + math.cos(a) * 8, h / 2, c.Z + math.sin(a) * 8) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), a, rng:NextNumber(-0.3, 0.3)),
			Color = if i % 3 == 0 then GLC.CrystalPink else GLC.Crystal,
			Material = Enum.Material.Glass,
			Transparency = 0.2,
			CanCollide = false,
		})
	end
	nestGlow(ctx, GLC.Crystal)
end

-- ===== Estilo Realm (Reino de las Pesadillas) =====

local Realm = {}

local RLM = {
	Obsidian = Color3.fromRGB(25, 15, 30),
	Rock = Color3.fromRGB(50, 35, 55),
	Lava = Color3.fromRGB(255, 70, 30),
	Crack = Color3.fromRGB(255, 40, 60),
	Purple = Color3.fromRGB(170, 60, 255),
	Eye = Color3.fromRGB(255, 30, 50),
	Dead = Color3.fromRGB(35, 25, 30),
	Chain = Color3.fromRGB(90, 85, 95),
	Gold = Color3.fromRGB(255, 190, 60),
}

local function deadTree(ctx, base: Vector3)
	local rng = ctx.Rng
	local h = rng:NextNumber(8, 14)
	local lean = CFrame.Angles(rng:NextNumber(-0.2, 0.2), rng:NextNumber(0, math.pi), rng:NextNumber(-0.2, 0.2))
	local root = CFrame.new(base) * lean
	ctx.Part({ Name = "DeadTrunk", Size = Vector3.new(1.4, h, 1.4), CFrame = root * CFrame.new(0, h / 2, 0), Color = RLM.Dead, Material = Enum.Material.Wood, CanCollide = true })
	for i = 1, rng:NextInteger(3, 5) do
		local len = rng:NextNumber(3, 6)
		local branch = root * CFrame.new(0, h * rng:NextNumber(0.5, 0.95), 0) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), math.rad(rng:NextNumber(30, 70)))
		ctx.Part({ Name = "DeadBranch", Size = Vector3.new(0.5, len, 0.5), CFrame = branch * CFrame.new(0, len / 2, 0), Color = RLM.Dead, Material = Enum.Material.Wood, CanCollide = false })
		if i % 2 == 0 then
			ctx.Part({ Name = "Twig", Size = Vector3.new(0.25, len * 0.5, 0.25), CFrame = branch * CFrame.new(0, len, 0) * CFrame.Angles(0, 0, math.rad(40)) * CFrame.new(0, len * 0.25, 0), Color = RLM.Dead, CanCollide = false })
		end
	end
end

local function watchingEyes(ctx, center: Vector3)
	local rng = ctx.Rng
	for _ = 1, rng:NextInteger(2, 4) do
		local p = center + Vector3.new(rng:NextNumber(-4, 4), rng:NextNumber(-2, 2), rng:NextNumber(-4, 4))
		local look = CFrame.lookAt(p, Vector3.new(ctx.Origin.X, p.Y, p.Z))
		for _, side in { -0.45, 0.45 } do
			local eye = ctx.Part({ Name = "RedEye", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.6, CFrame = look * CFrame.new(side, 0, 0), Color = RLM.Eye, Material = Enum.Material.Neon, CanCollide = false })
			if rng:NextNumber() < 0.5 then
				eye:AddTag("Flicker")
			end
		end
	end
end

local function brokenPillar(ctx, center: Vector3)
	local rng = ctx.Rng
	local h = rng:NextNumber(4, 8)
	local cf = CFrame.new(center) * CFrame.Angles(rng:NextNumber(-0.7, 0.7), rng:NextNumber(0, math.pi), rng:NextNumber(-0.7, 0.7))
	ctx.Part({ Name = "Pillar", Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, 2.4, 2.4), CFrame = cf * UP, Color = RLM.Rock, Material = Enum.Material.Basalt, CanCollide = false })
	ctx.Part({ Name = "PillarCap", Size = Vector3.new(3.2, 0.8, 3.2), CFrame = cf * CFrame.new(0, h / 2, 0), Color = RLM.Rock, Material = Enum.Material.Basalt, CanCollide = false })
	ctx.Part({ Name = "PillarRune", Size = Vector3.new(0.2, h * 0.6, 0.4), CFrame = cf * CFrame.new(0, 0, -1.22), Color = RLM.Purple, Material = Enum.Material.Neon, CanCollide = false })
end

local function shadowSpikes(ctx, base: Vector3)
	local rng = ctx.Rng
	for _ = 1, rng:NextInteger(3, 6) do
		local h = rng:NextNumber(4, 10)
		ctx.Part({
			Name = "ShadowSpike",
			Size = Vector3.new(0.9, h, 0.9),
			CFrame = CFrame.new(base + Vector3.new(rng:NextNumber(-2, 2), h / 2 - 0.5, rng:NextNumber(-2, 2))) * CFrame.Angles(rng:NextNumber(-0.4, 0.4), rng:NextNumber(0, math.pi), rng:NextNumber(-0.4, 0.4)),
			Color = RLM.Obsidian,
			Material = Enum.Material.Glass,
			Reflectance = 0.3,
			CanCollide = true,
		})
	end
end

local function lavaPool(ctx, base: Vector3)
	local d = ctx.Rng:NextNumber(5, 9)
	local pool = cylinder(ctx, "LavaPool", 0.3, d, base + Vector3.new(0, 0.12, 0), RLM.Lava, { Material = Enum.Material.Neon, CanCollide = false })
	cylinder(ctx, "LavaRim", 0.25, d + 1.2, base + Vector3.new(0, 0.06, 0), RLM.Rock, { Material = Enum.Material.Basalt, CanCollide = false })
	pointLight(pool, RLM.Lava, 18, 1.6)
end

local function hangingChain(ctx, center: Vector3)
	local rng = ctx.Rng
	local links = rng:NextInteger(6, 10)
	for i = 0, links - 1 do
		ctx.Part({
			Name = "ChainLink",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.25, 0.9, 0.9),
			CFrame = CFrame.new(center - Vector3.new(0, i * 0.8, 0)) * CFrame.Angles(0, if i % 2 == 0 then 0 else math.rad(90), 0),
			Color = RLM.Chain,
			Material = Enum.Material.Metal,
			CanCollide = false,
		})
	end
end

local function purpleFlame(ctx, base: Vector3)
	cylinder(ctx, "Brazier", 2.4, 1.6, base + Vector3.new(0, 1.2, 0), RLM.Rock, { Material = Enum.Material.Basalt, CanCollide = true })
	local flame = ball(ctx, "PurpleFlame", 1.6, base + Vector3.new(0, 3, 0), RLM.Purple, { Material = Enum.Material.Neon, CanCollide = false })
	ball(ctx, "PurpleFlameTip", 0.9, base + Vector3.new(0, 4, 0), Color3.fromRGB(220, 150, 255), { Material = Enum.Material.Neon, CanCollide = false })
	flame:AddTag("Flicker")
	pointLight(flame, RLM.Purple, 14, 1.4)
end

function Realm.Decorate(ctx)
	local o, rng = ctx.Origin, ctx.Rng
	if ctx.Floor then
		ctx.Floor.Color = RLM.Obsidian
		ctx.Floor.Material = Enum.Material.Basalt
	end
	styleWalls(ctx, Color3.fromRGB(20, 10, 25), Enum.Material.Basalt, 0)
	-- Grietas de lava en zigzag sobre el piso
	for _ = 1, 16 do
		local x, z = findSpot(ctx, 4, 2)
		if x then
			local p = o + Vector3.new(x, 0.06, z)
			local a = rng:NextNumber(0, math.pi)
			for k = 1, rng:NextInteger(3, 5) do
				local len = rng:NextNumber(2, 4)
				ctx.Part({ Name = "LavaCrack", Size = Vector3.new(0.35, 0.08, len), CFrame = CFrame.new(p) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -len / 2), Color = RLM.Crack, Material = Enum.Material.Neon, CanCollide = false })
				p = (CFrame.new(p) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -len)).Position
				a += rng:NextNumber(-0.9, 0.9) * (if k % 2 == 0 then 1 else -1)
			end
		end
	end
	scatter(ctx, {
		{ Fn = deadTree, Size = 6, Weight = 4 },
		{ Fn = shadowSpikes, Size = 5, Weight = 3 },
		{ Fn = lavaPool, Size = 9, Weight = 2 },
		{ Fn = purpleFlame, Size = 3, Weight = 3 },
		{ Fn = brokenPillar, Size = 5, Weight = 3, Height = { 8, 20 } },
		{ Fn = watchingEyes, Size = 8, Weight = 3, Height = { 4, 12 } },
		{ Fn = hangingChain, Size = 2, Weight = 2, Height = { 14, 18 } },
	}, ctx.World.Theme.PropCount)
end

function Realm.DecorateNest(ctx)
	local c = ctx.NestPosition
	ctx.Nest.Color = RLM.Rock
	ctx.Nest.Material = Enum.Material.Basalt
	-- Corona de picos negros con puntas de oro alrededor del nido (el frente queda abierto)
	for i = 1, 9 do
		local a = math.rad(-10 + i * 22)
		local h = 4 + (i % 3) * 1.5
		local pos = Vector3.new(c.X + math.cos(a) * 8.5, h / 2, c.Z + math.sin(a) * 8.5)
		ctx.Part({ Name = "CrownSpike" .. i, Size = Vector3.new(1.2, h, 1.2), CFrame = CFrame.new(pos) * CFrame.Angles(0, a, math.rad(8)), Color = RLM.Obsidian, Material = Enum.Material.Glass, Reflectance = 0.3, CanCollide = false })
		ball(ctx, "CrownTip" .. i, 0.8, pos + Vector3.new(0, h / 2 + 0.2, 0), RLM.Gold, { Material = Enum.Material.Neon, CanCollide = false })
	end
	local glow = ctx.Part({ Name = "RealmGlow", Size = Vector3.new(16, 0.1, 16), CFrame = CFrame.new(c.X, 0.07, c.Z), Color = RLM.Crack, Material = Enum.Material.Neon, Transparency = 0.7, CanCollide = false })
	pointLight(glow, RLM.Crack, 20, 1.6)
	nestGlow(ctx, RLM.Purple)
end

-- ===== Registro =====

local STYLES = {
	Generic = Generic,
	Candy = Candy,
	Sky = Sky,
	Toys = Toys,
	School = School,
	Ocean = Ocean,
	Attic = Attic,
	Shroom = Shroom,
	Desert = Desert,
	Glacier = Glacier,
	Realm = Realm,
}

function BiomeBuilder.build(ctx)
	local style = STYLES[ctx.World.Theme.Style or "Generic"] or Generic
	style.Decorate(ctx)
	style.DecorateNest(ctx)
end

return BiomeBuilder
