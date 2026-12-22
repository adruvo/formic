# Mobile

Formic plays on phones in landscape. Android has a debug build here and in CI. There is no
release build, no signing key and no store page, and no real phone was used so far.

## What the player gets

| Piece | Where |
| --- | --- |
| The map fills the left side, the board has the whole height of the right side | `game.gd`, `game_hud.gd` |
| The cards lie in a drawer over the lower edge of the map. It opens from the Cards button, and from a tap on an empty slot; a tap on the map closes it | `card_shelf.gd`, `rules_panel.gd` |
| Back acts as Escape: close, cancel, pause | `src/autoload/mobile.gd` |
| Controls stay clear of notches, backgrounds fill the screen | `src/core/safe_area.gd` |
| On the colony map the first tap shows a scenario, the second one plays it | `scenario_select.gd` |
| At 4x a slow phone puts more ticks into each picture instead of losing speed | `sim_runner.gd` |
| No keyboard hints, larger text and buttons | `phone_page.gd`, `input_glyphs.gd` |

To look at it on a desktop: `tools\look.cmd 1600x720 all --phone`. `--safe-area=0,90,0,40`
pretends a notch (left, top, right, bottom in pixels).

## Build and run on Windows

Needs JDK 17, the Android SDK (platform 36, build tools, platform tools) with both paths set
in the Godot editor settings, and the Godot export templates.

```
tools\android.cmd debug         debug APK in build\android (arm64 and x86_64)
tools\android.cmd run           install and start it; ADB_SERIAL picks the device
tools\android.cmd log           what the game prints
tools\build_icon.cmd            redraw assets\icon from tools\icon_art.gd
```

The Gradle project in `android/` is generated and not in git. The build is signed with the
debug key of the computer that makes it.

## CI

`.github/workflows/mobile.yml` builds the debug APK on every push, checks the package name,
target SDK 36 and the arm64 libraries, and keeps it for 14 days. The debug key is made in the
run and thrown away with it.

## The icon

`tools/icon_art.gd` draws the face of an ant, `tools/build_icon.gd` writes `assets/icon`: the
window and exe icon, the first screen, the Android layers and a 1024 px picture for iOS.
`test/unit/app_icon_test.gd` fails when a build would show the engine's logo instead.
