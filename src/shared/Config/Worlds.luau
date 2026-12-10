-- Etapas de sueño, en orden: todas seguidas, cada una más lejos y con una pesadilla más rápida.
-- Velocidad de jugador aproximada para escapar (base 16):
--   1: 16 · 2: ~21 · 3: ~28 · 4: ~35 · 5: ~43 · 6: ~51
-- UnlockCost sólo se usa si GameConfig.Progression.RequireUnlock = true.
-- Para agregar una etapa: copia un bloque, cambia el Id y agrega sus textos en Strings.
return {
	{
		Id = "CandyLand",
		UnlockCost = 0,
		Length = 120,
		NightmareId = "StitchedTeddy",
		NightmareSpeed = 19,
		WakeDelay = 2.5, -- segundos de ventaja antes de que la pesadilla te persiga
		Multiplier = 1,
		Dreams = { "ToothyCloud", "GummyBunny", "JellyMoon" },
		Theme = {
			Style = "Candy", -- decoración en BiomeBuilder (las demás usan "Generic" por ahora)
			Floor = Color3.fromRGB(255, 170, 210),
			Props = { Color3.fromRGB(255, 120, 180), Color3.fromRGB(140, 230, 255), Color3.fromRGB(255, 240, 140) },
			PropCount = 40,
		},
	},
	{
		Id = "FloatingIslands",
		UnlockCost = 750,
		Length = 120,
		NightmareId = "StormCrow",
		NightmareSpeed = 26,
		WakeDelay = 2.5,
		Multiplier = 3,
		Dreams = { "ButterFish", "SleepyComet", "CloudWhale" },
		Theme = {
			Style = "Sky",
			Floor = Color3.fromRGB(150, 220, 170),
			Props = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(120, 200, 255), Color3.fromRGB(180, 255, 200) },
			PropCount = 95,
		},
	},
	{
		Id = "BrokenToys",
		UnlockCost = 5000,
		Length = 120,
		NightmareId = "SpringClown",
		NightmareSpeed = 34,
		WakeDelay = 2.5,
		Multiplier = 9,
		Dreams = { "GalaxyCat", "MusicBoxOwl", "LostBalloon" },
		Theme = {
			Style = "Toys",
			Floor = Color3.fromRGB(70, 60, 90),
			Props = { Color3.fromRGB(160, 90, 255), Color3.fromRGB(90, 255, 200), Color3.fromRGB(255, 90, 90) },
			PropCount = 40,
		},
	},
	{
		Id = "InfiniteSchool",
		UnlockCost = 25000,
		Length = 120,
		NightmareId = "FacelessTeacher",
		NightmareSpeed = 43,
		WakeDelay = 3,
		Multiplier = 27,
		Dreams = { "PaperPlane", "PencilDragon", "GoldStar" },
		Theme = {
			Style = "School",
			Floor = Color3.fromRGB(200, 170, 120),
			Props = { Color3.fromRGB(60, 120, 80), Color3.fromRGB(240, 240, 230), Color3.fromRGB(230, 200, 60) },
			PropCount = 40,
		},
	},
	{
		Id = "StarOcean",
		UnlockCost = 120000,
		Length = 120,
		NightmareId = "VoidJelly",
		NightmareSpeed = 53,
		WakeDelay = 3,
		Multiplier = 80,
		Dreams = { "StarTurtle", "NebulaOctopus", "MoonSeal" },
		Theme = {
			Style = "Ocean",
			Floor = Color3.fromRGB(20, 40, 90),
			Props = { Color3.fromRGB(80, 160, 255), Color3.fromRGB(255, 255, 200), Color3.fromRGB(150, 90, 255) },
			PropCount = 45,
		},
	},
	{
		Id = "Attic",
		UnlockCost = 600000,
		Length = 120,
		NightmareId = "UnderBedMonster",
		NightmareSpeed = 64,
		WakeDelay = 3,
		Multiplier = 250,
		Dreams = { "SleepyClock", "CuteGhost", "MagicLantern" },
		Theme = {
			Style = "Attic",
			Floor = Color3.fromRGB(60, 45, 35),
			Props = { Color3.fromRGB(120, 90, 60), Color3.fromRGB(255, 200, 100), Color3.fromRGB(90, 255, 120) },
			PropCount = 45,
		},
	},
}
