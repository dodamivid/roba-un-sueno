-- Game passes y productos. Deja Id = 0 hasta crearlos en el Creator Dashboard;
-- con 0 el botón aparece desactivado y nada truena.
return {
	GamePasses = {
		KingSizeBed = { Id = 0, Kind = "SleepMultiplier", Value = 2 },
		ExtraJars = { Id = 0, Kind = "ExtraJarSlots", Value = 4 },
		VIP = { Id = 0, Kind = "ZzzMultiplier", Value = 1.5 },
	},

	DevProducts = {
		-- Paquetes de Zzz: dan N segundos de tu producción actual (mínimo MinAmount)
		ZzzSmall = { Id = 0, Kind = "ZzzSeconds", Seconds = 300, MinAmount = 250 },
		ZzzBig = { Id = 0, Kind = "ZzzSeconds", Seconds = 1800, MinAmount = 2000 },
		WarmMilk = { Id = 0, Kind = "SpeedBoost", Bonus = 25, Duration = 600 },
		DreamCatcher = { Id = 0, Kind = "SafeSteal", Charges = 3 },
	},

	-- Orden en que se muestran en la tienda
	Order = { "KingSizeBed", "ExtraJars", "VIP", "WarmMilk", "DreamCatcher", "ZzzSmall", "ZzzBig" },
}
