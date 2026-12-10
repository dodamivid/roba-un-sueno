-- Cielo galáctico: estrellas, atmósfera morada, bloom, planetas gigantes, nebulosas y estrellas brillantes.
-- Todo por código (sin texturas), configurable en GameConfig.Galaxy.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Formulas = require(Shared.Formulas)

local SkyBuilder = {}

local function replace(className: string, name: string): Instance
	local old = Lighting:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	-- quita cualquier otro Sky/Atmosphere que venga en el place para que no choquen
	if className == "Sky" or className == "Atmosphere" then
		for _, child in Lighting:GetChildren() do
			if child:IsA(className) then
				child:Destroy()
			end
		end
	end
	local inst = Instance.new(className)
	inst.Name = name
	inst.Parent = Lighting
	return inst
end

local function part(parent: Instance, props): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if props.Shape then
		p.Shape = props.Shape
	end
	if props.Size then
		p.Size = props.Size
	end
	for k, v in props do
		if k ~= "Shape" and k ~= "Size" and k ~= "CFrame" then
			(p :: any)[k] = v
		end
	end
	if props.CFrame then
		p.CFrame = props.CFrame
	end
	p.Parent = parent
	return p
end

function SkyBuilder.build(mapFolder: Instance)
	local cfg = GameConfig.Galaxy
	if not cfg.Enabled then
		return
	end

	-- Cielo de Roblox con muchas estrellas y luna grande
	local sky = replace("Sky", "GalaxySky") :: Sky
	sky.StarCount = cfg.StarCount
	sky.CelestialBodiesShown = true
	sky.MoonAngularSize = cfg.MoonSize

	local atmo = replace("Atmosphere", "GalaxyAtmosphere") :: Atmosphere
	atmo.Density = cfg.Atmosphere.Density
	atmo.Color = cfg.Atmosphere.Color
	atmo.Decay = cfg.Atmosphere.Decay
	atmo.Glare = cfg.Atmosphere.Glare
	atmo.Haze = cfg.Atmosphere.Haze

	local bloom = replace("BloomEffect", "GalaxyBloom") :: BloomEffect
	bloom.Intensity = cfg.Bloom.Intensity
	bloom.Size = cfg.Bloom.Size
	bloom.Threshold = cfg.Bloom.Threshold

	local color = replace("ColorCorrectionEffect", "GalaxyColor") :: ColorCorrectionEffect
	color.TintColor = cfg.Tint
	color.Saturation = cfg.Saturation

	-- Objetos del espacio alrededor del centro del mapa
	local folder = Instance.new("Folder")
	folder.Name = "Galaxy"
	folder.Parent = mapFolder

	local layout = Formulas.stageLayout()
	local lastStage = layout.Stages[#layout.Stages]
	local center = GameConfig.Layout.Origin + Vector3.new(0, 0, (lastStage and lastStage.ZEnd or 400) / 2)
	local rng = Random.new(2027)

	-- Planetas gigantes (con anillo opcional y halo)
	for _, planet in cfg.Planets do
		local pos = center + planet.Dir.Unit * cfg.Distance
		part(folder, { Name = "Planet", Shape = Enum.PartType.Ball, Size = Vector3.one * planet.Size, CFrame = CFrame.new(pos), Color = planet.Color, Material = Enum.Material.Neon })
		part(folder, { Name = "PlanetHalo", Shape = Enum.PartType.Ball, Size = Vector3.one * planet.Size * 1.25, CFrame = CFrame.new(pos), Color = planet.Color, Material = Enum.Material.Neon, Transparency = 0.85 })
		if planet.Ring then
			part(folder, {
				Name = "PlanetRing",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(planet.Size * 0.04, planet.Size * 2.1, planet.Size * 2.1),
				CFrame = CFrame.new(pos) * CFrame.Angles(math.rad(70), math.rad(20), math.rad(15)),
				Color = planet.Ring,
				Material = Enum.Material.Neon,
				Transparency = 0.35,
			})
		end
	end

	-- Nebulosas: nubes de color grandes y muy transparentes
	for i = 1, cfg.Nebulas do
		local dir = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(0.15, 0.8), rng:NextNumber(-1, 1)).Unit
		local base = center + dir * (cfg.Distance * 1.05)
		local tint = cfg.NebulaColors[(i % #cfg.NebulaColors) + 1]
		for _ = 1, 4 do
			local s = rng:NextNumber(120, 260)
			part(folder, {
				Name = "Nebula",
				Shape = Enum.PartType.Ball,
				Size = Vector3.one * s,
				CFrame = CFrame.new(base + Vector3.new(rng:NextNumber(-120, 120), rng:NextNumber(-60, 60), rng:NextNumber(-120, 120))),
				Color = tint,
				Material = Enum.Material.Neon,
				Transparency = rng:NextNumber(0.88, 0.94),
			})
		end
	end

	-- Estrellas brillantes grandes (destellos de 4 picos)
	for _ = 1, cfg.BrightStars do
		local dir = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(0.1, 1), rng:NextNumber(-1, 1)).Unit
		local pos = center + dir * (cfg.Distance * rng:NextNumber(0.85, 1.1))
		local s = rng:NextNumber(3, 9)
		local starColor = if rng:NextNumber() < 0.7 then Color3.new(1, 1, 1) else cfg.NebulaColors[rng:NextInteger(1, #cfg.NebulaColors)]
		local look = CFrame.lookAt(pos, center)
		part(folder, { Name = "StarCore", Shape = Enum.PartType.Ball, Size = Vector3.one * s, CFrame = look, Color = starColor, Material = Enum.Material.Neon })
		part(folder, { Name = "StarRay", Size = Vector3.new(s * 3.5, s * 0.25, s * 0.25), CFrame = look, Color = starColor, Material = Enum.Material.Neon, Transparency = 0.3 })
		part(folder, { Name = "StarRay", Size = Vector3.new(s * 0.25, s * 3.5, s * 0.25), CFrame = look, Color = starColor, Material = Enum.Material.Neon, Transparency = 0.3 })
	end
end

return SkyBuilder
