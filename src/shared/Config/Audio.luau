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
		Steal = 0, -- al agarrar el sueño (562420699 era privado)
		Wake = 1275861908, -- cuando despierta la pesadilla (Lion Roar)
		Caught = 0, -- te quitaron el sueño (30588394 no era audio)
		Escaped = 131573697, -- cruzaste la línea roja (campana)
		Deposit = 135483737426662, -- sueño en el frasco (Coin Collect)
		Buy = 135483737426662, -- compra / mejora (Coin Collect)
		Sleep = 0, -- al acostarte (bostezo) — pendiente
		Hit = 0, -- golpe cuando la pesadilla te avienta (busca "punch" en la Caja de herramientas)
	},
}
