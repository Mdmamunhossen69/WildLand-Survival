# Interface plan

**Built:** joystick, Jump, Run, Crouch, Pause, pause menu, FPS test screen, one small
statistics text. **Everything below "Planned" is a design only. None of it exists in the game.**

## Screen rules
- Units are UI units; the screen is always at least 1280 x 720 of them.
- Nothing interactive goes outside the safe area (notches and rounded corners).
- Touch targets are at least 80 units across.
- Interface text is English.

## Space already reserved (empty today)
| Region | Place | Size | For |
|---|---|---|---|
| vitals | top left | 300 x 140 | Health, Hunger, Thirst, Stamina (Milestone 3) |
| compass | top centre | 360 x 40 | Compass (Milestone 6) |
| minimap | top right, left of Pause | 180 x 180 | Minimap (Milestone 6) |
| hotbar | bottom centre | 440 x 80 | Quick items (Milestone 3) |

The statistics text sits under the vitals region. Positions are in
`scripts/ui/hud_layout.gd`, and a test checks that nothing overlaps on 20 screen shapes.

## Planned

### Vitals (Milestone 3)
Four stacked bars, each with an icon, label and value: Health (red), Hunger (amber),
Thirst (blue), Stamina (green). A bar pulses below 20%.

### Inventory (Milestone 3)
- Opened by tapping the hotbar. The game pauses.
- Left two thirds: grid of 6 x 4 slots, 96 units each, with a count in the corner.
- Right third: selected item's name, description, and Use / Drop / Move to hotbar buttons.
- Hotbar: five slots of 80 units; tap to hold an item.
- Gathering needs one more button, **Action**, above Run, shown only near something usable.

### Crafting (Milestone 4)
- A tab beside Inventory.
- Left: scrollable recipe list; recipes you can make now are listed first.
- Right: result, each ingredient as "have / need", and a Craft button that is disabled
  until everything is available.

### Building (Milestone 4)
- A Build button in the inventory opens build mode; the joystick keeps working.
- Bottom strip replaces the hotbar: wall, floor, roof, door, campfire.
- A see-through preview shows the position: green if it fits, red if not.
- Place, Rotate and Cancel buttons replace Jump, Run and Crouch while building.

### Map (Milestone 6)
- Opened by tapping the minimap. Full screen.
- North-up island picture made from the real height data, player arrow, markers the
  player drops by long-pressing, pinch to zoom, Close button top right.
