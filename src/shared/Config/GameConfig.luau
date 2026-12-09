-- Valores generales del juego. Todo lo que quieras balancear vive aquí.
return {
	DataStoreName = "RobaUnSueno_v1",
	AutosaveSeconds = 60,

	Player = {
		BaseWalkSpeed = 16, -- velocidad con 0 de Energía de Sueño
		MaxWalkSpeed = 140, -- tope para que no rompa la física
		StartingZzz = 0,
	},

	-- La cama es la "caminadora": dormir sube tu velocidad
	Bed = {
		TickSeconds = 1,
		BaseGainPerTick = 0.1, -- 10 s dormido = +1 de velocidad en nivel 0
		GainPerLevel = 0.5, -- cada nivel suma +50% a la ganancia base
		MaxLevel = 50,
		UpgradeBaseCost = 25,
		UpgradeCostGrowth = 1.55,
		SleepRadius = 7, -- si te alejas más de esto de la cama, despiertas
	},

	-- Frascos donde flotan los sueños robados
	Jars = {
		StartingSlots = 3,
		MaxSlots = 12,
		SlotBaseCost = 150,
		SlotCostGrowth = 2.2,
		SellSeconds = 30, -- vender un sueño da N segundos de su producción
	},

	Income = {
		TickSeconds = 1,
	},

	Chase = {
		CatchRadius = 4, -- se suma a la mitad del ancho de la pesadilla
		DepositRadius = 16, -- distancia al centro de tu cuarto para depositar
		ReturnSpeed = 45,
		HoverHeight = 3,
		MaxChaseSeconds = 90,
	},

	Layout = {
		Origin = Vector3.new(0, 0, 0),
		PlotCount = 6,
		PlotSize = Vector3.new(44, 1, 40),
		PlotSpacing = 6,
		HallDepth = 40, -- pasillo entre los cuartos y el primer mundo
		PathWidth = 70,
		WallHeight = 14,
		GateThickness = 2,
		NestSize = Vector3.new(14, 2, 14),
		NestOffsetFromEnd = 20,
	},

	Colors = {
		Plot = Color3.fromRGB(58, 52, 92),
		PlotOwned = Color3.fromRGB(88, 70, 150),
		Hall = Color3.fromRGB(32, 30, 54),
		Wall = Color3.fromRGB(24, 22, 40),
		Bed = Color3.fromRGB(120, 160, 255),
		Pillow = Color3.fromRGB(240, 240, 255),
		Jar = Color3.fromRGB(180, 220, 255),
		Gate = Color3.fromRGB(255, 80, 120),
		Nest = Color3.fromRGB(255, 220, 120),
	},

	Lighting = {
		ClockTime = 0,
		Brightness = 2,
		Ambient = Color3.fromRGB(70, 60, 120),
		OutdoorAmbient = Color3.fromRGB(90, 80, 150),
		FogColor = Color3.fromRGB(30, 20, 60),
		FogEnd = 900,
	},
}
