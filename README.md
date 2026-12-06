# WildLand: Survival

*Explore. Build. Survive. Create Your World.*

Offline 3D open-world survival game for Android, made with Godot 4.4.1 and GDScript.

**Status:** see [roadmap](docs/ROADMAP.md), [testing report](docs/TESTING.md) and [bug tracker](docs/BUGS.md).
**Milestone 2: Automated Tests Passed — Device Testing Pending.** Nothing has been verified
on a real phone yet.

## APK ডাউনলোড ও install (ফোন থেকে)
1. ব্রাউজারে GitHub-এ **sign in** করুন। Sign in ছাড়া artifact ডাউনলোড হয় না।
2. এই repository-র **Actions** ট্যাব খুলুন (না দেখা গেলে ব্রাউজারে "Desktop site" চালু করুন)।
3. বাঁয়ের **Build Android APK**-এর তালিকা থেকে সবুজ টিক দেওয়া run বেছে নিন।
   সর্বশেষ পরীক্ষার version (v0.3.1)-এর branch: `m2-visual`। `main` branch-এ শুধু Milestone 1 আছে।
4. পেজের নিচে **Artifacts** থেকে **WildLand-debug-apk** চাপুন। একটি `.zip` ফাইল নামবে।
5. File manager-এ zip খুলে (extract করে) `WildLand-debug.apk` চাপুন।
6. অনুমতি চাইলে **Install from this source** চালু করুন।
7. আগের কোনো version থাকলে **আগে uninstall করুন**, কারণ প্রতিটি build-এর signature আলাদা।

Screenshot-ও একই জায়গায় আলাদা আলাদা artifact হিসেবে থাকে: `screenshot-1-spawn`,
`screenshot-2-waterfall`, `screenshot-3-forest`, `screenshot-4-night`, `screenshot-5-lake`,
`screenshot-6-sea`, `screenshot-7-sunset`।
Artifact চিরকাল থাকে না; মেয়াদ শেষ হলে নতুন build লাগবে।

**In short (English):** sign in, open Actions, pick a green run, download the
`WildLand-debug-apk` artifact, unzip, uninstall any older build, install the APK.

## কোন version চলছে
খেলার ভেতরে ওপরের বাঁ দিকে version লেখা থাকে (যেমন `v0.3.1`)। লেখাটি না থাকলে পুরোনো app চলছে।

## ফোনে FPS পরীক্ষা
1. গেম খুলে উপরে ডানের **II** চাপুন, তারপর **FPS Test (45 s)**।
2. পরীক্ষা চলাকালে স্ক্রিন ছোঁবেন না, অন্য app-এ যাবেন না।
3. শেষে **Copy results** চেপে লেখাটি পাঠিয়ে দিন।

## Controls
| Touch | Keyboard (desktop) | Action |
|---|---|---|
| Left joystick | W A S D | Move |
| Drag elsewhere | - | Look around |
| JUMP | Space | Jump |
| RUN (toggle) | Shift | Run |
| CROUCH (toggle) | C | Crouch |
| II / Android back | Esc | Pause (graphics profile, FPS Test) |

## Layout
- `scenes/` - main, world, player, touch controls
- `scripts/core` - startup, pause, graphics profiles
- `scripts/world` - terrain, collision, river, waterfall, vegetation
- `scripts/environment` - day cycle, sky, sun, fog
- `scripts/player` - movement, camera, character model
- `scripts/ui` - touch HUD, pause menu
- `docs/PERFORMANCE.md` - graphics profiles, measurements, likely bottlenecks
- `docs/UI_DESIGN.md` - screen layout and the planned Inventory, Map, Crafting and Building screens
- `assets/` - original icon, splash and shaders
- `tests/` - headless gameplay tests and render check
- `.github/workflows/android.yml` - test and APK build
