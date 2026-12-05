# WildLand: Survival

*Explore. Build. Survive. Create Your World.*

Offline 3D open-world survival game for Android, made with Godot 4.4.1 and GDScript.

**Status:** see [roadmap](docs/ROADMAP.md), [testing report](docs/TESTING.md) and [bug tracker](docs/BUGS.md).
Nothing has been verified on a real phone yet.

## Get the APK (works from a phone)
1. Open the **Actions** tab of this repository (sign in to GitHub).
2. Pick a successful **Build Android APK** run for the branch you want.
3. Open that run, download the **WildLand-debug-apk** artifact and unzip it.
4. Open the APK and allow installing from this source.

Each build is signed with a new debug key, so uninstall the old version before installing a new one.
A permanent key is needed before save games matter (planned with the save system).

## Controls
| Touch | Keyboard (desktop) | Action |
|---|---|---|
| Left joystick | W A S D | Move |
| Drag elsewhere | - | Look around |
| JUMP | Space | Jump |
| RUN (toggle) | Shift | Run |
| CROUCH (toggle) | C | Crouch |
| II / Android back | Esc | Pause (choose Low, Medium or High graphics) |

## Layout
- `scenes/` - main, world, player, touch controls
- `scripts/core` - startup, pause, graphics profiles
- `scripts/world` - terrain, collision, river, waterfall, vegetation
- `scripts/environment` - day cycle, sky, sun, fog
- `scripts/player` - movement, camera, character model
- `scripts/ui` - touch HUD, pause menu
- `assets/` - original icon, splash and shaders
- `tests/` - headless gameplay tests and render check
- `.github/workflows/android.yml` - test and APK build
