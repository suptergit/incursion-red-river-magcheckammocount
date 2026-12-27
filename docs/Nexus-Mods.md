# Nexus Mods listing

- **Name** — Mag Check AmmoCount
- **Version** — 1.3.5
- **Category** — User Interface
- **Header** — `images/nexus-header.png`
- **Thumbnail** — `images/nexus-thumbnail.png`

## Short description

Hold the reload key to see the exact round count during the original mag check. The grey fill shows the usual estimate right away. For IRR 1.4.1.0 and newer.

## Full description

**New in 1.3.5** — In raids, the magazine capacity now appears while the first round is still being loaded. The Immersive Mag setting is gone. The curved fill, counting sound and raid count are always on. This version also changes how the magazine texture is handled and adds more diagnostic logging.

Grey and white fill from top to bottom along the magazine's curve. The game's loading sound plays only during the mag check count. In raids, the loading HUD follows the same curve when you add or remove rounds, with a round count above the HUD. A dash appears briefly until the first round moves. The final count stays briefly in place after the last round, without flickering.

I've tweaked the mag check to work the way I'd like it to in the game. Hold the reload key (R by default) and you'll see the usual grey estimate right away. The white fill shows the counting progress, and the number turns white when the count is exact. It all happens in the time the original check takes.

I renamed **Mag Check Reloaded** to **Mag Check AmmoCount** so it's easier to tell what the mod does. It's the same mod, updated for the new magazine graphics.

**Game versions** — Use **Mag Check AmmoCount 1.3.5** for **IRR 1.4.1.0 and newer**. Tested in-game on **IRR 1.4.1.1**. The old **Mag Check Reloaded 1.0** is for **IRR 1.4.0.5**.

**Installation** — Close the game. In Steam, use **Manage → Browse local files**. If you're upgrading, remove the old MagCheckReloaded folder from `Test_C/Binaries/Win64/ue4ss/Mods/`. Copy the ZIP's Test_C folder into your game's PROJECT QUARANTINE folder and merge the folders.

**Windows** — Start the game normally.

**Linux / Steam Proton** — Use `WINEDLLOVERRIDES="dwmapi=n,b" %command%` in Steam's launch options. If you already use this override, keep it and use a single `%command%`.

**Requirements** — Incursion Red River and UE4SS 4.0.0. Use **Without UE4SS** for mod managers or an existing installation. For a fresh manual setup, **With UE4SS** includes the loader and its MIT license. If UE4SS 4.0.0 is already installed, you can copy only the MagCheckAmmoCount folder into the Mods directory above.

Thanks to the UE4SS contributors and to OpenAI Codex for helping with the Lua implementation, tests, documentation and artwork.
