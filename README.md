![Mag Check AmmoCount banner with an R key and a 25/30 ammo indicator](docs/images/header.png)

# Mag Check AmmoCount for Incursion Red River

Mag Check AmmoCount is the same mod previously called **Mag Check Reloaded**. The new name makes its purpose easier to spot.

Hold your reload key (default **R**) to inspect the magazine. The grey fill shows the game's estimate as soon as the HUD appears. The white fill grows as the number counts up. When the number turns white, it shows the exact count. The mod uses the original magazine check timing and animation.

| Initial estimate | Counting | Complete |
| --- | --- | --- |
| ![Grey fill on opening](docs/images/estimate.png) | ![6/20 with a partly white fill](docs/images/counting.png) | ![White 20/20 when finished](docs/images/complete.png) |

These three screenshots show the original release. The current build uses the updated magazine graphic from IRR 1.4.1.0.

## Immersive Mag

Find **Immersive Mag** under **Settings → Gameplay**, directly below the game's immersion settings. It is on by default and remembers your choice.

- During a mag check, grey shows the estimate immediately. White follows the magazine's curve from top to bottom. The game's loading sound plays during the count and stops when the check finishes or ends early.
- In raids, the magazine HUD shows the exact round count and capacity while you add or remove rounds. A dash appears until the capacity can be determined. The curved fill grows downward while loading and recedes upward while unloading.

## Game compatibility

| Mod release | Incursion Red River |
| --- | --- |
| Mag Check AmmoCount 1.3.2 | **1.4.1.0 and newer** |
| Mag Check Reloaded 1.0 | **1.4.0.5** |

Version 1.3.2 was tested in-game on IRR 1.4.1.1.

Download [v1.3.2 for IRR 1.4.1.0 and newer](https://github.com/suptergit/incursion-red-river-magcheckammocount/releases/tag/v1.3.2) or [legacy v1.0 for IRR 1.4.0.5](https://github.com/suptergit/incursion-red-river-magcheckammocount/releases/tag/v1.0).

## Which ZIP should I download?

Choose one of the two v1.3.2 packages.

- **Without UE4SS** — Use this with a mod manager or an existing UE4SS 4.0.0 setup. Install UE4SS 4.0.0 separately if needed.
- **With UE4SS** — Use this for a manual installation that includes UE4SS 4.0.0.

## Install on Windows or Linux

1. Close the game and choose the ZIP for your IRR version.
2. In Steam, right-click **Incursion Red River → Manage → Browse local files**.
3. If upgrading from Mag Check Reloaded, remove its old folder from `Test_C/Binaries/Win64/ue4ss/Mods/`. If you installed the 1.4.1.0 test build, remove `MagCheckReloaded141Test` from the same directory.
4. Copy the included `Test_C` into `PROJECT QUARANTINE` and merge the folders. If you already have UE4SS 4.0.0 set up, you can copy just `MagCheckAmmoCount` into `Test_C/Binaries/Win64/ue4ss/Mods/` to retain your existing loader settings.

**Windows** — Start the game normally through Steam.

**Linux with Steam Proton** — Add this under **Properties → General → Launch Options**.

```text
WINEDLLOVERRIDES="dwmapi=n,b" %command%
```

If you have other launch options, put the override before your existing command and keep a single `%command%`.

## Troubleshooting and removal

Look for `[MagCheckAmmoCount] Ready` in `Test_C/Binaries/Win64/ue4ss/UE4SS.log`. To uninstall, close the game and remove the `MagCheckAmmoCount` mod folder. Keep the UE4SS files if another mod needs them.

The updated HUD was tested in the safehouse on Linux with Steam Proton and UE4SS 4.0.0. Windows installation is documented but untested.

## Credits

- **suptergit** — concept, in-game testing and screenshots.
- **Codex (OpenAI)** — Lua development, tests and documentation.
- **UE4SS contributors** — runtime and helpers. The upstream license ships with the **With UE4SS** package. [UE4SS 4.0.0](https://github.com/UE4SS-RE/RE-UE4SS/releases/tag/v4.0.0)

[Changelog](CHANGELOG.md) · [Contributing](CONTRIBUTING.md)
