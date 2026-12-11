-- Valores generales del juego. Todo lo que quieras balancear vive aquí.
return {
	DataStoreName = "RobaUnSueno_v1",
	AutosaveSeconds = 60,

	Player = {
		BaseWalkSpeed = 16, -- velocidad con 0 de Energía de Sueño
		MaxWalkSpeed = 150, -- tope para que no rompa la física
		StartingZzz = 0,
	},

	-- Herramientas de prueba (panel 🛠). Sólo aparecen en Studio, para el creador del juego
	-- o para los UserIds de la lista. Pon Enabled = false antes de lanzar si no las quieres.
	Debug = {
		Enabled = true,
		AllowedUserIds = {}, -- ej. { 12345678 }
		ZzzButtonAmount = 10000,
	},

	-- Giro (grados) para los modelos personalizados de ReplicatedStorage.Assets,
	-- por si la IA los generó mirando hacia otro lado. Si una pesadilla llega de lado,
	-- prueba 90 o -90; si llega de espaldas, 180. Se puede ajustar una por una con
	-- "Yaw" en Nightmares.luau / Dreams.luau, o con el Attribute YawOffset en el modelo.
	CustomModelYaw = {
		Nightmares = 90,
		Dreams = 0,
	},

	Progression = {
		-- false = todas las etapas abiertas y seguidas (la velocidad es lo que te deja avanzar)
		-- true  = hay que comprar cada etapa con Zzz (puertas + pestaña Mundos)
		RequireUnlock = false,
	},

	-- Línea roja antes de la etapa 1: las pesadillas no la cruzan
	SafeLine = {
		Enabled = true,
		OffsetFromStage1 = 4, -- studs antes de que empiece la etapa 1
		Width = 3,
		Color = Color3.fromRGB(255, 30, 60),
	},

	-- Nido de cada etapa: pesadilla dormida, sueño en exhibición y panel informativo
	Nest = {
		RecommendedMargin = 1.15, -- +15% de colchón (los obstáculos te quitan algo de tiempo)
		ShowcaseSeconds = 3, -- cada cuánto cambia el sueño en exhibición
		ShowcaseHeight = 6, -- altura del sueño sobre el nido
		IdleGap = 3, -- separación entre el nido y la pesadilla dormida (detrás)
		PanelSize = Vector3.new(10, 7, 0.2),
		-- A la derecha del jugador (que mira hacia +Z, su derecha es -X), a la altura de los ojos, junto al nido
		PanelOffset = Vector3.new(-13, 5.5, -4),
		PanelYaw = 25, -- grados que gira hacia el centro del camino para verse de frente al llegar
		PanelColor = Color3.fromRGB(40, 30, 90),
		PanelTransparency = 0.25,
		PanelPixelsPerStud = 40,
		BobHeight = 0.8, -- flotado de panel / pesadilla / sueño
		BobSpeed = 1.6,
		SpinSpeed = 0.8, -- giro del sueño en exhibición (rad/s)
		SafeColor = Color3.fromRGB(110, 255, 150),
		DangerColor = Color3.fromRGB(255, 90, 110),
		-- Zona sin decoración alrededor del nido y del panel (para que nada los tape)
		NestClearRadius = 12,
		PanelClearRadius = 6, -- ancho (a cada lado) del espacio sin decoración frente al panel; 0 = no reserva
		PanelClearDepth = 22, -- qué tanto hacia la entrada se reserva ese espacio
		-- Nido decorado tipo "nube de almohadas"
		RingBalls = 14,
		RingRadius = 7.5,
		RingBallSize = 3.2,
	},

	-- Distancia máxima (studs) a la que se ven los títulos flotantes
	Labels = {
		Dream = 35, -- nombres de sueños (frascos y exhibición)
		Nightmare = 55, -- nombre y "z Z z" de las pesadillas
		Sign = 70, -- letreros de cuartos, etapas y zona segura
	},

	-- La cama es la "caminadora": dormir sube tu velocidad
	Bed = {
		TickSeconds = 1,
		BaseGainPerTick = 0.03, -- nivel 0: ~33 s dormido = +1 de velocidad (x2 con sueño profundo)
		GainPerLevel = 0.25, -- cada nivel suma +25% a la ganancia base
		MaxLevel = 50,
		UpgradeBaseCost = 25,
		UpgradeCostGrowth = 1.8, -- cada nivel cuesta 80% más que el anterior
		SleepRadius = 7, -- si te alejas más de esto de la cama, despiertas
		LieOffset = Vector3.new(0, 1.6, 0.6), -- posición del jugador acostado respecto al colchón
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
		CatchRadius = 1.5, -- se suma a la mitad del ancho de la pesadilla
		DepositRadius = 16, -- distancia al centro de tu cuarto para depositar
		ReturnSpeed = 45,
		HoverHeight = 3,
		MaxChaseSeconds = 90,
		-- Cuando te atrapan: te avienta y caes
		KnockbackForce = 70, -- empuje horizontal
		KnockbackUp = 40, -- empuje hacia arriba
		KnockbackSeconds = 1.6, -- tiempo tirado en el piso
		-- Después del golpe: pantalla negra y regresas a tu cuarto
		SendHome = true,
		SendHomeDelay = 0.9, -- segundos volando antes del fundido
		FadeSeconds = 0.35,
		-- La pesadilla arranca más lenta y acelera hasta su velocidad máxima
		RampStart = 0.75, -- 75% de NightmareSpeed al despertar
		RampSeconds = 2.5, -- tiempo para llegar al 100%
		-- "Ojo abierto": desde cierta etapa la pesadilla dormida se asoma de vez en cuando.
		-- Primero se remueve (aviso "?") y luego abre el ojo; si te ve cerca del nido, te persigue.
		Peek = {
			FromStage = 6,
			IntervalMin = 7, -- segundos dormida entre asomadas
			IntervalMax = 12,
			StirSeconds = 1.2, -- aviso antes de abrir el ojo
			OpenSeconds = 1.6, -- tiempo con el ojo abierto
			Radius = 30, -- distancia al nido a la que te ve
			AmbushWake = 0.5, -- segundos de rugido antes de perseguirte
		},
		-- Cómo se mueve la pesadilla al perseguirte
		Animation = {
			HopSpeed = 9, -- qué tan rápido da saltitos
			HopHeight = 1.8, -- altura de los saltitos
			LeanDegrees = 6, -- inclinación hacia adelante
			WobbleDegrees = 4, -- meneo de lado a lado
			RoarScale = 1.3, -- cuánto crece al despertar
			RoarSeconds = 0.45,
			ShakeSeconds = 0.5, -- temblor de cámara al despertar (cliente)
			ShakeStrength = 0.6,
		},
	},

	-- Renacer: al llegar a cierta velocidad vuelves a ⚡0 y 💤 inicial (conservas cama, frascos y sueños)
	-- y dormir te da más velocidad para siempre.
	Rebirth = {
		Enabled = true,
		BaseSpeed = 60, -- velocidad necesaria para el 1er renacer
		SpeedPerRebirth = 15, -- +15 por cada renacer
		MaxSpeed = 130, -- tope (por arriba de esto ya no sirve más velocidad)
		BonusPerRebirth = 0.5, -- cada renacer: +50% velocidad al dormir y +50% Zzz
		-- Títulos sobre la cabeza según renacimientos (Min = renacimientos necesarios)
		Titles = {
			{ Min = 0, Key = "title.sleepyhead", Color = Color3.fromRGB(200, 200, 230) },
			{ Min = 1, Key = "title.dreamer", Color = Color3.fromRGB(140, 220, 255) },
			{ Min = 3, Key = "title.thief", Color = Color3.fromRGB(120, 255, 170) },
			{ Min = 5, Key = "title.hunter", Color = Color3.fromRGB(255, 200, 90) },
			{ Min = 10, Key = "title.lord", Color = Color3.fromRGB(255, 120, 200) },
			{ Min = 20, Key = "title.king", Color = Color3.fromRGB(255, 80, 80) },
			{ Min = 50, Key = "title.god", Color = Color3.fromRGB(190, 120, 255), Rainbow = true },
		},
		-- Estela al correr: aparece desde esta velocidad (stat) con el color de tu título
		TrailMinSpeed = 15,
	},

	-- Cómo acomodar los modelos generados de la tienda (Assets.Items / Assets.Pillows).
	-- Thin = hacia dónde va su lado más delgado, Long = hacia dónde su lado más largo
	-- (X = a lo ancho, Y = arriba, Z = hacia el cuarto). Yaw = giro extra en grados para afinar.
	ItemFit = {
		KingSizeBed = { Yaw = 180 },
		DreamCatcher = { Thin = "Z", Long = "Y" }, -- colgado, de frente
		SleepMask = { Thin = "Z", Long = "X" }, -- sobre los ojos
		WarmMilk = {},
		Pillow = { Thin = "Y", Long = "X" }, -- acostada, a lo ancho de la cama
		PillowYaw = { Feather = 0, Cloud = 0, Star = 0 },
		-- true = se acuesta sola probando giros hasta quedar lo más bajita posible
		PillowLayFlat = { Feather = true, Cloud = true, Star = false },
		-- Ajuste manual (gana sobre lo automático). Sácalo con la herramienta 🧩 del juego y pégalo aquí:
		-- Feather = { Rot = { 90, 0, 0 }, Up = 0, Size = 5.5 },
		Manual = {
			Feather = { Rot = { 165, 0, 270 }, Up = -0.30, Size = 3.00 },
			Cloud = { Rot = { 315, 180, 0 }, Up = -0.60, Size = 5.50 },
			Star = { Rot = { 0, 0, 0 }, Up = 0.00, Size = 5.50 },
		},
	},

	-- Sueño profundo: entre más tiempo duermes sin levantarte, más ganas
	DeepSleep = {
		MaxMult = 2, -- llega a x2 ...
		RampSeconds = 90, -- ... a los 90 s dormido
		-- Con el pase Antifaz (SleepMask):
		MaskMaxMult = 3,
		MaskRampSeconds = 30,
	},

	-- Bonos que se suman (+%) al multiplicador de dormir
	Bonuses = {
		GroupId = 0, -- pon aquí el ID de tu grupo de Roblox (0 = desactivado)
		Group = 0.10, -- +10% por estar en el grupo
		Premium = 0.10, -- +10% para Roblox Premium
		FriendEach = 0.10, -- +10% por cada amigo en el servidor ...
		FriendMax = 0.30, -- ... hasta +30%
		StreakEach = 0.05, -- +5% por cada día seguido que entras ...
		StreakMax = 0.50, -- ... hasta +50%
	},

	-- Tablero del lobby con el top de renacimientos (de todos los servidores)
	Leaderboard = {
		StoreName = "RobaUnSueno_Rebirths_v1",
		Size = 10,
		RefreshSeconds = 120,
		Position = Vector3.new(-75, 0, 44), -- en el pasillo, mirando hacia los cuartos
	},
	RebirthAltar = {
		Position = Vector3.new(75, 0, 44),
	},

	-- Obstáculos en el carril central de cada etapa (la decoración vive en |x| >= 14).
	-- La pesadilla los atraviesa; tú tienes que esquivarlos o saltarlos.
	Obstacles = {
		Enabled = true,
		PerStage = { 3, 4, 4, 5, 5, 6, 6, 7, 7, 8 }, -- cuántos por etapa
		StartPadding = 22, -- espacio libre al entrar a la etapa
		EndPadding = 16, -- espacio libre antes del nido (además de NestClearRadius)
		LaneHalfWidth = 14, -- mitad del carril central
		-- Peso de cada tipo; MinStage = desde qué etapa aparece
		Types = {
			Puddle = { Weight = 3, MinStage = 1 },
			Hurdle = { Weight = 3, MinStage = 1 },
			Sweeper = { Weight = 3, MinStage = 2 },
		},
		Puddle = { Diameter = 13, SlowMult = 0.55 }, -- charco pegajoso: te frena mientras lo pisas
		Hurdle = { Length = 18, Height = 2.6, Thickness = 1.6 }, -- valla: sáltala o rodéala
		Sweeper = {
			Length = 14, -- barra que barre el carril de lado a lado
			Thickness = 2.2,
			Y = 1.6,
			PeriodFirst = 4.2, -- segundos por ida y vuelta en la etapa 2
			PeriodLast = 2.2, -- ... y en la etapa 10
			Knockback = 55,
			KnockUp = 30,
			StunSeconds = 0.6,
			Cooldown = 1.2,
		},
	},

	Layout = {
		Origin = Vector3.new(0, 0, 0),
		PlotCount = 8, -- cuartos = jugadores por servidor (pon el mismo número en el Dashboard)
		PlotSize = Vector3.new(44, 1, 40),
		PlotSpacing = 6,
		HallDepth = 40, -- pasillo entre los cuartos y el primer mundo
		PathWidth = 90,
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

	-- Decoración de cuartos y lobby
	Lobby = {
		-- Cada cuarto toma un color de esta lista (alfombra, buró, mamparas)
		RoomColors = {
			Color3.fromRGB(255, 130, 180),
			Color3.fromRGB(120, 200, 255),
			Color3.fromRGB(160, 255, 170),
			Color3.fromRGB(255, 210, 110),
			Color3.fromRGB(190, 150, 255),
			Color3.fromRGB(255, 160, 120),
		},
		LightColors = { -- foquitos de las tiras de luces
			Color3.fromRGB(255, 120, 180),
			Color3.fromRGB(255, 230, 120),
			Color3.fromRGB(120, 220, 255),
			Color3.fromRGB(170, 255, 150),
		},
		LampColor = Color3.fromRGB(255, 210, 140),
		HallFloor = Color3.fromRGB(70, 60, 120),
		Carpet = Color3.fromRGB(140, 80, 200),
		Stars = 40, -- estrellitas brillando en el piso del pasillo
	},

	-- Mercado de Sueños: puestos de tienda en el lobby, antes de la línea roja (zona segura)
	ShopZone = {
		Enabled = true,
		DistanceBeforeSafeLine = 18, -- qué tan antes de la línea roja quedan los puestos
		Scale = 1.5, -- tamaño de los puestos
		Stalls = {
			-- X: posición lateral (el camino central queda libre). Tab: pestaña de la tienda que abre.
			-- Feature: producto cuya imagen flota arriba del puesto (de Products.luau)
			{ X = -38, Tab = "upgrades", SignKey = "shop.stallUpgrades", Color = Color3.fromRGB(90, 190, 255), Feature = "UpgradeBed" },
			{ X = 38, Tab = "store", SignKey = "shop.stallStore", Color = Color3.fromRGB(255, 110, 200), Feature = "VIP" },
		},
		AwningAlt = Color3.fromRGB(255, 255, 255), -- franjas del toldo
		Wood = Color3.fromRGB(150, 100, 65),
		LampColor = Color3.fromRGB(255, 200, 130),
	},

	-- Cielo galáctico (se arma por código, sin texturas externas)
	Galaxy = {
		Enabled = true,
		StarCount = 5000, -- estrellas del cielo de Roblox (máx. 5000)
		MoonSize = 22,
		Atmosphere = {
			Density = 0.3,
			Color = Color3.fromRGB(120, 80, 200),
			Decay = Color3.fromRGB(70, 30, 130),
			Glare = 0.3,
			Haze = 1.2,
		},
		Bloom = { Intensity = 0.7, Size = 28, Threshold = 1.6 }, -- hace que lo neón brille
		Tint = Color3.fromRGB(240, 230, 255),
		Saturation = 0.15,
		Distance = 900, -- qué tan lejos van planetas y nebulosas
		Planets = {
			-- Dir: dirección desde el centro del mapa; Size en studs; Ring opcional
			{ Dir = Vector3.new(-0.6, 0.45, 0.4), Size = 160, Color = Color3.fromRGB(255, 150, 90), Ring = Color3.fromRGB(255, 220, 160) },
			{ Dir = Vector3.new(0.7, 0.35, -0.2), Size = 110, Color = Color3.fromRGB(110, 190, 255) },
			{ Dir = Vector3.new(0.2, 0.6, 0.9), Size = 70, Color = Color3.fromRGB(200, 120, 255), Ring = Color3.fromRGB(150, 230, 255) },
			{ Dir = Vector3.new(-0.3, 0.25, -0.9), Size = 50, Color = Color3.fromRGB(120, 255, 180) },
		},
		NebulaColors = { Color3.fromRGB(200, 90, 255), Color3.fromRGB(90, 140, 255), Color3.fromRGB(255, 100, 180), Color3.fromRGB(80, 220, 230) },
		Nebulas = 14,
		BrightStars = 160,
	},

	Lighting = {
		ClockTime = 0,
		Brightness = 3,
		Ambient = Color3.fromRGB(130, 120, 180),
		OutdoorAmbient = Color3.fromRGB(150, 140, 200),
		FogColor = Color3.fromRGB(40, 30, 80),
		FogEnd = 1200,
		-- Sombras del cielo. Si el piso "tiembla" al mover la cámara, prueba GlobalShadows = false.
		GlobalShadows = true,
		ShadowSoftness = 0.6, -- más suave = menos temblor en los bordes de las sombras
		-- Máximo de luces del mapa: deja una luz cada LightSpacing studs (las más fuertes primero).
		-- Demasiadas luces juntas hacen que el motor las prenda y apague al mover la cámara.
		LightSpacing = 16,
	},
}
