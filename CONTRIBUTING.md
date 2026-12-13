# Contributing

Run the Lua tests from the mod directory using the commands below from the repository root.

```sh
tests="$PWD/tests"
cd Test_C/Binaries/Win64/ue4ss/Mods/MagCheckReloaded
lua "$tests/test.lua"
lua "$tests/test_hud.lua"
```

The HUD test uses simulated widgets. Check alignment, contrast, early release and fade timing in the game as well. Keep logs, user settings and diagnostic mods out of release builds. Package the tagged Test_C tree with the UE4SS runtime, helpers and license.
