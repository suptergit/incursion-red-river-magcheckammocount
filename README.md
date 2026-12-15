![Mag Check Reloaded – progressive count at 6/20](docs/images/header.png)

# Mag Check Reloaded for Incursion Red River

Hold your in-game reload key (default **R**) to check the magazine. The original HUD gives you an immediate estimate. Keep holding to see the exact count. No extra key is needed.

| 1 · Quick glance | 2 · Counting | 3 · Complete |
| --- | --- | --- |
| ![Gray estimate before the count starts](docs/images/estimate.png) | ![Gray 6/20 with a white strip rising from the bottom](docs/images/counting.png) | ![White 20/20 above the completed icon](docs/images/complete.png) |
| The gray area shows the game's estimate. | White fills the gray area as the number rises. A gray **6/20** is still counting. | The number turns white when the count is final. **20/20** means full. |

Release early to cancel. A completed count fades with the original HUD. The icon keeps the game's approximate fill height, so trust the white number for the exact count. The mod leaves the original animation and reload timing unchanged.

## Install on Windows or Linux

1. Close the game. Download **Incursion-Red-River-MagCheckReloaded-1.0-with-UE4SS.zip** from [Releases](https://github.com/suptergit/incursion-red-river-magcheckreloaded/releases/latest). GitHub’s automatic source archives omit UE4SS.
2. In Steam, right-click **Incursion Red River → Manage → Browse local files**. Open the ZIP and copy its **Test_C** folder into **PROJECT QUARANTINE**. Merge the folders so there is only one Test_C.
3. **Already using UE4SS 4.0.0 with GrenadeWheel?** You can instead copy only the **MagCheckReloaded** folder into `Test_C/Binaries/Win64/ue4ss/Mods/`. This preserves your loader settings and other mods.

### Windows

Start the game normally through Steam.

### Linux with Steam Proton

In Steam, open **Properties → General → Launch Options** and enter

```text
WINEDLLOVERRIDES="dwmapi=n,b" %command%
```

If you already use this override, keep it. For other launch options, put the override before your existing command and keep a single `%command%`.

## Troubleshooting and removal

If the number is missing, check for `[MCR] Ready` in `Test_C/Binaries/Win64/ue4ss/UE4SS.log`. Press **F8** once after entering the safehouse to retry initialization. To uninstall, close the game and remove only `Test_C/Binaries/Win64/ue4ss/Mods/MagCheckReloaded`. Other mods may still need the shared loader.

Tested in the safehouse on Linux with Steam Proton and UE4SS 4.0.0. Windows installation is documented but untested.

## Credits

- **[suptergit](https://github.com/suptergit)** — concept, in-game testing and screenshots.
- **Codex (OpenAI)** — contributor to Lua development, tests and documentation.
- **[UE4SS contributors](https://github.com/UE4SS-RE/RE-UE4SS/releases/tag/v4.0.0)** — runtime and helpers. The installation ZIP includes the upstream license.

[Changelog](CHANGELOG.md) · [Contributing](CONTRIBUTING.md)
