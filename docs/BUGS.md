# Bug and limitation tracker

| ID | Description | Severity | State |
|---|---|---|---|
| B-1 | Workflow used Node 20 actions that GitHub had removed | High | Fixed (build passes) |
| B-2 | Each build has a new debug signature, so the old app must be uninstalled first. Blocks keeping save data across updates | High before saving exists | Open |
| B-3 | Character was a placeholder made of separate shapes. Replaced by a jointed low-polygon model made in code | Medium | Replaced; look not yet reviewed |
| B-4 | All terrain and vegetation is built at startup and culled by distance; it is not streamed | Medium | Open |
| B-5 | Distant trees swap to simpler models without a fade; popping not yet judged on a device | Unknown | Needs check |
| B-6 | No safe-area handling for screen notches | Medium | Added; needs check on a phone |
| B-7 | Frame rate on a phone is unmeasured | Unknown | Needs check |
| B-8 | Appearance of river, waterfall, foliage and sky has not been reviewed by eye | Unknown | Needs check |
| B-9 | Rocks smaller than 0.9 m have no collision | Low | By design |
| B-10 | Low profile does not reduce sky or water shader cost | Unknown | Needs phone data |
| B-11 | World is built on the main thread at start-up; may be slow on low-cost phones | Unknown | Needs phone data |
| B-12 | Sea and lake showed regular white-blue stripes (tester screenshot) | High | Fix built; needs check on a phone |
| B-13 | Ground was one flat green; slopes and beaches looked burnt out (tester screenshot) | High | Fix built; needs check |
| B-14 | Character shadow was blocky and detached (tester screenshot) | Medium | Fix built; needs check |
| B-15 | No occlusion culling; only distance and view culling | Low | Open |
| B-16 | Water has no real reflections, only a sky tint | Low | Open |
