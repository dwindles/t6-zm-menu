# zm menu

by **dwindles**

Zombies menu for BO2 (T6) on Plutonium. Comes as a GSC script or a mod — same menu, pick one.

## Controls

```
dpad up + knife    open / close
dpad up / down     move        (or RMB / LMB)
X                  select
knife              back
dpad left / right  sliders (X resets)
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

player · weapons · gun effects · perks · powerups · zombies · teleport · aimbot · fun · screen · stats · map · world · rounds · players

## Notes

- The host gets the menu. To give it to a friend: players > their name > share the menu.
- They get everything except map, world, rounds and players.
- Guns, perks and powerups are read from the map, so you only see what it has.
- Launching zombies kills them — living ones are stuck to the nav mesh.

## Logo (optional)

Off by default. T6 can't add new textures, so a custom image has to replace an existing one, and only you see it.

`logo/` has the artwork as DDS. Rename it to whatever material you're replacing, convert with [Texture Toolkit](https://plutonium.pw/docs/modding/creating-textures/) (`iwi_dds_fast_converter.exe`), drop the `.iwi` in `storage\t6\images\`, then set it in `init()` (the `level.hoqLogo` line).

## Editing

Every option is one line in `menuRows()`: name, description, what it runs.

Text and boxes on screen cap at 31 archived + 31 not. Past that, they silently don't render. The menu uses 45, split between the two.
