# Roba un Sueño / Steal a Dream

Juego de Roblox: duerme en tu cama para ganar velocidad, entra a mundos de sueño, roba sueños vivientes y corre a tu cuarto antes de que la pesadilla te alcance. Los sueños en frascos generan Zzz.

## Desarrollo (Rojo)

1. Instala el plugin **Rojo** en Studio y la extensión **Rojo** en VS Code (o `aftman install`).
2. `rojo serve` en esta carpeta (o *Rojo: Open menu → Start* en VS Code).
3. En Studio: plugin Rojo → **Connect**.
4. Para guardar datos en Studio: *Game Settings → Security → Enable Studio Access to API Services*.

## Estructura

```
src/shared/Config/   ← TODO lo balanceable y los textos (sin hardcode)
  GameConfig.luau      velocidades, costos, layout del mapa, colores
  Worlds.luau          mundos, pesadilla, velocidad, costo, multiplicador
  Dreams.luau          sueños y rarezas
  Nightmares.luau      pesadillas
  Products.luau        IDs de game passes / dev products (0 = desactivado)
  Strings.luau         textos en en / es
src/shared/            Localization, Formulas, Format, Remotes
src/server/Services/   Data, MapBuilder, Plot, Bed, Steal, Economy, Monetization
src/client/Controllers Localization, World, HUD, Shop
```

## Idiomas

El idioma se detecta por el `LocaleId` del jugador (español → `es`, lo demás → `en`) y se puede cambiar con el botón 🌐. Cualquier instancia con el Attribute `LocKey` se traduce sola en el cliente. Para agregar un idioma: nueva tabla en `Strings.luau` + su prefijo en `Languages`.

## Modelos personalizados

El mapa y los personajes se generan con piezas básicas. Para usar tus propios modelos, crea `ReplicatedStorage/Assets/Dreams/<Id>` o `ReplicatedStorage/Assets/Nightmares/<Id>` (un Model con PrimaryPart) y se usan en automático.

## Monetización

Crea los game passes y productos en el Creator Dashboard y pega sus IDs en `Products.luau`.
