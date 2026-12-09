-- Mundos de sueño, en orden. El primero debe costar 0.
-- Para agregar un mundo: copia un bloque, cambia el Id y agrega sus textos en Strings.
return {
	{
		Id = "CandyLand",
		UnlockCost = 0,
		Length = 130,
		NightmareId = "StitchedTeddy",
		NightmareSpeed = 19,
		WakeDelay = 2.5, -- segundos de ventaja antes de que la pesadilla te persiga
		Multiplier = 1,
		Dreams = { "ToothyCloud", "GummyBunny", "JellyMoon" },
		Theme = {
			Floor = Color3.fromRGB(255, 170, 210),
			Props = { Color3.fromRGB(255, 120, 180), Color3.fromRGB(140, 230, 255), Color3.fromRGB(255, 240, 140) },
			PropCount = 45,
		},
	},
	{
		Id = "FloatingIslands",
		UnlockCost = 750,
		Length = 160,
		NightmareId = "FacelessTeacher",
		NightmareSpeed = 32,
		WakeDelay = 2,
		Multiplier = 4,
		Dreams = { "ButterFish", "SleepyComet", "CloudWhale" },
		Theme = {
			Floor = Color3.fromRGB(150, 220, 170),
			Props = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(120, 200, 255), Color3.fromRGB(180, 255, 200) },
			PropCount = 40,
		},
	},
	{
		Id = "BrokenToys",
		UnlockCost = 7500,
		Length = 200,
		NightmareId = "UnderBedMonster",
		NightmareSpeed = 50,
		WakeDelay = 2.5,
		Multiplier = 15,
		Dreams = { "GalaxyCat", "MusicBoxOwl", "LostBalloon" },
		Theme = {
			Floor = Color3.fromRGB(70, 60, 90),
			Props = { Color3.fromRGB(160, 90, 255), Color3.fromRGB(90, 255, 200), Color3.fromRGB(255, 90, 90) },
			PropCount = 50,
		},
	},
}
