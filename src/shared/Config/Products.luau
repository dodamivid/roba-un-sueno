-- Game passes y productos. Deja Id = 0 hasta crearlos en el Creator Dashboard;
-- con 0 el botón aparece desactivado y nada truena.
-- Icon: emoji que se muestra en la tienda. Image: ID de una imagen (rbxassetid) para usar en vez del emoji (0 = usar Icon).
-- Color: fondo del cuadrito del ícono.
return {
	GamePasses = {
		KingSizeBed = { Id = 2117497768, Kind = "SleepMultiplier", Value = 2, Icon = "👑", Image = 99450923027445, Color = Color3.fromRGB(255, 200, 80) },
		ExtraJars = { Id = 2117539668, Kind = "ExtraJarSlots", Value = 4, Icon = "🫙", Image = 86699621510506, Color = Color3.fromRGB(120, 200, 255) },
		VIP = { Id = 2118373563, Kind = "ZzzMultiplier", Value = 1.5, Icon = "💎", Image = 123545386282629, Color = Color3.fromRGB(190, 120, 255) },
		SuperRebirth = { Id = 2116669780, Kind = "RebirthMultiplier", Value = 2, Icon = "🔁", Image = 90598673972962, Color = Color3.fromRGB(255, 120, 200) },
		SleepMask = { Id = 2117923804, Kind = "DeepSleep", Value = 1, Icon = "😴", Image = 73375208943232, Color = Color3.fromRGB(255, 150, 200) },
		-- Estos dan una almohada/estela (se muestran en sus pestañas, no en "Tienda")
		StarPillow = { Id = 2116573740, Kind = "Cosmetic", Item = "Pillow.Star", Icon = "⭐", Image = 93044530185527, Color = Color3.fromRGB(255, 210, 80) },
		RainbowTrail = { Id = 2117209700, Kind = "Cosmetic", Item = "Trail.Rainbow", Icon = "🌈", Image = 120059945110908, Color = Color3.fromRGB(255, 140, 200) },
		GalaxyTrail = { Id = 2118289808, Kind = "Cosmetic", Item = "Trail.Galaxy", Icon = "🌌", Image = 122331882266856, Color = Color3.fromRGB(110, 80, 220) },
	},

	DevProducts = {
		-- Paquetes de Zzz: dan N segundos de tu producción actual (mínimo MinAmount)
		ZzzSmall = { Id = 3742898368, Kind = "ZzzSeconds", Seconds = 300, MinAmount = 250, Icon = "💤", Image = 112828212420141, Color = Color3.fromRGB(255, 220, 120) },
		ZzzBig = { Id = 3742899007, Kind = "ZzzSeconds", Seconds = 1800, MinAmount = 2000, Icon = "💰", Image = 102358022390041, Color = Color3.fromRGB(255, 180, 60) },
		WarmMilk = { Id = 3742899314, Kind = "SpeedBoost", Bonus = 25, Duration = 600, Icon = "🥛", Image = 111636483134408, Color = Color3.fromRGB(150, 200, 255) },
		DreamCatcher = { Id = 3742899563, Kind = "SafeSteal", Charges = 3, Icon = "🕸️", Image = 137048070413843, Color = Color3.fromRGB(200, 140, 255) },
	},

	-- Íconos de las mejoras con Zzz y de los mundos
	UpgradeIcons = {
		UpgradeBed = { Icon = "🛏️", Image = 97885734043067, Color = Color3.fromRGB(120, 160, 255) },
		BuyJar = { Icon = "🫙", Image = 74398836677207, Color = Color3.fromRGB(140, 230, 200) },
		World = { Icon = "🌙", Image = 0, Color = Color3.fromRGB(150, 120, 230) },
	},

	-- Orden en que se muestran en la tienda
	Order = { "KingSizeBed", "SleepMask", "SuperRebirth", "ExtraJars", "VIP", "WarmMilk", "DreamCatcher", "ZzzSmall", "ZzzBig" },
}
