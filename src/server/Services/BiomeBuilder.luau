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

-- ===== Registro =====

local STYLES = {
	Generic = Generic,
	Candy = Candy,
	Sky = Sky,
	Toys = Toys,
}

function BiomeBuilder.build(ctx)
	local style = STYLES[ctx.World.Theme.Style or "Generic"] or Generic
	style.Decorate(ctx)
	style.DecorateNest(ctx)
end

return BiomeBuilder
