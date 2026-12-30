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
    SELECT       : [X] use        (on a slider: back to normal)
    BACK         : [knife] melee
    ADJUST       : [dpad left] / [dpad right]  on slider rows

    Adding an option: one line in menuRows(). See row(), toggle(), slider(), link().
*/

init()
{
    foreach(shader in strTok("white gradient gradient_fadein specialty_instakill_zombies specialty_doublepoints_zombies specialty_firesale_zombies", " "))
        precacheShader(shader);

    // registered now so recycleText() never clears them
    precacheString(&"round  ^7");
    precacheString(&"alive  ^7");
    precacheString(&"to come  ^7");

    // Optional logo in the title bar. T6 cannot add new materials - a custom
    // image has to REPLACE an existing game texture, and it is client-side only
    // (other players still see the original). See README for the conversion.
    level.hoqLogo = "";     // e.g. "menu_camo_mtx_beast_32"

    if(level.hoqLogo != "")
        precacheShader(level.hoqLogo);

    // these outlive a match, the options that change them do not
    foreach(pair in strTok("jump_height 39,g_ai 1,bg_fallDamageMinHeight 128,bg_fallDamageMaxHeight 300,bg_gravity 800,phys_gravity -800,timescale 1,player_meleeRange 55,perk_weapRateMultiplier 0.75,perk_weapReloadMultiplier 0.5,perk_weapSpreadMultiplier 0.65,zombie_unlock_all 0,cg_drawGun 1,r_fog 1,r_fullbright 0,cg_gun_x 0,cg_gun_y 0,cg_gun_z 0,cg_thirdPersonRange 120,cg_thirdPersonAngle 0", ","))
    {
        dvar = strTok(pair, " ");
        setDvar(dvar[0], dvar[1]);
    }

    level thread onPlayerConnect();
}

onPlayerConnect()
{
    for(;;)
    {
        level waittill("connected", player);

        // host only: player 0 hosts a private match, a dedicated server has no host.
        // anyone else gets the menu from the host, in players
        if(getDvar("dedicated") != "listen server" || player getEntityNumber() != 0)
            continue;

        player giveMenu(true);
    }
}

giveMenu(host)
{
    self.menu = spawnStruct();
    self.menu.host = host;
    self.menu.open = false;
    self.menu.page = "main";
    self.menu.cursor = [];
    self.menu.hud = [];

    if(!isDefined(self.hoqOn))
    {
        self.hoqOn = [];
        self.hoqOn["aimHead"] = true;
        self.hoqOn["aimVisible"] = true;
        self.hoqVal = [];
        if(host)
            self.hoqVal["normalFov"] = getDvarInt("cg_fov");
    }

    self thread menuMonitor();
    self thread onPlayerSpawned();
    self thread watchShots();
    self thread welcome();
}

takeMenu()
{
    self notify("menu_taken");
    self destroyMenu();
    self.menu = undefined;
}

welcome()
{
    self endon("disconnect");

    flag_wait("initial_blackscreen_passed"); // nobody sees it behind the loading screen
    wait 1;
    self iprintln("^1> ^7holdonquietly menu ^1loaded");
    wait 0.5;
    self iprintln("^7by ^1dwindles");
    wait 0.5;
    self iprintln("^7open with [{+actionslot 1}] ^1+ ^7[{+melee}]");
}

onPlayerSpawned()
{
    self endon("disconnect");
    self endon("menu_taken");

    for(;;)
    {
        self waittill("spawned_player");
        wait 0.15; // the loadout resets move speed

        if(!isDefined(self.spawnOrigin))
            self.spawnOrigin = self.origin;

        if(self isOn("god"))
            self enableInvulnerability();
        if(self isOn("invisible"))
            self hide();
        if(self isOn("sprint"))
            self setPerk("specialty_unlimitedsprint");
        if(isDefined(self.hoqVal["speed"]))
            self setMoveSpeedScale(self.hoqVal["speed"] / 100);
    }
}

// OPTION STATE - self is a player, or level for options that change the whole match

isOn(key)
{
    return isDefined(self.hoqOn) && isDefined(self.hoqOn[key]) && self.hoqOn[key];
}

value(key, normal)
{
    if(isDefined(self.hoqVal) && isDefined(self.hoqVal[key]))
        return self.hoqVal[key];
    return normal;
}

// ROW BUILDERS

row(label, desc, func, arg)
{
    r = spawnStruct();
    r.label = label;
    r.desc = desc;
    r.func = func;
    r.arg = arg;
    r.kind = "action";
    self.menu.rows[self.menu.rows.size] = r;
    return r;
}

link(label, desc, page, arg)
{
    r = self row(label, desc, undefined, arg);
    r.kind = "link";
    r.page = page;
    return r;
}

// func gets (on, key). without func the option is only a flag other code reads
toggle(label, desc, key, func, world)
{
    r = self row(label, desc, func, key);
    r.kind = "toggle";
    r.owner = self;
    if(isDefined(world))
        r.owner = level;
    r.on = r.owner isOn(key);
    return r;
}

// func gets (value, key)
slider(label, desc, key, normal, low, high, step, func, world)
{
    r = self row(label, desc, func, key);
    r.kind = "slider";
    r.owner = self;
    if(isDefined(world))
        r.owner = level;
    r.normal = normal;
    r.low = low;
    r.high = high;
    r.step = step;
    r.value = r.owner value(key, normal);
    return r;
}

menuRows()
{
    self.menu.rows = [];

    switch(self.menu.page)
    {
        case "main":
            self link("player", "god mode, speed, flying, points", "player");
            self link("weapons", "every gun on this map, camos, upgrades", "weapons");
            self link("gun effects", "change what your gun does when it fires", "effects");
            self link("perks", "turn each perk on or off", "perks");
            self link("powerups", "drop them, or make every kill drop one", "powerups");
            self link("zombies", "kill, freeze, move or slow them", "zombies");
            self link("teleport", "machines, the box, saved spots", "teleport");
            self link("aimbot", "locks your aim onto the nearest zombie", "aimbot");
            self link("fun", "rockets, clones, jetpack", "fun");
            self link("screen", "camera, gun position, fog", "screen");
            self link("stats", "kills, headshots, downs, revives", "stats");
            if(self.menu.host)
            {
                self link("map", "power, doors, buildables, the box", "map");
                self link("world", "gravity and game speed", "world");
                self link("rounds", "skip, pause or restart", "rounds");
                self link("players", "give things to people, or share the menu", "players");
            }
            break;

        case "player":
            self toggle("god mode", "nothing can hurt you", "god", ::setGod);
            self toggle("unlimited ammo", "clip and reserve stay full", "ammo", ::setAmmo);
            self toggle("one hit kills", "anything you shoot dies.\nbosses may still take more", "instakill", ::setInstakill);
            self slider("speed", "how fast you move, in percent", "speed", 100, 50, 500, 25, ::setSpeed);
            self slider("jump height", "for everyone in the match", "jump_height", 39, 39, 999, 40, ::setWorldDvar, true);
            self toggle("double jump", "press jump again in the air", "doublejump", ::setDoubleJump);
            self toggle("fly", "move to fly where you look.\nhold sprint to go faster", "fly", ::setFly);
            self toggle("unlimited sprint", "never get tired", "sprint", ::setSprint);
            self toggle("no fall damage", "for everyone in the match", "nofall", ::setNoFall, true);
            self slider("knife reach", "for everyone in the match", "player_meleeRange", 55, 55, 1000, 45, ::setWorldDvar, true);
            self slider("max health", "juggernog and going down reset this", "health", 100, 100, 5000, 100, ::setHealth);
            self row("refill health", "back to full", ::refillHealth);
            self row("revive me", "gets you up if you are down", ::reviveSelf);
            self toggle("invisible", "other players cannot see you", "invisible", ::setInvisible);
            self toggle("zombies ignore me", "they go for someone else, or just stand there", "ignore", ::setIgnore);
            self row("+1,000 points", "spend it on whatever", ::addPoints, 1000);
            self row("+50,000 points", "enough for most of the map", ::addPoints, 50000);
            self row("+1,000,000 points", "you will not run out", ::addPoints, 1000000);
            self row("lose all points", "back to zero", ::losePoints);
            self row("suicide", "you go down", ::suicidePlayer);
            break;

        case "weapons":
            foreach(group in strTok("wonder weapons,pistols,smgs,rifles,shotguns,machine guns,launchers,equipment", ","))
                if(gunsIn(group).size)
                    self link(group, gunsIn(group).size + " on this map", "guns", group);
            self toggle("give them upgraded", "guns you pick come pack-a-punched", "upgraded");
            self row("give all weapons", "a handful of the best, on top of yours", ::giveAllWeapons);
            self row("upgrade this gun", "pack-a-punch what you are holding", ::upgradeCurrent);
            self row("downgrade this gun", "undo pack-a-punch", ::downgradeCurrent);
            self row("upgrade all my guns", "pack-a-punch everything you carry", ::papAllWeapons);
            self slider("camo", "for the gun you are holding", "camo", 0, 0, 45, 1, ::setCamo);
            self row("fill this gun", "clip and reserve", ::fillAmmo, false);
            self row("fill all my guns", "clip and reserve", ::fillAmmo, true);
            self row("drop this gun", "someone else can pick it up", ::dropGun);
            self row("take this gun", "gone, it does not drop", ::takeGun);
            self row("take all weapons", "leaves you with nothing", ::stripWeapons);
            break;

        case "guns":
            foreach(weapon in gunsIn(self.menu.arg))
                self row(gunName(weapon), "full ammo, and you keep what you have", ::giveZmWeapon, weapon);
            break;

        case "effects":
            r = self slider("also shoots", "fires this with every bullet.\nit can hurt you too", "shot", 0, 0, shotTypes().size - 1, 1);
            r.text = shotTypes()[int(r.value)];
            if(r.value)
                r.text = gunName(r.text);
            self toggle("explosive bullets", "a blast wherever you hit", "explosive");
            self toggle("knock zombies flying", "launches what you hit", "knock");
            self toggle("teleport gun", "you go where you shoot", "teleportgun");
            self toggle("rapid fire", "double tap, turned way up", "rapid", ::setRapidFire);
            self toggle("fast reload", "speed cola, turned way up", "reload", ::setFastReload);
            self toggle("no spread", "hip fire goes straight", "spread", ::setNoSpread);
            self toggle("shoot through walls", "bullets go through more", "pierce", ::setPierce);
            break;

        case "perks":
            foreach(perk in perksOnMap())
            {
                info = perkInfo(perk);
                r = self toggle(info[0], info[1], perk, ::setPerkOn);
                r.on = self hasPerk(perk);
                r.icon = info[2];
            }
            self row("all perks", "everything this map has", ::unlockAllPerks);
            self row("remove all perks", "back to none", ::removePerks);
            self toggle("keep perks when down", "you get up with everything you had", "retain", ::setRetain);
            if(self.menu.host)
                self toggle("no perk limit", "buy more than four, for everyone", "perklimit", ::setPerkLimit, true);
            break;

        case "powerups":
            foreach(powerup in strTok("nuke insta_kill double_points full_ammo carpenter fire_sale bonfire_sale minigun zombie_blood free_perk bonus_points_player bonus_points_team", " "))
                if(isDefined(level.zombie_powerups[powerup]))
                {
                    r = self row(powerupName(powerup), "drops in front of you", ::spawnPowerup, powerup);
                    r.icon = powerupIcon(powerup);
                }
            self row("all of them", "in a line in front of you", ::spawnAllPowerups);
            if(self.menu.host)
            {
                self toggle("every kill drops one", "no limit per round", "drops", ::setDrops, true);
                self toggle("drops never vanish", "they wait until someone grabs them", "stay", ::setDropsStay, true);
                self slider("points multiplier", "for your team.\ndouble points resets it when it ends", "points", 1, 1, 10, 1, ::setPointScale, true);
            }
            break;

        case "zombies":
            self row("kill all", "everything alive right now, no points", ::killAllZombies);
            self row("blow them up", "kills everything, you get the points", ::explodeZombies);
            self row("take their heads", "kills everything, you get the points", ::headlessZombies);
            self row("launch them", "it kills them, living ones are\nstuck to the ground", ::launchAllZombies);
            self row("make crawlers", "takes the legs off everything alive", ::makeCrawlers);
            self row("bring them to me", "all of them, on top of you", ::teleportZombies, false);
            self row("send them where i look", "all of them, to your crosshair", ::teleportZombies, true);
            self toggle("death circle", "anything that gets close to you dies", "aura", ::setAura);
            if(self.menu.host)
            {
                self toggle("freeze", "they stop where they are", "frozen", ::setFrozen, true);
                self toggle("hide them", "still there, you just cannot see them", "hidden", ::setHidden, true);
                r = self slider("zombie speed", "new ones follow it until the round ends", "zspeed", 0, 0, 2, 1, ::setZombieSpeed, true);
                r.text = zombieSpeedName(r.value);
                self slider("alive at once", "lower is easier, 24 is normal", "ailimit", 24, 1, 24, 1, ::setAiLimit, true);
                self toggle("spawn faster", "no gap between spawns", "fastspawn", ::setFastSpawn, true);
                self row("+10 this round", "adds to what is left", ::addZombies, 10);
            }
            break;

        case "teleport":
            self row("spawn", "where you started", ::teleportToSpawn);
            self row("where i look", "to your crosshair", ::teleportToCrosshair);
            self slider("saved spot", "pick one of five, then save or go", "slot", 1, 1, 5, 1);
            self row("save this spot", "into the number picked above", ::savePosition);
            self row("go to saved spot", "the number picked above", ::loadPosition);
            self row("pack-a-punch", "next to the machine", ::teleportToPAP);
            if(isDefined(level.chests) && level.chests.size)
                self row("mystery box", "wherever it is right now", ::teleportToBox);
            foreach(machine in getEntArray("zombie_vending", "targetname"))
                if(machine.script_noteworthy != "specialty_weapupgrade")
                {
                    info = perkInfo(machine.script_noteworthy);
                    r = self row(info[0], "goes to the machine", ::goNear, machine.origin);
                    r.icon = info[2];
                }
            break;

        case "aimbot":
            self toggle("aimbot", "locks onto the nearest zombie", "aimbot", ::setAimbot);
            self toggle("only when aiming", "off means it is always locked", "aimAds");
            self slider("range", "how far it looks", "aimRange", 1500, 250, 5000, 250);
            self toggle("aim for the head", "off aims for the body", "aimHead");
            self toggle("only what i can see", "off locks on through walls", "aimVisible");
            self toggle("hit through walls", "hurts the target while you fire", "aimPunch");
            break;

        case "fun":
            self toggle("jetpack", "hold jump", "jetpack", ::setJetpack);
            if(isDefined(level.zombie_weapons["usrpg_zm"]))
                self toggle("rocket rain", "rockets fall around you.\nturn god mode on first", "rain", ::setRain);
            self row("clone me", "leaves a copy where you stand", ::cloneMe);
            self row("shake the screen", "everyone near you feels it", ::shakeScreen);
            self row("throw me", "straight up", ::throwMe);
            break;

        case "screen":
            self toggle("third person", "see yourself from behind", "thirdperson", ::setThirdPerson);
            self slider("camera distance", "third person only", "cg_thirdPersonRange", 120, 40, 600, 40, ::setScreenDvar);
            self slider("camera angle", "third person only. 180 faces you", "cg_thirdPersonAngle", 0, 0, 345, 15, ::setScreenDvar);
            self slider("fov", "how wide you see", "cg_fov", self value("normalFov", 65), 65, 120, 5, ::setScreenDvar);
            self toggle("hide my gun", "you can still shoot", "hidegun", ::setHideGun);
            self slider("gun forward", "where the gun sits on screen", "cg_gun_x", 0, -20, 20, 1, ::setScreenDvar);
            self slider("gun sideways", "where the gun sits on screen", "cg_gun_y", 0, -20, 20, 1, ::setScreenDvar);
            self slider("gun height", "where the gun sits on screen", "cg_gun_z", 0, -20, 20, 1, ::setScreenDvar);
            self toggle("no fog", "see across the map", "nofog", ::setNoFog);
            self toggle("fullbright", "no shadows or lighting", "r_fullbright", ::setScreenDvar);
            self toggle("black and white", "like an old film", "bw", ::setBlackWhite);
            self slider("blur", "makes everything soft", "blur", 0, 0, 20, 1, ::setBlurry);
            break;

        case "stats":
            self row("+1,000 kills", "saved to your profile", ::addStat, "kills 1000");
            self row("+500 headshots", "saved to your profile", ::addStat, "headshots 500");
            self row("+100 revives", "saved to your profile", ::addStat, "revives 100");
            self row("reset downs", "saved to your profile", ::resetDowns);
            self row("max all stats", "sets them to 999,999", ::setAllStats, 999999);
            self row("reset all stats", "sets everything to 0.\nthere is no undo", ::setAllStats, 0);
            break;

        case "map":
            self row("turn on the power", "perks, traps and electric doors", ::powerOn);
            self row("open every door", "free, and clears the debris", ::openDoors);
            self row("build everything", "finishes every workbench", ::buildAll);
            if(isDefined(level.chests) && level.chests.size)
            {
                self toggle("free mystery box", "spins cost nothing", "freebox", ::setFreeBox, true);
                self toggle("box never moves", "no more teddy bears", "staybox", ::setStayBox, true);
                self row("move the box", "the next spin gets the teddy bear", ::moveBox);
            }
            break;

        case "world":
            self slider("gravity", "for players. 800 is normal", "bg_gravity", 800, 50, 1600, 50, ::setWorldDvar, true);
            self slider("body gravity", "for dead zombies. below zero is down", "phys_gravity", -800, -1600, 400, 100, ::setWorldDvar, true);
            self slider("game speed", "in percent, for everyone", "timescale", 100, 20, 300, 10, ::setGameSpeed, true);
            break;

        case "rounds":
            self row("next round", "kills what is alive and moves on", ::nextRound);
            self row("previous round", "kills what is alive and goes back", ::previousRound);
            foreach(round in strTok("5 10 20 30 50 100 255", " "))
                self row("go to round " + round, "kills what is alive and jumps there", ::setRound, int(round));
            self row("end this round", "kills what is alive, nothing else spawns", ::endRound);
            self toggle("pause spawning", "no new zombies until you turn it off", "paused", ::setPaused, true);
            self toggle("no break between rounds", "the next one starts right away", "nobreak", ::setNoBreak, true);
            self row("restart the match", "starts again from round 1", ::restartMatch);
            self row("end the match", "game over screen", ::endMatch);
            break;

        case "players":
            self link("everyone", "does it to the whole lobby", "person");
            foreach(player in level.players)
            {
                r = self link(toLower(player.name), "give them things, move them, share the menu", "person", player);
                if(player == self)
                    r.desc = "you";
            }
            break;

        case "person":
            if(isDefined(self.menu.arg) && self.menu.arg != self)
            {
                r = self toggle("share the menu", "they get everything except map,\nworld, rounds and players", "", undefined);
                r.on = isDefined(self.menu.arg.menu);
                r.kind = "share";
            }
            self.menu.whom = "for everyone";
            if(isDefined(self.menu.arg))
                self.menu.whom = "for " + toLower(self.menu.arg.name);
            foreach(pair in strTok("god mode on:god;god mode off:ungod;+10,000 points:points;all perks:perks;good weapons:weapons;take weapons:strip;revive:revive;bring to me:bring;send to spawn:home;freeze or unfreeze:freeze;blind for 10 seconds:blind;throw in the air:throw;kill:kill", ";"))
            {
                part = strTok(pair, ":");
                self row(part[0], self.menu.whom, ::doToPlayers, part[1]);
            }
            if(isDefined(self.menu.arg) && self.menu.arg != self)
            {
                self row("go to them", "you end up on top of them", ::goToPlayer);
                self row("kick", "removes them from the match", ::doToPlayers, "kick");
            }
            break;
    }

    if(!self.menu.rows.size)
        self row("nothing on this map", "go back and pick something else");
}

pageTitle()
{
    switch(self.menu.page)
    {
        case "main":
            return "";
        case "guns":
            return self.menu.arg;
        case "effects":
            return "gun effects";
        case "person":
            if(isDefined(self.menu.arg))
                return toLower(self.menu.arg.name);
            return "everyone";
    }
    return self.menu.page;
}

parentPage()
{
    switch(self.menu.page)
    {
        case "guns":
            return "weapons";
        case "person":
            return "players";
    }
    return "main";
}

// INPUT

menuMonitor()
{
    self endon("disconnect");
    self endon("menu_taken");

    for(;;)
    {
        wait 0.05;

        if(!self.menu.open)
        {
            if(self actionslotoneButtonPressed() && self meleeButtonPressed())
            {
                self menuOpen();
                wait 0.35;
            }
            continue;
        }

        if(self meleeButtonPressed())
        {
            self menuGoBack();
            wait 0.3;
        }
        else if(self actionslotoneButtonPressed() || self adsButtonPressed())
        {
            self menuMove(-1);
            wait 0.13;
        }
        else if(self actionslottwoButtonPressed() || self attackButtonPressed())
        {
            self menuMove(1);
            wait 0.13;
        }
        else if(self actionslotthreeButtonPressed())
        {
            self menuAdjust(-1);
            wait 0.1;
        }
        else if(self actionslotfourButtonPressed())
        {
            self menuAdjust(1);
            wait 0.1;
        }
        else if(self useButtonPressed())
        {
            self menuSelect();
            wait 0.25;
        }
    }
}

menuMove(step)
{
    size = self.menu.rows.size;
    self.menu.cursor[self.menu.page] = (self cursor() + step + size) % size;
    self drawMenu();
    self playLocalSound("zmb_menu_move");
}

menuGoBack()
{
    if(self.menu.page == "main")
    {
        self menuClose();
        return;
    }

    self.menu.page = self parentPage();
    self drawMenu();
    self playLocalSound("zmb_menu_move");
}

menuAdjust(direction)
{
    r = self.menu.rows[self cursor()];
    if(r.kind != "slider")
        return;

    self setSlider(r, clamp(r.value + (direction * r.step), r.low, r.high));
    self playLocalSound("zmb_menu_move");
}

setSlider(r, value)
{
    if(!isDefined(r.owner.hoqVal))
        r.owner.hoqVal = [];

    r.owner.hoqVal[r.arg] = value;
    if(isDefined(r.func))
        self thread [[ r.func ]](value, r.arg);

    self drawMenu();
}

menuSelect()
{
    r = self.menu.rows[self cursor()];
    self playLocalSound("zmb_cha_ching");

    switch(r.kind)
    {
        case "link":
            self.menu.page = r.page;
            self.menu.arg = r.arg;
            self.menu.cursor[r.page] = 0;
            break;

        case "slider":
            self setSlider(r, r.normal);
            return;

        case "share":
            if(isDefined(self.menu.arg.menu))
                self.menu.arg takeMenu();
            else
                self.menu.arg giveMenu(false);
            break;

        case "toggle":
            if(!isDefined(r.owner.hoqOn))
                r.owner.hoqOn = [];
            r.owner.hoqOn[r.arg] = !r.on;
            if(isDefined(r.func))
                self thread [[ r.func ]](!r.on, r.arg);
            break;

        default:
            if(isDefined(r.func) && isDefined(r.arg))
                self thread [[ r.func ]](r.arg);
            else if(isDefined(r.func))
                self thread [[ r.func ]]();
            break;
    }

    self drawMenu();
}

cursor()
{
    if(!isDefined(self.menu.cursor[self.menu.page]))
        return 0;
    return self.menu.cursor[self.menu.page];
}

// DRAWING

menuOpen()
{
    self.menu.open = true;
    self.menu.page = "main";

    self buildMenu();
    self drawMenu();
    self thread menuLive();

    foreach(elem in self.menu.hud)
    {
        target = elem.alpha;
        elem.alpha = 0;
        elem fadeOverTime(0.15);
        elem.alpha = target;
    }

    self playLocalSound("zmb_powerup_grabbed");
}

menuClose()
{
    self.menu.open = false;
    self notify("menu_closed");

    foreach(elem in self.menu.hud)
    {
        elem fadeOverTime(0.15);
        elem.alpha = 0;
    }

    wait 0.2;
    self destroyMenu();
}

destroyMenu()
{
    self.menu.open = false;
    self notify("menu_closed");

    foreach(elem in self.menu.hud)
        elem destroy();

    self.menu.hud = [];
}

// A player can see 31 archived and 31 unarchived elements at once, so split ours
// evenly between the two. Past the limit they silently do not draw.
keep(name, elem)
{
    elem.archived = self.menu.hud.size % 2;
    self.menu.hud[name] = elem;
    return elem;
}

box(name, x, y, width, height, color, sort, alpha, shader)
{
    if(!isDefined(shader))
        shader = "white";
    return self keep(name, self createRectangle(x, y, width, height, color, shader, sort, alpha));
}

text(name, x, y, scale, color)
{
    return self keep(name, self createText(x, y, scale, 8, color));
}

buildMenu()
{
    x = 478;
    y = 48;
    w = 236;
    right = x + w - 12;

    self box("plate", x - 1, y - 1, w + 2, 280, (0.6, 0.03, 0.03), 1, 0.9);
    self box("body", x, y, w, 278, (0.035, 0.018, 0.018), 2, 0.95);

    // title
    self box("header", x, y, w, 28, (0.62, 0.03, 0.03), 3, 0.9, "gradient");
    if(level.hoqLogo != "")
        self box("logo", x + 8, y + 5, 18, 18, (1, 1, 1), 5, 1, level.hoqLogo);
    brand = self text("brand", x + 12 + (20 * (level.hoqLogo != "")), y + 5, 1.4, (1, 1, 1));
    brand setTrackedText("holdonquietly");
    title = self text("title", right, y + 7, 1.1, (1, 0.8, 0.78));
    title.alignX = "right";

    // what the match is doing right now
    self box("strip", x, y + 28, w, 17, (0.13, 0.02, 0.02), 3, 1);
    elem = self text("round", x + 12, y + 30, 1.0, (0.86, 0.8, 0.8));
    elem.label = &"round  ^7";
    elem = self text("alive", x + 88, y + 30, 1.0, (0.86, 0.8, 0.8));
    elem.label = &"alive  ^7";
    elem = self text("left", x + 160, y + 30, 1.0, (0.86, 0.8, 0.8));
    elem.label = &"to come  ^7";

    // rows
    self box("selected", x, y + 50, w, 17, (0.7, 0.05, 0.05), 4, 0.9, "gradient_fadein");
    for(i = 0; i < 9; i++)
    {
        rowY = y + 51 + (i * 17);
        self text("label" + i, x + 12, rowY, 1.1, (1, 1, 1));
        elem = self text("control" + i, right, rowY, 1.1, (1, 1, 1));
        elem.alignX = "right";
        elem = self box("knob" + i, right, rowY + 4, 8, 7, (1, 1, 1), 9, 0);
        elem.alignX = "right";
    }
    self box("track", x + w - 5, y + 50, 2, 153, (0.25, 0.06, 0.06), 4, 0);
    self box("thumb", x + w - 5, y + 50, 2, 20, (0.85, 0.75, 0.75), 5, 0);

    // about the selected row
    self box("line", x + 12, y + 208, w - 24, 1, (0.35, 0.09, 0.09), 4, 1);
    self box("icon", x + 12, y + 214, 26, 26, (1, 1, 1), 5, 0);
    self text("desc", x + 12, y + 214, 1.0, (0.88, 0.85, 0.85));
    self box("bar", x + 12, y + 244, w - 24, 4, (0.25, 0.06, 0.06), 4, 0);
    self box("fill", x + 12, y + 244, 1, 4, (0.9, 0.12, 0.12), 5, 0);
    self text("keys", x + 12, y + 258, 1.0, (0.75, 0.68, 0.68));
}

// The engine keeps every different string a script draws until the match ends, and stock
// maps leave few free slots. Running out shuts the match down, so give ours back.
recycleText()
{
    if(!isDefined(level.hoqAnchor))
    {
        level.hoqAnchor = newHudElem();
        level.hoqAnchor.alpha = 0;
        level.hoqAnchor setText("hoq");
        level.hoqText = [];
    }

    if(level.hoqText.size < 20)
        return;

    level.hoqAnchor clearAllTextAfterHudElem();
    level.hoqText = [];

    // everything still on screen lost its text too
    foreach(player in level.players)
    {
        if(isDefined(player.toastText))
            player.toastText setTrackedText(player.toastText.hoqString);

        if(isDefined(player.menu) && player.menu.open)
        {
            player.menu.hud["brand"] setTrackedText("holdonquietly");
            player drawRows();
        }
    }
}

setTrackedText(text)
{
    if(isDefined(level.hoqText))
        level.hoqText[text] = true;

    self.hoqString = text;
    self setText(text);
}

drawMenu()
{
    if(!self.menu.open)
        return;

    recycleText();
    self drawRows();
}

drawRows()
{
    // the player this page is about left
    if(self.menu.page == "person" && !isDefined(self.menu.arg) && self.menu.cursor["players"] > 0)
        self.menu.page = "players";

    self menuRows();
    hud = self.menu.hud;
    rows = self.menu.rows;
    top = 48;
    right = 702;

    cursor = int(min(self cursor(), rows.size - 1));
    self.menu.cursor[self.menu.page] = cursor;
    first = int(clamp(cursor - 4, 0, max(rows.size - 9, 0)));

    hud["title"] setTrackedText(self pageTitle());

    for(i = 0; i < 9; i++)
    {
        label = hud["label" + i];
        control = hud["control" + i];
        knob = hud["knob" + i];
        control.alpha = 0;
        knob.alpha = 0;

        if(first + i >= rows.size)
        {
            label.alpha = 0;
            continue;
        }

        r = rows[first + i];
        color = (0.8, 0.77, 0.77);
        if(first + i == cursor)
            color = (1, 1, 1);

        label.alpha = 1;
        label.color = color;
        label setTrackedText(r.label);

        control.y = top + 51 + (i * 17);
        control.color = color;

        if(r.kind == "toggle" || r.kind == "share")
        {
            // a switch: the knob sits right and the slot lights up when it is on
            control.alpha = 1;
            control.y += 3;
            control setShader("white", 20, 9);
            knob.alpha = 1;
            if(r.on)
            {
                control.color = (0.85, 0.1, 0.1);
                knob.color = (1, 1, 1);
                knob.x = right - 1;
            }
            else
            {
                control.color = (0.24, 0.16, 0.16);
                knob.color = (0.6, 0.54, 0.54);
                knob.x = right - 11;
            }
        }
        else if(r.kind == "slider")
        {
            control.alpha = 1;
            if(isDefined(r.text))
                control setTrackedText(r.text);
            else
                control setValue(r.value);
        }
        else if(r.kind == "link")
        {
            control.alpha = 0.7;
            control setTrackedText(">");
        }
    }

    hud["selected"] moveOverTime(0.08);
    hud["selected"].y = top + 50 + ((cursor - first) * 17);

    hud["track"].alpha = rows.size > 9;
    hud["thumb"].alpha = rows.size > 9;
    if(rows.size > 9)
    {
        size = int(153 * 9 / rows.size);
        hud["thumb"] setShader("white", 2, size);
        hud["thumb"].y = top + 50 + int((153 - size) * first / (rows.size - 9));
    }

    // about the selected row
    r = rows[cursor];
    hud["icon"].alpha = isDefined(r.icon);
    hud["desc"].x = 490 + (34 * isDefined(r.icon));
    if(isDefined(r.icon))
        hud["icon"] setShader(r.icon, 26, 26);
    hud["desc"] setTrackedText(r.desc);

    hud["bar"].alpha = r.kind == "slider";
    hud["fill"].alpha = r.kind == "slider";
    if(r.kind == "slider")
    {
        hud["fill"] setShader("white", int(max(1, 212 * (r.value - r.low) / max(1, r.high - r.low))), 4);
        hud["keys"] setTrackedText("[{+actionslot 3}] [{+actionslot 4}] change   [{+activate}] reset   [{+melee}] back");
    }
    else
        hud["keys"] setTrackedText("[{+activate}] select   [{+melee}] back");
}

// numbers in the strip, and the slow pulse of the border
menuLive()
{
    self endon("disconnect");
    self endon("menu_closed");

    for(i = 0; ; i++)
    {
        self.menu.hud["round"] setValue(level.round_number);
        self.menu.hud["alive"] setValue(getAIArray(level.zombie_team).size);
        self.menu.hud["left"] setValue(level.zombie_total);

        if(i % 5 == 0)
        {
            self.menu.hud["plate"] fadeOverTime(1.2);
            self.menu.hud["plate"].color = (0.45 + (0.35 * (i % 10 == 0)), 0.03, 0.03);
        }
        wait 0.25;
    }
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

    if(isDefined(self.toastText))
    {
        self.toastText destroy();
        self.toastBack destroy();
    }

    recycleText();
    self.toastBack = self createRectangle(477, 20, 238, 22, (0.14, 0.02, 0.02), "white", 9, 0.92);
    self.toastText = self createText(490, 24, 1.1, 11, (1, 1, 1));
    self.toastText setTrackedText(message);

    foreach(elem in array(self.toastBack, self.toastText))
    {
        target = elem.alpha;
        elem.alpha = 0;
        elem.y -= 8;
        elem moveOverTime(0.12);
        elem.y += 8;
        elem fadeOverTime(0.12);
        elem.alpha = target;
    }

    wait 2.2;

    foreach(elem in array(self.toastBack, self.toastText))
    {
        elem fadeOverTime(0.3);
        elem.alpha = 0;
    }

    wait 0.35;
    self.toastText destroy();
    self.toastBack destroy();
}

createRectangle(x, y, width, height, color, shader, sort, alpha)
{
    hud = newClientHudElem(self);
    hud.x = x;
    hud.y = y;
    hud.color = color;
    hud setShader(shader, width, height);
    hud.sort = sort;
    hud.alpha = alpha;
    hud.hideWhenInMenu = true;
    return hud;
}

createText(x, y, scale, sort, color)
{
    hud = newClientHudElem(self);
    hud.font = "default";
    hud.fontscale = scale;
    hud.x = x;
    hud.y = y;
    hud.sort = sort;
    hud.color = color;
    hud.hideWhenInMenu = true;
    return hud;
}

// PLAYER

setGod(on)
{
    if(on)
        self enableInvulnerability();
    else
        self disableInvulnerability();
}

setAmmo(on)
{
    self endon("disconnect");

    while(self isOn("ammo"))
    {
        weapon = self getCurrentWeapon();
        if(weapon != "none")
        {
            self setWeaponAmmoClip(weapon, weaponClipSize(weapon));
            self giveMaxAmmo(weapon);
        }
        wait 0.05;
    }
}

setInstakill(on)
{
    self.personal_instakill = on;
}

setSpeed(value)
{
    self setMoveSpeedScale(value / 100);
}

setWorldDvar(value, dvar)
{
    setDvar(dvar, value);
}

setDoubleJump(on)
{
    self endon("disconnect");

    while(self isOn("doublejump"))
    {
        while(!self isOnGround() || !self jumpButtonPressed())
            wait 0.05;
        while(self jumpButtonPressed())
            wait 0.05;

        // in the air now: one more press before landing
        while(!self isOnGround())
        {
            if(self jumpButtonPressed() && self isOn("doublejump"))
            {
                velocity = self getVelocity();
                self setVelocity((velocity[0], velocity[1], 320));
                break;
            }
            wait 0.05;
        }
        wait 0.05;
    }
}

setFly(on)
{
    self endon("disconnect");

    if(!on || isDefined(self.flyer))
        return;

    self.flyer = spawn("script_origin", self.origin);
    self playerLinkTo(self.flyer);

    while(self isOn("fly") && isAlive(self))
    {
        move = self getNormalizedMovement();
        angles = self getPlayerAngles();
        speed = 22;
        if(self sprintButtonPressed())
            speed = 70;

        step = (anglesToForward(angles) * move[0]) + (anglesToRight(angles) * move[1]);
        self.flyer.origin += step * speed;
        wait 0.05;
    }

    self unlink();
    self.flyer delete();
    self.hoqOn["fly"] = false;
}

setSprint(on)
{
    if(on)
        self setPerk("specialty_unlimitedsprint");
    else
        self unsetPerk("specialty_unlimitedsprint");
}

setNoFall(on)
{
    if(on)
    {
        setDvar("bg_fallDamageMaxHeight", 100000);
        setDvar("bg_fallDamageMinHeight", 99999);
    }
    else
    {
        setDvar("bg_fallDamageMinHeight", 128);
        setDvar("bg_fallDamageMaxHeight", 300);
    }
}

setHealth(value)
{
    self setMaxHealth(value);
    self.health = int(value);
}

refillHealth()
{
    self.health = self.maxHealth;
    self wprint("health is full");
}

reviveSelf()
{
    if(!self maps\mp\zombies\_zm_laststand::player_is_in_laststand())
    {
        self wprint("you are not down");
        return;
    }
    self maps\mp\zombies\_zm_laststand::auto_revive(self);
}

setInvisible(on)
{
    if(on)
        self hide();
    else
        self show();
}

setIgnore(on)
{
    self.ignoreme = on;
}

addPoints(amount)
{
    self maps\mp\zombies\_zm_score::add_to_player_score(amount);
    self wprint("+" + amount + " points");
}

losePoints()
{
    self maps\mp\zombies\_zm_score::minus_to_player_score(self.score, true);
    self wprint("points gone");
}

suicidePlayer()
{
    self disableInvulnerability();
    self.hoqOn["god"] = false;
    self doDamage(self.health + 100, self.origin);
}

// WEAPONS

gunGroup(weapon)
{
    if(isInArray(strTok("ray_gun_zm raygun_mark2_zm slipgun_zm blundergat_zm blundersplat_zm jetgun_zm slowgun_zm staff_water_zm staff_fire_zm staff_air_zm staff_lightning_zm", " "), weapon))
        return "wonder weapons";
    if(weapon == "m32_zm") // the engine calls it a grenade
        return "launchers";
    if(is_offhand_weapon(weapon) || is_melee_weapon(weapon) || is_equipment(weapon))
        return "equipment";

    switch(weaponClass(weapon))
    {
        case "pistol":
        case "pistolspread":
        case "pistol spread":
            return "pistols";
        case "smg":
            return "smgs";
        case "spread":
            return "shotguns";
        case "mg":
            return "machine guns";
        case "rocketlauncher":
            return "launchers";
        case "rifle":
            return "rifles";
    }
    return "equipment";
}

gunsIn(group)
{
    if(!isDefined(level.hoqGuns))
    {
        level.hoqGuns = [];
        foreach(weapon in getArrayKeys(level.zombie_weapons))
        {
            name = gunGroup(weapon);
            if(!isDefined(level.hoqGuns[name]))
                level.hoqGuns[name] = [];
            level.hoqGuns[name][level.hoqGuns[name].size] = weapon;
        }
    }

    if(isDefined(level.hoqGuns[group]))
        return level.hoqGuns[group];
    return [];
}

// the game's code names are not what is written on the gun
gunName(weapon)
{
    if(!isDefined(level.hoqGunNames))
    {
        level.hoqGunNames = [];
        foreach(pair in strTok("raygun_mark2=ray gun mark 2,slipgun=sliquifier,blundersplat=acid gat,jetgun=jet gun,slowgun=paralyzer,staff_water=staff of ice,staff_air=staff of wind,staff_fire=staff of fire,staff_lightning=staff of lightning,usrpg=rpg,m32=war machine,fnfal=fal,dsr50=dsr 50,barretm82=barrett m82,870mcs=remington 870,rottweil72=olympia,saiga12=s12,srm1216=m1216,tar21=mtar,xm8=m8a1,type95=type 25,ak74u=ak-74u,ak74u_extclip=ak-74u extended,mp5k=mp5,mp40_stalker=mp40 with stock,mp44=stg-44,qcw05=chicom cqb,pdw57=pdw-57,evoskorpion=skorpion evo,thompson=m1927,uzi=uzi,beretta93r=b23r,beretta93r_extclip=b23r extended,judge=executioner,kard=kap-40,fiveseven=five-seven,fivesevendw=dual five-seven,m1911=m1911,c96=mauser c96,saritch=smr,hk416=m27,svu=svu-as,an94=an-94,rnma=remington new model,lsat=lsat,mg08=mg08,hamr=hamr,knife_ballistic=ballistic knife,knife_ballistic_bowie=ballistic knife + bowie,knife_ballistic_no_melee=ballistic knife + galva,bowie_knife=bowie knife,tazer_knuckles=galvaknuckles,frag_grenade=frag grenades,sticky_grenade=semtex,claymore=claymores,cymbal_monkey=monkey bombs,emp_grenade=emp grenades,time_bomb=time bomb,beacon=g-strike,bouncing_tomahawk=hells retriever,upgraded_tomahawk=hells redeemer,minigun_alcatraz=death machine,riotshield=riot shield,alcatraz_shield=riot shield,tomb_shield=riot shield,equip_dieseldrone=maxis drone", ","))
        {
            part = strTok(pair, "=");
            level.hoqGunNames[part[0]] = part[1];
        }
    }

    name = "";
    foreach(i, part in strTok(weapon, "_"))
    {
        if(part == "zm")
            continue;
        if(i)
            name += "_";
        name += part;
    }

    if(isDefined(level.hoqGunNames[name]))
        return level.hoqGunNames[name];

    return spaced(name);
}

giveZmWeapon(weapon)
{
    if(gunGroup(weapon) == "equipment")
    {
        self maps\mp\zombies\_zm_weapons::weapon_give(weapon, false);
        self wprint(gunName(weapon));
        return;
    }

    give = weapon;
    if(self isOn("upgraded") && maps\mp\zombies\_zm_weapons::can_upgrade_weapon(weapon))
        give = maps\mp\zombies\_zm_weapons::get_upgrade_weapon(weapon);

    self giveWeapon(give, 0, self maps\mp\zombies\_zm_weapons::get_pack_a_punch_weapon_options(give));
    self switchToWeapon(give);
    self giveMaxAmmo(give);
    self wprint(gunName(weapon));
}

giveAllWeapons()
{
    foreach(weapon in strTok("ray_gun_zm raygun_mark2_zm galil_zm hamr_zm an94_zm scar_zm mg08_zm dsr50_zm", " "))
        if(isDefined(level.zombie_weapons[weapon]))
        {
            self giveWeapon(weapon);
            self giveMaxAmmo(weapon);
        }

    self wprint("weapons given");
}

upgradeWeapon(weapon)
{
    if(!maps\mp\zombies\_zm_weapons::can_upgrade_weapon(weapon) || maps\mp\zombies\_zm_weapons::is_weapon_upgraded(weapon))
        return false;

    self swapWeapon(weapon, maps\mp\zombies\_zm_weapons::get_upgrade_weapon(weapon));
    return true;
}

swapWeapon(old, new)
{
    self takeWeapon(old);
    self giveWeapon(new, 0, self maps\mp\zombies\_zm_weapons::get_pack_a_punch_weapon_options(new));
    self switchToWeapon(new);
    self giveMaxAmmo(new);
}

upgradeCurrent()
{
    if(self upgradeWeapon(self getCurrentWeapon()))
        self wprint("weapon upgraded");
    else
        self wprint("this one cannot be upgraded");
}

downgradeCurrent()
{
    weapon = self getCurrentWeapon();
    if(!isDefined(level.zombie_weapons_upgraded[weapon]))
    {
        self wprint("this one is not upgraded");
        return;
    }
    self swapWeapon(weapon, level.zombie_weapons_upgraded[weapon]);
    self wprint("back to normal");
}

papAllWeapons()
{
    count = 0;
    foreach(weapon in self getWeaponsListPrimaries())
        count += self upgradeWeapon(weapon);

    self wprint(count + " upgraded");
}

setCamo(camo)
{
    weapon = self getCurrentWeapon();
    if(!isInArray(self getWeaponsListPrimaries(), weapon))
        return;

    clip = self getWeaponAmmoClip(weapon);
    stock = self getWeaponAmmoStock(weapon);
    self takeWeapon(weapon);
    self giveWeapon(weapon, 0, self calcWeaponOptions(int(camo), 0, 0, 0));
    self setWeaponAmmoClip(weapon, clip);
    self setWeaponAmmoStock(weapon, stock);
    self setSpawnWeapon(weapon);
}

fillAmmo(all)
{
    weapons = array(self getCurrentWeapon());
    if(all)
        weapons = self getWeaponsList();

    foreach(weapon in weapons)
        if(weapon != "none")
        {
            self giveMaxAmmo(weapon);
            self setWeaponAmmoClip(weapon, weaponClipSize(weapon));
        }

    self wprint("ammo full");
}

dropGun()
{
    weapon = self getCurrentWeapon();
    if(isInArray(self getWeaponsListPrimaries(), weapon))
        self dropItem(weapon);
}

takeGun()
{
    self takeWeapon(self getCurrentWeapon());
    primaries = self getWeaponsListPrimaries();
    if(primaries.size)
        self switchToWeapon(primaries[0]);
}

stripWeapons()
{
    self takeAllWeapons();
    self wprint("weapons gone");
}

// GUN EFFECTS

shotTypes()
{
    types = array("nothing");
    foreach(weapon in strTok("ray_gun_zm raygun_mark2_zm slipgun_zm usrpg_zm m32_zm", " "))
        if(isDefined(level.zombie_weapons[weapon]))
            types[types.size] = weapon;
    return types;
}

watchShots()
{
    self endon("disconnect");
    self endon("menu_taken");

    for(;;)
    {
        self waittill("weapon_fired");

        eye = self getEye();
        trace = bulletTrace(eye, eye + (anglesToForward(self getPlayerAngles()) * 100000), true, self);
        spot = trace["position"];

        shot = int(self value("shot", 0));
        if(shot)
            magicBullet(shotTypes()[shot], eye, spot, self);

        if(self isOn("explosive"))
            radiusDamage(spot, 150, 1500, 800, self);

        if(self isOn("knock") && isDefined(trace["entity"]) && isAI(trace["entity"]))
            self launchZombie(trace["entity"]);

        if(self isOn("teleportgun"))
            self setOrigin(self lookSpot());
    }
}

// the perk does the work, the dvar sets how strong it is
gunPerk(on, perk, key, dvar, strong, normal)
{
    if(on)
    {
        self.hoqVal[key + "Had"] = self hasPerk(perk);
        self setPerk(perk);
        setDvar(dvar, strong);
        return;
    }

    if(!self.hoqVal[key + "Had"])
        self unsetPerk(perk);
    setDvar(dvar, normal);
}

setRapidFire(on, key)
{
    self gunPerk(on, "specialty_rof", key, "perk_weapRateMultiplier", 0.2, 0.75);
}

setFastReload(on, key)
{
    self gunPerk(on, "specialty_fastreload", key, "perk_weapReloadMultiplier", 0.05, 0.5);
}

setNoSpread(on, key)
{
    self gunPerk(on, "specialty_bulletaccuracy", key, "perk_weapSpreadMultiplier", 0, 0.65);
}

setPierce(on)
{
    foreach(perk in array("specialty_bulletpenetration", "specialty_armorpiercing"))
    {
        if(on)
            self setPerk(perk);
        else
            self unsetPerk(perk);
    }
}

// PERKS

perksOnMap()
{
    perks = [];
    if(isDefined(level._random_perk_machine_perk_list)) // origins
        perks = level._random_perk_machine_perk_list;

    foreach(machine in getEntArray("zombie_vending", "targetname"))
        if(machine.script_noteworthy != "specialty_weapupgrade" && !isInArray(perks, machine.script_noteworthy))
            perks[perks.size] = machine.script_noteworthy;

    return perks;
}

// name, what it does, icon the map already loads (or none)
perkInfo(perk)
{
    switch(perk)
    {
        case "specialty_armorvest":
            return array("juggernog", "take more hits", "specialty_juggernaut_zombies");
        case "specialty_fastreload":
            return array("speed cola", "reload faster", "specialty_fastreload_zombies");
        case "specialty_rof":
            return array("double tap", "shoot faster, two bullets a shot", "specialty_doubletap_zombies");
        case "specialty_quickrevive":
            return array("quick revive", "revive faster, or yourself when solo", "specialty_quickrevive_zombies");
        case "specialty_longersprint":
            return array("stamin-up", "run longer", "specialty_marathon_zombies");
        case "specialty_additionalprimaryweapon":
            return array("mule kick", "carry a third gun", "specialty_additionalprimaryweapon_zombies");
        case "specialty_deadshot":
            return array("deadshot", "aim snaps to the head", "specialty_ads_zombies");
        case "specialty_scavenger":
            return array("tombstone", "get your things back after dying", "specialty_tombstone_zombies");
        case "specialty_flakjacket":
            return array("phd flopper", "no blast or fall damage", "specialty_divetonuke_zombies");
        case "specialty_nomotionsensor":
            return array("vulture aid", "zombies drop points and ammo", "specialty_vulture_zombies");
        case "specialty_finalstand":
            return array("whos who", "go get your own body", "specialty_chugabud_zombies");
        case "specialty_grenadepulldeath":
            return array("electric cherry", "reloading shocks what is near you", "specialty_electric_cherry_zombie");
    }
    return array(perk, "");
}

setPerkOn(on, perk)
{
    if(on)
        self maps\mp\zombies\_zm_perks::give_perk(perk);
    else
        self losePerk(perk);
    wait 0.1;
    self drawMenu();
}

losePerk(perk)
{
    // the game skips losing a perk while they are being kept
    kept = self._retain_perks;
    self._retain_perks = false;
    self notify(perk + "_stop");
    wait 0.05;
    self._retain_perks = kept;
}

givePerks()
{
    foreach(perk in perksOnMap())
        if(!self hasPerk(perk))
            self maps\mp\zombies\_zm_perks::give_perk(perk);
}

unlockAllPerks()
{
    self givePerks();
    self wprint("all perks given");
}

removePerks()
{
    foreach(perk in perksOnMap())
        if(self hasPerk(perk))
            self losePerk(perk);
    self wprint("perks gone");
}

setRetain(on)
{
    self._retain_perks = on;
}

setPerkLimit(on)
{
    if(on)
    {
        level.hoqPerkLimit = level.get_player_perk_purchase_limit;
        level.get_player_perk_purchase_limit = ::noPerkLimit;
    }
    else
        level.get_player_perk_purchase_limit = level.hoqPerkLimit;
}

noPerkLimit()
{
    return 99;
}

// POWERUPS

powerupName(powerup)
{
    switch(powerup)
    {
        case "full_ammo":
            return "max ammo";
        case "minigun":
            return "death machine";
        case "bonus_points_player":
            return "bonus points";
        case "bonus_points_team":
            return "bonus points for all";
    }

    return spaced(powerup);
}

spaced(name)
{
    words = strTok(name, "_");
    text = words[0];
    for(i = 1; i < words.size; i++)
        text += " " + words[i];
    return text;
}

// only the timed ones have an icon
powerupIcon(powerup)
{
    switch(powerup)
    {
        case "insta_kill":
            return "specialty_instakill_zombies";
        case "double_points":
            return "specialty_doublepoints_zombies";
        case "fire_sale":
            return "specialty_firesale_zombies";
        case "bonfire_sale":
            return "zom_icon_bonfire";
        case "minigun":
            return "zom_icon_minigun";
        case "zombie_blood":
            return "specialty_zomblood_zombies";
    }
    return undefined;
}

spawnPowerup(powerup)
{
    spot = self.origin + (anglesToForward((0, self.angles[1], 0)) * 100);
    level thread maps\mp\zombies\_zm_powerups::specific_powerup_drop(powerup, spot);
}

spawnAllPowerups()
{
    forward = anglesToForward((0, self.angles[1], 0));
    away = 100;

    foreach(powerup in strTok("nuke insta_kill double_points carpenter full_ammo fire_sale", " "))
        if(isDefined(level.zombie_powerups[powerup]))
        {
            level thread maps\mp\zombies\_zm_powerups::specific_powerup_drop(powerup, self.origin + (forward * away));
            away += 50;
        }
}

setDrops(on)
{
    while(level isOn("drops"))
    {
        level.powerup_drop_count = 0;
        level.zombie_vars["zombie_drop_item"] = 1;
        wait 0.05;
    }
    level.zombie_vars["zombie_drop_item"] = 0;
}

setDropsStay(on)
{
    if(on)
        level._powerup_timeout_custom_time = ::noTimeout;
    else
        level._powerup_timeout_custom_time = undefined;
}

noTimeout(powerup)
{
    return 0;
}

setPointScale(value)
{
    level.zombie_vars[self.team]["zombie_point_scalar"] = int(value);
}

// ZOMBIES

zombies()
{
    return getAIArray(level.zombie_team);
}

killAllZombies()
{
    all = zombies();
    foreach(zombie in all)
        zombie doDamage(zombie.health + 666, zombie.origin);

    self wprint(all.size + " killed");
}

explodeZombies()
{
    foreach(zombie in zombies())
    {
        playFx(level._effect["powerup_grabbed"], zombie.origin);
        zombie doDamage(zombie.health + 1000, zombie.origin, self, self, "none", "MOD_GRENADE_SPLASH");
    }
}

headlessZombies()
{
    foreach(zombie in zombies())
    {
        zombie maps\mp\zombies\_zm_spawner::zombie_head_gib();
        zombie doDamage(zombie.health + 666, zombie.origin, self);
    }
}

launchZombie(zombie)
{
    zombie doDamage(zombie.health + 666, zombie.origin, self);
    zombie startRagdoll();
    zombie launchRagdoll((randomIntRange(-60, 60), randomIntRange(-60, 60), 250));
}

launchAllZombies()
{
    foreach(zombie in zombies())
        self launchZombie(zombie);
}

// what the game does when a shot takes the legs
makeCrawlers()
{
    count = 0;
    foreach(zombie in zombies())
    {
        if(!isDefined(zombie.has_legs) || !zombie.has_legs || !isDefined(zombie.a))
            continue;

        zombie.has_legs = false;
        zombie.a.gib_ref = "no_legs";
        zombie allowedStances("crouch");
        zombie setPhysParams(15, 0, 24);
        zombie allowPitchAngle(1);
        zombie setPitchOrient();
        zombie thread maps\mp\animscripts\zm_run::needsdelayedupdate();
        if(isDefined(zombie.crawl_anim_override))
            zombie [[ zombie.crawl_anim_override ]]();
        zombie thread maps\mp\animscripts\zm_death::do_gib();
        count++;
    }
    self wprint(count + " crawlers");
}

teleportZombies(crosshair)
{
    spot = self.origin + (0, 0, 20);
    if(crosshair)
        spot = self lookSpot();

    foreach(zombie in zombies())
        zombie forceTeleport(spot);
}

setAura(on)
{
    self endon("disconnect");

    while(self isOn("aura"))
    {
        foreach(zombie in zombies())
            if(isAlive(zombie) && distance(zombie.origin, self.origin) < 160)
                zombie doDamage(zombie.health + 666, zombie.origin, self);
        wait 0.1;
    }
}

setFrozen(on)
{
    setDvar("g_ai", !on);
}

setHidden(on)
{
    while(level isOn("hidden"))
    {
        foreach(zombie in zombies())
            zombie hide();
        wait 0.25;
    }
    foreach(zombie in zombies())
        zombie show();
}

zombieSpeedName(speed)
{
    return strTok("walk run sprint", " ")[int(speed)];
}

setZombieSpeed(speed)
{
    // new spawns roll their speed from this until the round ends
    level.zombie_move_speed = 1 + (speed * 35);

    foreach(zombie in zombies())
        if(isDefined(zombie.zombie_move_speed))
            zombie set_zombie_run_cycle(zombieSpeedName(speed));
}

setAiLimit(value)
{
    level.zombie_ai_limit = int(value);
}

setFastSpawn(on)
{
    while(level isOn("fastspawn"))
    {
        level.zombie_vars["zombie_spawn_delay"] = 0.08;
        wait 0.5;
    }

    // 2 seconds, 5% less every round
    delay = 2;
    for(i = 1; i < level.round_number; i++)
        delay *= 0.95;
    level.zombie_vars["zombie_spawn_delay"] = max(delay, 0.08);
}

addZombies(count)
{
    level.zombie_total += count;
    self wprint("+" + count + " zombies");
}

// TELEPORT

lookSpot()
{
    eye = self getEye();
    trace = bulletTrace(eye, eye + (anglesToForward(self getPlayerAngles()) * 100000), false, self);

    // looking at the sky
    if(trace["fraction"] == 1)
        return self.origin;
    return trace["position"] + (0, 0, 12);
}

// stands next to something solid, on the nearest side players can reach
goNear(origin)
{
    foreach(away in array(75, 110, 150))
    {
        for(yaw = 0; yaw < 360; yaw += 30)
        {
            spot = origin + (anglesToForward((0, yaw, 0)) * away);
            ground = playerPhysicsTrace(spot + (0, 0, 40), spot - (0, 0, 100));

            if(distance(ground, spot + (0, 0, 40)) < 5 || abs(ground[2] - origin[2]) > 90)
                continue;
            if(!check_point_in_playable_area(ground))
                continue;

            self setOrigin(ground);
            self setPlayerAngles((0, yaw + 180, 0));
            return;
        }
    }
    self wprint("it is out of reach right now");
}

teleportToSpawn()
{
    self setOrigin(self.spawnOrigin);
}

teleportToCrosshair()
{
    self setOrigin(self lookSpot());
}

teleportToPAP()
{
    machines = getEntArray("specialty_weapupgrade", "script_noteworthy");
    if(machines.size)
        self goNear(machines[0].origin);
    else
        self wprint("no pack-a-punch yet");
}

teleportToBox()
{
    self goNear(level.chests[level.chest_index].origin);
}

savePosition()
{
    slot = int(self value("slot", 1));
    self.hoqSpot[slot] = self.origin;
    self.hoqLook[slot] = self getPlayerAngles();
    self wprint("spot " + slot + " saved");
}

loadPosition()
{
    slot = int(self value("slot", 1));
    if(!isDefined(self.hoqSpot) || !isDefined(self.hoqSpot[slot]))
    {
        self wprint("spot " + slot + " is empty");
        return;
    }
    self setOrigin(self.hoqSpot[slot]);
    self setPlayerAngles(self.hoqLook[slot]);
}

// AIMBOT

setAimbot(on)
{
    self endon("disconnect");

    while(self isOn("aimbot"))
    {
        wait 0.05;

        if(self isOn("aimAds") && !self adsButtonPressed())
            continue;

        spot = self getAimbotTarget();
        if(!isDefined(spot))
            continue;

        self setPlayerAngles(vectorToAngles(spot - self getEye()));

        if(self isOn("aimPunch") && self attackButtonPressed())
            radiusDamage(spot, 24, 400, 400, self);
    }
}

getAimbotTarget()
{
    best = undefined;
    bestDist = self value("aimRange", 1500);

    foreach(zombie in zombies())
    {
        dist = distance(self.origin, zombie.origin);
        if(!isAlive(zombie) || dist > bestDist)
            continue;

        spot = zombie.origin + (0, 0, 40);
        if(self isOn("aimHead"))
            spot = zombie getTagOrigin("j_head");
        if(!isDefined(spot))
            continue;

        if(self isOn("aimVisible") && !bulletTracePassed(self getEye(), spot, false, self))
            continue;

        best = spot;
        bestDist = dist;
    }

    return best;
}

// FUN

setJetpack(on)
{
    self endon("disconnect");

    while(self isOn("jetpack"))
    {
        if(self jumpButtonPressed() && !self isOnGround())
        {
            velocity = self getVelocity();
            self setVelocity((velocity[0], velocity[1], min(velocity[2] + 90, 350)));
        }
        wait 0.05;
    }
}

setRain(on)
{
    self endon("disconnect");

    while(self isOn("rain"))
    {
        spot = self.origin + (randomIntRange(-500, 500), randomIntRange(-500, 500), 0);
        magicBullet("usrpg_zm", spot + (0, 0, 1200), spot, self);
        wait 0.3;
    }
}

cloneMe()
{
    self clonePlayer(1);
}

shakeScreen()
{
    earthquake(0.7, 3, self.origin, 2000);
}

throwMe()
{
    self setOrigin(self.origin + (0, 0, 10));
    self setVelocity((0, 0, 1200));
}

// SCREEN

// script can set the host's cheat protected settings, but not a guest's
setScreenDvar(value, dvar)
{
    if(self.menu.host)
        setDvar(dvar, value);
    else
        self setClientDvar(dvar, value);
}

setThirdPerson(on)
{
    self setClientThirdPerson(on);
}

setHideGun(on)
{
    self setScreenDvar(!on, "cg_drawGun");
}

setNoFog(on)
{
    self setScreenDvar(!on, "r_fog");
}

setBlackWhite(on)
{
    self useServerVisionSet(on);
    if(on)
        self setVisionSetForPlayer("cheat_bw", 0.3);
}

setBlurry(value)
{
    self setBlur(value, 0.1);
}

// STATS

addStat(stat)
{
    part = strTok(stat, " ");
    self maps\mp\zombies\_zm_stats::add_client_stat(part[0], int(part[1]));
    self wprint("+" + part[1] + " " + part[0]);
}

resetDowns()
{
    self maps\mp\zombies\_zm_stats::set_client_stat("downs", 0);
    self wprint("downs reset");
}

setAllStats(amount)
{
    foreach(stat in array("kills", "headshots", "revives"))
        self maps\mp\zombies\_zm_stats::set_global_stat(stat, amount);
    if(!amount)
        self maps\mp\zombies\_zm_stats::set_global_stat("downs", 0);

    self wprint("stats set to " + amount);
}

// MAP

powerOn()
{
    if(flag("power_on"))
    {
        self wprint("power is already on");
        return;
    }
    maps\mp\zombies\_zm_game_module::turn_power_on_and_open_doors();
    self wprint("power is on");
}

// how the game's own developer menu opens them
openDoors()
{
    setDvar("zombie_unlock_all", 1);

    foreach(kind in array("zombie_door", "zombie_airlock_buy", "zombie_debris"))
        foreach(door in getEntArray(kind, "targetname"))
        {
            door notify("trigger", self);
            wait 0.05;
        }

    wait 1;
    setDvar("zombie_unlock_all", 0);
    self wprint("doors open");
}

buildAll()
{
    if(!isDefined(level.buildable_stubs) || !level.buildable_stubs.size)
    {
        self wprint("no workbenches on this map");
        return;
    }

    foreach(stub in level.buildable_stubs)
        if(stub.persistent != 3 && !(isDefined(stub.ignore_open_sesame) && stub.ignore_open_sesame))
            stub maps\mp\zombies\_zm_buildables::buildablestub_finish_build(self);

    self wprint("everything is built");
}

setFreeBox(on)
{
    foreach(chest in level.chests)
    {
        if(on)
        {
            chest.hoqCost = chest.zombie_cost;
            chest.zombie_cost = 0;
        }
        else
            chest.zombie_cost = chest.hoqCost;
    }
}

setStayBox(on)
{
    setDvar("magic_chest_movable", !on);
}

moveBox()
{
    level.chest_accessed = 100;
    self wprint("the next spin moves it");
}

// WORLD

setGameSpeed(value)
{
    setDvar("timescale", value / 100);
}

// ROUNDS

// how the game's own developer menu changes round
setRound(round)
{
    round = int(clamp(round, 1, 255));
    self wprint("going to round " + round);

    level.zombie_total = 0;
    maps\mp\zombies\_zm::ai_calculate_health(round);
    level.round_number = round - 1;
    level notify("kill_round");
    wait 1;

    foreach(zombie in zombies())
        zombie doDamage(zombie.health + 666, zombie.origin);
}

nextRound()
{
    self setRound(level.round_number + 1);
}

previousRound()
{
    self setRound(level.round_number - 1);
}

endRound()
{
    level.zombie_total = 0;
    self killAllZombies();
}

setPaused(on)
{
    if(on)
        flag_clear("spawn_zombies");
    else
        flag_set("spawn_zombies");
}

setNoBreak(on)
{
    level.zombie_vars["zombie_between_round_time"] = 10 * !on;
}

restartMatch()
{
    map_restart(false);
}

endMatch()
{
    level notify("end_game");
}

// PLAYERS

// the player this page is about, or the whole lobby
doToPlayers(action)
{
    targets = level.players;
    if(isDefined(self.menu.arg))
        targets = array(self.menu.arg);

    foreach(player in targets)
        self thread doToPlayer(player, action);

    self wprint("done");
}

doToPlayer(player, action)
{
    switch(action)
    {
        case "god":
            player enableInvulnerability();
            break;
        case "ungod":
            player disableInvulnerability();
            break;
        case "points":
            player maps\mp\zombies\_zm_score::add_to_player_score(10000);
            break;
        case "perks":
            player givePerks();
            break;
        case "weapons":
            player giveAllWeapons();
            break;
        case "strip":
            player stripWeapons();
            break;
        case "revive":
            if(player maps\mp\zombies\_zm_laststand::player_is_in_laststand())
                player maps\mp\zombies\_zm_laststand::auto_revive(self);
            break;
        case "bring":
            player setOrigin(self.origin);
            break;
        case "home":
            if(isDefined(self.spawnOrigin))
                player setOrigin(self.spawnOrigin);
            break;
        case "freeze":
            player.hoqFrozen = !isDefined(player.hoqFrozen) || !player.hoqFrozen;
            player freezeControls(player.hoqFrozen);
            break;
        case "blind":
            player shellShock("concussion_grenade_mp", 10);
            break;
        case "throw":
            player throwMe();
            break;
        case "kill":
            player disableInvulnerability();
            player doDamage(player.health + 100, player.origin);
            break;
        case "kick":
            kick(player getEntityNumber());
            break;
    }
}

goToPlayer()
{
    self setOrigin(self.menu.arg.origin);
}
