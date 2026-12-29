# zm menu

by **dwindles**

Zombies menu for BO2 (T6) on Plutonium. Comes as a GSC script or a mod — same menu, pick one.

## Controls

```
dpad up + knife    open / close
dpad up / down     move        (or RMB / LMB)
X                  select
knife              back
dpad left / right  sliders
```

## Install

**GSC** — drop `_zm_menu.gsc` into:
```
%localappdata%\Plutonium\storage\t6\scripts\zm\
```

**Mod** — drop the `zm menu` folder into:
```
%localappdata%\Plutonium\storage\t6\mods\
```
then pick it in the Mods menu.

Run one or the other, not both.

## Tabs

player · weapon · perk · powerup · zombie · teleport · troll · aimbot · stats · round · visual · online players

## Notes

- Only the match host gets the menu.
- Weapons, perks and powerups the map does not have say "not on this map".
- `fullbright` needs cheats enabled.
- Launching zombies kills them — living ones are stuck to the nav mesh.

## Logo (optional)

Off by default. T6 can't add new textures, so a custom image has to replace an existing one, and only you see it.

`logo/` has the artwork as DDS. Rename it to whatever material you're replacing, convert with [Texture Toolkit](https://plutonium.pw/docs/modding/creating-textures/) (`iwi_dds_fast_converter.exe`), drop the `.iwi` in `storage\t6\images\`, then set it in `init()` (the `level.hoqLogo` line).

## Editing

HUD elements cap at 32 (~29 usable). Past that, elements silently don't render. Currently at 28.

- Options are free — the list scrolls, only 8 rows exist at a time.
- Use the `gradient` / `gradient_fadein` materials, not stacked bars.
