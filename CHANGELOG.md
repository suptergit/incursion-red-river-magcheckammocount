# Changelog

## 1.3.5 (local test)

- Show the magazine capacity in raids as soon as the first round moves instead of after several rounds.
- Prevent a wrong capacity from appearing while a round is still moving.
- Remove the **Immersive Mag** setting. The curved fill, counting sound and raid count are now always on, and a saved Off choice is ignored.
- Import the fill texture for each overlay instead of keeping it between mag checks, where the game could already have released it.
- Start game-thread work only after all scripts are set up.
- Rebuild the raid loading HUD if the game removed its label or fill.
- Play the counting sound at the player who owns the HUD.
- Log the texture import time and each audio step for crash diagnosis.

## 1.3.2

- Skip or cancel a mag check overlay if the HUD, clock, label or materials become invalid.
- Check Wwise objects before playback and stop calls. Keep counting if audio is unavailable.
- Check the fill texture header before import and log texture and audio setup for crash diagnosis.

## 1.3.1

- Shows the final round count and magazine fill when loading or unloading finishes in a raid.
- Keeps the HUD in place and updates the final count in the same frame the game closes the loading HUD, preventing a brief flicker.
- Intended for **IRR 1.4.1.0 and newer**. Tested in-game on **IRR 1.4.1.1**.

## 1.3

- Shows the magazine count and capacity above the raid HUD while loading and unloading with Immersive Mag enabled. A dash marks the capacity until the game provides enough information to determine it.
- Keeps the curved raid fill anchored at the magazine lips. It grows downward while loading and recedes upward while unloading.
- Orders the Immersive Mag menu choices On, then Off.
- Targets **IRR 1.4.1.1**. Use **Mag Check Reloaded 1.0** for **IRR 1.4.0.5**.

## 1.2 · 2026-12-17

- Added **Immersive Mag** directly below the existing immersion settings under **Settings → Gameplay**. It defaults to On and remembers your selection.
- During a mag check, the grey estimate starts at the top. The white counted portion follows the same curved path toward the base.
- The game's magazine-loading sound plays during counting and stops when the count finishes or the check ends.
- The raid HUD uses the same curve when loading and unloading rounds. The fill grows from the top during loading and recedes toward the top during unloading.
- Targets **Incursion Red River 1.4.1.0**. Use **Mag Check Reloaded 1.0** for **IRR 1.4.0.5**.

## 1.1

- Renamed Mag Check Reloaded to **Mag Check AmmoCount** to make its purpose clearer.
- Updated the mod for **Incursion Red River 1.4.1.0** and its redesigned magazine HUD.
- Added a new banner with the default reload key and a Nexus thumbnail showing the current HUD.
- The installed mod folder is now `MagCheckAmmoCount`.

## 1.0 · 2026-12-13

- Original release as **Mag Check Reloaded** for **Incursion Red River 1.4.0.5**.
- Progressive magazine count with a grey estimate and a white counted portion.
- Completed results fade with the game HUD.
- Includes UE4SS 4.0.0 and Windows and Proton installation instructions.
