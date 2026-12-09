-- Música y efectos. Pon el ID del audio (número de rbxassetid). 0 = no suena.
-- Consíguelos en Studio: Caja de herramientas → Audio → filtra por "Música".
-- La música con licencia de Roblox (APM, Monstercat, etc.) se puede usar gratis en tu juego.
return {
	MusicVolume = 0.4,
	SfxVolume = 0.7,
	FadeSeconds = 1.2,

	Music = {
		Home = 9042217980, -- en tu cuarto y pasillo (antes de la línea roja): tranquila, de cuna
		Stage = 9119392620, -- dentro de las etapas: misteriosa / soñadora
		Chase = 1846863084, -- cuando la pesadilla te persigue: tensa, rápida
	},

	Sfx = {
		Steal = 0, -- al agarrar el sueño
		Wake = 0, -- cuando despierta la pesadilla (rugido / risa)
		Caught = 0, -- te quitaron el sueño
		Escaped = 0, -- cruzaste la línea roja
		Deposit = 0, -- sueño en el frasco (brillito)
		Buy = 0, -- compra / mejora
		Sleep = 0, -- al acostarte (bostezo)
	},
}
