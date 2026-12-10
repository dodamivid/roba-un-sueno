-- Almohadas y estelas: multiplican la velocidad que ganas al dormir.
-- Sólo cuenta la que traes equipada (una almohada + una estela).
-- Price: { Zzz = n } se compra con Zzz | { Rebirths = n } se desbloquea al renacer n veces |
--        { Pass = "KeyEnProducts" } se compra con Robux (game pass en Config/Products).
-- Icon: emoji de la tienda. Image: ID de imagen (0 = usar Icon).
return {
	Pillow = {
		Feather = {
			Order = 1, Mult = 1.2, Price = { Zzz = 2500 },
			Icon = "🪶", Image = 128498417435282, Color = Color3.fromRGB(235, 235, 255),
		},
		Cloud = {
			Order = 2, Mult = 1.5, Price = { Zzz = 500000 },
			Icon = "☁️", Image = 84994853833732, Color = Color3.fromRGB(150, 200, 255),
		},
		Star = {
			Order = 3, Mult = 2, Price = { Pass = "StarPillow" },
			Icon = "⭐", Image = 93044530185527, Color = Color3.fromRGB(255, 210, 80),
		},
	},
	Trail = {
		Stardust = {
			Order = 1, Mult = 1.1, Price = { Zzz = 1000 },
			Icon = "✨", Image = 96162700876356, Color = Color3.fromRGB(140, 220, 255),
			Colors = { Color3.fromRGB(140, 220, 255), Color3.fromRGB(255, 255, 255) },
		},
		Moon = {
			Order = 2, Mult = 1.25, Price = { Zzz = 100000 },
			Icon = "🌙", Image = 134514208633499, Color = Color3.fromRGB(200, 205, 230),
			Colors = { Color3.fromRGB(230, 230, 255), Color3.fromRGB(150, 160, 210) },
		},
		NightmareFire = {
			Order = 3, Mult = 1.5, Price = { Rebirths = 5 },
			Icon = "🔥", Image = 121217536635242, Color = Color3.fromRGB(190, 90, 255),
			Colors = { Color3.fromRGB(255, 120, 60), Color3.fromRGB(170, 60, 255) },
		},
		Rainbow = {
			Order = 4, Mult = 2, Price = { Pass = "RainbowTrail" },
			Icon = "🌈", Image = 120059945110908, Color = Color3.fromRGB(255, 140, 200),
			Colors = {
				Color3.fromRGB(255, 80, 80), Color3.fromRGB(255, 200, 60), Color3.fromRGB(90, 230, 120),
				Color3.fromRGB(80, 170, 255), Color3.fromRGB(190, 110, 255),
			},
		},
		Galaxy = {
			Order = 5, Mult = 3, Price = { Pass = "GalaxyTrail" },
			Icon = "🌌", Image = 122331882266856, Color = Color3.fromRGB(110, 80, 220),
			Colors = { Color3.fromRGB(60, 30, 140), Color3.fromRGB(220, 90, 255), Color3.fromRGB(90, 200, 255), Color3.fromRGB(255, 255, 255) },
		},
	},
}
