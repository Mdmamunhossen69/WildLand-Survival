# WildLand: Survival

*Explore. Build. Survive. Create Your World.*

Offline 3D open-world survival game for Android, made with Godot 4.4.1 and GDScript.

**Status: Milestone 1 (foundation). Not yet run or tested** - see [docs/TESTING.md](docs/TESTING.md).

## Get the APK (works from a phone)
1. Push this project to the `main` branch of a GitHub repository.
2. Open the **Actions** tab and wait for **Build Android APK**.
3. Open the finished run, download the **WildLand-debug-apk** artifact and unzip it.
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
| II / Android back | Esc | Pause |

## Layout
- `scenes/` - main, world, player, touch controls
- `scripts/core` - startup and pause
- `scripts/world` - terrain, collision, water
- `scripts/environment` - sky, sun, fog
- `scripts/player` - movement, camera, character model
- `scripts/ui` - touch HUD, pause menu
- `assets/` - original icon, splash and water shader
- `tests/` - headless smoke test
- `.github/workflows/android.yml` - test and APK build
