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
| At 4x a slow phone puts more ticks into each picture instead of losing speed, down to 4 pictures a second | `sim_runner.gd`, `max_physics_steps_per_frame` in `project.godot` |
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

## Checked in the emulator (0.9.0)

Android 16 emulator, 2400x1080, 4 cores, 2.5 GB, in the same screens at the same moments with 0.8.0
and 0.9.0, 4 seconds a sample, all at 4x, 58 samples. How busy
the PC was decides more than the version:

| Screen | PC busy | 0.8.0 | 0.9.0 |
|--------|---------|-------|-------|
| Homeward, 40 ants, shelf open | 14 to 54 percent | not measured | 51 to 60 fps |
| Homeward | 39 to 77 percent | 32 to 56 fps | not measured |
| Homeward | 82 to 100 percent | 26 to 32 fps | 26 to 40 fps |
| Sandbox, 2000 ants | 13 to 54 percent | 60 fps | 60 fps |
| Sandbox, 2000 ants | 69 to 100 percent | not measured | 31 to 55 fps |

- While other programs took all 16 threads of the PC, single samples of both versions fell far lower,
  0.9.0 to 1 fps for minutes, in every screen, the colony map too. The thread that draws waited for
  the PC then. It says nothing about a phone.
- Homeward is slower than the big sandbox in both versions. Why was not traced: opening and closing
  the shelf made no clear difference.
- A save of version 5 kept its stars and the bought sandbox. About 209 MB of memory.
- The queen spoke on the map once and Magda in the scenario; notes and signs read well at that size.
- In 0.8.0 First Crumbs and Homeward were won with drags and taps only. Not repeated on the
  emulator; the scripted touch walk on the desktop does the same at 1600x720.

Heat, battery, vibration and sound were not checked.

## CI

`.github/workflows/mobile.yml` builds the debug APK on every push, checks the package name,
target SDK 36 and the arm64 libraries, and keeps it for 14 days. The debug key is made in the
run and thrown away with it.

## The icon

`tools/icon_art.gd` shows the head of the queen from `tools/portrait.gdshader`, `tools/build_icon.gd` writes `assets/icon`: the
window and exe icon, the first screen, the Android layers and a 1024 px picture for iOS.
`test/unit/app_icon_test.gd` fails when a build would show the engine's logo instead.
