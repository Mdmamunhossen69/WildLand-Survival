# Testing report

**Milestone 2: Automated Tests Passed — Device Testing Pending**

## Automated (GitHub Actions)
| Build | Result |
|---|---|
| Milestone 1, run 47353091983 | 13/13 gameplay checks, APK exported and signature verified, render check ran |
| Milestone 2, run 47514941988 | 30/30 gameplay checks, APK exported and signature verified, 4 views rendered |
| FPS tools, run 47516942933 | 43/43 gameplay checks, 8/8 graphics checks, APK exported and signature verified |

The checks cover movement, touch input, swimming, pause, river and pool water, bank height,
vegetation counts, tree collision, day cycle and graphics profiles. Script errors, shader
errors and engine errors in the logs fail the build. The FPS tools add: profile values reaching
every instance, FPS arithmetic, the FPS test (start, finish, cancel, restore), resolution
scaling and the Copy results button. See [performance notes](PERFORMANCE.md).

## Draw cost, Milestone 2 (build server, 1280x720)
| View | Low tris / calls | Medium | High |
|---|---|---|---|
| spawn | 62,825 / 101 | 136,816 / 199 | 189,865 / 250 |
| waterfall | 43,651 / 91 | 92,389 / 150 | 118,430 / 187 |
| forest | 64,735 / 95 | 122,411 / 167 | 167,659 / 211 |
| night | 62,827 / 101 | 128,017 / 190 | 170,117 / 226 |

These are geometry counts, **not frame rates**. World generation took 837 ms on the build
server; a phone will be slower and has not been timed.

## Not tested
- Installation and play on a real phone (both milestones)
- The FPS Test on a real phone (it has only run on the build server)
- Visual quality: screenshots are saved with each build but have not been reviewed
- Frame rate, heat, battery, multi-finger touch, notches, back button
