#include maps\mp\_utility;
#include common_scripts\utility;
#include maps\mp\zombies\_zm_utility;
#include maps\mp\zombies\_zm_weapons;
#include maps\mp\zombies\_zm_powerups;

/*
    holdonquietly zombies menu - t6 (bo2) plutonium
    by dwindles

    OPEN / CLOSE : [dpad up] + [melee]
    MOVE         : [dpad up] / [dpad down]  (or RMB / LMB)
    SELECT       : [X] use
    BACK         : [knife] melee
    ADJUST       : [dpad left] / [dpad right]  on slider rows
*/

init()
{
    // real gradient materials shipped in t6 - must be precached at level load.
    // one elem each, unlike faking a gradient with stacked bars.
    precacheShader("white");
    precacheShader("gradient");
    precacheShader("gradient_fadein");

    // Optional logo in the title bar. T6 cannot add new materials - a custom
    // image has to REPLACE an existing game texture, and it is client-side only
    // (other players still see the original). See README for the conversion.
    // Leave "" to use the plain accent tab instead.
    level.hoqLogo = "";     // e.g. "menu_camo_mtx_beast_32"

    if(level.hoqLogo != "")
        precacheShader(level.hoqLogo);

    level thread onPlayerConnect();

    // holdonquietly brand red shimmer - dark red (#550000) -> bright red (#D50000)
    level.hoqColors = array(
        (0.50, 0.02, 0.02),
        (0.62, 0.02, 0.02),
        (0.74, 0.02, 0.02),
        (0.84, 0.03, 0.03),
        (0.92, 0.06, 0.06),
        (0.84, 0.03, 0.03),
        (0.74, 0.02, 0.02),
        (0.62, 0.02, 0.02)
    );
    level.colorIndex = 0;
}

onPlayerConnect()
{
    for(;;)
    {
        level waittill("connected", player);
        player thread onPlayerSpawned();
        player thread menuInit();
    }
}

onPlayerSpawned()
{
    self endon("disconnect");
    for(;;)
    {
        self waittill("spawned_player");
    }
}

menuInit()
{
    self endon("disconnect");

    self.menu = spawnStruct();
    self.menu.open = false;
    self.menu.currentMenu = "main";
    self.menu.previousMenu = "";
    self.menu.currentOption = 0;
    self.menu.scrollOffset = 0;
    self.menu.maxDisplay = 8;
    self.menu.elems = [];
    self.menu.glow = [];

    // Slider values
    self.menu.sliders = spawnStruct();
    self.menu.sliders.fov = 65;
    self.menu.sliders.speed = 1.0;
    self.menu.sliders.jumpHeight = 39;
    self.menu.sliders.zombieSpeed = 1;
    self.menu.sliders.aimRange = 1500;

    // aimbot defaults
    self.aimHead = true;
    self.aimVisible = true;

    self thread menuMonitor();
    self thread colorCycle();

    // holdonquietly welcome
    wait 2;
    self iprintln("^1> ^7holdonquietly menu ^1loaded");
    wait 0.5;
    self iprintln("^7by ^1dwindles");
    wait 0.5;
    self iprintln("^7open with [{+actionslot 1}] ^1+ ^7[{+melee}]");
    wait 0.5;
    self iprintln("^7move ^1dpad^7  select ^1X^7  back ^1knife");
}

colorCycle()
{
    self endon("disconnect");

    for(;;)
    {
        level.colorIndex++;
        if(level.colorIndex >= level.hoqColors.size)
            level.colorIndex = 0;

        wait 0.55;
    }
}

menuMonitor()
{
    self endon("disconnect");

    for(;;)
    {
        // Open with Dpad Up + Melee
        if(self actionslotoneButtonPressed() && self meleeButtonPressed() && !self.menu.open)
        {
            self thread openMenu();
            wait 0.35;
        }

        if(self.menu.open)
        {
            // Back / close (knife)
            if(self meleeButtonPressed())
            {
                if(self.menu.currentMenu == "main")
                    self thread closeMenu();
                else
                    self thread menuGoBack();
                wait 0.3;
            }
            // Up - dpad up or ADS
            else if(self actionslotoneButtonPressed() || self adsButtonPressed())
            {
                self thread menuUp();
                wait 0.18;
            }
            // Down - dpad down or Attack
            else if(self actionslottwoButtonPressed() || self attackButtonPressed())
            {
                self thread menuDown();
                wait 0.18;
            }
            // Slider decrease - dpad left
            else if(self actionslotthreeButtonPressed())
            {
                self thread sliderDecrease();
                wait 0.15;
            }
            // Slider increase - dpad right
            else if(self actionslotfourButtonPressed())
            {
                self thread sliderIncrease();
                wait 0.15;
            }
            // Select (X / use)
            else if(self useButtonPressed())
            {
                self thread menuSelect();
                wait 0.2;
            }
        }

        wait 0.05;
    }
}

openMenu()
{
    self.menu.open = true;
    self.menu.currentMenu = "main";
    self.menu.currentOption = 0;
    self.menu.scrollOffset = 0;

    self thread displayMenu();
    self thread menuOpenAnimation();
    self thread menuAnimations();

    self playLocalSound("zmb_powerup_grabbed");
}

// Track every hud elem so we can fade / destroy them together
menuTrack(elem)
{
    self.menu.elems[self.menu.elems.size] = elem;
    return elem;
}

// Register an accent elem to shimmer with the brand red
menuGlow(elem)
{
    self.menu.glow[self.menu.glow.size] = elem;
    return elem;
}

clearMenuElems()
{
    if(isDefined(self.menu.elems))
    {
        foreach(elem in self.menu.elems)
        {
            if(isDefined(elem))
                elem destroy();
        }
    }
    self.menu.elems = [];
    self.menu.glow = [];
}

menuOpenAnimation()
{
    self endon("disconnect");

    // Fade each element from 0 up to its own target alpha
    foreach(elem in self.menu.elems)
    {
        if(isDefined(elem))
        {
            target = elem.alpha;
            elem.alpha = 0;
            elem fadeOverTime(0.22);
            elem.alpha = target;
        }
    }

    // selector lives outside menu.elems, so fade it in here too
    if(isDefined(self.menu.selBar))
    {
        self.menu.selBar.alpha = 0;
        self.menu.selBar fadeOverTime(0.22);
        self.menu.selBar.alpha = 0.9;

        self.menu.selTab.alpha = 0;
        self.menu.selTab fadeOverTime(0.22);
        self.menu.selTab.alpha = 1;
    }
}

closeMenu()
{
    self.menu.open = false;
    self notify("stop_menu_animations");

    foreach(elem in self.menu.elems)
    {
        if(isDefined(elem))
        {
            elem fadeOverTime(0.2);
            elem.alpha = 0;
        }
    }

    if(isDefined(self.menu.selBar))
    {
        self.menu.selBar fadeOverTime(0.2);
        self.menu.selBar.alpha = 0;
        self.menu.selTab fadeOverTime(0.2);
        self.menu.selTab.alpha = 0;
    }

    wait 0.25;

    self freezeControls(false);
    self clearMenuElems();
    self destroySelector();
}

displayMenu()
{
    self notify("menu_refresh");
    self endon("menu_refresh");

    self clearMenuElems();

    // ---- panel geometry ----
    px = 478;
    py = 56;
    pw = 224;
    rowH = 18;
    headerH = 34;
    footerH = 22;
    accent = level.hoqColors[level.colorIndex];

    optStartY = py + headerH + 22;                              // clears the breadcrumb
    footerY = optStartY + (self.menu.maxDisplay * rowH) + 2;    // sits right under the last row
    ph = (footerY - py) + footerH;

    // ---- window body ----
    self menuTrack(self createRectangle("LEFT", "TOP", px, py, pw, ph, (0.03, 0.005, 0.005), "white", 2, 0.92));

    // ---- title bar (real vertical gradient material) ----
    self menuTrack(self createRectangle("LEFT", "TOP", px, py, pw, headerH, (0.55, 0.03, 0.03), "gradient", 3, 0.85));
    self.menu.divider = self menuGlow(self menuTrack(self createRectangle("LEFT", "TOP", px, py + headerH, pw, 2, accent, "white", 5, 1)));
    if(level.hoqLogo != "")
    {
        // custom logo - not glowed, so it keeps its own colours
        self menuTrack(self createRectangle("LEFT", "TOP", px + 8, py + 8, 18, 18, (1, 1, 1), level.hoqLogo, 5, 1));
        brandX = px + 32;
    }
    else
    {
        self.menu.logoTab = self menuGlow(self menuTrack(self createRectangle("LEFT", "TOP", px + 12, py + 10, 4, 14, accent, "white", 5, 1)));
        brandX = px + 22;
    }

    self.menu.brand = self menuTrack(self createText("default", 1.4, "LEFT", "TOP", brandX, py + 7, 8, (0.96, 0.96, 0.96), 1, "^7holdonquietly"));
    self menuTrack(self createText("default", 1.0, "LEFT", "TOP", px + 16, py + headerH + 4, 8, (0.62, 0.62, 0.65), 1, self getMenuTitle()));

    // ---- footer + accent frame ----
    self menuTrack(self createRectangle("LEFT", "TOP", px, footerY, pw, footerH, (0.12, 0.01, 0.01), "white", 3, 0.95));
    self menuTrack(self createText("default", 1.0, "LEFT", "TOP", px + 16, footerY + 5, 8, (0.75, 0.75, 0.78), 1, "^1X^7 select  ^1knife^7 back  ^1dpad^7 move"));
    self.menu.divider2 = self menuGlow(self menuTrack(self createRectangle("LEFT", "TOP", px, footerY, pw, 2, accent, "white", 5, 1)));
    self.menu.frameT   = self menuGlow(self menuTrack(self createRectangle("LEFT", "TOP", px, py, pw, 2, accent, "white", 6, 1)));
    self.menu.frameB   = self menuGlow(self menuTrack(self createRectangle("LEFT", "TOP", px, py + ph - 2, pw, 2, accent, "white", 6, 1)));
    self.menu.frameL   = self menuGlow(self menuTrack(self createRectangle("LEFT", "TOP", px, py, 3, ph, accent, "white", 6, 1)));
    self.menu.frameR   = self menuGlow(self menuTrack(self createRectangle("LEFT", "TOP", px + pw - 2, py, 2, ph, accent, "white", 6, 1)));

    // ---- options ----
    options = self getMenuOptions();
    startIndex = self.menu.scrollOffset;
    endIndex = min(startIndex + self.menu.maxDisplay, options.size);

    displayIndex = 0;
    for(i = startIndex; i < endIndex; i++)
    {
        yText = optStartY + (displayIndex * rowH);

        if(i == self.menu.currentOption)
            textColor = (1, 1, 1);
        else
            textColor = (0.78, 0.78, 0.8);

        self menuTrack(self createText("default", 1.1, "LEFT", "TOP", px + 16, yText, 8, textColor, 1, options[i]));
        displayIndex++;
    }

    // highlight is kept out of menu.elems so it survives the re-render and can glide
    self updateSelector(px, pw, optStartY, rowH, accent, options.size);

    // ---- scrollbar ----
    if(options.size > self.menu.maxDisplay)
    {
        trackX = px + pw - 8;
        trackY = optStartY - 2;
        trackH = self.menu.maxDisplay * rowH;

        self menuTrack(self createRectangle("LEFT", "TOP", trackX, trackY, 3, trackH, (0.18, 0.03, 0.03), "white", 4, 0.8));

        maxOffset = options.size - self.menu.maxDisplay;
        thumbH = int(trackH * (self.menu.maxDisplay / options.size));
        if(thumbH < 16)
            thumbH = 16;

        frac = 0;
        if(maxOffset > 0)
            frac = self.menu.scrollOffset / maxOffset;
        thumbY = trackY + int((trackH - thumbH) * frac);

        self.menu.scrollThumb = self menuGlow(self menuTrack(self createRectangle("LEFT", "TOP", trackX, thumbY, 3, thumbH, accent, "white", 5, 1)));
    }
}

// The highlight persists across re-renders so it can slide to the new row
// instead of being destroyed and popped into place.
updateSelector(px, pw, optStartY, rowH, accent, optionCount)
{
    if(optionCount == 0)
    {
        if(isDefined(self.menu.selBar))
        {
            self.menu.selBar.alpha = 0;
            self.menu.selTab.alpha = 0;
        }
        return;
    }

    selY = optStartY + ((self.menu.currentOption - self.menu.scrollOffset) * rowH) - 2;

    if(!isDefined(self.menu.selBar))
    {
        self.menu.selBar = self createRectangle("LEFT", "TOP", px + 3, selY, pw - 8, rowH, (0.6, 0.04, 0.04), "gradient_fadein", 4, 0.9);
        self.menu.selTab = self createRectangle("LEFT", "TOP", px + 3, selY, 3, rowH, accent, "white", 5, 1);
    }
    else
    {
        self.menu.selBar.alpha = 0.9;
        self.menu.selTab.alpha = 1;

        self.menu.selBar moveOverTime(0.1);
        self.menu.selBar.y = selY;

        self.menu.selTab moveOverTime(0.1);
        self.menu.selTab.y = selY;
    }

    // re-register for the red shimmer (the glow list is rebuilt each render)
    self menuGlow(self.menu.selTab);
}

destroySelector()
{
    if(isDefined(self.menu.selBar))
        self.menu.selBar destroy();
    if(isDefined(self.menu.selTab))
        self.menu.selTab destroy();

    self.menu.selBar = undefined;
    self.menu.selTab = undefined;
}

menuAnimations()
{
    self endon("disconnect");
    self endon("stop_menu_animations");

    for(;;)
    {
        if(self.menu.open && isDefined(self.menu.glow))
        {
            currentColor = level.hoqColors[level.colorIndex];
            foreach(elem in self.menu.glow)
            {
                if(isDefined(elem))
                {
                    elem fadeOverTime(0.55);
                    elem.color = currentColor;
                }
            }
        }
        wait 0.55;
    }
}

menuUp()
{
    options = self getMenuOptions();
    if(options.size == 0)
        return;

    self.menu.currentOption--;

    if(self.menu.currentOption < 0)
        self.menu.currentOption = options.size - 1;

    if(self.menu.currentOption < self.menu.scrollOffset)
        self.menu.scrollOffset = self.menu.currentOption;
    else if(self.menu.currentOption >= (self.menu.scrollOffset + self.menu.maxDisplay))
        self.menu.scrollOffset = self.menu.currentOption - self.menu.maxDisplay + 1;

    self thread displayMenu();
    self playLocalSound("zmb_menu_move");
}

menuDown()
{
    options = self getMenuOptions();
    if(options.size == 0)
        return;

    self.menu.currentOption++;

    if(self.menu.currentOption >= options.size)
        self.menu.currentOption = 0;

    if(self.menu.currentOption < self.menu.scrollOffset)
        self.menu.scrollOffset = self.menu.currentOption;
    else if(self.menu.currentOption >= (self.menu.scrollOffset + self.menu.maxDisplay))
        self.menu.scrollOffset = self.menu.currentOption - self.menu.maxDisplay + 1;

    self thread displayMenu();
    self playLocalSound("zmb_menu_move");
}

menuGoBack()
{
    // derive the parent instead of trusting previousMenu, which used to go stale
    // and trap you in online_players forever
    if(self.menu.currentMenu == "online_player_options")
        self.menu.currentMenu = "online_players";
    else
        self.menu.currentMenu = "main";

    self.menu.previousMenu = "main";
    self.menu.currentOption = 0;
    self.menu.scrollOffset = 0;
    self thread displayMenu();
    self playLocalSound("zmb_cha_ching");
}

// re-render after an action so toggles flip live
refreshMenu()
{
    self endon("disconnect");
    wait 0.05;
    if(self.menu.open)
        self thread displayMenu();
}

sliderIncrease()
{
    option = self.menu.currentOption;
    menu = self.menu.currentMenu;

    if(menu == "player")
    {
        if(option == 6) // Speed
        {
            self.menu.sliders.speed += 0.5;
            if(self.menu.sliders.speed > 5.0)
                self.menu.sliders.speed = 5.0;

            if(isDefined(self.speedBoost) && self.speedBoost)
                self setMoveSpeedScale(self.menu.sliders.speed);

            self thread displayMenu();
            self playLocalSound("zmb_menu_move");
        }
        else if(option == 7) // Jump height
        {
            self.menu.sliders.jumpHeight += 50;
            if(self.menu.sliders.jumpHeight > 999)
                self.menu.sliders.jumpHeight = 999;

            if(isDefined(self.jumpBoost) && self.jumpBoost)
                self setClientDvar("jump_height", self.menu.sliders.jumpHeight);

            self thread displayMenu();
            self playLocalSound("zmb_menu_move");
        }
    }
    else if(menu == "visual")
    {
        if(option == 2) // FOV
        {
            self.menu.sliders.fov += 5;
            if(self.menu.sliders.fov > 120)
                self.menu.sliders.fov = 120;

            self setClientDvar("cg_fov", self.menu.sliders.fov);
            self thread displayMenu();
            self playLocalSound("zmb_menu_move");
        }
    }
    else if(menu == "aimbot")
    {
        if(option == 1) // Aim range
        {
            self.menu.sliders.aimRange += 250;
            if(self.menu.sliders.aimRange > 5000)
                self.menu.sliders.aimRange = 5000;

            self thread displayMenu();
            self playLocalSound("zmb_menu_move");
        }
    }
    else if(menu == "zombie")
    {
        if(option == 3) // Zombie speed
        {
            self.menu.sliders.zombieSpeed += 0.5;
            if(self.menu.sliders.zombieSpeed > 5.0)
                self.menu.sliders.zombieSpeed = 5.0;

            zombies = getAIArray(level.zombie_team);
            foreach(zombie in zombies)
                zombie setMoveSpeedScale(self.menu.sliders.zombieSpeed);

            self thread displayMenu();
            self playLocalSound("zmb_menu_move");
        }
    }
}

sliderDecrease()
{
    option = self.menu.currentOption;
    menu = self.menu.currentMenu;

    if(menu == "player")
    {
        if(option == 6) // Speed
        {
            self.menu.sliders.speed -= 0.5;
            if(self.menu.sliders.speed < 0.5)
                self.menu.sliders.speed = 0.5;

            if(isDefined(self.speedBoost) && self.speedBoost)
                self setMoveSpeedScale(self.menu.sliders.speed);

            self thread displayMenu();
            self playLocalSound("zmb_menu_move");
        }
        else if(option == 7) // Jump height
        {
            self.menu.sliders.jumpHeight -= 50;
            if(self.menu.sliders.jumpHeight < 39)
                self.menu.sliders.jumpHeight = 39;

            if(isDefined(self.jumpBoost) && self.jumpBoost)
                self setClientDvar("jump_height", self.menu.sliders.jumpHeight);

            self thread displayMenu();
            self playLocalSound("zmb_menu_move");
        }
    }
    else if(menu == "visual")
    {
        if(option == 2) // FOV
        {
            self.menu.sliders.fov -= 5;
            if(self.menu.sliders.fov < 65)
                self.menu.sliders.fov = 65;

            self setClientDvar("cg_fov", self.menu.sliders.fov);
            self thread displayMenu();
            self playLocalSound("zmb_menu_move");
        }
    }
    else if(menu == "aimbot")
    {
        if(option == 1) // Aim range
        {
            self.menu.sliders.aimRange -= 250;
            if(self.menu.sliders.aimRange < 250)
                self.menu.sliders.aimRange = 250;

            self thread displayMenu();
            self playLocalSound("zmb_menu_move");
        }
    }
    else if(menu == "zombie")
    {
        if(option == 3) // Zombie speed
        {
            self.menu.sliders.zombieSpeed -= 0.5;
            if(self.menu.sliders.zombieSpeed < 0.5)
                self.menu.sliders.zombieSpeed = 0.5;

            zombies = getAIArray(level.zombie_team);
            foreach(zombie in zombies)
                zombie setMoveSpeedScale(self.menu.sliders.zombieSpeed);

            self thread displayMenu();
            self playLocalSound("zmb_menu_move");
        }
    }
}

menuSelect()
{
    option = self.menu.currentOption;

    self playLocalSound("zmb_cha_ching");

    switch(self.menu.currentMenu)
    {
        case "main":
            switch(option)
            {
                case 0: self.menu.previousMenu = "main"; self.menu.currentMenu = "player"; break;
                case 1: self.menu.previousMenu = "main"; self.menu.currentMenu = "weapons"; break;
                case 2: self.menu.previousMenu = "main"; self.menu.currentMenu = "perks"; break;
                case 3: self.menu.previousMenu = "main"; self.menu.currentMenu = "powerups"; break;
                case 4: self.menu.previousMenu = "main"; self.menu.currentMenu = "zombie"; break;
                case 5: self.menu.previousMenu = "main"; self.menu.currentMenu = "teleport"; break;
                case 6: self.menu.previousMenu = "main"; self.menu.currentMenu = "troll"; break;
                case 7: self.menu.previousMenu = "main"; self.menu.currentMenu = "aimbot"; break;
                case 8: self.menu.previousMenu = "main"; self.menu.currentMenu = "stats"; break;
                case 9: self.menu.previousMenu = "main"; self.menu.currentMenu = "round"; break;
                case 10: self.menu.previousMenu = "main"; self.menu.currentMenu = "visual"; break;
                case 11: self.menu.previousMenu = "main"; self.menu.currentMenu = "ee"; break;
                case 12: self.menu.previousMenu = "main"; self.menu.currentMenu = "online_players"; break;
            }
            self.menu.currentOption = 0;
            self.menu.scrollOffset = 0;
            self thread displayMenu();
            return;

        case "player":
            switch(option)
            {
                case 0: self thread toggleGodMode(); break;
                case 1: self thread toggleUnlimitedAmmo(); break;
                case 2: self thread giveMaxPoints(); break;
                case 3: self thread megaPoints(); break;
                case 4: self thread setLevel70(); break;
                case 5: self thread unlockAllPerks(); break;
                case 6: self thread toggleSpeed(); break;
                case 7: self thread toggleJumpHeight(); break;
                case 8: self thread toggleInvisibility(); break;
                case 9: self thread toggleNoFallDamage(); break;
                case 10: self thread toggleInfiniteSpecialist(); break;
                case 11: self thread refillHealth(); break;
                case 12: self thread suicidePlayer(); break;
            }
            break;

        case "perks":
            switch(option)
            {
                case 0: self thread givePerkNamed("specialty_armorvest", "juggernog"); break;
                case 1: self thread givePerkNamed("specialty_fastreload", "speed cola"); break;
                case 2: self thread givePerkNamed("specialty_rof", "double tap"); break;
                case 3: self thread givePerkNamed("specialty_quickrevive", "quick revive"); break;
                case 4: self thread givePerkNamed("specialty_longersprint", "stamin-up"); break;
                case 5: self thread givePerkNamed("specialty_additionalprimaryweapon", "mule kick"); break;
                case 6: self thread givePerkNamed("specialty_flakjacket", "phd flopper"); break;
                case 7: self thread givePerkNamed("specialty_deadshot", "deadshot"); break;
                case 8: self thread unlockAllPerks(); break;
            }
            break;

        case "weapons":
            switch(option)
            {
                case 0: self thread giveZmWeapon("ray_gun_zm"); break;
                case 1: self thread giveZmWeapon("ray_gun_mark2_zm"); break;
                case 2: self thread giveZmWeapon("thundergun_zm"); break;
                case 3: self thread giveZmWeapon("sliquifier_zm"); break;
                case 4: self thread giveZmWeapon("blundergat_zm"); break;
                case 5: self thread giveZmWeapon("blundergat_upgraded_zm"); break;
                case 6: self thread giveZmWeapon("jetgun_zm"); break;
                case 7: self thread giveZmWeapon("staff_water_zm"); break;
                case 8: self thread giveZmWeapon("staff_fire_zm"); break;
                case 9: self thread giveZmWeapon("staff_air_zm"); break;
                case 10: self thread giveZmWeapon("staff_lightning_zm"); break;
                case 11: self thread giveZmWeapon("galil_zm"); break;
                case 12: self thread giveZmWeapon("hamr_zm"); break;
                case 13: self thread giveZmWeapon("an94_zm"); break;
                case 14: self thread giveZmWeapon("usrpg_zm"); break;
                case 15: self thread upgradeWeapons(); break;
                case 16: self thread papAllWeapons(); break;
                case 17: self thread giveAllWeapons(); break;
                case 18: self thread maxAmmoCurrent(); break;
                case 19: self thread takeAllWeapons(); break;
            }
            break;

        case "powerups":
            switch(option)
            {
                case 0: self thread spawnPowerup("nuke"); break;
                case 1: self thread spawnPowerup("insta_kill"); break;
                case 2: self thread spawnPowerup("double_points"); break;
                case 3: self thread spawnPowerup("full_ammo"); break;
                case 4: self thread spawnPowerup("carpenter"); break;
                case 5: self thread spawnPowerup("fire_sale"); break;
                case 6: self thread spawnPowerup("bonfire_sale"); break;
                case 7: self thread spawnPowerup("minigun"); break;
                case 8: self thread spawnPowerup("zombie_blood"); break;
                case 9: self thread spawnPowerup("free_perk"); break;
                case 10: self thread spawnPowerup("bonus_points_player"); break;
                case 11: self thread spawnAllPowerups(); break;
            }
            break;

        case "zombie":
            switch(option)
            {
                case 0: self thread killAllZombies(); break;
                case 1: self thread freezeZombies(); break;
                case 2: self thread teleportZombies(); break;
                case 3: break; // slider
                case 4: self thread explodeZombies(); break;
                case 5: self thread headlessZombies(); break;
                case 6: self thread zombieIgnoreMe(); break;
                case 7: self thread launchAllZombies(); break;
            }
            break;

        case "teleport":
            switch(option)
            {
                case 0: self thread teleportToSpawn(); break;
                case 1: self thread teleportToCrosshair(); break;
                case 2: self thread savePosition(); break;
                case 3: self thread loadPosition(); break;
                case 4: self thread teleportToPAP(); break;
            }
            break;

        case "troll":
            switch(option)
            {
                case 0: self thread toggleExplosiveBullets(); break;
                case 1: self thread toggleTeleportGun(); break;
                case 2: self thread toggleSuperJump(); break;
                case 3: self thread teleportToCrosshair(); break;
                case 4: self thread launchAllZombies(); break;
            }
            break;

        case "aimbot":
            switch(option)
            {
                case 0: self thread toggleAimbot(); break;
                case 1: break; // slider
                case 2: self thread toggleAimHead(); break;
                case 3: self thread toggleAimVisible(); break;
                case 4: self thread toggleAimPunch(); break;
            }
            break;

        case "stats":
            switch(option)
            {
                case 0: self thread setCustomKills(); break;
                case 1: self thread setCustomHeadshots(); break;
                case 2: self thread setCustomDowns(); break;
                case 3: self thread setCustomRevives(); break;
                case 4: self thread maxAllStats(); break;
                case 5: self thread resetAllStats(); break;
            }
            break;

        case "round":
            switch(option)
            {
                case 0: self thread setRound(10); break;
                case 1: self thread setRound(20); break;
                case 2: self thread setRound(50); break;
                case 3: self thread setRound(100); break;
                case 4: self thread setRound(255); break;
                case 5: self thread nextRound(); break;
                case 6: self thread previousRound(); break;
                case 7: self thread pauseRound(); break;
            }
            break;

        case "visual":
            switch(option)
            {
                case 0: self thread toggleThirdPerson(); break;
                case 1: self thread toggleNightVision(); break;
                case 2: break; // slider
                case 3: self thread toggleLaserSight(); break;
                case 4: self thread toggleFullbright(); break;
            }
            break;

        case "ee":
            switch(option)
            {
                case 0: self thread completeAllEE(); break;
                case 1: self thread giveNavCard(); break;
                case 2: self thread unlockAllMusic(); break;
                case 3: self thread skipEEStep(); break;
                case 4: self thread completeMainQuest(); break;
            }
            break;

        case "online_players":
            players = level.players;
            if(option < players.size)
            {
                self.menu.selectedPlayer = players[option];
                self.menu.previousMenu = "online_players";
                self.menu.currentMenu = "online_player_options";
                self.menu.currentOption = 0;
                self.menu.scrollOffset = 0;
                self thread displayMenu();
            }
            return;

        case "online_player_options":
            switch(option)
            {
                case 0: self thread teleportToPlayer(); break;
                case 1: self thread teleportPlayerToMe(); break;
                case 2: self thread givePlayerGod(); break;
                case 3: self thread takePlayerGod(); break;
                case 4: self thread givePlayerPoints(); break;
                case 5: self thread givePlayerAllPerks(); break;
                case 6: self thread givePlayerAllWeapons(); break;
                case 7: self thread killPlayer(); break;
                case 8: self thread freezePlayer(); break;
                case 9: self thread blindPlayer(); break;
                case 10: self thread launchPlayer(); break;
            }
            break;
    }

    // live update so [on]/[off] and slider labels refresh immediately
    self thread refreshMenu();
}

getMenuTitle()
{
    switch(self.menu.currentMenu)
    {
        case "main": return "main menu";
        case "player": return "player options";
        case "perks": return "perk options";
        case "troll": return "troll menu";
        case "aimbot": return "aimbot";
        case "weapons": return "weapon options";
        case "powerups": return "powerup options";
        case "zombie": return "zombie options";
        case "teleport": return "teleport options";
        case "stats": return "stats options";
        case "ee": return "easter egg";
        case "round": return "round options";
        case "visual": return "visual options";
        case "online_players": return "online players";
        case "online_player_options":
            if(isDefined(self.menu.selectedPlayer))
                return self toLowerString(self.menu.selectedPlayer.name);
            return "player options";
    }
    return "";
}

getMenuOptions()
{
    switch(self.menu.currentMenu)
    {
        case "main":
            return array("^7player options", "^7weapon options", "^7perk options", "^7powerup options",
                        "^7zombie options", "^7teleport options", "^7troll menu", "^7aimbot",
                        "^7stats options", "^7round options", "^7visual options", "^7easter egg",
                        "^7online players");

        case "player":
            return array("^7god mode: " + self getToggleText(self.godmode),
                        "^7unlimited ammo: " + self getToggleText(self.unlimitedAmmo),
                        "^7max points (50k)",
                        "^7mega points (1m)",
                        "^7level 70",
                        "^7unlock all perks",
                        "^7speed: <^1" + self.menu.sliders.speed + "^7>",
                        "^7jump height: <^1" + self.menu.sliders.jumpHeight + "^7>",
                        "^7invisibility: " + self getToggleText(self.invisible),
                        "^7no fall damage: " + self getToggleText(self.noFallDamage),
                        "^7give riot shield",
                        "^7refill health",
                        "^7suicide");

        case "perks":
            return array("^7juggernog", "^7speed cola", "^7double tap", "^7quick revive",
                        "^7stamin-up", "^7mule kick", "^7phd flopper", "^7deadshot",
                        "^7give all perks");

        case "weapons":
            return array("^7ray gun", "^7ray gun mark 2", "^7thunder gun", "^7sliquifier",
                        "^7blundergat", "^7acid gat", "^7jet gun", "^7staff of ice",
                        "^7staff of fire", "^7staff of wind", "^7staff of lightning",
                        "^7galil", "^7hamr", "^7an-94", "^7rpg",
                        "^7upgrade current weapon", "^7pack-a-punch all", "^7give all weapons",
                        "^7max ammo", "^7take all weapons");

        case "powerups":
            return array("^7nuke", "^7insta kill", "^7double points", "^7max ammo",
                        "^7carpenter", "^7fire sale", "^7bonfire sale", "^7minigun",
                        "^7zombie blood", "^7free perk", "^7bonus points", "^7all powerups");

        case "zombie":
            return array("^7kill all zombies",
                        "^7freeze zombies: " + self getToggleText(level.zombiesFrozen),
                        "^7teleport zombies to me",
                        "^7zombie speed: <^1" + self.menu.sliders.zombieSpeed + "^7>",
                        "^7explode all zombies",
                        "^7headless zombies",
                        "^7zombies ignore me: " + self getToggleText(self.zombieIgnore),
                        "^7launch all zombies");

        case "teleport":
            return array("^7teleport to spawn", "^7teleport to crosshair", "^7save position",
                        "^7load position", "^7teleport to pap");

        case "troll":
            return array("^7explosive bullets: " + self getToggleText(self.explosiveBullets),
                        "^7teleport gun: " + self getToggleText(self.teleportGun),
                        "^7super jump: " + self getToggleText(self.superJump),
                        "^7teleport to crosshair",
                        "^7launch all zombies");

        case "aimbot":
            return array("^7aimbot: " + self getToggleText(self.aimbot),
                        "^7range: <^1" + self.menu.sliders.aimRange + "^7>",
                        "^7lock to head: " + self getToggleText(self.aimHead),
                        "^7visible only: " + self getToggleText(self.aimVisible),
                        "^7auto wallbang: " + self getToggleText(self.aimPunch));

        case "stats":
            return array("^7set kills", "^7set headshots", "^7set downs", "^7set revives",
                        "^7max all stats", "^7reset all stats");

        case "round":
            return array("^7round 10", "^7round 20", "^7round 50", "^7round 100", "^7round 255",
                        "^7next round", "^7previous round", "^7pause round");

        case "visual":
            return array("^7third person: " + self getToggleText(self.thirdPerson),
                        "^7night vision: " + self getToggleText(self.nightVision),
                        "^7fov: <^1" + self.menu.sliders.fov + "^7>",
                        "^7laser sight: " + self getToggleText(self.laserSight),
                        "^7fullbright: " + self getToggleText(self.fullbright));

        case "ee":
            return array("^7complete all ee", "^7give nav card", "^7unlock all music",
                        "^7skip ee step", "^7complete main quest");

        case "online_players":
            options = array();
            players = level.players;
            foreach(player in players)
            {
                if(player == self)
                    options[options.size] = "^7" + self toLowerString(player.name) + " ^1(you)";
                else
                    options[options.size] = "^7" + self toLowerString(player.name);
            }
            return options;

        case "online_player_options":
            if(isDefined(self.menu.selectedPlayer))
            {
                return array("^7teleport to player", "^7teleport player to me", "^7give god mode",
                            "^7take god mode", "^7give 10000 points", "^7give all perks",
                            "^7give all weapons", "^7kill player", "^7freeze player",
                            "^7blind player", "^7launch player");
            }
            return array();
    }
    return array();
}

getToggleText(value)
{
    if(!isDefined(value) || !value)
        return "[^1off^7]";
    return "[^2on^7]";
}

toLowerString(str)
{
    lower = "";
    for(i = 0; i < str.size; i++)
    {
        char = str[i];
        if(char >= "A" && char <= "Z")
        {
            switch(char)
            {
                case "A": lower += "a"; break;
                case "B": lower += "b"; break;
                case "C": lower += "c"; break;
                case "D": lower += "d"; break;
                case "E": lower += "e"; break;
                case "F": lower += "f"; break;
                case "G": lower += "g"; break;
                case "H": lower += "h"; break;
                case "I": lower += "i"; break;
                case "J": lower += "j"; break;
                case "K": lower += "k"; break;
                case "L": lower += "l"; break;
                case "M": lower += "m"; break;
                case "N": lower += "n"; break;
                case "O": lower += "o"; break;
                case "P": lower += "p"; break;
                case "Q": lower += "q"; break;
                case "R": lower += "r"; break;
                case "S": lower += "s"; break;
                case "T": lower += "t"; break;
                case "U": lower += "u"; break;
                case "V": lower += "v"; break;
                case "W": lower += "w"; break;
                case "X": lower += "x"; break;
                case "Y": lower += "y"; break;
                case "Z": lower += "z"; break;
                default: lower += char; break;
            }
        }
        else
        {
            lower += char;
        }
    }
    return lower;
}

// branded on-screen toast (replaces plain chat prints)
wprint(message)
{
    self thread showNotify(message);
}

showNotify(message)
{
    self endon("disconnect");
    self notify("hoq_notify_new");
    self endon("hoq_notify_new");

    // clear any previous toast
    if(isDefined(self.notifyElems))
    {
        foreach(e in self.notifyElems)
            if(isDefined(e))
                e destroy();
    }
    self.notifyElems = [];

    accent = level.hoqColors[level.colorIndex];
    bx = 478;
    by = 24;
    bw = 224;
    bh = 26;

    bar = self createRectangle("LEFT", "TOP", bx, by, bw, bh, (0.10, 0.008, 0.008), "white", 9, 0.9);
    tab = self createRectangle("LEFT", "TOP", bx, by, 4, bh, accent, "white", 10, 1);
    txt = self createText("default", 1.25, "LEFT", "TOP", bx + 14, by + 6, 11, (1, 1, 1), 1, "^1hoq  ^7" + message);

    self.notifyElems = array(bar, tab, txt);

    // slide in from the left while fading up
    foreach(e in self.notifyElems)
    {
        target = e.alpha;
        finalX = e.x;

        e.x = finalX - 18;
        e.alpha = 0;

        e moveOverTime(0.15);
        e.x = finalX;
        e fadeOverTime(0.15);
        e.alpha = target;
    }

    wait 2.2;

    foreach(e in self.notifyElems)
    {
        if(isDefined(e))
        {
            e fadeOverTime(0.4);
            e.alpha = 0;
        }
    }

    wait 0.45;

    foreach(e in self.notifyElems)
        if(isDefined(e))
            e destroy();
    self.notifyElems = [];
}

// Helper functions
createRectangle(align, relative, x, y, width, height, color, shader, sort, alpha)
{
    hud = newClientHudElem(self);
    hud.elemType = "bar";
    hud.width = width;
    hud.height = height;
    hud.align = align;
    hud.relative = relative;
    hud.xOffset = 0;
    hud.yOffset = 0;
    hud.x = x;
    hud.y = y;
    hud.color = color;
    hud setShader(shader, width, height);
    hud.sort = sort;
    hud.alpha = alpha;
    hud.hideWhenInMenu = true;
    return hud;
}

createText(font, fontscale, align, relative, x, y, sort, color, alpha, text)
{
    hud = newClientHudElem(self);
    hud.elemType = "text";
    hud.font = font;
    hud.fontscale = fontscale;
    hud.align = align;
    hud.relative = relative;
    hud.xOffset = 0;
    hud.yOffset = 0;
    hud.x = x;
    hud.y = y;
    hud.sort = sort;
    hud.color = color;
    hud.alpha = alpha;
    hud.hideWhenInMenu = true;
    hud setText(text);
    return hud;
}

// PLAYER OPTIONS

toggleGodMode()
{
    if(!isDefined(self.godmode))
        self.godmode = false;

    self.godmode = !self.godmode;

    if(self.godmode)
    {
        self enableInvulnerability();
        self wprint("god mode: [^2on^7]");
    }
    else
    {
        self disableInvulnerability();
        self wprint("god mode: [^1off^7]");
    }
}

toggleUnlimitedAmmo()
{
    if(!isDefined(self.unlimitedAmmo))
        self.unlimitedAmmo = false;

    self.unlimitedAmmo = !self.unlimitedAmmo;

    if(self.unlimitedAmmo)
    {
        self thread doUnlimitedAmmo();
        self wprint("unlimited ammo: [^2on^7]");
    }
    else
    {
        self notify("stop_unlimited_ammo");
        self wprint("unlimited ammo: [^1off^7]");
    }
}

doUnlimitedAmmo()
{
    self endon("disconnect");
    self endon("stop_unlimited_ammo");

    for(;;)
    {
        currentWeapon = self getCurrentWeapon();

        if(currentWeapon != "none")
        {
            self setWeaponAmmoClip(currentWeapon, weaponClipSize(currentWeapon));
            self giveMaxAmmo(currentWeapon);
        }

        wait 0.05;
    }
}

giveMaxPoints()
{
    self maps\mp\zombies\_zm_score::add_to_player_score(50000);
    self wprint("+50000 points");
}

setLevel70()
{
    self maps\mp\zombies\_zm_stats::set_global_stat("rank", 70);
    self wprint("level set to 70");
}

unlockAllPerks()
{
    perks = array("specialty_armorvest", "specialty_quickrevive", "specialty_fastreload",
                  "specialty_rof", "specialty_longersprint", "specialty_flakjacket",
                  "specialty_additionalprimaryweapon", "specialty_deadshot");

    foreach(perk in perks)
    {
        self maps\mp\zombies\_zm_perks::give_perk(perk);
    }

    self wprint("all perks unlocked");
}

toggleSpeed()
{
    if(!isDefined(self.speedBoost))
        self.speedBoost = false;

    self.speedBoost = !self.speedBoost;

    if(self.speedBoost)
    {
        self setMoveSpeedScale(self.menu.sliders.speed);
        self wprint("speed: ^1" + self.menu.sliders.speed + "x");
    }
    else
    {
        self setMoveSpeedScale(1.0);
        self wprint("speed: normal");
    }
}

toggleJumpHeight()
{
    if(!isDefined(self.jumpBoost))
        self.jumpBoost = false;

    self.jumpBoost = !self.jumpBoost;

    if(self.jumpBoost)
    {
        self setClientDvar("jump_height", self.menu.sliders.jumpHeight);
        self wprint("jump height: ^1" + self.menu.sliders.jumpHeight);
    }
    else
    {
        self setClientDvar("jump_height", 39);
        self wprint("jump height: normal");
    }
}

toggleInvisibility()
{
    if(!isDefined(self.invisible))
        self.invisible = false;

    self.invisible = !self.invisible;

    if(self.invisible)
    {
        self hide();
        self wprint("invisibility: [^2on^7]");
    }
    else
    {
        self show();
        self wprint("invisibility: [^1off^7]");
    }
}

toggleNoFallDamage()
{
    if(!isDefined(self.noFallDamage))
        self.noFallDamage = false;

    self.noFallDamage = !self.noFallDamage;

    if(self.noFallDamage)
    {
        self thread monitorNoFallDamage();
        self wprint("no fall damage: [^2on^7]");
    }
    else
    {
        self notify("stop_nofall");
        self wprint("no fall damage: [^1off^7]");
    }
}

monitorNoFallDamage()
{
    self endon("disconnect");
    self endon("stop_nofall");

    for(;;)
    {
        self.fallDamage = 0;
        wait 0.05;
    }
}

toggleInfiniteSpecialist()
{
    self giveWeapon("riotshield_zm");
    self wprint("riot shield given");
}

suicidePlayer()
{
    self doDamage(self.health + 100, self.origin);
    self wprint("you died");
}

// WEAPON OPTIONS

giveRayGun()
{
    weapon = "ray_gun_zm";
    self giveWeapon(weapon);
    self switchToWeapon(weapon);
    self giveMaxAmmo(weapon);
    self wprint("ray gun given");
}

giveThunderGun()
{
    weapon = "thundergun_zm";
    self giveWeapon(weapon);
    self switchToWeapon(weapon);
    self giveMaxAmmo(weapon);
    self wprint("thunder gun given");
}

giveGalil()
{
    weapon = "galil_zm";
    self giveWeapon(weapon);
    self switchToWeapon(weapon);
    self giveMaxAmmo(weapon);
    self wprint("galil given");
}

giveHamr()
{
    weapon = "hamr_zm";
    self giveWeapon(weapon);
    self switchToWeapon(weapon);
    self giveMaxAmmo(weapon);
    self wprint("hamr given");
}

upgradeWeapons()
{
    weapons = self getWeaponsList();

    foreach(weapon in weapons)
    {
        if(weapon != "none" && !isSubStr(weapon, "knife") && !isSubStr(weapon, "grenade"))
        {
            upgraded = maps\mp\zombies\_zm_weapons::get_upgrade_weapon(weapon);

            if(isDefined(upgraded) && upgraded != weapon)
            {
                self takeWeapon(weapon);
                self giveWeapon(upgraded);
                self giveMaxAmmo(upgraded);
            }
        }
    }

    self wprint("weapons upgraded");
}

giveAllWeapons()
{
    weapons = array("ray_gun_zm", "galil_zm", "hamr_zm", "dsr50_zm", "ballista_zm",
                   "scar_zm", "mg08_zm", "pdw57_zm", "m1911_zm");

    foreach(weapon in weapons)
    {
        self giveWeapon(weapon);
        self giveMaxAmmo(weapon);
    }

    self wprint("all weapons given");
}

giveRPG()
{
    weapon = "usrpg_zm";
    self giveWeapon(weapon);
    self switchToWeapon(weapon);
    self giveMaxAmmo(weapon);
    self wprint("rpg given");
}

giveStaffIce()
{
    weapon = "staff_water_zm";
    self giveWeapon(weapon);
    self switchToWeapon(weapon);
    self giveMaxAmmo(weapon);
    self wprint("ice staff given");
}

giveStaffFire()
{
    weapon = "staff_fire_zm";
    self giveWeapon(weapon);
    self switchToWeapon(weapon);
    self giveMaxAmmo(weapon);
    self wprint("fire staff given");
}

giveStaffWind()
{
    weapon = "staff_air_zm";
    self giveWeapon(weapon);
    self switchToWeapon(weapon);
    self giveMaxAmmo(weapon);
    self wprint("wind staff given");
}

giveStaffLightning()
{
    weapon = "staff_lightning_zm";
    self giveWeapon(weapon);
    self switchToWeapon(weapon);
    self giveMaxAmmo(weapon);
    self wprint("lightning staff given");
}

papAllWeapons()
{
    weapons = self getWeaponsList();

    foreach(weapon in weapons)
    {
        if(weapon != "none" && !isSubStr(weapon, "knife") && !isSubStr(weapon, "grenade"))
        {
            upgraded = maps\mp\zombies\_zm_weapons::get_upgrade_weapon(weapon);

            if(isDefined(upgraded) && upgraded != weapon)
            {
                self takeWeapon(weapon);
                self giveWeapon(upgraded);
                self giveMaxAmmo(upgraded);
            }
        }
    }

    self wprint("all weapons pap'd");
}

// POWERUP OPTIONS

spawnPowerup(powerup)
{
    origin = self.origin + (0, 0, 40);
    forward = anglesToForward(self.angles);
    origin = origin + (forward * 100);

    level thread maps\mp\zombies\_zm_powerups::specific_powerup_drop(powerup, origin);

    self wprint(powerup + " spawned");
}

spawnAllPowerups()
{
    powerups = array("nuke", "insta_kill", "double_points", "carpenter", "full_ammo", "fire_sale");
    origin = self.origin + (0, 0, 40);

    foreach(i, powerup in powerups)
    {
        forward = anglesToForward(self.angles);
        spawnPos = origin + (forward * (100 + (i * 50)));
        level thread maps\mp\zombies\_zm_powerups::specific_powerup_drop(powerup, spawnPos);
    }

    self wprint("all powerups spawned");
}

// ZOMBIE OPTIONS

killAllZombies()
{
    zombies = getAIArray(level.zombie_team);

    foreach(zombie in zombies)
    {
        zombie doDamage(zombie.health + 100, zombie.origin);
    }

    self wprint("all zombies killed");
}

freezeZombies()
{
    if(!isDefined(level.zombiesFrozen))
        level.zombiesFrozen = false;

    level.zombiesFrozen = !level.zombiesFrozen;

    zombies = getAIArray(level.zombie_team);

    if(level.zombiesFrozen)
    {
        foreach(zombie in zombies)
        {
            zombie freezeControls(true);
        }
        self wprint("zombies: [^2frozen^7]");
    }
    else
    {
        foreach(zombie in zombies)
        {
            zombie freezeControls(false);
        }
        self wprint("zombies: [^1unfrozen^7]");
    }
}

teleportZombies()
{
    zombies = getAIArray(level.zombie_team);

    foreach(zombie in zombies)
    {
        zombie forceTeleport(self.origin + (0, 0, 20));
    }

    self wprint("zombies teleported to you");
}

changeZombieSpeed()
{
    if(!isDefined(level.zombieSpeedMultiplier))
        level.zombieSpeedMultiplier = 1;

    level.zombieSpeedMultiplier++;

    if(level.zombieSpeedMultiplier > 3)
        level.zombieSpeedMultiplier = 1;

    zombies = getAIArray(level.zombie_team);

    foreach(zombie in zombies)
    {
        zombie setMoveSpeedScale(level.zombieSpeedMultiplier);
    }

    self wprint("zombie speed: ^1" + level.zombieSpeedMultiplier + "x");
}

headlessZombies()
{
    zombies = getAIArray(level.zombie_team);

    foreach(zombie in zombies)
    {
        zombie doDamage(zombie.health + 666, zombie.origin + (0, 0, 60), self, self, "head");
    }

    self wprint("zombies decapitated");
}

zombieIgnoreMe()
{
    if(!isDefined(self.zombieIgnore))
        self.zombieIgnore = false;

    self.zombieIgnore = !self.zombieIgnore;

    if(self.zombieIgnore)
    {
        self.ignoreme = true;
        self wprint("zombies ignore: [^2on^7]");
    }
    else
    {
        self.ignoreme = false;
        self wprint("zombies ignore: [^1off^7]");
    }
}

// TELEPORT OPTIONS

teleportToSpawn()
{
    spawns = level.spawn_points;

    if(isDefined(spawns) && spawns.size > 0)
    {
        self setOrigin(spawns[0].origin);
        self setPlayerAngles(spawns[0].angles);
        self wprint("teleported to spawn");
    }
    else
    {
        self wprint("could not find spawn point");
    }
}

teleportToPAP()
{
    // Map-specific, adjust coordinates for each map
    pap_origin = (0, 0, 0);

    if(isDefined(level.pap_triggers) && level.pap_triggers.size > 0)
    {
        pap_origin = level.pap_triggers[0].origin;
        self setOrigin(pap_origin);
        self wprint("teleported to pap");
    }
    else
    {
        self wprint("could not find pap location");
    }
}

teleportToMyPosition()
{
    if(!isDefined(self.savedPosition))
    {
        self.savedPosition = self.origin;
        self.savedAngles = self.angles;
        self wprint("position saved");
    }
    else
    {
        self setOrigin(self.savedPosition);
        self setPlayerAngles(self.savedAngles);
        self wprint("teleported to saved position");
    }
}

// STATS OPTIONS

setCustomKills()
{
    self maps\mp\zombies\_zm_stats::increment_client_stat("kills", 1000);
    self wprint("+1000 kills added");
}

setCustomHeadshots()
{
    self maps\mp\zombies\_zm_stats::increment_client_stat("headshots", 500);
    self wprint("+500 headshots added");
}

setCustomDowns()
{
    self maps\mp\zombies\_zm_stats::increment_client_stat("downs", 0);
    self wprint("downs reset");
}

setCustomRevives()
{
    self maps\mp\zombies\_zm_stats::increment_client_stat("revives", 100);
    self wprint("+100 revives added");
}

maxAllStats()
{
    self maps\mp\zombies\_zm_stats::set_global_stat("kills", 999999);
    self maps\mp\zombies\_zm_stats::set_global_stat("headshots", 999999);
    self maps\mp\zombies\_zm_stats::set_global_stat("revives", 999999);
    self maps\mp\zombies\_zm_stats::set_global_stat("rank", 70);
    self wprint("all stats maxed");
}

resetAllStats()
{
    self maps\mp\zombies\_zm_stats::set_global_stat("kills", 0);
    self maps\mp\zombies\_zm_stats::set_global_stat("headshots", 0);
    self maps\mp\zombies\_zm_stats::set_global_stat("revives", 0);
    self maps\mp\zombies\_zm_stats::set_global_stat("downs", 0);
    self wprint("all stats reset");
}

// EASTER EGG OPTIONS

completeAllEE()
{
    level notify("end_game");
    self wprint("easter egg completed");
}

giveNavCard()
{
    self giveWeapon("t6_wpn_zmb_navcard");
    self wprint("nav card given");
}

unlockAllMusic()
{
    level notify("sndMusicKill");
    self wprint("music unlocked");
}

skipEEStep()
{
    if(isDefined(level.zombie_vars) && isDefined(level.zombie_vars["zombie_powerup_fire_sale_time"]))
    {
        level.zombie_vars["zombie_powerup_fire_sale_time"] = 999;
    }
    self wprint("ee step skipped");
}

completeMainQuest()
{
    level.sq_complete = 1;
    self wprint("main quest complete");
}

// ROUND OPTIONS

setRound(round)
{
    level.round_number = round - 1;
    level notify("end_of_round");
    self wprint("round set to ^1" + round);
}

nextRound()
{
    level.round_number++;
    level notify("end_of_round");
    self wprint("next round");
}

previousRound()
{
    if(level.round_number > 1)
    {
        level.round_number -= 2;
        level notify("end_of_round");
        self wprint("previous round");
    }
}

pauseRound()
{
    if(!isDefined(level.roundPaused))
        level.roundPaused = false;

    level.roundPaused = !level.roundPaused;

    if(level.roundPaused)
    {
        level notify("pause_round");
        self wprint("round: [^2paused^7]");
    }
    else
    {
        level notify("unpause_round");
        self wprint("round: [^1unpaused^7]");
    }
}

// VISUAL OPTIONS

toggleThirdPerson()
{
    if(!isDefined(self.thirdPerson))
        self.thirdPerson = false;

    self.thirdPerson = !self.thirdPerson;

    if(self.thirdPerson)
    {
        self setClientDvar("cg_thirdPerson", "1");
        self wprint("third person: [^2on^7]");
    }
    else
    {
        self setClientDvar("cg_thirdPerson", "0");
        self wprint("third person: [^1off^7]");
    }
}

toggleNightVision()
{
    if(!isDefined(self.nightVision))
        self.nightVision = false;

    self.nightVision = !self.nightVision;

    if(self.nightVision)
    {
        self setClientDvar("r_enablenightvision", "1");
        self wprint("night vision: [^2on^7]");
    }
    else
    {
        self setClientDvar("r_enablenightvision", "0");
        self wprint("night vision: [^1off^7]");
    }
}

toggleRainbowGun()
{
    if(!isDefined(self.rainbowGun))
        self.rainbowGun = false;

    self.rainbowGun = !self.rainbowGun;

    if(self.rainbowGun)
    {
        self thread doRainbowGun();
        self wprint("rainbow gun: [^2on^7]");
    }
    else
    {
        self notify("stop_rainbow_gun");
        self wprint("rainbow gun: [^1off^7]");
    }
}

doRainbowGun()
{
    self endon("disconnect");
    self endon("stop_rainbow_gun");

    for(;;)
    {
        currentWeapon = self getCurrentWeapon();
        if(currentWeapon != "none")
        {
            // Rainbow effect placeholder
        }
        wait 0.15;
    }
}

toggleLaserSight()
{
    if(!isDefined(self.laserSight))
        self.laserSight = false;

    self.laserSight = !self.laserSight;

    if(self.laserSight)
    {
        self setClientDvar("cg_laserForceOn", "1");
        self wprint("laser sight: [^2on^7]");
    }
    else
    {
        self setClientDvar("cg_laserForceOn", "0");
        self wprint("laser sight: [^1off^7]");
    }
}

// ONLINE PLAYER OPTIONS

teleportToPlayer()
{
    if(isDefined(self.menu.selectedPlayer))
    {
        self setOrigin(self.menu.selectedPlayer.origin);
        self wprint("teleported to " + self toLowerString(self.menu.selectedPlayer.name));
    }
}

teleportPlayerToMe()
{
    if(isDefined(self.menu.selectedPlayer))
    {
        self.menu.selectedPlayer setOrigin(self.origin);
        self wprint("teleported " + self toLowerString(self.menu.selectedPlayer.name) + " to you");
        self.menu.selectedPlayer wprint("you were teleported");
    }
}

givePlayerGod()
{
    if(isDefined(self.menu.selectedPlayer))
    {
        self.menu.selectedPlayer enableInvulnerability();
        self wprint("gave god mode to " + self toLowerString(self.menu.selectedPlayer.name));
        self.menu.selectedPlayer wprint("god mode: [^2on^7]");
    }
}

takePlayerGod()
{
    if(isDefined(self.menu.selectedPlayer))
    {
        self.menu.selectedPlayer disableInvulnerability();
        self wprint("removed god mode from " + self toLowerString(self.menu.selectedPlayer.name));
        self.menu.selectedPlayer wprint("god mode: [^1off^7]");
    }
}

givePlayerPoints()
{
    if(isDefined(self.menu.selectedPlayer))
    {
        self.menu.selectedPlayer maps\mp\zombies\_zm_score::add_to_player_score(10000);
        self wprint("gave 10000 points to " + self toLowerString(self.menu.selectedPlayer.name));
        self.menu.selectedPlayer wprint("+10000 points");
    }
}

takePlayerPoints()
{
    if(isDefined(self.menu.selectedPlayer))
    {
        self.menu.selectedPlayer maps\mp\zombies\_zm_score::minus_to_player_score(10000);
        self wprint("took 10000 points from " + self toLowerString(self.menu.selectedPlayer.name));
        self.menu.selectedPlayer wprint("-10000 points");
    }
}

killPlayer()
{
    if(isDefined(self.menu.selectedPlayer))
    {
        self.menu.selectedPlayer doDamage(self.menu.selectedPlayer.health + 100, self.menu.selectedPlayer.origin);
        self wprint("killed " + self toLowerString(self.menu.selectedPlayer.name));
        self.menu.selectedPlayer wprint("you were killed");
    }
}

freezePlayer()
{
    if(isDefined(self.menu.selectedPlayer))
    {
        if(!isDefined(self.menu.selectedPlayer.frozen) || !self.menu.selectedPlayer.frozen)
        {
            self.menu.selectedPlayer freezeControls(true);
            self.menu.selectedPlayer.frozen = true;
            self wprint("froze " + self toLowerString(self.menu.selectedPlayer.name));
            self.menu.selectedPlayer wprint("you are [^2frozen^7]");
        }
        else
        {
            self.menu.selectedPlayer freezeControls(false);
            self.menu.selectedPlayer.frozen = false;
            self wprint("unfroze " + self toLowerString(self.menu.selectedPlayer.name));
            self.menu.selectedPlayer wprint("you are [^1unfrozen^7]");
        }
    }
}

blindPlayer()
{
    if(isDefined(self.menu.selectedPlayer))
    {
        self.menu.selectedPlayer shellShock("concussion_grenade_mp", 10);
        self wprint("blinded " + self toLowerString(self.menu.selectedPlayer.name));
        self.menu.selectedPlayer wprint("you are blinded");
    }
}

launchPlayer()
{
    if(isDefined(self.menu.selectedPlayer))
    {
        self.menu.selectedPlayer setOrigin(self.menu.selectedPlayer.origin + (0, 0, 500));
        self wprint("launched " + self toLowerString(self.menu.selectedPlayer.name));
        self.menu.selectedPlayer wprint("you were launched");
    }
}

givePlayerAllPerks()
{
    if(!isDefined(self.menu.selectedPlayer))
        return;

    perks = array("specialty_armorvest", "specialty_quickrevive", "specialty_fastreload",
                  "specialty_rof", "specialty_longersprint", "specialty_flakjacket",
                  "specialty_additionalprimaryweapon", "specialty_deadshot");

    foreach(perk in perks)
        self.menu.selectedPlayer maps\mp\zombies\_zm_perks::give_perk(perk);

    self wprint("gave all perks to " + self toLowerString(self.menu.selectedPlayer.name));
    self.menu.selectedPlayer wprint("all perks given");
}

givePlayerAllWeapons()
{
    if(!isDefined(self.menu.selectedPlayer))
        return;

    weapons = array("ray_gun_zm", "ray_gun_mark2_zm", "galil_zm", "hamr_zm", "an94_zm", "dsr50_zm");

    foreach(weapon in weapons)
    {
        self.menu.selectedPlayer giveWeapon(weapon);
        self.menu.selectedPlayer giveMaxAmmo(weapon);
    }

    self wprint("gave weapons to " + self toLowerString(self.menu.selectedPlayer.name));
    self.menu.selectedPlayer wprint("weapons given");
}

// EXTRA PLAYER

megaPoints()
{
    self maps\mp\zombies\_zm_score::add_to_player_score(1000000);
    self wprint("+1,000,000 points");
}

refillHealth()
{
    if(isDefined(self.maxHealth) && self.maxHealth > 100)
        self.health = self.maxHealth;
    else
        self.health = 100;

    self wprint("health refilled");
}

// PERKS

givePerkNamed(perk, name)
{
    self maps\mp\zombies\_zm_perks::give_perk(perk);
    self wprint(name + " given");
}

// EXTRA WEAPONS

giveZmWeapon(weapon)
{
    self giveWeapon(weapon);
    self switchToWeapon(weapon);
    self giveMaxAmmo(weapon);
    self wprint(weapon + " given");
}

maxAmmoCurrent()
{
    weapon = self getCurrentWeapon();
    if(weapon != "none")
    {
        self giveMaxAmmo(weapon);
        self setWeaponAmmoClip(weapon, weaponClipSize(weapon));
        self wprint("max ammo");
    }
}

takeAllWeapons()
{
    weapons = self getWeaponsList();
    foreach(weapon in weapons)
        self takeWeapon(weapon);

    self wprint("weapons cleared");
}

// EXTRA ZOMBIE

explodeZombies()
{
    zombies = getAIArray(level.zombie_team);
    foreach(zombie in zombies)
        zombie doDamage(zombie.health + 1000, zombie.origin, self, self, "MOD_GRENADE_SPLASH");

    self wprint("zombies exploded");
}

launchAllZombies()
{
    self endon("disconnect");

    zombies = getAIArray(level.zombie_team);

    if(zombies.size == 0)
    {
        self wprint("no zombies around");
        return;
    }

    // Living AI are pinned to the nav mesh, so setOrigin just snaps them back
    // to the ground. Kill + ragdoll them so they become physics objects first,
    // then hit those spots with an impulse next frame to fling the bodies.
    origins = [];
    foreach(zombie in zombies)
    {
        if(!isDefined(zombie))
            continue;

        origins[origins.size] = zombie.origin;
        zombie doDamage(zombie.health + 1000, zombie.origin, self, self);

        if(isDefined(zombie))
            zombie startRagdoll();
    }

    wait 0.05;

    foreach(origin in origins)
        PhysicsExplosionSphere(origin + (0, 0, -16), 250, 150, 8);

    self wprint("launched " + origins.size + " zombies");
}

// TELEPORT / TROLL

teleportToCrosshair()
{
    eye = self getEye();
    forward = anglesToForward(self getPlayerAngles());
    end = eye + (forward * 100000);
    trace = bulletTrace(eye, end, false, self);
    self setOrigin(trace["position"] + (0, 0, 12));
    self wprint("teleported to crosshair");
}

savePosition()
{
    self.savedPosition = self.origin;
    self.savedAngles = self.angles;
    self wprint("position saved");
}

loadPosition()
{
    if(isDefined(self.savedPosition))
    {
        self setOrigin(self.savedPosition);
        self setPlayerAngles(self.savedAngles);
        self wprint("teleported to saved position");
    }
    else
        self wprint("no position saved");
}

toggleExplosiveBullets()
{
    if(!isDefined(self.explosiveBullets))
        self.explosiveBullets = false;

    self.explosiveBullets = !self.explosiveBullets;

    if(self.explosiveBullets)
    {
        self thread doExplosiveBullets();
        self wprint("explosive bullets: [^2on^7]");
    }
    else
    {
        self notify("stop_explosive_bullets");
        self wprint("explosive bullets: [^1off^7]");
    }
}

doExplosiveBullets()
{
    self endon("disconnect");
    self endon("stop_explosive_bullets");

    for(;;)
    {
        self waittill("weapon_fired");

        eye = self getEye();
        forward = anglesToForward(self getPlayerAngles());
        end = eye + (forward * 100000);
        trace = bulletTrace(eye, end, false, self);
        RadiusDamage(trace["position"], 150, 1500, 800, self);
    }
}

toggleTeleportGun()
{
    if(!isDefined(self.teleportGun))
        self.teleportGun = false;

    self.teleportGun = !self.teleportGun;

    if(self.teleportGun)
    {
        self thread doTeleportGun();
        self wprint("teleport gun: [^2on^7]");
    }
    else
    {
        self notify("stop_teleport_gun");
        self wprint("teleport gun: [^1off^7]");
    }
}

doTeleportGun()
{
    self endon("disconnect");
    self endon("stop_teleport_gun");

    for(;;)
    {
        self waittill("weapon_fired");

        eye = self getEye();
        forward = anglesToForward(self getPlayerAngles());
        end = eye + (forward * 100000);
        trace = bulletTrace(eye, end, false, self);
        self setOrigin(trace["position"] + (0, 0, 12));
    }
}

toggleSuperJump()
{
    if(!isDefined(self.superJump))
        self.superJump = false;

    self.superJump = !self.superJump;

    if(self.superJump)
    {
        self setClientDvar("jump_height", 512);
        self wprint("super jump: [^2on^7]");
    }
    else
    {
        self setClientDvar("jump_height", 39);
        self wprint("super jump: [^1off^7]");
    }
}

// AIMBOT

toggleAimbot()
{
    if(!isDefined(self.aimbot))
        self.aimbot = false;

    self.aimbot = !self.aimbot;

    if(self.aimbot)
    {
        self thread doAimbot();
        self wprint("aimbot: [^2on^7]");
    }
    else
    {
        self notify("stop_aimbot");
        self wprint("aimbot: [^1off^7]");
    }
}

toggleAimHead()
{
    if(!isDefined(self.aimHead))
        self.aimHead = false;

    self.aimHead = !self.aimHead;

    if(self.aimHead)
        self wprint("lock to head: [^2on^7]");
    else
        self wprint("lock to torso");
}

toggleAimVisible()
{
    if(!isDefined(self.aimVisible))
        self.aimVisible = false;

    self.aimVisible = !self.aimVisible;

    if(self.aimVisible)
        self wprint("visible only: [^2on^7]");
    else
        self wprint("visible only: [^1off^7] ^7(locks through walls)");
}

toggleAimPunch()
{
    if(!isDefined(self.aimPunch))
        self.aimPunch = false;

    self.aimPunch = !self.aimPunch;

    if(self.aimPunch)
        self wprint("auto wallbang: [^2on^7]");
    else
        self wprint("auto wallbang: [^1off^7]");
}

// Picks the closest zombie inside the range slider, optionally requiring line
// of sight, and snaps the view onto it.
doAimbot()
{
    self endon("disconnect");
    self endon("stop_aimbot");

    for(;;)
    {
        spot = self getAimbotTarget();

        if(isDefined(spot))
        {
            self setPlayerAngles(vectorToAngles(spot - self getEye()));

            // wallbang: damage whatever we're locked onto even without a clear shot
            if(isDefined(self.aimPunch) && self.aimPunch && self attackButtonPressed())
                RadiusDamage(spot, 24, 400, 400, self);
        }

        wait 0.05;
    }
}

getAimbotTarget()
{
    zombies = getAIArray(level.zombie_team);
    best = undefined;
    bestDist = self.menu.sliders.aimRange;

    foreach(zombie in zombies)
    {
        if(!isDefined(zombie) || !isAlive(zombie))
            continue;

        dist = distance(self.origin, zombie.origin);
        if(dist > bestDist)
            continue;

        if(isDefined(self.aimHead) && self.aimHead)
            spot = zombie getTagOrigin("j_head");
        else
            spot = zombie.origin + (0, 0, 40);

        if(!isDefined(spot))
            continue;

        if(isDefined(self.aimVisible) && self.aimVisible)
        {
            if(!bulletTracePassed(self getEye(), spot, false, self))
                continue;
        }

        best = spot;
        bestDist = dist;   // keep narrowing so we end up with the nearest
    }

    return best;
}

// EXTRA VISUAL

toggleFullbright()
{
    if(!isDefined(self.fullbright))
        self.fullbright = false;

    self.fullbright = !self.fullbright;

    if(self.fullbright)
    {
        self setClientDvar("r_fullbright", "1");
        self wprint("fullbright: [^2on^7]");
    }
    else
    {
        self setClientDvar("r_fullbright", "0");
        self wprint("fullbright: [^1off^7]");
    }
}
