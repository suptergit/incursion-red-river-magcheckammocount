# Contributing to Mag Check AmmoCount

Run the Lua tests from the mod directory using the commands below from the repository root.

```sh
tests="$PWD/tests"
cd Test_C/Binaries/Win64/ue4ss/Mods/MagCheckAmmoCount
lua "$tests/test.lua"
lua "$tests/test_hud.lua"
lua "$tests/test_settings.lua"
lua "$tests/test_raid_loading.lua"
```

The HUD test uses simulated widgets. Check alignment, contrast, early release and fade timing in the game as well. Keep logs, user settings and diagnostic mods out of release builds. Package the tagged Test_C tree with the UE4SS runtime, helpers and license.

Version 1.2 targets the material-based HUD in IRR 1.4.1.0. The v1.0 tag preserves the original implementation for IRR 1.4.0.5. Before publishing, verify that the installation ZIP contains exactly one enabled mod folder named `MagCheckAmmoCount`.
