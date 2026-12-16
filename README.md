![Mag Check AmmoCount banner with an R key and a 12/20 ammo indicator](docs/images/header.png)

# Mag Check AmmoCount for Incursion Red River

Mag Check AmmoCount is the same mod previously called **Mag Check Reloaded**. The new name makes its purpose easier to spot.

Hold your reload key (default **R**) to inspect the magazine. The grey fill shows the game's estimate as soon as the HUD appears. The white fill grows as the number counts up. When the number turns white, it shows the exact count. The mod uses the original magazine check timing and animation.

| Initial estimate | Counting | Complete |
| --- | --- | --- |
| ![Grey fill on opening](docs/images/estimate.png) | ![6/20 with a partly white fill](docs/images/counting.png) | ![White 20/20 when finished](docs/images/complete.png) |

These three screenshots show the original release. The current build uses the updated magazine graphic from IRR 1.4.1.0.

## Game compatibility

| Mod release | Incursion Red River |
| --- | --- |
| Mag Check AmmoCount 1.1 | **1.4.1.0** |
| Mag Check Reloaded 1.0 | **1.4.0.5** |

Version 1.1 adapts to the redesigned magazine HUD in IRR 1.4.1.0. Use the [legacy v1.0 release](https://github.com/suptergit/incursion-red-river-magcheckreloaded/releases/tag/v1.0) if you're still on IRR 1.4.0.5.

## Install on Windows or Linux

1. Close the game and choose the ZIP for your IRR version. The installation ZIP includes UE4SS 4.0.0.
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
- **UE4SS contributors** — runtime and helpers. The upstream license is included in the installation ZIP. [UE4SS 4.0.0](https://github.com/UE4SS-RE/RE-UE4SS/releases/tag/v4.0.0)

[Changelog](CHANGELOG.md) · [Contributing](CONTRIBUTING.md)
