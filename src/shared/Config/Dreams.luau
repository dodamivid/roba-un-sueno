-- Sueños vivientes y rarezas.
-- Producción final por segundo = BaseZps * Rarity.Multiplier * World.Multiplier
-- Si existe ReplicatedStorage.Assets.Dreams.<Id> (un Model), se usa en lugar de la figura generada.
return {
	Rarities = {
		{ Id = "Common", Weight = 70, Multiplier = 1, Color = Color3.fromRGB(200, 200, 210) },
		{ Id = "Rare", Weight = 20, Multiplier = 3, Color = Color3.fromRGB(80, 170, 255) },
		{ Id = "Epic", Weight = 7, Multiplier = 8, Color = Color3.fromRGB(180, 90, 255) },
		{ Id = "Legendary", Weight = 2.5, Multiplier = 25, Color = Color3.fromRGB(255, 190, 40) },
		{ Id = "Lucid", Weight = 0.5, Multiplier = 100, Color = Color3.fromRGB(255, 80, 200), Rainbow = true },
	},

	Dreams = {
		ToothyCloud = { BaseZps = 1, Color = Color3.fromRGB(245, 245, 255), Size = 3 },
		GummyBunny = { BaseZps = 1.5, Color = Color3.fromRGB(255, 120, 160), Size = 2.6 },
		JellyMoon = { BaseZps = 2, Color = Color3.fromRGB(255, 240, 150), Size = 3.2 },

		ButterFish = { BaseZps = 1, Color = Color3.fromRGB(120, 220, 255), Size = 2.8 },
		SleepyComet = { BaseZps = 1.5, Color = Color3.fromRGB(255, 200, 120), Size = 2.6 },
		CloudWhale = { BaseZps = 2, Color = Color3.fromRGB(170, 200, 255), Size = 3.6 },

		GalaxyCat = { BaseZps = 1, Color = Color3.fromRGB(110, 70, 200), Size = 3 },
		MusicBoxOwl = { BaseZps = 1.5, Color = Color3.fromRGB(200, 160, 110), Size = 2.8 },
		LostBalloon = { BaseZps = 2, Color = Color3.fromRGB(255, 90, 90), Size = 3 },

		PaperPlane = { BaseZps = 1, Color = Color3.fromRGB(250, 250, 250), Size = 2.6 },
		PencilDragon = { BaseZps = 1.5, Color = Color3.fromRGB(255, 210, 60), Size = 3 },
		GoldStar = { BaseZps = 2, Color = Color3.fromRGB(255, 230, 90), Size = 3 },

		StarTurtle = { BaseZps = 1, Color = Color3.fromRGB(90, 200, 160), Size = 3.2 },
		NebulaOctopus = { BaseZps = 1.5, Color = Color3.fromRGB(200, 100, 255), Size = 3 },
		MoonSeal = { BaseZps = 2, Color = Color3.fromRGB(220, 230, 255), Size = 3.2 },

		SleepyClock = { BaseZps = 1, Color = Color3.fromRGB(200, 160, 90), Size = 2.8 },
		CuteGhost = { BaseZps = 1.5, Color = Color3.fromRGB(240, 240, 255), Size = 3 },
		MagicLantern = { BaseZps = 2, Color = Color3.fromRGB(255, 180, 70), Size = 2.8 },

		GlowSnail = { BaseZps = 1, Color = Color3.fromRGB(120, 255, 200), Size = 2.8 },
		MushroomFairy = { BaseZps = 1.5, Color = Color3.fromRGB(255, 120, 200), Size = 2.8 },
		MossFrog = { BaseZps = 2, Color = Color3.fromRGB(110, 200, 110), Size = 3 },

		HourglassCat = { BaseZps = 1, Color = Color3.fromRGB(240, 200, 120), Size = 3 },
		CactusPillow = { BaseZps = 1.5, Color = Color3.fromRGB(120, 200, 130), Size = 3 },
		DuneFox = { BaseZps = 2, Color = Color3.fromRGB(255, 160, 80), Size = 3 },

		SnowPenguin = { BaseZps = 1, Color = Color3.fromRGB(240, 245, 255), Size = 2.8 },
		IceDrake = { BaseZps = 1.5, Color = Color3.fromRGB(150, 220, 255), Size = 3.2 },
		AuroraFox = { BaseZps = 2, Color = Color3.fromRGB(140, 255, 220), Size = 3 },

		StarCrown = { BaseZps = 1, Color = Color3.fromRGB(255, 220, 80), Size = 2.8 },
		DreamPhoenix = { BaseZps = 1.5, Color = Color3.fromRGB(255, 120, 60), Size = 3.4 },
		RainbowUnicorn = { BaseZps = 2, Color = Color3.fromRGB(255, 200, 240), Size = 3.4 },
	},
}
