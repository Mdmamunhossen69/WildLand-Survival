# Bug and limitation tracker

| ID | Description | Severity | State |
|---|---|---|---|
| B-1 | Workflow used Node 20 actions that GitHub had removed | High | Fixed (build passes) |
| B-2 | Each build has a new debug signature, so the old app must be uninstalled first. Blocks keeping save data across updates | High before saving exists | Open |
| B-3 | Character is a placeholder made of simple shapes | Medium | Open |
| B-4 | All terrain and vegetation is built at startup and culled by distance; it is not streamed | Medium | Open |
| B-5 | Distant trees swap to simpler models without a fade; popping not yet judged on a device | Unknown | Needs check |
| B-6 | No safe-area handling for screen notches | Medium | Open |
| B-7 | Frame rate on a phone is unmeasured | Unknown | Needs check |
| B-8 | Appearance of river, waterfall, foliage and sky has not been reviewed by eye | Unknown | Needs check |
| B-9 | Rocks smaller than 0.9 m have no collision | Low | By design |
| B-10 | Low profile does not reduce sky or water shader cost | Unknown | Needs phone data |
| B-11 | World is built on the main thread at start-up; may be slow on low-cost phones | Unknown | Needs phone data |
