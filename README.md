# Backwash Entangled Worlds

A simple fork of [Noita Entangled Worlds](https://github.com/IntQuant/noita_entangled_worlds), created by [IntQuant](https://github.com/IntQuant) and [its contributors](https://github.com/IntQuant/noita_entangled_worlds/graphs/contributors). They made the mod, this fork only adds a few options on top:

 - **Portal revive mode**, Risk of Rain style: portals to holy mountains only work once every living player stands at one. Everyone moves on together, and dead players are revived on arrival.
 - **More friendly fire options**: damage percentage, separate switches for projectiles, explosions, melee and other damage, no friendly fire in holy mountains, and a list of spells that never (or are the only ones to) hurt other players.
 - **Share only gold gains**: everyone receives the gold that anyone picks up, but spends their own.
 - **Jester hat**, two-horned and in two colors of your choice.

Everyone in a lobby needs to use this fork, it can't play together with the original. If something is broken here, please don't report it to the original developers.

## Installing this fork

1. Download `noita_proxy-win.zip` or `noita_proxy-linux.zip` from [this fork's releases](https://github.com/Captain-Backwash/backwash_entangled_worlds/releases/latest) and unpack it into its own folder.
2. Launch the proxy (`noita_proxy.exe` on Windows, `noita_proxy.x86_64` on Linux). It installs the mod by itself, replacing the original Entangled Worlds if you have it.
3. In Noita's "Mods" menu, enable unsafe mods, then enable "backwash_entangled_worlds".

To go back to the original, run its proxy, which will offer to install the original mod again.

The rest of this readme is from the original project, and its download links lead there.

---

## Noita Entangled Worlds - Play Noita not alone

[<img src="https://img.shields.io/liberapay/patrons/bgkillas.svg?logo=liberapay">](https://liberapay.com/bgkillas/) for one of the 2 devs, the other dev does not have the means for donations due to his residence

Noita Entangled Worlds is an online true coop multiplayer mod.

What is synced as of now:
 - Players, their positions, health, perks and inventories
 - Wand usage
 - Item usage
 - Items in world (One player can throw a wand/potion/spell/item, another can pick it up)
 - Enemies and their attacks
 - Pixels of the grid world
 - Fungal shifts
 - Polymorphing

There is a video by nichelessone that showcases a recent version: https://www.youtube.com/watch?v=mMP-93-RTs0

Discord server: [https://discord.gg/uAK7utvVWN](https://discord.gg/uAK7utvVWN)

## Installation (provided by @stefnotch)

Go to [releases](https://github.com/IntQuant/noita_entangled_worlds/releases) and download the latest `noita_proxy-win.zip` or `noita_proxy-linux.zip`, depending on your OS.

Unpack it, and launch the proxy. Proxy is able to download and install the mod automatically.

![image](https://github.com/user-attachments/assets/817cd204-1815-4834-803b-58761b21dc51)

Then, start Noita, and enable the mod.
1. In the "Mods" menu, enable unsafe mods.
2. Then, enable the "Quant's Entangled Worlds" mod.

![image](https://github.com/IntQuant/noita_entangled_worlds/assets/10220080/3a45f0ad-2ef1-4896-805c-1c1266e039c4)

Now you're ready to start a server and have fun!

### Installation on MacOS (provided by @Ownezx and @Roenalt)

1. Install a GOG copy of Noita using [portingkit](https://www.portingkit.com/) by following the guide given directly on the Noita entry page on portingkit with a few specific options in the "Advance Settings" step:
   1. Set the Engine to "WS12WineKegworks10.0-battle.net"
   2. Set the Operating System to "Windows 11". 
2. After confirming that the game launch, open the folder where the game is installed and navigate to where the `noita.exe` is located (usually in "/Users/{User}/Applications/Noita.app/Contents/SharedSupport/prefix/drive_c/GOG Games/Noita") and add a shortcut to it in the sidebar of the Finder. 
3. Go to [releases](https://github.com/IntQuant/noita_entangled_worlds/releases), download the latest `noita_proxy-macos.zip`.
4. Unpack it and launch the proxy, it will ask to give the path to the `noita.exe` (that we save a shortcut to!). Once the path is given, the proxy will be able to download and install the mod automatically.
5. Close the proxy, then launch it again via a terminal with the following command: `~/Applications/noita_proxy-macos/noita_proxy --launch-cmd '"/Users/{User}/Applications/Noita.app/Contents/MacOS/wineskinlauncher" --run "C:\GOG Games\Noita\noita.exe"'`
6. Then you can enjoy the mod as usual, by enabling it in the "Mods" menu of Noita.

Note: The proxy must be launched via terminal with the command above every time you want to play multiplayer.

## Installation on Linux with Lutris (provided by @merll002)

1. Install the GOG version of Noita through the lutris game installer:
   <img width="596" height="64" alt="image" src="https://github.com/user-attachments/assets/dfc2f415-1557-4716-b3e2-c62aae941344" />
2. Navigate to the directory where the proxy was downloaded
3. Run the proxy by typing `./start.sh`
4. Enable the mod (refer to main installation instructions)
5. Done!

## Connect using Steam

In the Proxy window, click on "Create Lobby". Then, "Save lobby ID to clipboard". Send that ID to your friends, who can then *copy* it and press "Connect to lobby in clipboard".

![image](https://github.com/user-attachments/assets/45cf2be6-090c-4d83-aa6b-516d94748cc5)

After that, just start a new Noita game on everyone's PCs, and you should be in multiplayer mode :)

## When to press "New Game" and when to press "Continue"

 - "New Game" - you're joining a multiplayer run you haven't joined before.
 - "Continue" - you're reconnecting to a multiplayer run that you've joined before and hasn't ended yet.

Using the same save file for multiplayer and singleplayer isn't something that should be done.

## Global perks

Some perks are perks and affect the entire world, and thus are shown for every player.

There are 11 global perks:
 - No More Shuffle
 - Unlimited Spells
 - Trick Blood Money
 - Gold is Forever
 - Greed
 - Trick Greed
 - Peace with Gods
 - Extra Item in Holy Mountain
 - More Love
 - More Hatred
 - More Blood

## Mods support

[The mods listed here](https://docs.google.com/spreadsheets/d/1nMdqzrLCav_diXbNPB9RgxPcCQzDPgXdEv-klKWJyS0) have been tested by the community, it is publically editable so please add any untested mod with your findings


## CLI connect

You can also connect via cli, just run `noita_proxy --lobby [steam_code/ip and port]`


## CLI host

You can also host via cli, just run `noita_proxy --host [steam/port]`, "--host steam" will host a steam game and "--host 5123" or any port will host via ip at that port

## Connecting via steam without steam version of game

There is a "Allow using steam networking even if you don't have the game on steam" checkbox in top left on main screen of proxy.

## Thanks

Special thanks to:
 - Contributors.
 - @EvaisaDev for allowing to use code from Noita Arena mod.
 - @dextercd for NoitaPatcher.
 - Creators of other libraries used in this project.
